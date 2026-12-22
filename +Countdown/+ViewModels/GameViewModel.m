classdef GameViewModel < handle
    properties (SetObservable)
        Phase = 'choose'
        Numbers = []
        RevealedCount = 0
        Target = 0
        Seconds = 30
        Message = 'Choose how many large numbers, then reveal the board.'
        Solution = ''
    end
    methods
        function deal(obj,n)
            obj.Phase = 'revealing'; obj.RevealedCount = 0;
            obj.Numbers = Countdown.Models.Game.deal(n);
            obj.Target = randi([100 999]); obj.Seconds = 30;
            obj.Solution = ''; obj.Message = 'Revealing your numbers from right to left…';
        end
        function revealNext(obj)
            if ~strcmp(obj.Phase,'revealing'); return; end
            obj.RevealedCount = min(6,obj.RevealedCount+1);
            if obj.RevealedCount == 6
                obj.Message = 'Your numbers and target are ready. Start the clock when you are ready.';
                obj.Phase = 'ready';
            end
        end
        function start(obj)
            obj.Phase = 'playing'; obj.Message = 'Enter or edit your calculation before the clock reaches zero.';
        end
        function finish(obj,expression)
            obj.Seconds = 0;
            [v,msg] = Countdown.Models.Game.judge(expression,obj.Numbers);
            if ~isempty(msg)
                if isempty(strtrim(expression))
                    obj.Message = 'Time is up! No calculation was entered. Score: 0 points.';
                else
                    obj.Message = ['Time is up! Invalid calculation: ' msg ' Score: 0 points.'];
                end
            else
                p = Countdown.Models.Game.score(v,obj.Target);
                obj.Message = sprintf('Time is up! Your answer: %g. Distance: %g. Score: %d points.',v,abs(v-obj.Target),p);
            end
            obj.Phase = 'judged';
        end
    end
end
