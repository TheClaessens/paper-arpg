# 02: Pencil: wobble and hatching

**What to build:** The pencil on the Sticker: the wobbling cut edge on big shapes and the Hatching, made by option A, a `canvas_item` shader written as code (Q22, settled by the developer on 2026-12-09). Text, digits and icons stay crisp.

See `.scratch/ui-overhaul/spec.md`: shared rules 3 and 4, "The pencil technique: options", Q22.

**Blocked by:** 01 (PR #56).

**Status:** ready-for-agent

- [ ] New `ui/theme/pencil.gdshader`: the edge moved by Godot's own `NoiseTexture2D` with `FastNoiseLite`, and the Hatching drawn as stripes from the pixel's position, as "The pencil technique: options", A, describes.
- [ ] Every Sticker wobbles as the frames do: stronger on slots and the Pause and Map buttons, gentler on panels and text plates. No text wobbles.
- [ ] Hatching on the lower faces, bases and empty slots, at the spec's angles and widths.
- [ ] No screen's scene changed: only the Sticker's files and the new shader.
- [ ] Hand check on the iPhone: the wobble reads as hand-cut, not as shimmer, and doesn't move from frame to frame.
- [ ] `tools/check.sh` passes.
