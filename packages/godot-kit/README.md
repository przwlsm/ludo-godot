# godot-kit

Shared GDScript for every game in this repo. Nothing in it knows about a particular game.

| Folder              | What                                                       | Classes                                                                                   |
| ------------------- | ---------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| `ports/`            | Base classes a game's rules and use cases depend on        | `RandomProvider`, `KeyValueStore`, `Clock`                                                |
| `adapters/`         | Real implementations, and test doubles                     | `SecureRandom`, `FileStore`, `SystemClock`; `SequenceRandom`, `MemoryStore`, `FixedClock`; `SeededRandom` (build tools only) |
| `data/`             | Typed, range-checked reads of saves and JSON               | `SafeRead` |
| `ui/`               | Screen routing, drawing, motion, effects                   | `SceneRouter`, `Smooth`, `Motion`, `Confetti`, `Sparkle`, `TouchScroll`; `Synth`, `SoundBoard`, `MusicLoop` (ui/audio)                                  |
| `net/`              | Supabase sign-in and calls; replies                        | `SupabaseClient`, `SupabaseSession`, `SupabaseSettings`, `NetReply`                      |
| `ui/ui_feedback.gd` | Port for tap sounds, buzzes and the reduced-motion setting | `UiFeedback`                                                                              |
| `testing/`          | Test base class and runner                                 | `TestSuite`, `TestRunner`                                                                 |
| `tests/`            | The kit's own tests                                        | `GodotKitTests.SUITES`                                                                    |

## Using it in a game

1. Add `"godot-kit": "*"` to the game's `package.json` dependencies, then run `npm install`.
2. Every `godot-tools` command (`sync`, `check`, `test`, `open`, `export`, `android`) copies `godot_kit/` into the game's `addons/godot_kit/` first. That copy is gitignored.
3. In the composition root, install the game's feedback with `UiFeedback.use(MyFeedback.new(...))`. Pick adapters there too.
4. In `tests/run_tests.gd`, call `TestRunner.run(SUITES + GodotKitTests.SUITES)`.

## Rules

- Edit files here, never the copy in a game. The next command overwrites the copy.
- Treat saves and data files as untrusted: read them with `SafeRead`, never with `str_to_var` or `bytes_to_var`. `FileStore` only accepts keys of 1-48 lowercase letters, digits and underscores.
- Code is added here only once it is free of any one game. No game classes, no `App`, no game assets.
- Commit the `.uid` file next to every script. After adding a script, run `godot-tools check` in a game, then copy the new `.uid` back from `addons/godot_kit/`.
