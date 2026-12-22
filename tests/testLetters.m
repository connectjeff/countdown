function tests=testLetters
tests=functiontests(localfunctions);
end
function setupOnce(testCase)
root=fileparts(fileparts(mfilename('fullpath'))); addpath(root); testCase.TestData.root=root;
end
function teardownOnce(testCase)
rmpath(testCase.TestData.root);
end
function testPilesAndLimits(testCase)
[v,c]=Countdown.Models.LettersGame.makePiles();
verifyEqual(testCase,numel(v),67); verifyEqual(testCase,numel(c),74);
vm=Countdown.ViewModels.LettersViewModel();
for k=1:7; vm.choose('vowel'); end
verifyEqual(testCase,vm.VowelCount,5);
for k=1:4; vm.choose('consonant'); end
verifyEqual(testCase,vm.Phase,'ready'); verifyEqual(testCase,numel(vm.Letters),9);
end
function testJudgingAndBestWords(testCase)
p=[tempname '.txt']; fid=fopen(p,'w');
fprintf(fid,'stone\ntones\nnotes\ntone\nonset\nto\n'); fclose(fid);
cleanup=onCleanup(@() delete(p)); %#ok<NASGU>
r=Countdown.Models.LettersGame.search(p,'STONEXYAA');
verifyEqual(testCase,r.best,["notes";"onset";"stone";"tones"]);
[msg,score]=Countdown.Models.LettersGame.judge('STONE','STONEXYAA',r);
verifyEqual(testCase,score,5); verifySubstring(testCase,msg,'Accepted');
[~,score]=Countdown.Models.LettersGame.judge('STONES','STONEXYAA',r);
verifyEqual(testCase,score,0);
[~,score]=Countdown.Models.LettersGame.judge('STENO','STONEXYAA',r);
verifyEqual(testCase,score,0);
end
function testNineLetterScore(testCase)
r.words="countdown";
[~,score]=Countdown.Models.LettersGame.judge('COUNTDOWN','COUNTDOWN',r);
verifyEqual(testCase,score,18);
end
function testOpenWordList(testCase)
p=fullfile(testCase.TestData.root,'assets','enable1.txt');
r=Countdown.Models.LettersGame.search(p,'STONEXYAA');
verifyTrue(testCase,any(r.words=="stone"));
verifyTrue(testCase,all(strlength(r.best)==max(strlength(r.words))));
end
function testLettersWindow(testCase)
app=countdownLetters(); cleanup=onCleanup(@() delete(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Letters Game');
verifyNotEmpty(testCase,fig);
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',32);
verifyEqual(testCase,numel(tiles),9);
buttons=findall(fig,'-isa','matlab.ui.control.Button');
v=buttons(startsWith({buttons.Text},'Vowel')); c=buttons(startsWith({buttons.Text},'Consonant'));
start=buttons(strcmp({buttons.Text},'Start clock'));
for k=1:3; v.ButtonPushedFcn(v,[]); end
for k=1:6; c.ButtonPushedFcn(c,[]); end
verifyEqual(testCase,start.Enable,matlab.lang.OnOffSwitchState.on);
verifyTrue(testCase,all(~strcmp({tiles.Text},'—')));
end
function testTimedRoundWithUncommittedWord(testCase)
app=countdownLetters(); cleanup=onCleanup(@() deleteIfValid(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Letters Game');
buttons=findall(fig,'-isa','matlab.ui.control.Button');
v=buttons(startsWith({buttons.Text},'Vowel')); c=buttons(startsWith({buttons.Text},'Consonant'));
start=buttons(strcmp({buttons.Text},'Start clock'));
for k=1:3; v.ButtonPushedFcn(v,[]); end
for k=1:6; c.ButtonPushedFcn(c,[]); end
tiles=findall(fig,'-isa','matlab.ui.control.Label','FontSize',32);
letters=[tiles.Text];
r=Countdown.Models.LettersGame.search(fullfile(testCase.TestData.root,'assets','enable1.txt'),letters);
verifyNotEmpty(testCase,r.best); word=char(r.best(1));
start.ButtonPushedFcn(start,[]);
field=findall(fig,'-isa','matlab.ui.control.EditField');
field.ValueChangingFcn(field,struct('Value',word));
verifyEmpty(testCase,field.Value);
deadline=tic;
while field.Enable && toc(deadline)<35; pause(0.2); drawnow; end
verifyEqual(testCase,field.Enable,matlab.lang.OnOffSwitchState.off);
verifyEqual(testCase,field.Value,word);
deadline=tic; labels=findall(fig,'-isa','matlab.ui.control.Label');
while ~any(contains(string({labels.Text}),'Accepted:')) && toc(deadline)<25
    pause(0.1); drawnow;
end
verifyTrue(testCase,any(contains(string({labels.Text}),'Accepted:')));
output=findall(fig,'-isa','matlab.ui.control.TextArea');
verifyTrue(testCase,any(contains(string(output.Value),'Longest words')));
end
function testSwitchBetweenGames(testCase)
app=countdown(); cleanup=onCleanup(@() deleteIfValid(app)); %#ok<NASGU>
fig=findall(groot,'Type','figure','Name','Countdown — Numbers Game');
menus=findall(fig,'-isa','matlab.ui.control.DropDown');
menu=menus(arrayfun(@(x) isequal(x.Items,{'Numbers','Letters','Match'}),menus));
verifyNotEmpty(testCase,menu); menu.ValueChangedFcn(menu,struct('Value','Letters'));
lettersFig=findall(groot,'Type','figure','Name','Countdown — Letters Game');
verifyNotEmpty(testCase,lettersFig);
close(lettersFig);
end
function deleteIfValid(app)
if isvalid(app); delete(app); end
end
