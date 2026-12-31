# UI review: Stitch / Figma references (2026-11-21)

A review of the UI kit sheet and 13 screens (16 images, 3 of them duplicates) as a reference for
the Figma file and the Godot build. It lists what to keep, what to fix and the motion rules.
The tokens below match `src/presentation/theme/palette.gd` and `fonts.gd`; change both together.

## 1. Keep: these work

- **The kit sheet's direction**: glossy 3D candy buttons (leaf green, honey, terracotta, sky) with a
  thick darker lip, curved ribbons with folded tails, wood / stone / parchment frames, and HUD capsules.
  It reads as a game, not an app.
- **Warm cream pages** with wood-brown and forest-green accents.
- **Barnaby**, the owl in the green scarf, as the guide. Use this name: it answers spec §15's open question.
- **The hint flow** on the Puzzle screen: dim the board, light up the column, a chip ("Only one
  place!"), one sentence, then *Show me* / *Got it*. This is spec §4 exactly.
- **Story intro**: Grandma's Cottage, the key, leaf page dots, Skip.
- **Result screen**: the "SOLVED!" banner, the "PERFECT!" stamp, the acorn count, a collectible
  card, and "Double" next to "Next level".
- **Daily calendar**: the streak, the month grid, milestone chests and the streak freeze.
- **Restoration sheet**: ruined and restored side by side, plus style choices with a locked tier.

## 2. Fix on every screen

| Problem | Where | Fix |
|---|---|---|
| Pictures that are screenshots of other mockups (UI text inside the image) | Expert card, Out of hints, Hint owl, Journal folio, Bakery "Restored", Lantern Bearer | Use real illustrations, or a flat placeholder labelled with what goes there |
| A stray orange `<` chevron | Out of hints, Hint tile, Result, Bakery title, Loading | It's an annotation leftover: delete it |
| Broken images showing alt text ("Moss", "Moss Game Piece Icon -") | Village, Result, Journal | Put in the logo / piece art |
| Truncated titles ("Villag…", "P…", "Cobblestone Comm…") | Village, Result, Districts | Shorter labels, or let them wrap to two lines |
| Placeholder header "Active Puzzle Board / In Progress" | Every Puzzle-flow screen | Real title: "Village · Level 5" and "Chapter 1 · 6×6 · Easy" (as built) |
| The bottom 25-30% of the frame is empty | Every screen | Set the frame to 360×800 (or 390×844) and fill it |
| Panels overlapping the header or close buttons covering titles | Expert, Out of hints, Bakery | Leave 16 px between the header and a sheet; put close buttons inside the card corner |
| Floating icon rails covering content ("Se..ngs", "S_A") | Village, Journal | One bottom navigation bar; no side rails |
| Three different navigation bars (2 tabs + Play, 4 tabs, rails) | Village, Daily, Bakery, Journal | One bar: Village · Daily · Market · Journal, plus a separate Play button on the Village |
| ~~A thin, light heading font (Comfortaa-like)~~ | Most titles | Superseded 2026-11-21: the user wants the Figma look exactly, so headings are **Comfortaa 700** |

## 3. Fix because they break the spec

These come from match-3 and energy games. Our pillars (spec §0, §7) rule them out.

| Reference shows | Why it must go | Use instead |
|---|---|---|
| "Hints recharge naturally · 1 every 30m" | That's an energy timer; the spec says no energy | +1 lamp per day you play (built: `DailyLamp`), rewarded ad, packs |
| "⚡ 3" on the district Play button | Energy | Nothing |
| "Moves Limit 24 Shifts", "Target Blocks 6 Brass Gears" | Match-3 goals; our puzzles have no moves or targets | The level's grid size and band ("7×7 · Medium") |
| Result stars "FAST / CLEAN / FLOW" and "Moves 12/16" | No timers in normal play; any full valid board is the solution | One **Perfect** badge (no hint, no rule break) |
| "Explorer XP Lvl 4", "LVL 12", "Lv. 42", "+120 Village XP" | No XP system in the spec, and the three numbers disagree | Leave out of 1.0, or add it to the spec first |
| Extra currencies: flower "42", "Star Dust", "Recipes" | Acorns are the only currency (spec §7) | Acorns |
| "Warm Glow +15%" on a collectible | A paid-looking stat boost changes the economy | Cosmetic only: "Equip as village mascot" |
| "+150 💡" as a first-clear bounty | 150 hints would break the economy (the lamp icon means hints) | "+150 acorns" with the acorn icon |
| "Find 20 hidden dragon sparks", "cracking a dormant egg" | Expert = 3 lives for wrong pieces (spec §2); there's nothing hidden to find | "Place 20 dragons; a wrong one cracks an egg (3 eggs)" |
| A 4×4 board | Grids are 5×5 to 10×10 | 5×5 or bigger |
| Board tiles all white, but the hint says "the blue patch" | The text must match what the player sees | The Ocean Splash board in region colours (built) |
| Moss blobs as the mascot and pieces ("Mossling Journal", "Bramble") | The pieces are red pandas (decision 2026-11-19) | Red pandas; the "Panda Journal". Piece families are data, so another can be added later |
| "Mark (×)" in the kit | The mark is a moss leaf, never a × (decision 2026-11-20) | Leaf (built) |
| Kit region tile 5 "Butter" uses a × pattern | It would look like a mark | Any other pattern (dots, waves, rings) |
| An asphalt road with lane dashes on the district map | Looks modern; breaks the storybook look | A mossy cobblestone or stepping-stone path |
| Two acorn counters with different values (1,280 and 1,450) | Daily screen bug | One wallet capsule per screen |
| A 28-day grid labelled "October" that starts on Monday the 1st | Months have 28-31 days and start on any weekday | Build the grid from the real month |

## 4. Screen notes

- **Loading**: good. Keep the bar and the cobblestone line, drop the moss-blob mascot, put the
  version in small text.
- **Intro**: good. Keep it to three pages, each a single sentence.
- **Village (home)**: too busy. Keep the scene, one big Play with "Level 37 · Courtyard Fountain",
  the districts row and the bottom bar. Move Daily, Quick play and Event onto one row of three round
  buttons. "3 / 8 restored" should count buildings, not districts (1.0 ships the Village and 2 districts).
- **District map**: one Play button only. Each level node shows its number and a perfect leaf, not 3 stars.
- **Observatory map**: lovely mood. Remove the moves/targets card; show the next constellation in the
  Sky Atlas instead.
- **Puzzle**: built in Godot (see §7). The hint card sits at the bottom so the board stays visible.
- **Out of lamps**: two choices: watch a short tale (+1) and a lamp pack. No timer.
- **Expert challenge**: a good idea. Fix the copy (§3) and show the three egg lives on the board screen too.
- **Result**: one Perfect badge; acorns; collectible if earned; Double (ad) · Next level · Home.
- **Journal**: one collection per district (Sky Atlas, Lanterns, Field Journal, Dragons), cosmetic only.
- **Daily**: good. Fix the month grid and the duplicate wallet.
- **Restoration**: good. Show the acorn cost with the acorn icon, and drop "recipes" and XP.

## 5. Tokens

| Token | Value | Use |
|---|---|---|
| Page | `#FFF6EF` | Screen background |
| Card / Warm card | `#FFFBF7` / `#FCE9DF` | Panels / insets |
| Ink / Ink soft | `#3A2A22` / `#7A5C4E` | Text |
| Wood / dark | `#8B4A2B` / `#5E2F1A` | Back buttons, frames, secondary actions |
| Leaf / lip | `#5DB55A` / `#2F7A3A` | Play, Next |
| Forest / lip | `#3E6E41` / `#244A28` | Show me, confirm |
| Honey / lip | `#F6B83A` / `#B97810` | Rewards, hint lamp, "SOLVED!" |
| Terracotta / lip | `#E57452` / `#A8472E` | Ads, events |
| Sky / lip | `#5BAEEA` / `#2F79B8` | Info, daily |
| Berry / lip | `#D6363A` / `#8E1E22` | Close, "PERFECT!" stamp, rule breaks |
| Glow | `#FFD27A` | Hint target ring, sparkles |

- **Type** (from the Figma file, 2026-11-21): Comfortaa 700 for headings, buttons and titles; Nunito
  500-800 for text and numbers; Nunito 800 with wide letter spacing for uppercase labels.
  Sizes at 720 wide (Figma px x 1.85): 42 / 34 / 28 / 24 / 21.
- **Shape**: cards 24 Figma px corners (44 at 720 wide) with a 1 px peach edge; buttons fully round,
  flat face on a thin lip (8% of the height, Figma's "4 px physical lip"), no glossy band.
  Gutter 16 pt, gap 10 pt.
- **Board**: Ocean Splash by default. Every colour comes from `data/board_themes/*.json` (spec §11.1).

## 6. Motion

Every motion respects **Reduced motion** (Settings): the change still happens, just without the movement.
Taps also give a short buzz when haptics are on.

| Moment | Motion | Timing |
|---|---|---|
| Any button pressed | Face sinks onto its lip, springs back with overshoot | 60 ms down, 300 ms back-out |
| Main action (Next level, Play) | Gentle breathing plus a shine sweep every few seconds | 2.4 s rest, 0.7 s sweep |
| Tile tapped | Tile sinks and springs back | 50 ms, 300 ms back-out |
| Leaf placed | Leaf grows and turns into place | 280 ms back-out |
| Piece placed | Panda pops up with squash and stretch, says "hi", sparkles in the tile's colour | 460 ms |
| Piece removed | Panda squashes and shrinks into the tile | 210 ms |
| Idle pieces | Breathe, blink every 2.5-6 s, tail wag | Continuous, gentle |
| Rule break | Red ring pulses on the tiles; pandas shake with a worried face; short buzz | Pulse 7 Hz |
| Hint | Board dims outside the focus; target tiles glow; card slides up; Barnaby bounces; sentence types out | 450 ms slide, about 1 s typing |
| Solve | Diagonal hop wave across the tiles; every panda jumps with a "yay" face; confetti | 45 ms per diagonal step |
| Result | Ribbon unfurls; "PERFECT!" stamp slams with a buzz; acorns count up and sparkle | 550 ms / 400 ms / 600 ms |
| Page | A few warm motes drift up | 9 s life |
| Counter change | Number rolls to the new value; a gain pops and sparkles | 600 ms |

## 7. Built in Godot so far

- **Puzzle screen**: board, tools (Undo, Leaves mode, Hint with lamp badge, Restart), hints,
  rule breaks, result, and the out-of-lamps sheet.
- **Kit**: `CandyButton`, `RoundButton`, `Ribbon`, `CounterPill`, `Card`, `Sheet`, `Stamp`,
  `AmbientMotes`, `Glyph` icons.
- **Board**: `BoardView`, `BoardTheme`, `PieceView` and `PieceSet` (red pandas from `data/piece_sets/red_panda.json`).
- **Next**: Village, District map, Daily, Journal, Settings (board theme and piece family pickers),
  the region patterns for colour-blind players, then sounds (CC0).

## 8. Figma pass (2026-11-21)

Source: Figma file `puzzle-figma` (16 frames on Page 1, imported from Stitch). Built from it:
the softer kit (Comfortaa, flat pill buttons, white cards, white HUD capsules, leaf toggle knob),
`NavBar` (Village · Daily · Market · Journal; tabs without a screen yet show as coming soon),
`Chip`, `Meter`, `Backdrop`, `RoundedPicture`, `StackedTitle`, `HangingLantern`, the **Title**
screen (Figma splash) and the **Village** home (scene card + PLAY + districts row from
`data/districts.json`). Back from a puzzle returns to the Village.

Second pass (same day), every remaining frame except the Dragon Roost expert popup (update 2):

| Screen | Built as | Real behaviour behind it |
|---|---|---|
| Story intro | `story_screen.gd`, 3 pages, Skip, leaf dots | First launch only (`onboarded`); Settings > Replay story |
| District map | `district_map_screen.gd` + `LevelPath` | Village chapters of 10, done / perfect / current / locked, chapter pager; closed districts say which building opens them |
| Daily calendar | `daily_screen.gd` + `MonthCalendar` | `DailyPuzzles`: 728-day pool (`npm run bank -- daily`), streak + bonus, freezes (200 acorns, hold 2), monthly milestone chests (economy.json) |
| Market | `market_screen.gd` + `ProductCard` | Products from `data/store.json`; real money goes through the `Billing` port (`OfflineBilling` until Play Billing is added); streak freeze for acorns works now |
| Journal | `journal_screen.gd` | Record (solved, perfect, streak, restored), equip a piece family, board themes, district collections and how they open |
| Restore building | `RestoreSheet` + `BeforeAfter` + `NowRestoring` + `RestoreMoment` + `BuildingCard` + `BuildingArt` | `Restoration`: 6 buildings from `data/buildings.json`, in order, acorn costs, 3 styles each (first free); the Telescope and Workshop open Observatory Hill and Lantern Garden |
| Level complete | `SolvedPanel` | Wood "SOLVED!" plank, PERFECT stamp, acorn tile, Home + Next (Calendar after a daily). No ad "Double" until ads exist |
| Out of hints | `OutOfLamps` | Daily free lamp note + Lamp packs (Market). No timer |
| Settings | `SettingsPanel` in a wood frame | Every option as an icon pill with the leaf toggle; theme picker; Replay story; Privacy / Credits / Restore |

Screenshots of every screen: `tools/capture_screens.tscn`. Placeholder art still to replace: the
Title / Village painting (`assets/bg3.png`) and the code-drawn cottages in the restore sheet.
