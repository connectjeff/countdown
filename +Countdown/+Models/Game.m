classdef Game
    methods (Static)
        function nums = deal(n)
            large = [25 50 75 100]; small = repmat(1:10,1,2);
            large = large(randperm(4)); small = small(randperm(20));
            nums = [large(1:n) small(1:6-n)];
        end
        function [value, message] = judge(expression, numbers)
            value = NaN; message = '';
            try
                expression = char(strtrim(string(expression)));
                tokens = regexp(expression, '\d+|[()+*/-]|\S', 'match');
                if isempty(tokens); error('Enter an expression.'); end
                pos = 1; used = [];
                v = parseSum();
                if pos <= numel(tokens); error('Unexpected token: %s', tokens{pos}); end
                available = numbers;
                for k = 1:numel(used)
                    idx = find(available == used(k),1);
                    if isempty(idx); error('The number %g is unavailable or used too many times.',used(k)); end
                    available(idx) = [];
                end
                value = v;
            catch ex
                message = ex.message;
            end
            function a = parseSum()
                a = parseProduct();
                while pos <= numel(tokens) && any(strcmp(tokens{pos},{'+','-'}))
                    op = tokens{pos}; pos = pos+1; b = parseProduct();
                    if strcmp(op,'+'); a = a+b; else; a = a-b; end
                    check(a);
                end
            end
            function a = parseProduct()
                a = parseAtom();
                while pos <= numel(tokens) && any(strcmp(tokens{pos},{'*','/'}))
                    op = tokens{pos}; pos = pos+1; b = parseAtom();
                    if strcmp(op,'*'); a = a*b; else; a = a/b; end
                    check(a);
                end
            end
            function a = parseAtom()
                if pos > numel(tokens); error('Expression is incomplete.'); end
                token = tokens{pos}; pos = pos+1;
                if strcmp(token,'(')
                    a = parseSum();
                    if pos > numel(tokens) || ~strcmp(tokens{pos},')'); error('Missing closing parenthesis.'); end
                    pos = pos+1;
                elseif ~isempty(regexp(token,'^\d+$','once'))
                    a = str2double(token); used(end+1) = a; %#ok<AGROW>
                else
                    error('Use only numbers, parentheses, +, -, * and /.');
                end
            end
            function check(a)
                if ~isfinite(a) || a <= 0 || a ~= fix(a)
                    error('Every intermediate result must be a positive whole number; division must be exact.');
                end
            end
        end
        function points = score(value,target)
            d = abs(value-target);
            if d == 0; points = 10; elseif d <= 5; points = 7; elseif d <= 10; points = 5; else; points = 0; end
        end
        function result = solve(numbers,target)
            n = numel(numbers); buckets = cell(1,2^n-1);
            best = inf; result = struct('value',NaN,'expression','');
            for mask = 1:(2^n-1)
                if bitand(mask,mask-1)==0
                    i = find(bitget(mask,1:n),1); m = containers.Map('KeyType','double','ValueType','char');
                    m(numbers(i)) = sprintf('%d',numbers(i)); buckets{mask} = m;
                else
                    m = containers.Map('KeyType','double','ValueType','char');
                    sub = bitand(mask-1,mask);
                    while sub > 0
                        other = bitxor(mask,sub);
                        if other > 0 && sub < other
                            left = buckets{sub}; right = buckets{other};
                            ka = cell2mat(keys(left)); kb = cell2mat(keys(right));
                            for a = ka
                                for b = kb
                                    ea = left(a); eb = right(b);
                                    add(a+b,ea,'+',eb); add(a*b,ea,'*',eb);
                                    if a>b; add(a-b,ea,'-',eb); elseif b>a; add(b-a,eb,'-',ea); end
                                    if mod(a,b)==0; add(a/b,ea,'/',eb); end
                                    if mod(b,a)==0; add(b/a,eb,'/',ea); end
                                end
                            end
                        end
                        sub = bitand(sub-1,mask);
                    end
                    buckets{mask} = m;
                end
                vals = cell2mat(keys(buckets{mask}));
                [distance,i] = min(abs(vals-target));
                if distance < best
                    best = distance; result.value = vals(i); result.expression = buckets{mask}(vals(i));
                    if best == 0; return; end
                end
            end
            function add(v,a,op,b)
                if v > 0 && ~isKey(m,v); m(v) = ['(' a ' ' op ' ' b ')']; end
            end
        end
    end
end
