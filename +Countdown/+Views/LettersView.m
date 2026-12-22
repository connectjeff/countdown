classdef LettersView < handle
    properties (Access=private)
        Figure
        VM
        Listeners
        ClockTimer
        ClockStart
        Audio
        Tiles
        PhaseLabel
        ClockLabel
        ClockHand
        VowelButton
        ConsonantButton
        StartButton
        ListButton
        Answer
        MessageLabel
        SolutionLabel
        ListLabel
        Draft = ''
        Result = []
        ResultError = ''
        SearchFuture = []
        SearchGeneration = 0
    end
    methods
        function app=LettersView(vm)
            arguments
                vm Countdown.ViewModels.LettersViewModel
            end
            app.VM=vm; app.build();
            props={'Phase','Letters','VowelCount','ConsonantCount','Seconds','Message','Solution','WordList'};
            app.Listeners=event.listener.empty;
            for k=1:numel(props)
                app.Listeners(end+1)=addlistener(vm,props{k},'PostSet',@(~,~) app.render());
            end
            app.ClockTimer=timer('ExecutionMode','fixedSpacing','Period',0.2, ...
                'BusyMode','drop','TimerFcn',@(~,~) app.tick());
            app.render();
        end
        function delete(app)
            app.cancelSearch(); app.stopAudio();
            if ~isempty(app.ClockTimer) && isvalid(app.ClockTimer)
                stop(app.ClockTimer); delete(app.ClockTimer);
            end
            delete(app.Listeners);
            if ~isempty(app.Figure) && isvalid(app.Figure); delete(app.Figure); end
        end
    end
    methods (Access=private)
        function build(app)
            c=struct('board',[0.035 0.12 0.36],'tile',[0.13 0.29 0.65], ...
                'white',[1 1 1],'gold',[1 0.80 0.34]);
            app.Figure=uifigure('Name','Countdown — Letters Game', ...
                'Position',[100 100 1000 800], 'CloseRequestFcn',@(~,~) delete(app));
            g=uigridlayout(app.Figure,[8 1]); g.RowHeight={50,30,105,90,55,80,'1x',44};
            g.Padding=[22 18 22 18]; g.RowSpacing=8; g.BackgroundColor=c.board;
            top=uigridlayout(g,[1 2]); top.Layout.Row=1; top.BackgroundColor=c.board;
            top.Padding=[0 0 0 0]; top.ColumnWidth={'1x',160};
            title=uilabel(top,'Text','C O U N T D O W N','FontSize',27, ...
                'FontWeight','bold','FontColor',c.white,'HorizontalAlignment','center'); title.Layout.Column=1;
            switcher=uidropdown(top,'Items',{'Numbers','Letters','Match'},'Value','Letters', ...
                'Tooltip','Choose a game','ValueChangedFcn',@(~,e) app.switchGame(e.Value)); switcher.Layout.Column=2;
            app.PhaseLabel=uilabel(g,'FontWeight','bold','FontColor',c.gold,'HorizontalAlignment','center'); app.PhaseLabel.Layout.Row=2;
            header=uigridlayout(g,[1 3]); header.Layout.Row=3; header.ColumnWidth={'1x','2x','1x'};
            header.BackgroundColor=c.board; header.Padding=[0 0 0 0];
            label=uilabel(header,'Text','LETTERS ROUND','FontSize',22,'FontWeight','bold', ...
                'FontColor',c.white,'HorizontalAlignment','center'); label.Layout.Column=2;
            clockgrid=uigridlayout(header,[1 2]); clockgrid.Layout.Column=3; clockgrid.Padding=[0 0 0 0];
            clockgrid.ColumnWidth={'1x',70}; clockgrid.BackgroundColor=c.board;
            app.ClockHand=Countdown.Components.Clock.create(clockgrid); app.ClockHand.Parent.Layout.Column=1;
            app.ClockLabel=uilabel(clockgrid,'FontSize',20,'FontWeight','bold','FontColor',c.gold, ...
                'HorizontalAlignment','right'); app.ClockLabel.Layout.Column=2;
            board=uigridlayout(g,[1 9]); board.Layout.Row=4; board.BackgroundColor=c.board;
            board.Padding=[0 0 0 0]; board.ColumnSpacing=8; app.Tiles=gobjects(1,9);
            for k=1:9
                app.Tiles(k)=uilabel(board,'Text','—','FontSize',32,'FontWeight','bold', ...
                    'BackgroundColor',c.tile,'FontColor',c.white,'HorizontalAlignment','center');
            end
            controls=uigridlayout(g,[1 5]); controls.Layout.Row=5; controls.BackgroundColor=c.board;
            controls.Padding=[0 0 0 0]; controls.ColumnWidth={'1x','1x','1x','1x','1x'};
            app.VowelButton=uibutton(controls,'Text','Vowel','ButtonPushedFcn',@(~,~) app.choose('vowel'));
            app.ConsonantButton=uibutton(controls,'Text','Consonant','ButtonPushedFcn',@(~,~) app.choose('consonant'));
            app.StartButton=uibutton(controls,'Text','Start clock','ButtonPushedFcn',@(~,~) app.start());
            app.ListButton=uibutton(controls,'Text','Choose word list','ButtonPushedFcn',@(~,~) app.chooseList());
            uibutton(controls,'Text','New round','ButtonPushedFcn',@(~,~) app.reset());
            answerGrid=uigridlayout(g,[2 1]); answerGrid.Layout.Row=6; answerGrid.BackgroundColor=c.board;
            answerGrid.Padding=[0 0 0 0]; answerGrid.RowHeight={24,36};
            l=uilabel(answerGrid,'Text','YOUR WORD','FontWeight','bold','FontColor',c.white); l.Layout.Row=1;
            app.Answer=uieditfield(answerGrid,'text','Placeholder','Type your longest word', ...
                'ValueChangingFcn',@(~,e) app.record(e.Value),'ValueChangedFcn',@(~,e) app.record(e.Value));
            app.Answer.Layout.Row=2;
            output=uigridlayout(g,[3 1]); output.Layout.Row=7; output.BackgroundColor=c.board;
            output.Padding=[0 0 0 0]; output.RowHeight={45,'1x',35};
            app.MessageLabel=uilabel(output,'FontColor',c.white,'FontSize',15,'WordWrap','on'); app.MessageLabel.Layout.Row=1;
            app.SolutionLabel=uitextarea(output,'Editable','off','FontSize',15, ...
                'BackgroundColor',c.board,'FontColor',c.gold); app.SolutionLabel.Layout.Row=2;
            app.ListLabel=uilabel(output,'FontColor',c.white,'WordWrap','on'); app.ListLabel.Layout.Row=3;
            foot=uilabel(g,'Text','Use each tile once at most  •  3–5 vowels and 4–6 consonants', ...
                'FontColor',c.white,'HorizontalAlignment','center'); foot.Layout.Row=8;
        end
        function render(app)
            if isempty(app.Figure) || ~isvalid(app.Figure); return; end
            vm=app.VM; phase=vm.Phase;
            app.PhaseLabel.Text=upper(['CHOOSE  /  CLOCK  /  REVIEW     •     ' phase]);
            app.ClockLabel.Text=sprintf('00:%02d',vm.Seconds);
            Countdown.Components.Clock.update(app.ClockHand,vm.Seconds);
            for k=1:9
                if k<=numel(vm.Letters); app.Tiles(k).Text=vm.Letters(k); else; app.Tiles(k).Text='—'; end
            end
            app.VowelButton.Text=sprintf('Vowel (%d)',vm.VowelCount);
            app.ConsonantButton.Text=sprintf('Consonant (%d)',vm.ConsonantCount);
            app.VowelButton.Enable=strcmp(phase,'choose') && vm.VowelCount<5;
            app.ConsonantButton.Enable=strcmp(phase,'choose') && vm.ConsonantCount<6;
            app.StartButton.Enable=strcmp(phase,'ready') && ~isempty(vm.WordList);
            app.ListButton.Enable=any(strcmp(phase,{'choose','ready'}));
            app.Answer.Enable=strcmp(phase,'playing');
            app.MessageLabel.Text=vm.Message;
            app.SolutionLabel.Value={vm.Solution};
            [~,name,ext]=fileparts(vm.WordList);
            if strcmp(name,'enable1'); source='ENABLE (open list; not Oxford)'; else; source=[name ext ' (user-selected list)']; end
            app.ListLabel.Text=['Word list: ' source];
        end
        function choose(app,kind)
            app.VM.choose(kind);
            if strcmp(app.VM.Phase,'ready'); app.startSearch(); end
        end
        function chooseList(app)
            [file,path]=uigetfile({'*.txt;*.lst','Word lists (*.txt, *.lst)'},'Choose a one-word-per-line list');
            if isequal(file,0); return; end
            app.VM.WordList=fullfile(path,file);
            app.VM.Message='Word list selected. It will determine accepted words and solutions.';
            if strcmp(app.VM.Phase,'ready'); app.startSearch(); end
        end
        function startSearch(app)
            app.cancelSearch(); app.Result=[]; app.ResultError='';
            generation=app.SearchGeneration;
            try
                f=parfeval(backgroundPool,@Countdown.Models.LettersGame.search,1,app.VM.WordList,app.VM.Letters);
                app.SearchFuture=f;
                afterAll(f,@(done) app.searchFinished(done,generation),0,'PassFuture',true);
            catch ex
                app.ResultError=ex.message;
            end
        end
        function searchFinished(app,future,generation)
            if ~isvalid(app) || generation~=app.SearchGeneration; return; end
            app.SearchFuture=[];
            try
                app.Result=fetchOutputs(future);
            catch ex
                app.ResultError=ex.message;
            end
            if strcmp(app.VM.Phase,'judging'); app.judge(); end
        end
        function cancelSearch(app)
            f=app.SearchFuture; app.SearchGeneration=app.SearchGeneration+1; app.SearchFuture=[];
            if ~isempty(f); cancel(f); end
        end
        function start(app)
            app.stopAudio();
            try
                root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
                [y,fs]=audioread(fullfile(root,'assets','game-show-countdown-30s.mp3'));
                app.Audio=audioplayer(y,fs); play(app.Audio);
            catch
                app.Audio=[];
            end
            app.VM.start(); app.ClockStart=tic; start(app.ClockTimer);
        end
        function tick(app)
            app.VM.Seconds=max(0,30-floor(toc(app.ClockStart)));
            if app.VM.Seconds==0
                stop(app.ClockTimer); app.Answer.Value=app.Draft; app.VM.finish();
                if isempty(app.SearchFuture); app.judge(); end
            end
        end
        function record(app,value)
            if strcmp(app.VM.Phase,'playing'); app.Draft=char(value); end
        end
        function judge(app)
            if ~isempty(app.ResultError)
                app.VM.Message=['Unable to check the word list: ' app.ResultError];
                app.VM.Solution='No verdict or best-word claim is available.';
            elseif isempty(app.Result)
                app.VM.Message='Word-list search unavailable; no verdict is available.';
                app.VM.Solution='';
            else
                [message,~]=Countdown.Models.LettersGame.judge(app.Draft,app.VM.Letters,app.Result);
                app.VM.Message=['Time is up! ' message];
                if isempty(app.Result.best)
                    app.VM.Solution='No words found in the selected list.';
                else
                    words=upper(app.Result.best);
                    app.VM.Solution=sprintf('Longest words (%d letters):\n%s',strlength(words(1)),strjoin(words,', '));
                end
            end
            app.VM.Phase='judged';
        end
        function stopAudio(app)
            if ~isempty(app.Audio)
                try; stop(app.Audio); catch; end
                app.Audio=[];
            end
        end
        function reset(app)
            app.cancelSearch(); app.stopAudio();
            if strcmp(app.ClockTimer.Running,'on'); stop(app.ClockTimer); end
            app.Draft=''; app.Answer.Value=''; app.Result=[]; app.ResultError=''; app.VM.reset();
        end
        function switchGame(app,game)
            if strcmp(game,'Numbers'); countdown();
            elseif strcmp(game,'Match'); countdownMatch();
            else; return; end
            delete(app);
        end
    end
end
