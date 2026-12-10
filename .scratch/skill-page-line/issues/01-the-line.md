# The Skill page's line gets a script of its own

Status: ready-for-human

Make the move in `../spec.md`, "What changes" 1 to 5, with the tests under "Tests". Read `docs/agents/godot-conventions.md` first.

Done when: `ui/skill_page_line.gd` creates and reads no node; `ui/skill_page.gd` does none of the line's arithmetic; `tests/test_skill_page.gd` reads no private line value of the page; the pixel comparison finds no difference; `tools/check.sh` is green.
