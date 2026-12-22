function tests = testGame
tests = functiontests(localfunctions);
end
function setupOnce(testCase)
root=fileparts(fileparts(mfilename('fullpath')));
addpath(root);
testCase.TestData.root=root;
end
function teardownOnce(testCase)
rmpath(testCase.TestData.root);
end
function testJudge(testCase)
[v,msg] = Countdown.Models.Game.judge('(100-25)*7+3',[100 25 7 3 2 1]);
verifyEqual(testCase,v,528); verifyEmpty(testCase,msg);
end
function testRules(testCase)
nums=[25 2 2 3 4 5];
for expr={'25/2*2','2-3+4','2+2+2','system(2)','25/0'}
    [v,msg]=Countdown.Models.Game.judge(expr{1},nums);
    verifyTrue(testCase,isnan(v)); verifyNotEmpty(testCase,msg);
end
[v,msg]=Countdown.Models.Game.judge('2+2',nums); verifyEqual(testCase,v,4); verifyEmpty(testCase,msg);
end
function testScore(testCase)
verifyEqual(testCase,arrayfun(@(x) Countdown.Models.Game.score(x,500),[500 505 510 511]),[10 7 5 0]);
end
function testDeal(testCase)
for n=0:4
    x=Countdown.Models.Game.deal(n); verifyEqual(testCase,numel(x),6);
    verifyEqual(testCase,nnz(x>10),n);
    for k=1:10; verifyLessThanOrEqual(testCase,nnz(x==k),2); end
end
end
function testSolver(testCase)
x=[100 25 7 3 2 1]; r=Countdown.Models.Game.solve(x,528);
[v,msg]=Countdown.Models.Game.judge(r.expression,x);
verifyEmpty(testCase,msg); verifyEqual(testCase,v,528); verifyEqual(testCase,r.value,v);
end
function testAppOpens(testCase)
app=countdown();
cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
verifyTrue(testCase,isvalid(app));
drawnow;
end
function testClockAudio(testCase)
file=fullfile(testCase.TestData.root,'assets','game-show-countdown-30s.mp3');
info=audioinfo(file);
verifyLessThan(testCase,abs(info.Duration-30),0.15);
[y,fs]=audioread(file);
verifyGreaterThan(testCase,fs,0); verifyGreaterThan(testCase,max(abs(y(:))),0.01);
end
function testFinishJudgesCurrentExpression(testCase)
vm=Countdown.ViewModels.GameViewModel();
vm.Numbers=[100 25 7 3 2 1]; vm.Target=528; vm.Phase='playing';
vm.finish('(100-25)*7+3');
verifyEqual(testCase,vm.Phase,'judged');
verifyEqual(testCase,vm.Seconds,0);
verifySubstring(testCase,vm.Message,'Score: 10 points');
end
function testFinishWithBlankOrInvalidAnswer(testCase)
for expression={'','25/2'}
    vm=Countdown.ViewModels.GameViewModel();
    vm.Numbers=[100 25 7 3 2 1]; vm.Target=528; vm.Phase='playing';
    vm.finish(expression{1});
    verifyEqual(testCase,vm.Phase,'judged');
    verifySubstring(testCase,vm.Message,'Score: 0 points');
end
end
function testAnswerFieldIsEnabledWhilePlaying(testCase)
app=countdown(); cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Numbers Game');
field=findall(fig,'-isa','matlab.ui.control.EditField');
verifyEqual(testCase,field.Enable,matlab.lang.OnOffSwitchState.off);
buttons=findall(fig,'-isa','matlab.ui.control.Button');
verifyEmpty(testCase,buttons(strcmp({buttons.Text},'Check answer')));
deal=buttons(strcmp({buttons.Text},'Reveal numbers'));
start=buttons(strcmp({buttons.Text},'Start clock'));
deal.ButtonPushedFcn(deal,[]);
verifyEqual(testCase,start.Enable,matlab.lang.OnOffSwitchState.off);
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',32);
[~,order]=sort(arrayfun(@(x) x.Layout.Column,tiles)); tiles=tiles(order);
verifyEqual(testCase,{tiles(1:5).Text},repmat({'—'},1,5));
verifyNotEqual(testCase,tiles(6).Text,'—');
deadline=tic;
while ~start.Enable && toc(deadline)<8
    pause(0.1); drawnow;
end
verifyEqual(testCase,start.Enable,matlab.lang.OnOffSwitchState.on);
verifyFalse(testCase,any(strcmp({tiles.Text},'—')));
start.ButtonPushedFcn(start,[]);
verifyEqual(testCase,field.Enable,matlab.lang.OnOffSwitchState.on);
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',32);
answer=tiles(1).Text;
field.ValueChangingFcn(field,struct('Value',answer));
verifyEmpty(testCase,field.Value); % Simulate typing without committing the edit.
deadline=tic;
while field.Enable && toc(deadline)<35
    pause(0.2); drawnow;
end
verifyEqual(testCase,field.Enable,matlab.lang.OnOffSwitchState.off);
verifyEqual(testCase,field.Value,answer);
labels=findall(fig,'-isa','matlab.ui.control.Label');
verifyTrue(testCase,any(contains(string({labels.Text}),'Your answer:')));
deadline=tic;
while ~any(contains(string({labels.Text}),'Best solution:')) && toc(deadline)<20
    pause(0.1); drawnow;
end
verifyTrue(testCase,any(contains(string({labels.Text}),'Best solution:')));
end

function testRevealProgress(testCase)
vm=Countdown.ViewModels.GameViewModel(); vm.deal(2);
verifyEqual(testCase,vm.Phase,'revealing');
verifyEqual(testCase,vm.RevealedCount,0);
for k=1:5
    vm.revealNext();
    verifyEqual(testCase,vm.RevealedCount,k);
    verifyEqual(testCase,vm.Phase,'revealing');
end
vm.revealNext();
verifyEqual(testCase,vm.RevealedCount,6);
verifyEqual(testCase,vm.Phase,'ready');
end
function testResetStopsReveal(testCase)
app=countdown(); cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Numbers Game');
buttons=findall(fig,'-isa','matlab.ui.control.Button');
deal=buttons(strcmp({buttons.Text},'Reveal numbers'));
reset=buttons(strcmp({buttons.Text},'New round'));
deal.ButtonPushedFcn(deal,[]);
reset.ButtonPushedFcn(reset,[]);
pause(0.8); drawnow;
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',32);
verifyTrue(testCase,all(strcmp({tiles.Text},'—')));
verifyEqual(testCase,deal.Enable,matlab.lang.OnOffSwitchState.on);
end
