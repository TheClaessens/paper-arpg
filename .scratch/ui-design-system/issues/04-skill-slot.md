# 04: The Skill slot

**What to build:** `ui/skill_slot_button.tscn` drops the `round_brown_dark` texture and the Highlights ring for a round Paper cut-out, drawn from the Theme, in every state of requirement 9 "Skill slot":

- **ready**: surface fill, the icon in ink, the 4-unit Cut edge, a hard shadow 4 below;
- **pressed**: drops 4 onto its shadow, which disappears (the press scale may stay, or go if the drop reads better on the phone: say which under Comments);
- **cooling down**: the dark pie unwinding clockwise from 12 o'clock, with the seconds left on top in body type: whole seconds rounded up, so 2.1 s reads 3, and no number under 1 s;
- **unavailable**: system-neutral fill, dark icon (drawn and testable; nothing sets it yet);
- **empty**: a surface-dark fill with the Cut edge and no shadow, at full opacity; a plus on it while the Skill bar view edits the bar. `EMPTY_OPACITY` goes;
- **selected**: an amber ring outside the Cut edge (`set_ringed`);
- **focused**: the focus outline, drawn only while `has_focus(true)`.

`CooldownSweep.SHADE` and every colour come from the Theme's `Paper` colours. A StyleBoxFlat with full corner radius or a `_draw()` circle are both fine; pick whichever keeps the node tree smaller. Sizes stay the Skill HUD spec's (main 136, small 88 units). See `../spec.md` (requirements 3, 7 to 10, 11 "Play").

**Files:** `ui/skill_slot_button.gd`; `ui/skill_slot_button.tscn`; `ui/cooldown_sweep.gd`.

**Tests:** in `test_skill_slot_button.gd`: the cooldown label reads "3" at 2.1 s left, "1" at 1.0 s and is hidden at 0.9 s; an empty slot's opacity is 1; the focus outline is drawn only when focus isn't hidden.

**Blocked by:** 02.

**Status:** done

- [x] No `SHADE`, `EMPTY_OPACITY` or Kenney texture is left in the three files.
- [x] The new tests pass; every other test passes.
- [x] `tools/check.sh` passes.

## Comments

- **One Panel, three types.** The slot's Background is a `Panel` whose type variation follows its state: `SkillSlot` (ready), `SkillSlotPressed` (no shadow) and `SkillSlotEmpty` (surface dark, no shadow). Each is a round StyleBoxFlat in the Theme. The Ring is a `Panel` of type `SkillSlotRing`, a 6-unit amber ring right outside the Cut edge.
- **Pressed.** While a finger is on the slot, the face drops 4 onto its shadow, which goes. An activation still presses the face in (the scale tween), as a keyboard or controller press has no finger to show: both stay until the phone says otherwise (ticket 09).
- **Focus.** The `Choose` button's type `SkillSlotChoose` has a round focus style; Godot draws it only while focus isn't hidden, so the slot needs no drawing of its own for it.
- **The Count label** shows the seconds left (rounded up, none under 1 s) or the plus on an empty slot while the bar is changed: the icon pack has no plus. It is in title size, 40: at 26 it read small on the small slots. Its type is `SkillSlotCount`, surface on the dark pie or socket.
- **The pie** is the Theme's scrim, inside the Cut edge.
- **Unavailable isn't built.** Nothing sets it (the spec's Out of scope), so it would be code nobody runs. When a first reason comes, it is one more Panel type and one more branch in `_restyle()`.
- The ticket's "focus outline is drawn only when focus isn't hidden" is tested as `focus(true)` leaving `has_focus(true)` false; the drawing itself is the engine's.
