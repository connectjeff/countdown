classdef LettersGame
    % Pure letters-round rules and word-list search.
    methods (Static)
        function [vowels,consonants] = makePiles()
            vowels = [repmat('A',1,15) repmat('E',1,21) repmat('I',1,13) ...
                repmat('O',1,13) repmat('U',1,5)];
            chars = 'BCDFGHJKLMNPQRSTVWXYZ';
            counts = [2 3 6 2 3 2 1 1 5 4 8 4 1 9 9 9 1 1 1 1 1];
            consonants = repelem(chars,counts);
            vowels = vowels(randperm(numel(vowels)));
            consonants = consonants(randperm(numel(consonants)));
        end
        function [allowed,message] = checkTiles(word,letters)
            word = upper(char(strtrim(string(word))));
            allowed = false; message = '';
            if isempty(word); message = 'No word was entered.'; return; end
            if isempty(regexp(word,'^[A-Z]{2,9}$','once'))
                message = 'Enter one word of 2–9 letters, without spaces or punctuation.'; return
            end
            available = upper(char(letters));
            for k=1:numel(word)
                i=find(available==word(k),1);
                if isempty(i); message='The word uses a letter not available on the board.'; return; end
                available(i)=[];
            end
            allowed = true;
        end
        function result = search(path,letters)
            % Only words that can be built from these tiles are retained.
            lines = lower(strtrim(readlines(path)));
            lines = unique(lines(~ismissing(lines) & strlength(lines)>=2 & strlength(lines)<=9));
            lines = lines(~cellfun('isempty',regexp(cellstr(lines),'^[a-z]+$','once')));
            if isempty(lines)
                error('Countdown:EmptyWordList','The file contains no usable 2–9 letter words. Use a text file with one word per line.');
            end
            letters=lower(char(letters));
            for c='a':'z'
                limit=nnz(letters==c);
                lines=lines(count(lines,string(c))<=limit);
                if isempty(lines); break; end
            end
            result.words=sort(lines);
            if isempty(lines)
                result.best=strings(0,1);
            else
                longest=max(strlength(lines));
                result.best=sort(lines(strlength(lines)==longest));
            end
        end
        function [message,points] = judge(word,letters,result)
            [allowed,reason] = Countdown.Models.LettersGame.checkTiles(word,letters);
            points=0;
            if ~allowed; message=[reason ' Score: 0 points.']; return; end
            word=lower(strtrim(string(word)));
            if ~any(result.words==word)
                message='Word not found in the selected word list. Score: 0 points.'; return
            end
            points=strlength(word);
            if points==9; points=18; end
            message=sprintf('Accepted: %s. %d letters. Score: %d points.',upper(word),strlength(word),points);
        end
    end
end
