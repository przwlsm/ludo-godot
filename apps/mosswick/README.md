# Mosswick: Puzzle Village (Godot 4.7)

A calm logic puzzle game. Place red pandas on an N×N grid so every row, column and region has K of
them and no two touch, even diagonally. The puzzles sit inside a storybook village that the player
restores. Android id: `com.gamestudio.mosswick`.

- [docs/game-spec.md](docs/game-spec.md): rules, engine, economy and screens (the source of truth).
- [docs/ui-review.md](docs/ui-review.md): the review of the Stitch / Figma references, the design
  tokens and the motion spec.
- [docs/art/](docs/art/): art references and the board designer.

## What works now

- **Engine** (`src/domain/`): rules, 7 human deductions, the solver, a solution counter, the generator,
  the grader and the bank format. 60 Village levels in `data/puzzles/village.txt`, every one proven
  unique and solvable by logic at its band.
- **Play** (`src/application/`): the puzzle session (tap cycle, drag leaves, undo, restart,
  auto-mark, rule breaks, perfect solves), hints that explain the deduction, the wallet (acorns and
  lamps), a daily lamp, progress and campaign rewards.
- **Puzzle screen**: the Ocean Splash board with animated red pandas, Barnaby's hint card, the
  result panel and the out-of-lamps sheet.

## Layout

Same layers as every game in the repo (see the root `AGENTS.md`). A layer may only use the layers
listed above it.

| Folder | What goes here |
| --- | --- |
| `src/domain/` | `Puzzle`, `BoardState`, `Rules`, `PuzzleUnit`, `CellState` |
| `src/domain/deductions/` | One class per deduction (spec §3.1), used by the solver, the grader and hints |
| `src/domain/solver/` | `HumanSolver`, `SolutionCounter`, `PuzzleGenerator`, `DifficultyGrader`, `PuzzleCodec` |
| `src/domain/economy/` | `EconomyRules` (numbers from `data/economy.json`) |
| `src/application/` | `PuzzleSession`, `Campaign`, `Wallet`, `Progress`, `Preferences`, `DailyLamp` |
| `src/application/hints/` | `HintService` and the strategies: mistakes, then deductions, then a reveal |
| `src/application/ports/` | `PuzzleBank`, `HintStrategy` |
| `src/infrastructure/` | `FilePuzzleBank` |
| `src/presentation/theme/`, `kit/`, `draw/` | Design kit: `Palette`, `Fonts`, `CandyButton`, `RoundButton`, `Ribbon`, `CounterPill`, `Card`, `Sheet`, `Stamp`, `Glyph`. Knows nothing about `App` or the rules |
| `src/presentation/board/` | `BoardView` (drawn with `BoardTray`, `BoardInk`, `TileMarks`), `BoardTheme`, `PieceView`, `PieceSet` |
| `src/presentation/components/puzzle_modes/` | One `PuzzleMode` per way to play (level, daily, weekend, challenge, Zen); a new way is a new subclass and a line in `PuzzleModes` |
| `src/presentation/components/` | Mosswick parts: `TopBar`, `HintCard`, `HintCopy`, `Barnaby`, `SolvedPanel` |
| `src/presentation/screens/` | One script per screen, registered in `App.SCREENS` |
| `src/config/app.gd` | Composition root (autoload `App`) |
| `src/config/game_content.gd` | The shipped content: themes, piece sets, districts, products, lessons |
| `data/` | Puzzle bank, board themes, piece sets, economy numbers. Every file is validated on load |
| `tools/` | `generate_bank.gd` (puzzle bank), `capture.tscn` (screenshots) |
| `tests/` | Headless tests, run by `tests/run_tests.gd` |
| `docs/` | Spec, reviews and art references. Godot ignores this folder (`.gdignore`) |

## Adding things

- **A screen**: add the script under `src/presentation/screens/` and one line to `App.SCREENS`.
- **A board theme**: export JSON from `docs/art/board-styles/board-designer.html` into `data/board_themes/`.
- **A piece family** (e.g. Mosslings): put its layered pictures in `assets/pieces/<id>/`, add
  `data/piece_sets/<id>.json` (copy `red_panda.json`), and set the `piece_set` preference to its id.
  No code changes.
- **A deduction**: a new `Deduction` subclass, added to `HumanSolver.standard()`, plus its text in `HintCopy`.
- **A kind of hint**: a new `HintStrategy`, added to the list in `App`.
- **Economy numbers**: edit `data/economy.json`. Out-of-range values fall back to the spec's numbers.

## Security notes

- Saves, the puzzle bank and data JSON are treated as untrusted: they go through `SafeRead`,
  `PuzzleCodec.decode` or the theme / piece-set parsers, which check types, ranges and sizes.
- Piece-set pictures must sit in `res://assets/pieces/<id>/`, with plain file names.
- Wallet amounts are never negative and are capped. Replaying a level pays nothing.
- The daily lamp can't be farmed by moving the phone's clock.

## Commands

From the repo root:

```sh
npm install                          # once, links godot-kit and godot-tools
npm run check --workspace mosswick   # import and load every script; fails on any script error
npm run test --workspace mosswick    # check, then run every test
npm run bank --workspace mosswick    # regenerate data/puzzles/village.txt (same seed, same bank)
npm run open --workspace mosswick    # open in the Godot editor
npm run android --workspace mosswick # debug APK on the USB-connected phone
```

Screenshots of the Puzzle screen (off screen, silent):

```sh
godot --path apps/mosswick --resolution 720x1560 --position -9000,-9000 --audio-driver Dummy res://tools/capture.tscn -- <folder>
```
