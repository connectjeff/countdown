classdef LettersViewModel < handle
    properties (SetObservable)
        Phase = 'choose'
        Letters = ''
        VowelCount = 0
        ConsonantCount = 0
        Seconds = 30
        Message = 'Choose nine letters. At least three must be vowels and four consonants.'
        Solution = ''
        WordList = ''
    end
    properties (Access=private)
        Vowels
        Consonants
    end
    methods
        function obj=LettersViewModel()
            [obj.Vowels,obj.Consonants]=Countdown.Models.LettersGame.makePiles();
            root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
            obj.WordList=fullfile(root,'assets','enable1.txt');
        end
        function choose(obj,kind)
            if ~strcmp(obj.Phase,'choose') || numel(obj.Letters)>=9; return; end
            if strcmp(kind,'vowel') && obj.VowelCount<5
                tile=obj.Vowels(1); obj.Vowels(1)=[]; obj.VowelCount=obj.VowelCount+1;
            elseif strcmp(kind,'consonant') && obj.ConsonantCount<6
                tile=obj.Consonants(1); obj.Consonants(1)=[]; obj.ConsonantCount=obj.ConsonantCount+1;
            else
                return
            end
            obj.Letters=[obj.Letters tile];
            if numel(obj.Letters)==9
                obj.Phase='ready'; obj.Message='Nine letters selected. Start the clock.';
            else
                obj.Message=sprintf('Choose the next letter. Vowels: %d; consonants: %d.',obj.VowelCount,obj.ConsonantCount);
            end
        end
        function start(obj)
            obj.Phase='playing'; obj.Message='Enter your longest word before the clock reaches zero.';
        end
        function finish(obj)
            obj.Seconds=0; obj.Phase='judging'; obj.Message='Time is up! Checking your word…';
        end
        function reset(obj)
            obj.Phase='choose'; obj.Letters=''; obj.VowelCount=0; obj.ConsonantCount=0;
            obj.Seconds=30; obj.Solution='';
            [obj.Vowels,obj.Consonants]=Countdown.Models.LettersGame.makePiles();
            obj.Message='Choose vowels and consonants for the next round.';
        end
    end
end
