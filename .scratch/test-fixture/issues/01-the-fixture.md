# The tests share one fixture

Status: ready-for-human

Make the change in `../spec.md`, "What changes" 1 to 5, under the bar in "Tests". Read `docs/agents/godot-conventions.md` first.

Done when: `tests/fixture.gd` offers the seven functions; no test file keeps a copy that does exactly what one of them does; the test names and their count (766) are the same as on `master`; nothing outside `tests/`, `.scratch/test-fixture/` and `docs/agents/godot-conventions.md` changed; `tools/check.sh` is green.
