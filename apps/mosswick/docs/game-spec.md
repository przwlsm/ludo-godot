# Mosswick: Puzzle Village — game spec

The source of truth for the game's rules, content, economy and flows. Screen **look** is not
specified here: section 10 lists what each screen must show and do, and the visual design is
done separately. Section 13 lists what this game does better than the market leader in the genre.

## 0. Pillars

- **Fair.** Every puzzle has exactly one solution, reachable by logic alone. Guessing is never needed.
- **Calm.** No timers in normal play, no energy, no "three strikes and restart" in normal levels.
- **Teaches.** Hints explain *why* a move is forced, so players get better.
- **Offline-first.** The whole game works with no network and no account. Ads need a network; nothing else does.
- **Generous monetization.** Ads only between puzzles, rewarded ads first, a one-time Remove Ads purchase.
- **Original.** Own name, theme, characters and art. Never cats, never a "-doku" look.

## 1. Story frame

- The player inherits a cottage in **Mosswick**, a storybook village swallowed by moss.
- Solving puzzles earns **acorns**. Acorns restore buildings, and each restoration peels the moss
  away and can open a new **district** of the valley.
- **Barnaby**, the village owl in a green scarf, is the guide and gives hints. Hints are paid in **lamps**.

## 2. Puzzle rules (shared by every district)

- An **N×N** grid is split into **N regions**.
- Place **K pieces** in every row, every column and every region.
  - K = 1 for most levels. K = 2 for advanced Observatory levels (10×10 only).
- **No two pieces may touch**, not even diagonally.
- Grid sizes: 5×5 to 10×10. Nothing larger, so cells stay tappable in portrait.
- The piece changes per district (cottage, star, lantern, bird, egg). The rules do not.

### Player input

- Cell states: **empty → marked (leaf) → piece → empty**. The mark for "no piece here" is a small
  moss leaf (§11.1), not an ×. The rules tables in this spec write it as × for short.
- Default control: tap cycles the state. Drag across cells to mark many.
- Settings: "tap places a piece" instead of cycling; **auto-mark** (placing a piece auto-marks its
  neighbours and its full rows/columns/regions; on by default for the first chapters).
- **Undo** without limit, **restart**, and a **mark-only mode** toggle.

### Mistakes and completion

- **Rule breaks are shown live**: two pieces in a line or region, or touching pieces, highlight at once.
- **No hidden-solution penalty in normal play.** Because every puzzle has a unique solution, any full
  board with no rule breaks *is* the solution. So completion needs no extra check.
- **Perfect solve** = solved with no hints and no rule break ever shown. It pays a bonus (§7) and
  matters for rare birds (§5.4).
- **Expert levels only** (Dragon Roost, some events) use **3 lives**: placing a piece that is not in
  the solution costs a life. Losing all lives restarts the level. Opt-in challenge, never the default.

## 3. Engine: solver, generator, difficulty

All of this is pure `domain/` code, tested headlessly.

### 3.1 Deductions (one class each)

The solver works like a person, applying named deductions. The **same classes** grade difficulty
and power hints (§4), so there is one source of truth.

| Tier | Deduction | What it does |
|---|---|---|
| 1 Easy | Neighbours | Cells touching a piece can't hold a piece → × |
| 1 | Full line / region | A row, column or region with K pieces → × the rest |
| 1 | Last space | A row/column/region with exactly as many free cells as pieces still needed → place them |
| 2 Medium | Region in one line | A region whose free cells all sit in one row (column) → × the rest of that row (column) |
| 2 | Line in one region | The reverse: a row's free cells all inside one region → × the rest of that region |
| 2 | Would empty | A cell whose piece would leave some row/column/region with too few free cells → × |
| 3 Hard | Pigeonhole | M regions confined to the same M rows (columns) → × the rest of those rows (columns) |
| 3 | 2×2 blocks (K = 2) | Counting how many 2×2 blocks a line must use forces cells |
| 4 Expert | Short chain | Assume a piece, propagate tiers 1–2 up to a depth limit; a contradiction → × |

### 3.2 Solution counter

- A backtracking search that stops at **2** solutions. Used only by the generator to prove uniqueness.

### 3.3 Generator

1. Place a valid solution (K per row/column, no touching) using `RandomProvider`.
2. Grow N regions from the pieces by random flood fill, with shape weights (avoid long thin snakes
   and single-cell regions above Easy).
3. Count solutions. If more than one, move border cells between regions (local search) until unique.
4. Grade with the human solver. Reject if it can't be solved with the target tiers (that would mean
   guessing) or is easier than the target.

### 3.4 Difficulty grade

- **Band** = the highest tier the solver needed: Easy / Medium / Hard / Expert.
- **Score** inside the band = weighted count of deduction steps (tier 1 = 1, tier 2 = 3, tier 3 = 8,
  tier 4 = 20). Used to order levels inside a chapter.

### 3.5 Puzzle bank

- Puzzles are **generated at build time** by a headless tool script and shipped as data. The phone
  never generates during play, so slow phones are fine.
- One line per puzzle: `size|k|band|score|regions|solution`, with regions as N×N letters and the
  solution as cell indexes. Each puzzle is under 250 bytes, so 10,000 puzzles is about 2.5 MB.
- Campaign levels are fixed and hand-checked. Daily and quick-play puzzles come from separate pools.

## 4. Hints

- A **hint** asks the solver for the next deduction and shows it in three steps, all for one hint:
  1. **Nudge**: highlight the row/column/region where progress is possible.
  2. **Explain**: name the deduction and say why in one sentence, e.g. *"This region only fits in
     column 3, so the rest of column 3 can't hold a piece."*
  3. **Apply**: place the piece or the ×s.
- If the board contains a wrong piece, the hint says so first and offers to remove it.
- **Check** (separate, 1 hint): flags every piece that is not in the solution.
- Each hint type is a `HintStrategy` behind a port, built on the §3.1 deductions.
- Sources: 5 at the start, +1 daily login, +1 per rewarded ad (cap 10 per day), milestone rewards,
  purchases. No storage cap.

## 5. Districts

The village is the hub. Each district has its own piece, collection and one rule twist.
Levels come in **chapters of 10**. Grid size rises across chapters (5 → 10), and difficulty inside
a chapter follows a sawtooth: ramp up, peak, then an easy "breather".

### 5.1 The Village — cottages (1.0)

- The tutorial and the first chapters. "Every house needs a garden" explains the no-touch rule.
- Tutorial: three tiny puzzles, one rule each (lines → regions → no touching). Skippable.
- **Meta**: restore buildings with acorns; each building has fixed decoration slots with 3 style
  variants. Some restorations open districts (e.g. restoring the old telescope opens Observatory Hill).

### 5.2 Observatory Hill — stars (1.0)

- **Collection**: each completed chapter draws a constellation into the **Sky Atlas**.
- **Twist**: from the late chapters, **two stars per row, column and region** (10×10).
- Night-sky district. Almost entirely code-drawn.

### 5.3 Lantern Garden — lanterns (1.0)

- **Collection**: lantern styles (paper, glass, festival…). Each solve lights more of the garden.
- **Twist**: **festival events**, limited-time level sets with exclusive lanterns (§6).
- Keep lanterns secondary in store art and ads (a similarly named lantern puzzle exists, *Mothwick*).

### 5.4 Whispering Woods — birds (update 1)

- **Collection**: a **field journal** of species.
- **Twist**: about 1 level in 8 is a **rare-bird level**. A perfect solve logs the rare species.

### 5.5 Dragon Roost — eggs (update 2)

- **Collection**: each completed chapter gives an egg. Eggs **hatch after more puzzles solved
  anywhere**, and dragons live in the roost.
- **Twist**: Expert band only, largest grids, 3-life mode (§2).

### 1.0 content target

| District | Levels at launch |
|---|---|
| Village | 60 |
| Observatory Hill | 150 |
| Lantern Garden | 150 |
| Daily pool | 2 years |
| Quick-play pool | 3,000+ |

## 6. Modes

- **Campaign**: districts and chapters, as above.
- **Daily puzzle**: one per calendar day, the same puzzle for everyone on that local date.
  - Medium band, size rotates through the week.
  - **Streak** counter and a monthly calendar. A **streak freeze** costs acorns or a rewarded ad.
- **Quick play**: pick size and band, get a random pool puzzle. Endless.
- **Events** (from 1.1): festival level sets in Lantern Garden, 7–14 days, exclusive collectibles.

## 7. Economy

- **Acorns**: the only currency in 1.0. No premium currency.

| Source | Acorns |
|---|---|
| Easy / Medium / Hard / Expert solve | 10 / 15 / 25 / 40 |
| Perfect solve | +50% |
| Daily puzzle | 30, plus streak bonus (+5 per day, capped at +50) |
| Rewarded ad on the result screen | doubles that level's acorns |
| Chapter complete | 100 |

| Sink | Acorns |
|---|---|
| Village restoration | 100 – 1,500 (rising) |
| Decoration variant | 50 – 400 |
| Streak freeze | 200 |

- Pacing target: a restoration every ~4–6 puzzles early on, slowing to ~10–15 later.
- **No energy or lives** in normal play. Ever.
- Numbers live in one config file so they can be tuned without code changes.

## 8. Monetization

### Ads

- **Interstitials**: only after a completed puzzle, never during one or after a lost Expert level.
  - None in the first 8 levels.
  - At least 3 levels **and** 150 s between interstitials. Both values are remote-tunable.
  - None after the daily puzzle.
- **Rewarded** (always optional): +1 hint, double acorns, streak freeze.
- **No banners** in 1.0.

### Purchases (Google Play Billing)

| Product | Type | Contents |
|---|---|---|
| Remove Ads | non-consumable | No interstitials; rewarded ads stay optional |
| Hint packs | consumable | 10 / 30 / 80 hints |
| Supporter Bundle | non-consumable | Remove Ads, 30 hints, an exclusive village decoration set |
| Decoration packs | non-consumable | Themed village styles |

- Prices are set per market in Play Console; keep Remove Ads in the $2.99–4.99 range.
- No subscription in 1.0. A seasonal pass can come later if retention supports it.

## 9. Progress, saving and accounts

- Everything is saved on the device through the `KeyValueStore` port.
- **No account and no server in 1.0.** Cloud save and leaderboards come later (Play Games Services
  or the existing Supabase setup), behind ports so the domain does not change.
- Saved: campaign progress, collections, village state, acorns, hints, streak, settings, purchases
  (restored from Play Billing on reinstall).

## 10. Screens (what they do, not how they look)

The visual design is owned separately. Every screen must use the `UiFeedback` port for taps and
reduced motion.

| Screen | Must show | Must let the player |
|---|---|---|
| Intro | Story frame (§1), ad consent where the law requires it | Skip after the first launch |
| Village (home) | Village state, acorns, hints, daily-puzzle status, districts (locked/unlocked) | Restore and decorate, open a district, open the daily, quick play, collection, store, settings |
| District map | Chapters and levels, completed / perfect marks, collection progress | Pick a level |
| Puzzle | Board, piece theme, rule breaks, hint count, lives (Expert only) | Place / mark / drag-mark, undo, restart, mark mode, hint, check, leave |
| Result | Acorns earned, perfect badge, collectible earned | Double with an ad, next level, back |
| Daily | Calendar, streak, today's puzzle | Play today, use a streak freeze |
| Collection | Sky Atlas, lanterns, field journal, dragons (per district) | Browse; see how to earn what's missing |
| Store | Products from §8 | Buy, restore purchases |
| Settings | All options from §11, including the board theme picker with a preview per theme | Change them (a new theme applies at once); replay tutorial |

## 11. Settings and accessibility

- **Board theme**: a picker in Settings, also reachable from the gear on the Puzzle screen.
  - One button per theme, each showing a small preview (tray colour plus a few tiles).
  - Tapping a button switches the board at once, even mid-puzzle, and the choice is saved.
  - Themes in 1.0: **Ocean Splash** (default), Moss Garden, Berry Sunset, Night Lagoon. The data
    for each one is in §11.1.
- **Every region has a pattern as well as a colour**, and there is a colour-blind palette.
- Pinch zoom on 9×9 and 10×10 boards.
- Tap mode (§2), auto-mark, show rule breaks on/off.
- Sound, music, haptics, reduced motion.
- Language: 1.0 ships English, Spanish, Portuguese, German, French, Japanese, Korean and Hindi.
  The game is text-light, so localization is cheap.

### 11.1 Board themes

The board look is **Ocean Splash**:
- a molded tray with a label badge on its top edge and three feet;
- a recessed pool inside the tray;
- separate, squishy 3D rounded tiles, each with a darker lip and a shine on top;
- white **leaf** marks for "no piece here": our own mark, where Meowdoku and most Queens-style games
  use an ×. A placed piece sinks its tile a little, and taps squish the tile.

Every colour comes from a **theme**, so a new theme is data only, with no code change. The
reference is `docs/art/board-styles/board-designer.html`: it edits a theme live and exports it as
JSON in exactly this shape.

| Field | Meaning |
|---|---|
| `name` | Theme name shown in Settings |
| `label` | Text on the tray's badge (e.g. `SEA GLASS POOL`) |
| `tray`, `trayDark` | Tray colour and its shadow side |
| `pool` | The recessed area behind the tiles |
| `badge`, `badgeText` | Badge fill and text colour |
| `mark` | Leaf mark colour |
| `regions` | 10 colours, one per region |
| `round`, `gap`, `depth` | Tile corner radius, gap and lip height, as fractions of a cell |
| `autoDarkMark` | On light tiles, draw the leaf in a darker shade of the tile instead of `mark` |

- Themes ship as JSON files in `data/board_themes/` (one per theme).
- The settings store keeps only the chosen theme's `name`.
- Region colours are assigned per puzzle so that the most similar colours never touch.
- Lip, shine and gradient shades are worked out from each colour, so a theme lists base colours only.
- Later themes can unlock through rewards or a purchase (§8). They use the same file format.

## 12. Architecture map

Follows the monorepo layers (`AGENTS.md`).

| Layer | Contents |
|---|---|
| `domain/` | `Puzzle` (size, k, regions), immutable `BoardState`, `Rules` (rule breaks, completion), one class per deduction, `HumanSolver`, `SolutionCounter`, `Generator`, `DifficultyGrader`, `PuzzleCodec` (bank line format) |
| `application/` | `PuzzleSession` (moves, undo, perfect tracking, lives), `HintService` + `HintStrategy` port, `Progression`, `Wallet`, `DailyPuzzle` (via `Clock`), `CollectionBook`; ports `AdsProvider`, `PurchaseProvider`, `Analytics` |
| `infrastructure/` | AdMob adapter, Play Billing adapter, test doubles for both |
| `presentation/` | Screens and widgets (design owned separately); `BoardTheme` (loaded from `data/board_themes/*.json`, §11.1) and the board view that draws it |
| `config/app.gd` | Composition root |
| `tools/` | Headless puzzle-bank generator |

- **Step one in the repo**: move the generic parts of Ludo's `presentation/kit/` into
  `packages/godot-kit/` with themeable tokens, so both games share them.
- Tests: rules, every deduction, uniqueness of every shipped puzzle, grade stability, economy maths,
  plus `test_architecture.gd`.

## 13. What this game does better than the market leader

| Market leader | Mosswick |
|---|---|
| Interstitial after almost every level, no ad-free option on Android | Ads only between puzzles with spacing; Remove Ads purchase |
| Three strikes, then restart | No lives in normal play; rule breaks shown live |
| Hints only reveal a cell, refilled mainly by ads | Hints explain the deduction; several free sources |
| Little meta-game | Village restoration plus four district collections |
| Colour-only regions | Patterns + colour-blind palette |
| Cross-app tracking | No account, minimal data |

## 14. Release plan

| Milestone | Scope | Done when |
|---|---|---|
| M0 Engine | Rules, deductions, solver, counter, generator, grader, bank tool | Tests pass; 1,000 generated puzzles all unique and graded |
| M1 Playable | Puzzle screen, Village chapters, hints, undo, saving | Played start to finish on a phone |
| M2 Meta | Village restoration, Observatory + Lantern Garden, daily, collection, economy | A full session loop works offline |
| M3 Launch-ready | Ads, purchases, settings, accessibility, languages, store listing | Closed test passes (new personal Play accounts need 12 testers for 14 days) |
| 1.0 | Public release | — |
| 1.1 | Whispering Woods, first festival event | — |
| 1.2 | Dragon Roost | — |

**Targets**: day-1 retention ≥ 40%, day-7 ≥ 15%, store rating ≥ 4.6.

## 15. Open questions

- Analytics provider (Firebase or GameAnalytics), or none in 1.0.
- Final launch languages and price points.
- Music and sound sources (CC0 only).
- Cloud save in 1.1, or later?
