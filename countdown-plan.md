# Countdown numbers game implementation plan

- Architecture: standalone MATLAB UIFigure app, with source-controlled `.m` files and grid layouts.
- Layout: a sequential game with a stable header, target and six-tile board, clock, and phase-specific controls.
- Model: deal from four large tiles and two copies of 1–10; parse equations without executing arbitrary MATLAB; enforce positive integers and exact division; search legal combinations for an exact or closest solution.
- View model: manage game phases, score and clock; view: render the board and manage timer and background solver lifecycle.
- Validation: exercise parser, scoring, tile usage, solver and startup using MATLAB where available.
- References: `matlab-build-app/references/archetypes/wizard.md` (phase layout), `uifigure/guide.md` (grid components), `uifigure/mvvm-guide.md` and `mvvm-view-binding.md` (separation and binding), `timers.md` (clock), `background-tasks.md` and `uifigure/mvvm-background-tasks.md` (solver), and `matlab-apply-theme/SKILL.md` (board colors).
