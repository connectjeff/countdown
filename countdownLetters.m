function app = countdownLetters()
%COUNTDOWNLETTERS Play a letters round using a supplied word list.
    vm = Countdown.ViewModels.LettersViewModel();
    view = Countdown.Views.LettersView(vm);
    if nargout; app = view; end
end
