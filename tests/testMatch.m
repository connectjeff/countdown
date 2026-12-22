function tests=testMatch
tests=functiontests(localfunctions);
end
function setupOnce(testCase)
root=fileparts(fileparts(mfilename('fullpath'))); addpath(root); testCase.TestData.root=root;
end
function teardownOnce(testCase)
rmpath(testCase.TestData.root);
end
function testSchedule(testCase)
[rounds,choosers]=Countdown.Models.Match.schedule();
verifyEqual(testCase,numel(rounds),15);
verifyEqual(testCase,nnz(strcmp(rounds,'Letters')),10);
verifyEqual(testCase,nnz(strcmp(rounds,'Numbers')),4);
verifyEqual(testCase,rounds{15},'Conundrum');
verifyEqual(testCase,nnz(choosers==1),7); verifyEqual(testCase,nnz(choosers==2),7);
end
function testScores(testCase)
verifyEqual(testCase,Countdown.Models.Match.lettersScores([6 5]),[6 0]);
verifyEqual(testCase,Countdown.Models.Match.lettersScores([18 18]),[18 18]);
verifyEqual(testCase,Countdown.Models.Match.numbersScores([501 504],500),[7 0]);
verifyEqual(testCase,Countdown.Models.Match.numbersScores([500 500],500),[10 10]);
verifyEqual(testCase,Countdown.Models.Match.numbersScores([NaN 520],500),[0 0]);
end
function testConundrum(testCase)
p=[tempname '.txt']; fid=fopen(p,'w'); fprintf(fid,'countdown\nabcdefghi\nihgfedcba\n'); fclose(fid);
cleanup=onCleanup(@() delete(p)); %#ok<NASGU>
r=Countdown.Models.Match.conundrum(p);
verifyEqual(testCase,r.answer,'COUNTDOWN'); verifyNotEqual(testCase,r.tiles,r.answer);
verifyEqual(testCase,sort(r.tiles),sort(r.answer));
end
function testMatchWindow(testCase)
app=countdownMatch(); cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Match');
verifyNotEmpty(testCase,fig);
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',28); verifyEqual(testCase,numel(tiles),9);
verifyNotEmpty(testCase,findall(fig,'-isa','matlab.ui.control.UIAxes'));
buttons=findall(fig,'-isa','matlab.ui.control.Button');
v=buttons(startsWith({buttons.Text},'Vowel')); c=buttons(startsWith({buttons.Text},'Consonant'));
for k=1:3; v.ButtonPushedFcn(v,[]); end
for k=1:6; c.ButtonPushedFcn(c,[]); end
start=buttons(strcmp({buttons.Text},'Start clock'));
verifyEqual(testCase,start.Enable,matlab.lang.OnOffSwitchState.on);
end
function testMatchProgress(testCase)
vm=Countdown.ViewModels.MatchViewModel();
for k=1:15
    verifyEqual(testCase,vm.Round,k);
    vm.award([1 0]);
    if k<15; vm.next(); end
end
verifyEqual(testCase,vm.Scores,[15 0]); verifyEqual(testCase,vm.Round,15);
vm.next(); verifyEqual(testCase,vm.Round,15);
end
function testConundrumBuzzAndSecondChance(testCase)
vm=Countdown.ViewModels.MatchViewModel(); vm.Round=15;
app=Countdown.Views.MatchView(vm); cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Match');
menus=findall(fig,'-isa','matlab.ui.control.DropDown');
mode=menus(arrayfun(@(x) isequal(x.Items,{'Two players','Computer'}),menus)); mode.Value='Two players';
buttons=findall(fig,'-isa','matlab.ui.control.Button'); start=buttons(strcmp({buttons.Text},'Start clock'));
deadline=tic;
while ~start.Enable && toc(deadline)<30; pause(0.1); drawnow; end
verifyEqual(testCase,start.Enable,matlab.lang.OnOffSwitchState.on);
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',28);
letters=[tiles.Text];
r=Countdown.Models.LettersGame.search(fullfile(testCase.TestData.root,'assets','enable1.txt'),letters);
verifyEqual(testCase,numel(r.best),1); answer=char(upper(r.best(1)));
start.ButtonPushedFcn(start,[]);
buzz1=buttons(strcmp({buttons.Text},'Buzz 1')); buzz2=buttons(strcmp({buttons.Text},'Buzz 2'));
submit=buttons(strcmp({buttons.Text},'Submit buzz answer'));
fields=findall(fig,'-isa','matlab.ui.control.EditField');
[~,order]=sort(arrayfun(@(x) x.Layout.Row,fields)); fields=fields(order);
buzz1.ButtonPushedFcn(buzz1,[]); fields(1).ValueChangingFcn(fields(1),struct('Value','WRONG'));
submit.ButtonPushedFcn(submit,[]);
verifyEqual(testCase,vm.Phase,'playing'); verifyEqual(testCase,buzz1.Enable,matlab.lang.OnOffSwitchState.off);
buzz2.ButtonPushedFcn(buzz2,[]); fields(2).ValueChangingFcn(fields(2),struct('Value',answer));
submit.ButtonPushedFcn(submit,[]);
verifyEqual(testCase,vm.Scores,[0 10]); verifyEqual(testCase,vm.Phase,'judged');
end
function testTimedMatchAndComputerSelection(testCase)
vm=Countdown.ViewModels.MatchViewModel();
app=Countdown.Views.MatchView(vm); cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Match');
buttons=findall(fig,'-isa','matlab.ui.control.Button');
v=buttons(startsWith({buttons.Text},'Vowel')); c=buttons(startsWith({buttons.Text},'Consonant'));
for k=1:3; v.ButtonPushedFcn(v,[]); end
for k=1:6; c.ButtonPushedFcn(c,[]); end
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',28);
r=Countdown.Models.LettersGame.search(fullfile(testCase.TestData.root,'assets','enable1.txt'),[tiles.Text]);
verifyNotEmpty(testCase,r.best); word=char(r.best(1));
fields=findall(fig,'-isa','matlab.ui.control.EditField');
[~,order]=sort(arrayfun(@(x) x.Layout.Row,fields)); fields=fields(order);
start=buttons(strcmp({buttons.Text},'Start clock')); start.ButtonPushedFcn(start,[]);
fields(1).ValueChangingFcn(fields(1),struct('Value',word));
deadline=tic;
while ~strcmp(vm.Phase,'judged') && toc(deadline)<50; pause(0.2); drawnow; end
verifyEqual(testCase,vm.Phase,'judged');
points=numel(word); if points==9; points=18; end
verifyEqual(testCase,vm.Scores,[points points]);
next=buttons(strcmp({buttons.Text},'Next round')); next.ButtonPushedFcn(next,[]);
verifyEqual(testCase,vm.Round,2); verifyEqual(testCase,vm.Phase,'ready');
end
function testShortMatch(testCase)
vm=Countdown.ViewModels.MatchViewModel(); vm.setFormat('Short match');
verifyEqual(testCase,vm.Rounds,{'Letters','Numbers','Letters','Numbers','Conundrum'});
verifyEqual(testCase,vm.Choosers,[1 2 2 1 0]);
for k=1:5
    verifyEqual(testCase,vm.Round,k); vm.award([1 1]); vm.next();
end
verifyEqual(testCase,vm.Round,5); verifyEqual(testCase,vm.Scores,[5 5]);
end
function testFormatMenu(testCase)
vm=Countdown.ViewModels.MatchViewModel(); app=Countdown.Views.MatchView(vm);
cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Match');
menus=findall(fig,'-isa','matlab.ui.control.DropDown');
format=menus(arrayfun(@(x) isequal(x.Items,{'Full match','Short match'}),menus));
format.Value='Short match'; format.ValueChangedFcn(format,struct('Value','Short match'));
verifyEqual(testCase,numel(vm.Rounds),5); verifyEqual(testCase,vm.Round,1);
end
