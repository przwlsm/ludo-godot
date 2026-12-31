# Editors' Choice readiness

## How the badge works

- Google Play editors pick Editors' Choice by hand. There is no application and no checklist that
  guarantees it.
- What Google says it looks for:
  - quality and a strong user interface;
  - long-term popularity (ratings and retention);
  - innovative use of Android features.
- The badge can be removed later.
- **How to get noticed**: send the featuring nomination form from Play Console help. It must arrive
  at least **4 weeks before a new launch** (3 weeks before an update), with the build already
  uploaded to Play Console.

So the job is to be clearly one of the best puzzle games on Play: polished, accessible, stable,
fair, and loved by players. Then nominate.

## Status

### Done

| Area | What | Where |
|---|---|---|
| Polish | Animated board, pieces, buttons, hints and result (motion spec in `ui-review.md` §6) | `src/presentation/` |
| Fair play | Every puzzle is unique and solvable by logic; no energy, no timers, no lives in normal play | `tests/domain/test_puzzle_bank.gd` |
| Fair monetisation | Hints explain the reasoning; a free lamp every day; replays can't be farmed | `DailyLamp`, `Campaign` |
| Accessibility | Screen reader (TalkBack): every button is named and every board tile is a button that reads its row, column, patch and contents. Double-tap places a piece | `BoardView`, `BoardSpeech` |
| Accessibility | Colour-blind help: a pattern per region (setting) and the **Clear View** theme (Okabe-Ito colours) | `RegionPatterns`, `data/board_themes/clear_view.json` |
| Accessibility | Reduced motion follows the phone's "Remove animations" setting as well as our own toggle | `MossFeedback` |
| Accessibility | Touch targets at least 48 dp; vibration can be turned off | kit buttons, Settings |
| Settings | Board theme picker with live previews, and comfort and play options. Opens over the puzzle without losing progress | `SettingsPanel` |
| Performance | Hints are computed off the main thread (the worst case was 46 ms on a desktop, more on phones) | `puzzle_screen.gd` |
| Security | Saves, puzzle files and data JSON are validated; save keys can't leave the save folder | `SafeRead`, `PuzzleCodec` |
| Store art | App icon, adaptive icon layers (incl. monochrome for themed icons), splash, 1024×500 feature graphic | `tools/render_art.tscn`, `assets/icon/`, `docs/store/` |
| Platform | Target SDK 36, 64-bit, edge-to-edge safe area, small download | `export_presets.cfg` |
| Depth | Village restoration, district maps, daily puzzle and streak; Observatory Hill and Lantern Garden open when their buildings are restored (150 levels each) | `Restoration`, `App.campaign_for`, `data/puzzles/` |
| First session | Tutorial: three tiny puzzles, one rule each, on the real board, skippable and replayable from Settings. How to play guide on the first puzzle, again on the first two-per-row puzzle, and from the Help button | `tutorial_screen.gd`, `data/tutorial.json`, `HowToPlay` |
| Sound | Original synthesised effects (taps, leaves, pandas, rule breaks, hints, the solve) and an original calm music loop; Sound and Music toggles | `MossSounds`, `tools/render_music.gd`, godot-kit `Synth` |
| Large screens | Screens cap at 860 design px and centre on tablets and unfolded foldables; the board's tiles are capped | `main.gd`, `Bleed`, `BoardView.MAX_CELL`; check every shape with `tools/capture_sizes.tscn` |
| Puzzles | Two pieces per row, column and region (K = 2) on 10×10 for late Observatory chapters | `PuzzleGenerator` |

### Still to build (in priority order)

1. **Localisation** into the 8 launch languages (spec §11), store listing included. Every screen's
   text has to go through `tr()` first. Translations need a native review.
2. **Play Games Services**: achievements and cloud save (an "innovative use of Android" signal,
   and it protects player progress). Needs the Play Console game set up and the Godot plugin.
3. **Barnaby's illustrated portrait** in place of the code-drawn owl, and the Figma village
   paintings in place of `bg3.png`.
4. **Ads and purchases**, only as spec §8 says: rewarded first, interstitials spaced out, and a
   Remove Ads option. Needs the Play Billing plugin, products in Play Console and an AdMob account.

### For you (Play Console and launch)

| Task | Notes |
|---|---|
| Closed test | New personal accounts need 12 testers for 14 days before production |
| Android vitals | Stay well under Google's limits: user-perceived crash rate 1.09% and ANR rate 0.47%. Aim for under 0.2% |
| Store listing | Use real gameplay screenshots (`tools/capture.tscn` makes clean ones) and a short trailer. Upload `docs/store/feature_graphic.png` |
| Privacy | Privacy policy URL; Data safety form (no data is collected today; update it when ads or analytics are added) |
| Content rating | IARC questionnaire (expected: Everyone) |
| Ratings | Ask for a review only after a perfect solve or a finished chapter, through the in-app review API, at most a few times a year |
| Nomination | Send the featuring form 4+ weeks before launch, with the build uploaded |
| Trademark | Attorney check of "Mosswick" before launch (noted earlier) |

## Keep it this way

- No dark patterns: no fake timers, no pop-ups during a puzzle, no paywalled progress.
- Every new screen: named buttons for screen readers, Reduced motion respected, 48 dp touch targets.
- Every release: `npm run test`, a run of `tools/capture.tscn`, and a check of Android vitals in Play Console.
