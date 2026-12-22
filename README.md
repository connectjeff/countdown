# Countdown games for MATLAB

MATLAB-only games inspired by the numbers and letters rounds of the television show *Countdown*. Use the game selector at the top of the board to switch between practice rounds and a full match.

## The two games

- **Numbers:** Select six large and small number tiles, then use arithmetic to get as close as possible to a three-digit target. After 30 seconds, the app scores the calculation and shows a solution.
- **Letters:** Choose nine vowel and consonant tiles, then find the longest word you can. After 30 seconds, the app scores the word and shows the longest words in its selected word list.

Both practice games use a Countdown-style board and clock, and automatically evaluate the answer at the end of the round. The letters game uses the open ENABLE word list by default, not the show's Oxford dictionary.

## How to play: numbers

1. Choose how many **large numbers** to use, from 0 to 4, and select **Reveal numbers**. The remaining tiles are small numbers. The six tiles appear one at a time from right to left, followed by a target from 100 to 999.
2. Select **Start clock**. While the 30-second clock runs, type or edit one calculation in the answer field. For example, `(100 - 25) * 7 + 3` uses the numbers 100, 25, 7, and 3 to make 528.
3. When time expires, the app automatically judges the expression currently in the field. A blank or invalid expression scores zero. The app shows your result, its distance from the target, your points, and an exact solution or the closest result found by its solver.
4. Select **New round** to play again.

**Numbers selection and reveal**

| Choose the number of large tiles | The board and target are revealed |
| --- | --- |
| ![Numbers game before selecting tiles](docs/screenshots/numbers-selection.png) | ![Numbers game with six tiles and target revealed](docs/screenshots/numbers-ready.png) |

**After the clock:** the app scores the calculation and shows a solution.

![Numbers game result with score and solution](docs/screenshots/numbers-results.png)

Use the numbers on the board at most once each; you do not need to use every tile. You may use `+`, `-`, `*`, `/`, and parentheses. Every intermediate result must be a positive whole number, so division must be exact. The large-number pool contains 25, 50, 75, and 100; the small-number pool contains two copies each of 1 through 10. Tiles are drawn without replacement.

| Distance from target | Points |
| --- | ---: |
| Exact | 10 |
| 1–5 | 7 |
| 6–10 | 5 |
| More than 10 | 0 |

## How to play: letters

1. Choose **Letters** in the game selector. Click **Vowel** or **Consonant** for each of the nine tiles. The game requires 3–5 vowels and 4–6 consonants and reveals each choice immediately.
2. Select **Start clock** and type your longest word before the 30 seconds expire. Use each displayed letter no more than once.
3. At zero, the app checks the word against the selected word list and displays the score and all longest words it found. A valid word earns one point per letter, or 18 points for nine letters. Invalid or blank words score zero.
4. Select **New round** to play again, or choose **Numbers** in the game selector to switch games.

**Letters selection and result**

| Choose vowels and consonants | See the score and longest words |
| --- | --- |
| ![Letters game while choosing vowels and consonants](docs/screenshots/letters-selection.png) | ![Letters game result showing an accepted word and longest words](docs/screenshots/letters-results.png) |

The default list is the public-domain **ENABLE** word-game list. It is a North American list, not Oxford or the show's official dictionary: acceptance, spelling and inflections can differ, and the longest results are only best within the selected list. See [ENABLE attribution](assets/ENABLE-ATTRIBUTION.md). To use another lawfully obtained list, choose **Choose word list** and select a UTF-8 text file containing one word per line. Include all acceptable inflected forms; the app judges the list's words as written and does not implement the show's full dictionary rules. Do not commit a proprietary list to the public repository.

## Full match and conundrum

Select **Match** in the game selector, then choose **Computer** or **Two players** before selecting the first tile. Choose **Full match** for 15 rounds (10 letters, 4 numbers, and a final conundrum) or **Short match** for 5 rounds (2 letters, 2 numbers, and a conundrum). Selection alternates between the players; when it is the computer's turn, it chooses automatically. Select **Next round** after each result to continue, or **New match** to reset the scoreboard.

**Match board and scoreboard**

| Select the tiles | Play against the clock |
| --- | --- |
| ![Match board after the letters have been selected](docs/screenshots/match-ready.png) | ![Match board with the clock running](docs/screenshots/match-playing.png) |

![Completed match round showing the scoreboard and longest words](docs/screenshots/match-results.png)

Enter each contestant's answer while the 30-second clock runs. The longer valid letters answer scores its length (18 points for a nine-letter word); ties score for both players. For numbers, only the closest valid result within ten scores, with points for ties. In computer mode the computer uses the best result found by the solver, so it is a strong opponent. In two-player mode answers are entered on the same screen and are visible to both players.

In the final conundrum, start the clock and buzz with the on-screen button or **A** for Player 1 and **L** for Player 2. The clock pauses while the player enters and submits an answer. A correct answer earns 10 points; after a wrong answer the other contestant may buzz while time remains. The game then reveals the answer and final score. The conundrum is generated from the included ENABLE list and has a unique answer within that list, which can differ from the show's Oxford-based adjudication.

**Conundrum**

| Nine-letter anagram ready to play | A player buzzes and enters an answer |
| --- | --- |
| ![Conundrum board before the clock starts](docs/screenshots/conundrum-ready.png) | ![Conundrum paused after a player buzzes](docs/screenshots/conundrum-buzz.png) |

![Conundrum result showing the answer and final score](docs/screenshots/conundrum-results.png)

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

The app is written in MATLAB `.m` files, with no App Designer `.mlapp` file or web interface. Its `uifigure` interface uses grid layouts, timers to reveal the number tiles and update the clock, and `audioplayer` for the clock effect. Each game has its own model, view model, and view for its rules, round state, and interface.

The numbers answer parser accepts the arithmetic operators above without executing arbitrary MATLAB code. For letters, separate shuffled, frequency-weighted vowel and consonant piles supply the tiles, and a background word-list search finds all longest eligible words. A background search explores legal combinations of the selected tiles, keeping the interface responsive while looking for an exact or closest result. The code, tests, and documentation are stored as text files suitable for version control.

The clock effect is a tempo-adjusted version of [Game Show Countdown Timer](https://soundza.com/sound/game-show-countdown-timer), distributed by Soundza. See the [audio attribution and license notice](assets/README.md) for its source and separate terms.

## Acknowledgments

This independent project is inspired by the numbers and letters rounds of the British television show [*Countdown*](https://wiki.apterous.org/Countdown). The show is based on the French game *Des chiffres et des lettres*, created by **Armand Jammot**; **Marcel Stellman** brought the format to Britain. We acknowledge their contributions and the many people who developed and presented the shows.

This project is not affiliated with or endorsed by the show's creators, producers, or broadcasters. It does not include the show's original music or official assets.

## License

The project code and documentation are available under the [MIT License](LICENSE). The bundled audio is provided under separate [Soundza terms](assets/SOUNDZA-LICENSE.txt), not the MIT License. The [ENABLE word list](assets/ENABLE-ATTRIBUTION.md) is public domain.
