# Countdown numbers game for MATLAB

A MATLAB-only game inspired by the numbers round of the television show *Countdown*. Choose six numbers, race a 30-second clock, and see how close your calculation comes to a randomly selected target.

## How to play

1. Choose how many **large numbers** to use, from 0 to 4, and select **Reveal numbers**. The remaining tiles are small numbers. The six tiles appear one at a time from right to left, followed by a target from 100 to 999.
2. Select **Start clock**. While the 30-second clock runs, type or edit one calculation in the answer field. For example, `(100 - 25) * 7 + 3` uses the numbers 100, 25, 7, and 3 to make 528.
3. When time expires, the app automatically judges the expression currently in the field. A blank or invalid expression scores zero. The app shows your result, its distance from the target, your points, and an exact solution or the closest result found by its solver.
4. Select **New round** to play again.

Use the numbers on the board at most once each; you do not need to use every tile. You may use `+`, `-`, `*`, `/`, and parentheses. Every intermediate result must be a positive whole number, so division must be exact. The large-number pool contains 25, 50, 75, and 100; the small-number pool contains two copies each of 1 through 10. Tiles are drawn without replacement.

| Distance from target | Points |
| --- | ---: |
| Exact | 10 |
| 1–5 | 7 |
| 6–10 | 5 |
| More than 10 | 0 |

## Requirements and starting the game

- MATLAB with its desktop graphics interface. The app has been tested with **MATLAB R2026b**; earlier releases have not been verified.
- The entire repository, including the `+Countdown` package folders and the `assets` folder, must be present in the same directory.
- A working audio output device is optional. If sound cannot be opened, the round continues without it.

In MATLAB, change the current folder to the repository and run:

```matlab
countdown
```

To retain an app handle, use `app = countdown()`. Closing its window stops the clock and audio and cancels the solution search. To run the automated checks, use `runtests('tests')` from the repository folder.

The solver uses MATLAB's `backgroundPool` and `parfeval`. According to [MathWorks](https://www.mathworks.com/help/matlab/ref/parallel.backgroundpool.html), a background pool can run with one worker without a Parallel Computing Toolbox license. The app has not been separately tested without that toolbox.

## How the app was built

The app is written in MATLAB `.m` files, with no App Designer `.mlapp` file or web interface. Its `uifigure` interface uses grid layouts, timers to reveal the number tiles and update the clock, and `audioplayer` for the clock effect. The game model handles tile selection, arithmetic rules, scoring, and the solution search; a view model manages the round's state; and a view builds and updates the controls.

The answer parser accepts the arithmetic operators above without executing arbitrary MATLAB code. A background search explores legal combinations of the selected tiles, keeping the interface responsive while looking for an exact or closest result. The code, tests, and documentation are stored as text files suitable for version control.

The clock effect is a tempo-adjusted version of [Game Show Countdown Timer](https://soundza.com/sound/game-show-countdown-timer), distributed by Soundza. See the [audio attribution and license notice](assets/README.md) for its source and separate terms.

## Acknowledgments

This independent project is inspired by the numbers round of the British television show [*Countdown*](https://wiki.apterous.org/Countdown). The show is based on the French game *Des chiffres et des lettres*, created by **Armand Jammot**; **Marcel Stellman** brought the format to Britain. We acknowledge their contributions and the many people who developed and presented the shows.

This project is not affiliated with or endorsed by the show's creators, producers, or broadcasters. It does not include the show's original music or official assets.

## License

The project code and documentation are available under the [MIT License](LICENSE). The bundled audio is provided under separate [Soundza terms](assets/SOUNDZA-LICENSE.txt), not the MIT License.
