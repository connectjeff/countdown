function app = countdown()
%COUNTDOWN Play the Countdown numbers game.
%   COUNTDOWN opens the game. APP = COUNTDOWN returns its view handle.
    vm = Countdown.ViewModels.GameViewModel();
    view = Countdown.Views.GameView(vm);
    if nargout; app = view; end
end
