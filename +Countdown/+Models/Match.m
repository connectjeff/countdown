classdef Match
    % Rules for the 15-round Countdown-style match.
    methods (Static)
        function [rounds,choosers]=schedule()
            rounds={'Letters','Letters','Numbers','Letters','Letters','Numbers', ...
                'Letters','Letters','Numbers','Letters','Letters','Letters','Letters','Numbers','Conundrum'};
            choosers=[1 2 1 2 1 2 1 2 1 2 1 2 1 2 0];
        end
        function awards=lettersScores(points)
            awards=[0 0]; best=max(points);
            if best>0; awards(points==best)=best; end
        end
        function awards=numbersScores(values,target)
            awards=[0 0]; distances=abs(values-target); distances(isnan(distances))=inf;
            best=min(distances);
            if best<=10
                awards(distances==best)=Countdown.Models.Game.score(target+best,target);
            end
        end
        function result=conundrum(path)
            % Select a nine-letter entry whose tile set has exactly one entry.
            words=lower(strtrim(readlines(path)));
            words=unique(words(~ismissing(words) & strlength(words)==9));
            words=words(~cellfun('isempty',regexp(cellstr(words),'^[a-z]{9}$','once')));
            if isempty(words); error('Countdown:NoConundrums','The word list has no nine-letter entries.'); end
            signatures=string(cellfun(@sort,cellstr(words),'UniformOutput',false));
            [~,~,groups]=unique(signatures); counts=accumarray(groups,1);
            diverse=cellfun(@(word) numel(unique(word))>1,cellstr(words));
            eligible=find(counts(groups)==1 & ~endsWith(words,'s') & diverse);
            if isempty(eligible); error('Countdown:NoConundrums','No unique nine-letter anagrams found in the word list.'); end
            word=char(words(eligible(randi(numel(eligible)))));
            scrambled=word;
            while strcmp(scrambled,word); scrambled=word(randperm(9)); end
            result=struct('answer',upper(word),'tiles',upper(scrambled));
        end
    end
end
