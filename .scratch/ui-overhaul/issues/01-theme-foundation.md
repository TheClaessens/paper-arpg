# 01: Theme foundation

**What to build:** The one Theme, `ui/theme/sticker.tres`, with flat Stickers (option C of "The pencil technique"), so every screen already draws in the new colours and type. The Sticker scene is the one place a Sticker is drawn, so step 02 can add the pencil without touching a screen. Also the shared pieces every later step uses: the focus outline, Back, the Controller hint row, the Button badge, and `InputDevice`, which tracks whether a controller or touch is in use.

See `.scratch/ui-overhaul/spec.md`: shared rules 1 to 10; Q21, Q23, Q39, Q40, Q42, Q43 and Q45, all settled by the developer on 2026-12-09.

**Blocked by:** none (first step).

**Status:** ready-for-agent

- [ ] Bowlby One and Lilita One downloaded from Google Fonts, with their OFL licences, into `assets/fonts/bowlby-one/` and `assets/fonts/lilita-one/` (Q23, settled: this step's session downloads them).
- [ ] `ui/theme/sticker.tres` is `gui/theme/custom` and holds every colour role, font, font size and spacing constant of the spec, the Skill colour values (named by Q24's default; Q24 is still open and blocks step 03, which may rename them), and the type variations today's scenes name, restyled flat.
- [ ] `ui/theme/paper.tres` is deleted, and nothing loads it. `clean.tres` stays on the Skill page until step 08.
- [ ] `ui/sticker.tscn`: face, 4-unit Ink line, 3-unit white Cut edge, optional hatched base and lower-face Hatching, drawn tilt; text sits on top of the plate, never inside it.
- [ ] The focus outline (shared rule 7) replaces the `Paper` `focus` style; `tests/test_ui_theme.gd` checks it.
- [ ] Back (shared rule 8), the Controller hint row and the Button badge (shared rule 10), as scenes.
- [ ] `InputDevice` under `HUD` in `scenes/game.tscn`, emitting `changed`; `tests/test_input_device.gd` covers a button, a stick past half way, a small stick drift, a touch, a click and a key press (Q39, Q40).
- [ ] Screen titles get the Ink outline and white Cut edge (Q45).
- [ ] `docs/agents/godot-conventions.md` "Input and UI" names the new Theme, the Sticker and `InputDevice`.
- [ ] `GLOSSARY.md`: Cut edge and System button reworded.
- [ ] `tools/check.sh` passes; screenshots of the HUD and the pause menu before and after.
