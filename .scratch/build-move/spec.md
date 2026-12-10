# The Build moves out of the player

Status: ready-for-agent

Candidate 1 of the architecture review on 2026-12-10, first of two steps. The player's Build (see `GLOSSARY.md`) gets a home of its own: a `Build` node in the player's scene. This step only moves it. **Behaviour doesn't change, and nothing a player or the Console reads changes.** The second step (`.scratch/build-answers/`, not written yet) changes what each change answers with.

## Today

`characters/player/player.gd` (588 lines) holds, among moving, aiming and activating:

- The Build's state that isn't a Skill's own: `supports` (the Collection), `points`, `can_customise` (the Dungeon lock).
- Five changes: `socket_support()`, `unsocket_support()`, `raise_skill_level()`, `lower_skill_level()`, `choose_branch()`; with `socketed_elsewhere()`, `why_not_raised()`, the `Lowered` class, `LOCKED`, `took_out()`, `_and_took_out()` and `_titles()`.
- Six Console commands over them: `support`, `socket`, `points`, `raise`, `lower`, `branch`.

A Drop writes the Collection directly (`props/drop.gd`: `player.supports.append(support)`).

## What moves where

1. **New `characters/player/build.gd`, `class_name Build extends Node`**, and a `Build` node in `characters/player/player.tscn` beside `CharacterLevel` and `Drops`. It is a component in the sense of `docs/agents/godot-conventions.md`, "Composition".
2. **Everything listed under "Today" moves to it, as it is**: same names, same signatures, same doc comments (reworded only where they say "the player's" of something that is now the Build's), same order of checks, same wording.
3. **The player hands itself to the Build** (`build.player = self` in `Player._ready()`, as a Character hands itself to each Skill), so the Build can list the player's Skills. It finds nothing by itself: no `get_parent()`, no node paths.
4. **The Build registers its six Console commands itself**, in `_enter_tree()`, with the same names, help texts and replies. `tp`, `bar`, `activate`, `damage`, `heal`, `immortal` and `modifier` stay on the player.
5. **Others reach it as `player.build`**, as they reach `player.skill_bar` and `player.character_level`. The player keeps no forwarding copies. Callers that change:
   - `ui/skill_page.gd` (13 calls, and `Player.LOCKED`, `Player.took_out`),
   - `ui/pause_menu.gd` (the points),
   - `scenes/game.gd` (sets `can_customise`),
   - `props/drop.gd` (see 6),
   - `Player._on_killed()` (adds the points a Character level gives),
   - the `modifier` command, where it lists Sockets or the Collection,
   - the tests (211 lines in 18 files, by search): only what they call changes.
6. **One addition: `Build.add_support(support)`** puts one more copy in the Collection. The Drop and the `support` command call it; nothing outside the Build appends to `supports`.
7. **What both the player's and the Build's commands need** (`_skill_named()`, `_unknown_skill()`) stays on the player, made public. Not copied. (First written as "on `Character`"; the code review of 2026-12-10 pointed out that a base script holds identity and wiring, not Console wording only the player wants, per `docs/agents/godot-conventions.md`.)
8. **Doc comments that name the moved functions follow**: `skills/skill.gd` ("the player's through Player.socket_support()" and two like it), `ui/skill_page.gd`'s header, and any line of `docs/agents/godot-conventions.md` that names them. A search for each old `Player.` name finds none left.

## What stays

- `Player.PROOF_MODIFIERS`, read by the `modifier` command, the Build's `support` and `socket` commands and `characters/player/drops.gd`. It is a placeholder list, not Build state.
- Each Skill's own part of the Build: `skill_level`, `chosen`, `socketed`, with `fits()`, `is_open()`, `is_offered()`, `choose()`, `socket()`, `unsocket()` (settled, round 1, 3).
- `CharacterLevel` and `SkillBar`: not part of the Build (glossary).
- `Player.activation_modifiers()`: it reads Synergies from the Skill bar's Skills, which is the player's to do.

## Settled with the developer (2026-12-10)

Round 1:
1. The glossary gains **Build**.
2. The Character level, the Experience and the Skill bar's slots are not part of it.
3. A Skill keeps its own part and its own rules. The Build holds the Collection, the points and the lock, and is the one thing that changes the player's Skills.
4. One sentence per refusal, written once: the second step.
5. Two PRs: this move, then the answers.

Round 2:
1. The Build is a child node of the player, not a plain script.
2. It registers its own six Console commands.
3. Others reach it as `player.build`; the player keeps no forwarding functions.
4. Every name stays. Renaming `supports` to follow the glossary's Collection can ride with the second step.
5. The tests keep their structure. No test is rewritten to run without the scene, and no shared fixture is built, in this step.

Decided by the agent, not objected to: `add_support()` (6), and `PROOF_MODIFIERS` staying on the player.

## Tests

- Every existing test passes, changed only in what it calls (`player.x` to `player.build.x`, `Player.LOCKED` to `Build.LOCKED`, and the like). No assertion changes, no test is removed.
- One new test, in `tests/test_drop.gd` or beside the Collection's tests: `add_support()` adds one copy.
- `tools/check.sh` is green, with one test more than `master` (747 there).
- `tools/play_check.sh`, if it uses any of the six commands, still passes.

## Out of scope

- What a change answers with, refusal wording, the Skill page's own checks and fades: the second step.
- Renames. Scene-less tests. A shared test fixture (candidate 5).
- Saving the Build.
