# 02: Pencil: wobble and hatching

**What to build:** The pencil on the Sticker: the wobbling cut edge on big shapes and the Hatching, made the way the developer picks (Q22: a shader, textures the developer draws, or staying flat). Text, digits and icons stay crisp.

See `.scratch/ui-overhaul/spec.md`: shared rules 3 and 4, "The pencil technique: options", Q22.

**Blocked by:** 01.

**Status:** needs-info

- [ ] The developer has picked A, B or C (Q22). With B, the drawings are in `assets/ui/pencil/`.
- [ ] Every Sticker wobbles as the frames do: stronger on slots and the Pause and Map buttons, gentler on panels and text plates. No text wobbles.
- [ ] Hatching on the lower faces, bases and empty slots, at the spec's angles and widths.
- [ ] No screen's scene changed: only the Sticker's files and, with B, the Theme.
- [ ] Hand check on the iPhone: the wobble reads as hand-cut, not as shimmer, and doesn't move from frame to frame.
- [ ] `tools/check.sh` passes.
