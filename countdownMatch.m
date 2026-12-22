function app=countdownMatch()
%COUNTDOWNMATCH Play a 15-round Countdown-style match.
    vm=Countdown.ViewModels.MatchViewModel();
    view=Countdown.Views.MatchView(vm);
    if nargout; app=view; end
end
