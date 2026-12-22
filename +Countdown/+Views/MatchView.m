classdef MatchView < handle
    properties (Access=private)
        Figure
        VM
        Listeners
        Timer
        RevealTimer
        Started
        Elapsed = 0
        Audio
        ClockHand
        ClockLabel
        Tiles
        Header
        ScoreLabel
        RoundLabel
        Message
        Detail
        Mode
        Format
        Vowel
        Consonant
        Large
        Deal
        Start
        Next
        Answer
        Draft = {'',''}
        Buzz
        Submit
        Letters = ''
        Vowels = ''
        Consonants = ''
        VowelCount = 0
        ConsonantCount = 0
        Numbers = []
        Revealed = 0
        Target = 0
        TargetPreview = 0
        RollCount = 0
        WordList = ''
        SearchFuture = []
        SearchGeneration = 0
        SearchResult = []
        SearchError = ''
        ConundrumAnswer = ''
        Buzzed = 0
        Attempted = [false false]
        ComputerBuzz = 0
        Completed = false
    end
    methods
        function app=MatchView(vm)
            arguments
                vm Countdown.ViewModels.MatchViewModel
            end
            app.VM=vm;
            root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
            app.WordList=fullfile(root,'assets','enable1.txt');
            app.build();
            props={'Round','Scores','Phase','Seconds','Message','Detail'};
            app.Listeners=event.listener.empty;
            for k=1:numel(props)
                app.Listeners(end+1)=addlistener(vm,props{k},'PostSet',@(~,~) app.render());
            end
            app.Timer=timer('ExecutionMode','fixedSpacing','Period',0.2,'BusyMode','drop', ...
                'TimerFcn',@(~,~) app.tick());
            app.RevealTimer=timer('ExecutionMode','fixedSpacing','Period',0.6,'StartDelay',0.6, ...
                'BusyMode','drop','TimerFcn',@(~,~) app.reveal());
            app.prepare();
        end
        function delete(app)
            app.cancelSearch(); app.stopAudio();
            if ~isempty(app.Timer) && isvalid(app.Timer); stop(app.Timer); delete(app.Timer); end
            if ~isempty(app.RevealTimer) && isvalid(app.RevealTimer); stop(app.RevealTimer); delete(app.RevealTimer); end
            delete(app.Listeners);
            if ~isempty(app.Figure) && isvalid(app.Figure); delete(app.Figure); end
        end
    end
    methods (Access=private)
        function build(app)
            c=struct('board',[0.035 0.12 0.36],'tile',[0.13 0.29 0.65], ...
                'white',[1 1 1],'gold',[1 0.80 0.34]);
            app.Figure=uifigure('Name','Countdown — Match', 'Position',[100 60 1100 830], ...
                'CloseRequestFcn',@(~,~) delete(app), 'WindowKeyPressFcn',@(~,e) app.key(e));
            g=uigridlayout(app.Figure,[9 1]); g.RowHeight={44,35,105,80,48,90,'1x',42,25};
            g.Padding=[22 16 22 16]; g.RowSpacing=7; g.BackgroundColor=c.board;
            top=uigridlayout(g,[1 4]); top.Layout.Row=1; top.BackgroundColor=c.board; top.Padding=[0 0 0 0];
            top.ColumnWidth={155,155,'1x',150};
            app.Mode=uidropdown(top,'Items',{'Two players','Computer'},'Value','Computer', ...
                'Tooltip','Choose opponent before the first round'); app.Mode.Layout.Column=1;
            app.Format=uidropdown(top,'Items',{'Full match','Short match'},'Value','Full match', ...
                'Tooltip','Choose match length','ValueChangedFcn',@(~,e) app.changeFormat(e.Value)); app.Format.Layout.Column=2;
            title=uilabel(top,'Text','C O U N T D O W N','FontSize',25,'FontWeight','bold', ...
                'FontColor',c.white,'HorizontalAlignment','center'); title.Layout.Column=3;
            menu=uidropdown(top,'Items',{'Match','Numbers','Letters'},'Value','Match', ...
                'Tooltip','Choose a game','ValueChangedFcn',@(~,e) app.switchGame(e.Value)); menu.Layout.Column=4;
            app.ScoreLabel=uilabel(g,'FontSize',18,'FontWeight','bold','FontColor',c.white, ...
                'HorizontalAlignment','center'); app.ScoreLabel.Layout.Row=2;
            head=uigridlayout(g,[1 3]); head.Layout.Row=3; head.ColumnWidth={'1x','2x',130};
            head.Padding=[0 0 0 0]; head.BackgroundColor=c.board;
            app.RoundLabel=uilabel(head,'FontSize',15,'FontColor',c.gold,'WordWrap','on'); app.RoundLabel.Layout.Column=1;
            app.Header=uilabel(head,'FontSize',25,'FontWeight','bold','FontColor',c.white, ...
                'HorizontalAlignment','center'); app.Header.Layout.Column=2;
            clockgrid=uigridlayout(head,[1 2]); clockgrid.Layout.Column=3; clockgrid.Padding=[0 0 0 0];
            clockgrid.ColumnWidth={'1x',44}; clockgrid.BackgroundColor=c.board;
            app.ClockHand=Countdown.Components.Clock.create(clockgrid); app.ClockHand.Parent.Layout.Column=1;
            app.ClockLabel=uilabel(clockgrid,'FontColor',c.gold,'FontWeight','bold','HorizontalAlignment','center'); app.ClockLabel.Layout.Column=2;
            board=uigridlayout(g,[1 9]); board.Layout.Row=4; board.Padding=[0 0 0 0];
            board.BackgroundColor=c.board; board.ColumnSpacing=7; app.Tiles=gobjects(1,9);
            for k=1:9
                app.Tiles(k)=uilabel(board,'Text','—','FontSize',28,'FontWeight','bold', ...
                    'BackgroundColor',c.tile,'FontColor',c.white,'HorizontalAlignment','center');
            end
            controls=uigridlayout(g,[1 6]); controls.Layout.Row=5; controls.Padding=[0 0 0 0];
            controls.BackgroundColor=c.board; controls.ColumnWidth={'1x','1x',70,'1x','1x','1x'};
            app.Vowel=uibutton(controls,'Text','Vowel','ButtonPushedFcn',@(~,~) app.choose('vowel'));
            app.Consonant=uibutton(controls,'Text','Consonant','ButtonPushedFcn',@(~,~) app.choose('consonant'));
            app.Large=uidropdown(controls,'Items',{'0','1','2','3','4'},'Value','2','Tooltip','Large numbers');
            app.Deal=uibutton(controls,'Text','Reveal numbers','ButtonPushedFcn',@(~,~) app.deal());
            app.Start=uibutton(controls,'Text','Start clock','ButtonPushedFcn',@(~,~) app.start());
            app.Next=uibutton(controls,'Text','Next round','ButtonPushedFcn',@(~,~) app.next());
            entries=uigridlayout(g,[2 3]); entries.Layout.Row=6; entries.Padding=[0 0 0 0];
            entries.ColumnWidth={150,'1x',115}; entries.RowHeight={'1x','1x'}; entries.BackgroundColor=c.board;
            app.Answer=gobjects(1,2); app.Buzz=gobjects(1,2);
            for k=1:2
                l=uilabel(entries,'Text',sprintf('PLAYER %d',k),'FontColor',c.white,'FontWeight','bold'); l.Layout.Row=k; l.Layout.Column=1;
                app.Answer(k)=uieditfield(entries,'text','Placeholder','Type your answer', ...
                    'ValueChangingFcn',@(~,e) app.record(k,e.Value), ...
                    'ValueChangedFcn',@(~,e) app.record(k,e.Value));
                app.Answer(k).Layout.Row=k; app.Answer(k).Layout.Column=2;
                app.Buzz(k)=uibutton(entries,'Text',sprintf('Buzz %d',k), ...
                    'ButtonPushedFcn',@(~,~) app.buzz(k)); app.Buzz(k).Layout.Row=k; app.Buzz(k).Layout.Column=3;
            end
            out=uigridlayout(g,[2 1]); out.Layout.Row=7; out.Padding=[0 0 0 0];
            out.RowHeight={45,'1x'}; out.BackgroundColor=c.board;
            app.Message=uilabel(out,'FontColor',c.white,'FontSize',14,'WordWrap','on'); app.Message.Layout.Row=1;
            app.Detail=uitextarea(out,'Editable','off','FontSize',14,'FontColor',c.gold, ...
                'BackgroundColor',c.board); app.Detail.Layout.Row=2;
            foot=uigridlayout(g,[1 3]); foot.Layout.Row=8; foot.Padding=[0 0 0 0];
            foot.ColumnWidth={'1x',180,'1x'}; foot.BackgroundColor=c.board;
            app.Submit=uibutton(foot,'Text','Submit buzz answer','ButtonPushedFcn',@(~,~) app.submit()); app.Submit.Layout.Column=2;
            reset=uibutton(foot,'Text','New match','ButtonPushedFcn',@(~,~) app.newMatch()); reset.Layout.Column=3;
            note=uilabel(g,'Text','Letters use the open ENABLE list, not Oxford. Conundrum buzz keys: A / L.', ...
                'FontColor',c.white,'HorizontalAlignment','center'); note.Layout.Row=9;
        end
        function render(app)
            if isempty(app.Figure) || ~isvalid(app.Figure); return; end
            vm=app.VM; kind=vm.kind(); phase=vm.Phase;
            opponent='Player 2'; if strcmp(app.Mode.Value,'Computer'); opponent='Computer'; end
            app.ScoreLabel.Text=sprintf('PLAYER 1   %d       •       %s   %d',vm.Scores(1),upper(opponent),vm.Scores(2));
            if vm.chooser()>0
                chooser=sprintf('Player %d selects',vm.chooser());
                if vm.chooser()==2 && strcmp(app.Mode.Value,'Computer'); chooser='Computer selects'; end
            else
                chooser='Both players';
            end
            app.RoundLabel.Text=sprintf('ROUND %d / %d\n%s',vm.Round,numel(vm.Rounds),chooser);
            if strcmp(kind,'Numbers') && strcmp(phase,'rolling')
                app.Header.Text=sprintf('TARGET  %d',app.TargetPreview);
            elseif strcmp(kind,'Numbers') && app.Target>0 && ~strcmp(phase,'revealing')
                app.Header.Text=sprintf('TARGET  %d',app.Target);
            else
                app.Header.Text=upper([kind ' round']);
            end
            app.ClockLabel.Text=sprintf('%02d',vm.Seconds);
            Countdown.Components.Clock.update(app.ClockHand,vm.Seconds);
            for k=1:9
                app.Tiles(k).Text='—'; app.Tiles(k).Visible='on';
                if strcmp(kind,'Numbers')
                    if k>6; app.Tiles(k).Visible='off';
                    elseif numel(app.Numbers)>=k && k>6-app.Revealed
                        app.Tiles(k).Text=sprintf('%d',app.Numbers(k));
                    end
                elseif numel(app.Letters)>=k
                    app.Tiles(k).Text=app.Letters(k);
                end
            end
            selecting=strcmp(phase,'choose');
            computerChooses=vm.chooser()==2 && strcmp(app.Mode.Value,'Computer');
            app.Mode.Enable=vm.Round==1 && selecting && isempty(app.Letters) && isempty(app.Numbers);
            app.Format.Enable=app.Mode.Enable;
            app.Vowel.Enable=selecting && strcmp(kind,'Letters') && app.VowelCount<5 && ~computerChooses;
            app.Consonant.Enable=selecting && strcmp(kind,'Letters') && app.ConsonantCount<6 && ~computerChooses;
            app.Vowel.Text=sprintf('Vowel (%d)',app.VowelCount);
            app.Consonant.Text=sprintf('Consonant (%d)',app.ConsonantCount);
            app.Large.Enable=selecting && strcmp(kind,'Numbers') && ~computerChooses;
            app.Deal.Enable=selecting && strcmp(kind,'Numbers') && ~computerChooses;
            app.Start.Enable=strcmp(phase,'ready');
            app.Next.Enable=strcmp(phase,'judged') && vm.Round<numel(vm.Rounds);
            for k=1:2
                isComputer=k==2 && strcmp(app.Mode.Value,'Computer');
                app.Answer(k).Enable=~isComputer && ((strcmp(phase,'playing') && ~strcmp(kind,'Conundrum')) ...
                    || (strcmp(phase,'buzz') && app.Buzzed==k));
                app.Buzz(k).Enable=~isComputer && strcmp(kind,'Conundrum') && strcmp(phase,'playing') && ~app.Attempted(k);
            end
            app.Submit.Enable=strcmp(phase,'buzz');
            app.Message.Text=vm.Message; app.Detail.Value={vm.Detail};
        end
        function prepare(app)
            app.cancelSearch(); app.stopAudio();
            if strcmp(app.Timer.Running,'on'); stop(app.Timer); end
            if strcmp(app.RevealTimer.Running,'on'); stop(app.RevealTimer); end
            app.Letters=''; app.Numbers=[]; app.Revealed=0; app.Target=0; app.RollCount=0; app.TargetPreview=0;
            app.VowelCount=0; app.ConsonantCount=0; app.Draft={'',''};
            app.Answer(1).Value=''; app.Answer(2).Value=''; app.Elapsed=0;
            app.SearchResult=[]; app.SearchError=''; app.ConundrumAnswer='';
            app.Attempted=[false false]; app.Buzzed=0; app.ComputerBuzz=0; app.Completed=false;
            [app.Vowels,app.Consonants]=Countdown.Models.LettersGame.makePiles();
            kind=app.VM.kind();
            if strcmp(kind,'Conundrum')
                app.VM.Phase='preparing'; app.VM.Message='Preparing a unique nine-letter anagram…';
                app.beginSearch('conundrum');
            else
                app.VM.Phase='choose';
                app.VM.Message='The selecting contestant chooses the tiles.';
                if app.VM.chooser()==2 && strcmp(app.Mode.Value,'Computer')
                    if strcmp(kind,'Numbers')
                        app.deal();
                    else
                        for k=1:9
                            if k<=4; app.choose('vowel'); else; app.choose('consonant'); end
                        end
                    end
                end
            end
            app.render();
        end
        function choose(app,kind)
            if ~strcmp(app.VM.Phase,'choose') || ~strcmp(app.VM.kind(),'Letters'); return; end
            if strcmp(kind,'vowel') && app.VowelCount<5
                tile=app.Vowels(1); app.Vowels(1)=[]; app.VowelCount=app.VowelCount+1;
            elseif strcmp(kind,'consonant') && app.ConsonantCount<6
                tile=app.Consonants(1); app.Consonants(1)=[]; app.ConsonantCount=app.ConsonantCount+1;
            else
                return
            end
            app.Letters=[app.Letters tile];
            if numel(app.Letters)==9
                app.VM.Phase='ready'; app.VM.Message='The letters are ready. Start the clock.';
                app.beginSearch('letters');
            else
                app.VM.Message=sprintf('%d of 9 letters selected.',numel(app.Letters));
            end
            app.render();
        end
        function deal(app)
            if ~strcmp(app.VM.Phase,'choose') || ~strcmp(app.VM.kind(),'Numbers'); return; end
            n=str2double(app.Large.Value);
            app.Numbers=Countdown.Models.Game.deal(n); app.Target=randi([100 999]); app.Revealed=1;
            app.VM.Phase='revealing'; app.VM.Message='Revealing the numbers…';
            app.beginSearch('numbers'); start(app.RevealTimer); app.render();
        end
        function reveal(app)
            if strcmp(app.VM.Phase,'rolling')
                app.RollCount=app.RollCount+1; app.TargetPreview=randi([100 999]);
                if app.RollCount>=4
                    stop(app.RevealTimer); app.VM.Phase='ready';
                    app.VM.Message='The target is ready. Start the clock.';
                end
            elseif strcmp(app.VM.Phase,'revealing')
                app.Revealed=min(6,app.Revealed+1);
                if app.Revealed==6
                    app.TargetPreview=randi([100 999]); app.VM.Phase='rolling';
                    app.VM.Message='Generating the target…';
                end
            else
                stop(app.RevealTimer);
            end
            app.render();
        end
        function beginSearch(app,kind)
            app.cancelSearch(); generation=app.SearchGeneration; app.SearchResult=[]; app.SearchError='';
            try
                switch kind
                    case 'letters'
                        f=parfeval(backgroundPool,@Countdown.Models.LettersGame.search,1,app.WordList,app.Letters);
                    case 'numbers'
                        f=parfeval(backgroundPool,@Countdown.Models.Game.solve,1,app.Numbers,app.Target);
                    otherwise
                        f=parfeval(backgroundPool,@Countdown.Models.Match.conundrum,1,app.WordList);
                end
                app.SearchFuture=f;
                afterAll(f,@(done) app.searchFinished(done,generation,kind),0,'PassFuture',true);
            catch ex
                app.SearchError=ex.message;
                if strcmp(kind,'conundrum'); app.VM.Message=['Conundrum unavailable: ' ex.message]; end
            end
        end
        function searchFinished(app,future,generation,kind)
            if ~isvalid(app) || generation~=app.SearchGeneration; return; end
            app.SearchFuture=[];
            try
                app.SearchResult=fetchOutputs(future);
                if strcmp(kind,'conundrum')
                    app.ConundrumAnswer=app.SearchResult.answer; app.Letters=app.SearchResult.tiles;
                    app.VM.Phase='ready'; app.VM.Message='Unscramble the nine letters. Start the clock, then buzz.';
                elseif strcmp(app.VM.Phase,'judging')
                    app.finishStandard();
                end
            catch ex
                app.SearchError=ex.message;
                if strcmp(kind,'conundrum'); app.VM.Message=['Conundrum unavailable: ' ex.message];
                elseif strcmp(app.VM.Phase,'judging'); app.finishStandard(); end
            end
            app.render();
        end
        function cancelSearch(app)
            f=app.SearchFuture; app.SearchGeneration=app.SearchGeneration+1; app.SearchFuture=[];
            if ~isempty(f); cancel(f); end
        end
        function start(app)
            if ~strcmp(app.VM.Phase,'ready'); return; end
            app.Elapsed=0; app.Completed=false;
            if strcmp(app.VM.kind(),'Conundrum') && strcmp(app.Mode.Value,'Computer')
                app.ComputerBuzz=10+15*rand();
            end
            app.stopAudio();
            try
                root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
                [y,fs]=audioread(fullfile(root,'assets','game-show-countdown-30s.mp3'));
                app.Audio=audioplayer(y,fs); play(app.Audio);
            catch
                app.Audio=[];
            end
            app.VM.Phase='playing'; app.VM.Message='The clock is running. Enter your answer.';
            if strcmp(app.VM.kind(),'Conundrum'); app.VM.Message='Buzz with A or L, then submit your answer.'; end
            app.Started=tic; start(app.Timer);
        end
        function tick(app)
            if ~strcmp(app.VM.Phase,'playing'); return; end
            elapsed=app.Elapsed+toc(app.Started);
            app.VM.Seconds=max(0,30-floor(elapsed));
            if strcmp(app.VM.kind(),'Conundrum') && app.ComputerBuzz>0 && ...
                    ~app.Attempted(2) && elapsed>=app.ComputerBuzz
                app.Attempted(2)=true;
                if rand()<0.75
                    stop(app.Timer); app.stopAudio();
                    app.VM.Message='Computer buzzed and solved the conundrum.';
                    app.VM.Detail=['Answer: ' app.ConundrumAnswer]; app.VM.award([0 10]);
                    app.finishMatchMessage(); return
                else
                    app.VM.Message='Computer buzzed incorrectly. Player 1 may still buzz.';
                end
            end
            if elapsed>=30
                stop(app.Timer);
                if strcmp(app.VM.kind(),'Conundrum')
                    app.VM.Message='Time is up! No correct conundrum answer.';
                    app.VM.Detail=['Answer: ' app.ConundrumAnswer]; app.VM.award([0 0]);
                    app.finishMatchMessage();
                else
                    app.Answer(1).Value=app.Draft{1}; app.Answer(2).Value=app.Draft{2};
                    app.VM.Phase='judging'; app.VM.Message='Time is up! Judging the round…';
                    if isempty(app.SearchFuture); app.finishStandard(); end
                end
            end
        end
        function record(app,k,value)
            if strcmp(app.VM.Phase,'playing') || (strcmp(app.VM.Phase,'buzz') && app.Buzzed==k)
                app.Draft{k}=char(value);
            end
        end
        function finishStandard(app)
            if app.Completed || ~strcmp(app.VM.Phase,'judging'); return; end
            app.Completed=true;
            if ~isempty(app.SearchError) || isempty(app.SearchResult)
                app.VM.Message='The solution search failed; no points were awarded for this round.';
                app.VM.Detail=['Search error: ' app.SearchError]; app.VM.award([0 0]); return
            end
            cpu=strcmp(app.Mode.Value,'Computer'); details=cell(1,2);
            if strcmp(app.VM.kind(),'Letters')
                if cpu && ~isempty(app.SearchResult.best); app.Draft{2}=char(app.SearchResult.best(1)); end
                points=[0 0];
                for k=1:2
                    [details{k},points(k)]=Countdown.Models.LettersGame.judge(app.Draft{k},app.Letters,app.SearchResult);
                    details{k}=regexprep(details{k},' Score: [0-9]+ points\.$','');
                end
                awards=Countdown.Models.Match.lettersScores(points);
                if isempty(app.SearchResult.best); best='No words found.';
                else; best=char(strjoin(upper(app.SearchResult.best),', ')); end
                app.VM.Detail=sprintf('Player 1: %s (+%d)\nPlayer 2: %s (+%d)\nLongest: %s', ...
                    details{1},awards(1),details{2},awards(2),best);
            else
                if cpu; app.Draft{2}=app.SearchResult.expression; end
                values=[NaN NaN];
                for k=1:2
                    [values(k),reason]=Countdown.Models.Game.judge(app.Draft{k},app.Numbers);
                    if isempty(reason); details{k}=sprintf('%s = %g',app.Draft{k},values(k));
                    else; details{k}=['Invalid: ' reason]; end
                end
                awards=Countdown.Models.Match.numbersScores(values,app.Target);
                app.VM.Detail=sprintf('Player 1: %s\nPlayer 2: %s\nBest: %s = %g', ...
                    details{1},details{2},app.SearchResult.expression,app.SearchResult.value);
            end
            app.VM.Message=sprintf('Round complete. Player 1: +%d; Player 2: +%d.',awards(1),awards(2));
            app.VM.award(awards);
        end
        function key(app,event)
            if strcmpi(event.Key,'a'); app.buzz(1);
            elseif strcmpi(event.Key,'l'); app.buzz(2); end
        end
        function buzz(app,k)
            if ~strcmp(app.VM.kind(),'Conundrum') || ~strcmp(app.VM.Phase,'playing') ...
                    || app.Attempted(k) || (k==2 && strcmp(app.Mode.Value,'Computer')); return; end
            app.Elapsed=app.Elapsed+toc(app.Started); stop(app.Timer);
            if ~isempty(app.Audio); try; pause(app.Audio); catch; end; end
            app.Buzzed=k; app.Attempted(k)=true; app.VM.Phase='buzz';
            app.VM.Message=sprintf('Player %d buzzed. Enter the answer and select Submit.',k);
        end
        function submit(app)
            if ~strcmp(app.VM.Phase,'buzz'); return; end
            k=app.Buzzed; app.Answer(k).Value=app.Draft{k};
            if strcmpi(strtrim(app.Draft{k}),app.ConundrumAnswer)
                points=[0 0]; points(k)=10; app.stopAudio();
                app.VM.Message=sprintf('Player %d solved the conundrum: +10 points.',k);
                app.VM.Detail=['Answer: ' app.ConundrumAnswer]; app.VM.award(points); app.finishMatchMessage();
            elseif all(app.Attempted) || (app.Attempted(1) && strcmp(app.Mode.Value,'Computer') && app.Attempted(2))
                app.stopAudio(); app.VM.Message='Both contestants answered incorrectly.';
                app.VM.Detail=['Answer: ' app.ConundrumAnswer]; app.VM.award([0 0]); app.finishMatchMessage();
            else
                app.Buzzed=0; app.VM.Phase='playing'; app.VM.Message='Incorrect. The other contestant may buzz.';
                if ~isempty(app.Audio); try; resume(app.Audio); catch; end; end
                app.Started=tic; start(app.Timer);
            end
        end
        function finishMatchMessage(app)
            scores=app.VM.Scores;
            if scores(1)==scores(2); outcome='Match tied.';
            elseif scores(1)>scores(2); outcome='Player 1 wins the match!';
            elseif strcmp(app.Mode.Value,'Computer'); outcome='Computer wins the match!';
            else; outcome='Player 2 wins the match!'; end
            app.VM.Message=[app.VM.Message ' ' outcome];
        end
        function next(app)
            if ~strcmp(app.VM.Phase,'judged'); return; end
            app.VM.next(); app.prepare();
        end
        function changeFormat(app,format)
            app.VM.setFormat(format); app.newMatch();
        end
        function newMatch(app)
            app.cancelSearch(); app.stopAudio();
            if strcmp(app.Timer.Running,'on'); stop(app.Timer); end
            if strcmp(app.RevealTimer.Running,'on'); stop(app.RevealTimer); end
            app.VM.Round=1; app.VM.Scores=[0 0]; app.VM.Seconds=30;
            app.VM.Phase='choose'; app.prepare();
        end
        function stopAudio(app)
            if ~isempty(app.Audio); try; stop(app.Audio); catch; end; app.Audio=[]; end
        end
        function switchGame(app,game)
            if strcmp(game,'Numbers'); countdown();
            elseif strcmp(game,'Letters'); countdownLetters();
            else; return; end
            delete(app);
        end
    end
end
