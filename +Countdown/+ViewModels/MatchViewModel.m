classdef MatchViewModel < handle
    properties (SetObservable)
        Round = 1
        Scores = [0 0]
        Phase = 'choose'
        Seconds = 30
        Message = ''
        Detail = ''
    end
    properties (SetAccess=private)
        Rounds
        Choosers
    end
    methods
        function obj=MatchViewModel()
            [obj.Rounds,obj.Choosers]=Countdown.Models.Match.schedule();
        end
        function setFormat(obj,format)
            if strcmp(format,'Short match')
                obj.Rounds={'Letters','Numbers','Letters','Numbers','Conundrum'};
                obj.Choosers=[1 2 2 1 0];
            else
                [obj.Rounds,obj.Choosers]=Countdown.Models.Match.schedule();
            end
        end
        function kind=kind(obj)
            kind=obj.Rounds{obj.Round};
        end
        function chooser=chooser(obj)
            chooser=obj.Choosers(obj.Round);
        end
        function award(obj,points)
            obj.Scores=obj.Scores+points;
            obj.Phase='judged';
        end
        function next(obj)
            if ~strcmp(obj.Phase,'judged') || obj.Round>=numel(obj.Rounds); return; end
            obj.Round=obj.Round+1; obj.Seconds=30; obj.Detail=''; obj.Message=''; obj.Phase='choose';
        end
    end
end
