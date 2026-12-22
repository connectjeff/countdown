# Countdown numbers game for MATLAB

A MATLAB-only, source-controlled numbers game inspired by the television show. Run `countdown` from this folder in MATLAB. The app uses a `uifigure`, MATLAB timers, and `backgroundPool` for the solution search. It requires a MATLAB release that supports these features; no `.mlapp` or web assets are needed.

Choose 0–4 large numbers and watch the six tiles reveal one at a time from right to left, followed by a random target from 100–999. Start the 30-second clock and enter or edit your calculation while it runs. When time expires, the app automatically checks the current expression; a blank or invalid expression scores zero. It checks your arithmetic and awards 10 points for an exact answer, 7 within five, 5 within ten, and 0 otherwise. Once judged, it displays an exact solution or the closest achievable result found by exhaustive search.

Enter a single MATLAB-style arithmetic expression, such as `(100 - 25) * 7 + 3`. Use only the displayed tiles, each at most once, with `+`, `-`, `*`, `/`, and parentheses. You do not have to use every tile. Every intermediate result must be a positive integer; division must be exact. Expressions are parsed without executing MATLAB code. Numbers are drawn without replacement from 25, 50, 75, 100 and two copies each of 1–10.

Run checks with `runtests('tests')`. `countdown()` may also be assigned to a variable to retain a handle; closing the window stops the timer and cancels the solver. The interface is an independent recreation and does not include show music or official assets.

The clock plays an approximately 30-second, tempo-adjusted version of [Game Show Countdown Timer](https://soundza.com/sound/game-show-countdown-timer), distributed by Soundza. The original 36.5-second preview was sped up to fit the round. The source lists a CC0 origin, while Soundza distributes the audio under its own license; see [the audio attribution and license notice](assets/README.md). Playback uses MATLAB's `audioplayer` and the system's audio output; if audio cannot be opened, the game continues silently.

## License

The project code and documentation are available under the [MIT License](LICENSE). The bundled audio is provided under separate [Soundza terms](assets/SOUNDZA-LICENSE.txt), not the MIT License.
