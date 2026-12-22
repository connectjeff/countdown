classdef GameView < handle
    properties (Access = private)
        UIFigure
        VM
        Listeners
        ClockTimer
        RevealTimer
        ClockStart
        ClockAudio
        TileLabels
        TargetLabel
        ClockLabel
        ClockHand
        TargetPreview = 0
        RollCount = 0
        PhaseLabel
        MessageLabel
        SolutionLabel
        LargeChoice
        DealButton
        StartButton
        Answer
        DraftAnswer = ''
        ResetButton
        PendingSolution = ''
        SolverTask = struct('Future', [], 'Running', false, 'Generation', 0)
    end
    methods
        function app = GameView(vm)
            arguments
                vm Countdown.ViewModels.GameViewModel
            end
            app.VM = vm;
            app.build();
            props = {'Phase','Numbers','RevealedCount','Target','Seconds','Message','Solution'};
            app.Listeners = event.listener.empty;
            for i = 1:numel(props)
                app.Listeners(end+1) = addlistener(vm,props{i},'PostSet',@(~,~) app.render());
            end
            app.ClockTimer = timer('ExecutionMode','fixedSpacing','Period',0.2, ...
                'BusyMode','drop','TimerFcn',@(~,~) app.tick());
            app.RevealTimer = timer('ExecutionMode','fixedSpacing','Period',0.6, 'StartDelay',0.6, ...
                'BusyMode','drop','TimerFcn',@(~,~) app.revealTick());
            app.render();
        end
        function delete(app)
            app.stopAudio();
            if ~isempty(app.RevealTimer) && isvalid(app.RevealTimer)
                stop(app.RevealTimer); delete(app.RevealTimer);
            end
            if ~isempty(app.ClockTimer) && isvalid(app.ClockTimer)
                stop(app.ClockTimer); delete(app.ClockTimer);
            end
            app.cancelSolver();
            delete(app.Listeners);
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure); delete(app.UIFigure); end
        end
    end
    methods (Access = private)
        function build(app)
            c = struct('board',[0.035 0.12 0.36], 'tile',[0.13 0.29 0.65], ...
                'white',[1 1 1], 'gold',[1 0.80 0.34]);
            app.UIFigure = uifigure('Name','Countdown — Numbers Game', ...
                'Position',[100 100 1000 800], 'CloseRequestFcn',@(~,~) delete(app));
            g = uigridlayout(app.UIFigure,[8 1]);
            g.RowHeight = {50,30,105,90,55,80,'1x',44};
            g.Padding = [22 18 22 18]; g.RowSpacing = 8; g.BackgroundColor = c.board;
            top = uigridlayout(g,[1 2]); top.Layout.Row=1; top.BackgroundColor=c.board;
            top.Padding=[0 0 0 0]; top.ColumnWidth={'1x',160};
            title = uilabel(top,'Text','C O U N T D O W N','FontSize',27, ...
                'FontWeight','bold','FontColor',c.white,'HorizontalAlignment','center'); title.Layout.Column=1;
            switcher = uidropdown(top,'Items',{'Numbers','Letters','Match'},'Value','Numbers', ...
                'Tooltip','Choose a game','ValueChangedFcn',@(~,e) app.switchGame(e.Value)); switcher.Layout.Column=2;
            app.PhaseLabel = uilabel(g,'FontSize',13,'FontWeight','bold', ...
                'FontColor',c.gold,'HorizontalAlignment','center'); app.PhaseLabel.Layout.Row=2;
            header = uigridlayout(g,[1 3]); header.Layout.Row=3; header.ColumnWidth={'1x','1x','1x'};
            header.BackgroundColor=c.board; header.Padding=[0 0 0 0];
            app.TargetLabel = uilabel(header,'Text','TARGET   —','FontSize',25,'FontWeight','bold', ...
                'FontColor',c.white,'HorizontalAlignment','center'); app.TargetLabel.Layout.Column=2;
            clockgrid=uigridlayout(header,[1 2]); clockgrid.Layout.Column=3; clockgrid.Padding=[0 0 0 0];
            clockgrid.ColumnWidth={'1x',70}; clockgrid.BackgroundColor=c.board;
            app.ClockHand=Countdown.Components.Clock.create(clockgrid); app.ClockHand.Parent.Layout.Column=1;
            app.ClockLabel = uilabel(clockgrid,'Text','00:30','FontSize',20,'FontWeight','bold', ...
                'FontColor',c.gold,'HorizontalAlignment','right'); app.ClockLabel.Layout.Column=2;
            tiles = uigridlayout(g,[1 6]); tiles.Layout.Row=4; tiles.BackgroundColor=c.board;
            tiles.Padding=[0 0 0 0]; tiles.ColumnSpacing=8;
            app.TileLabels = gobjects(1,6);
            for i=1:6
                app.TileLabels(i)=uilabel(tiles,'Text','—','FontSize',32,'FontWeight','bold', ...
                    'BackgroundColor',c.tile,'FontColor',c.white,'HorizontalAlignment','center');
            end
            controls = uigridlayout(g,[1 5]); controls.Layout.Row=5;
            controls.BackgroundColor=c.board; controls.ColumnWidth={'1x',90,130,130,110}; controls.Padding=[0 0 0 0];
            label = uilabel(controls,'Text','LARGE NUMBERS','FontColor',c.white,'FontWeight','bold'); label.Layout.Column=1;
            app.LargeChoice = uidropdown(controls,'Items',{'0','1','2','3','4'},'Value','2'); app.LargeChoice.Layout.Column=2;
            app.DealButton = uibutton(controls,'Text','Reveal numbers','ButtonPushedFcn',@(~,~) app.deal()); app.DealButton.Layout.Column=3;
            app.StartButton = uibutton(controls,'Text','Start clock','ButtonPushedFcn',@(~,~) app.start()); app.StartButton.Layout.Column=4;
            app.ResetButton = uibutton(controls,'Text','New round','ButtonPushedFcn',@(~,~) app.reset()); app.ResetButton.Layout.Column=5;
            review = uigridlayout(g,[2 1]); review.Layout.Row=6; review.BackgroundColor=c.board;
            review.Padding=[0 0 0 0]; review.ColumnWidth={'1x'}; review.RowHeight={24,36};
            l = uilabel(review,'Text','YOUR CALCULATION','FontWeight','bold','FontColor',c.white); l.Layout.Row=1; l.Layout.Column=1;
            app.Answer = uieditfield(review,'text','Placeholder','e.g. (100 - 25) * 7 + 3', ...
                'ValueChangingFcn',@(~,event) app.recordAnswer(event.Value), ...
                'ValueChangedFcn',@(~,event) app.recordAnswer(event.Value));
            app.Answer.Layout.Row=2; app.Answer.Layout.Column=1;
            output = uigridlayout(g,[2 1]); output.Layout.Row=7; output.BackgroundColor=c.board;
            output.Padding=[0 0 0 0]; output.RowHeight={'1x','1x'};
            app.MessageLabel = uilabel(output,'FontColor',c.white,'FontSize',15,'WordWrap','on'); app.MessageLabel.Layout.Row=1;
            app.SolutionLabel = uilabel(output,'FontColor',c.gold,'FontSize',15,'WordWrap','on'); app.SolutionLabel.Layout.Row=2;
            footer = uilabel(g,'Text','Use each tile at most once  •  Positive whole-number steps only', ...
                'FontColor',c.white,'HorizontalAlignment','center'); footer.Layout.Row=8;
        end
        function render(app)
            if isempty(app.UIFigure) || ~isvalid(app.UIFigure); return; end
            vm=app.VM; phase=vm.Phase;
            app.PhaseLabel.Text=upper(['CHOOSE  /  REVEAL  /  CLOCK  /  REVIEW     •     ' phase]);
            if strcmp(phase,'rolling'); app.TargetLabel.Text=sprintf('TARGET   %d',app.TargetPreview);
            elseif vm.Target && ~strcmp(phase,'revealing'); app.TargetLabel.Text=sprintf('TARGET   %d',vm.Target);
            else; app.TargetLabel.Text='TARGET   —'; end
            app.ClockLabel.Text=sprintf('00:%02d',vm.Seconds);
            Countdown.Components.Clock.update(app.ClockHand,vm.Seconds);
            for i=1:6
                if numel(vm.Numbers)>=i && i > 6-vm.RevealedCount; app.TileLabels(i).Text=sprintf('%d',vm.Numbers(i)); else; app.TileLabels(i).Text='—'; end
            end
            app.MessageLabel.Text=vm.Message; app.SolutionLabel.Text=vm.Solution;
            app.LargeChoice.Enable=strcmp(phase,'choose'); app.DealButton.Enable=strcmp(phase,'choose');
            app.StartButton.Enable=strcmp(phase,'ready');
            app.Answer.Enable=strcmp(phase,'playing');
        end
        function deal(app)
            app.PendingSolution=''; app.RollCount=0; app.TargetPreview=0;
            app.VM.deal(str2double(app.LargeChoice.Value));
            app.VM.revealNext();
            try
                app.startSolver();
            catch ex
                app.PendingSolution=['Solver unavailable: ' ex.message];
            end
            start(app.RevealTimer);
        end
        function revealTick(app)
            if strcmp(app.VM.Phase,'rolling')
                app.RollCount=app.RollCount+1; app.TargetPreview=randi([100 999]);
                if app.RollCount>=4
                    stop(app.RevealTimer); app.VM.Phase='ready';
                    app.VM.Message='Your numbers and target are ready. Start the clock when you are ready.';
                end
                app.render(); return
            end
            app.VM.revealNext();
            if strcmp(app.VM.Phase,'ready')
                app.TargetPreview=randi([100 999]); app.VM.Phase='rolling';
                app.VM.Message='Generating the target…';
            end
        end
        function start(app)
            app.stopAudio();
            try
                root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
                [audio,fs] = audioread(fullfile(root,'assets','game-show-countdown-30s.mp3'));
                app.ClockAudio = audioplayer(audio,fs);
                play(app.ClockAudio);
            catch ex
                app.VM.Message = ['Audio unavailable: ' ex.message];
            end
            app.VM.start();
            if isempty(app.ClockAudio); app.VM.Message='The clock is running (audio unavailable).'; end
            app.ClockStart=tic; start(app.ClockTimer);
        end
        function tick(app)
            remaining=max(0,30-floor(toc(app.ClockStart))); app.VM.Seconds=remaining;
            if remaining==0
                stop(app.ClockTimer);
                app.Answer.Value=app.DraftAnswer;
                app.VM.finish(app.DraftAnswer);
                app.showSolution();
            end
        end
        function recordAnswer(app,value)
            if strcmp(app.VM.Phase,'playing'); app.DraftAnswer=char(value); end
        end
        function showSolution(app)
            if strcmp(app.VM.Phase,'judged')
                if app.SolverTask.Running
                    app.VM.Solution='Finding the best solution…';
                else
                    app.VM.Solution=app.PendingSolution;
                end
            end
        end
        function solverComplete(app,result,err,cancelled)
            if cancelled; return; end
            if ~isempty(err)
                app.PendingSolution=['Solver error: ' err.message];
            else
                app.PendingSolution=sprintf('Best solution: %s = %g (distance %g)',result.expression,result.value,abs(result.value-app.VM.Target));
            end
            if strcmp(app.VM.Phase,'judged'); app.VM.Solution=app.PendingSolution; end
        end
        function stopAudio(app)
            if ~isempty(app.ClockAudio)
                try
                    stop(app.ClockAudio);
                catch
                    % The output device may have been disconnected.
                end
                app.ClockAudio = [];
            end
        end
        function switchGame(app,game)
            if strcmp(game,'Letters'); countdownLetters();
            elseif strcmp(game,'Match'); countdownMatch();
            else; return; end
            delete(app);
        end
        function reset(app)
            app.stopAudio();
            if strcmp(app.RevealTimer.Running,'on'); stop(app.RevealTimer); end
            if strcmp(app.ClockTimer.Running,'on'); stop(app.ClockTimer); end
            app.cancelSolver();
            app.VM.Phase='choose'; app.VM.RevealedCount=0; app.VM.Numbers=[]; app.VM.Target=0; app.VM.Seconds=30;
            app.VM.Message='Choose how many large numbers, then reveal the board.';
            app.VM.Solution=''; app.DraftAnswer=''; app.Answer.Value='';
        end
        function startSolver(app)
            % Generation identifies the round so stale results can be ignored.
            generation = app.SolverTask.Generation + 1;
            future = parfeval(backgroundPool,@Countdown.Models.Game.solve,1, ...
                app.VM.Numbers,app.VM.Target);
            app.SolverTask = struct('Future',future,'Running',true, ...
                'Generation',generation);
            afterAll(future,@(finished) app.solverFinished(finished,generation), ...
                0,'PassFuture',true);
        end
        function solverFinished(app,future,generation)
            if ~isvalid(app) || generation ~= app.SolverTask.Generation
                return
            end
            app.SolverTask.Running = false;
            app.SolverTask.Future = [];
            try
                result = fetchOutputs(future);
                app.solverComplete(result,[],false);
            catch err
                app.solverComplete([],err,false);
            end
        end
        function cancelSolver(app)
            future = app.SolverTask.Future;
            app.SolverTask.Generation = app.SolverTask.Generation + 1;
            app.SolverTask.Running = false;
            app.SolverTask.Future = [];
            if ~isempty(future)
                cancel(future);
            end
        end
    end
end
