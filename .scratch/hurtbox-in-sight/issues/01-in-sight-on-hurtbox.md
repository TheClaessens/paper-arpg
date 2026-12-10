# In sight lives on Hurtbox

Status: ready-for-human

Make the change in `../spec.md`, "What moves where" 1 to 4, with the tests under "Tests". Read `docs/agents/godot-conventions.md` first.

Done when: the three loops are calls to the one static on `Hurtbox`; `Burst.SIGHT_HEIGHT` and `Ally.EYE_HEIGHT` are gone, with a search showing no reader left; the four existing sight tests pass unedited; the new tests pass; `tools/check.sh` is green.
