# Music

## village_loop.wav

- Original music made for Mosswick, rendered from code by `tools/render_music.gd`
  (`npm run music --workspace mosswick`) with the godot-kit `Synth`. No samples or
  third-party material, so nothing to license.
- Godot compresses it (QOA) on import and loops it (`edit/loop_mode=2`).
- Sound effects are synthesised at start-up by `src/presentation/feedback/moss_sounds.gd`.
