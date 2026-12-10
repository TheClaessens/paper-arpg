# The Build answers every change the same way

Status: ready-for-agent

Candidate 1 of the architecture review on 2026-12-10, second of two steps. The first (`.scratch/build-move/spec.md`, merged) moved the Build into `characters/player/build.gd`. This one gives its five changes one answer, and writes each refusal once.

## Today

- The five changes answer in four shapes: `socket_support()`, `unsocket_support()` and `raise_skill_level()` with true or false; `lower_skill_level()` with a `Lowered` or null; `choose_branch()` with the Supports taken out, and the Branches let go of in a list handed in.
- Only raising can say why it was refused (`why_not_raised()`).
- The Build's Console commands check the same rules again before calling, to word a refusal: the lock (`_cmd_socket`, `_cmd_lower`, `_cmd_branch`), whether a Support fits, whether a Fork is offered and open, whether the Skill level is 1.
- `ui/skill_page.gd` words a refused Branch from its button's label (`_choose_branch()`), says nothing when lowering is refused (`_lower_level()`), and restates the rules for raising and lowering to fade − and + (`_refresh()`).

## What changes

1. **One answer.** Each of the five changes answers with the same small thing: either a refusal, as one sentence, or what the change took out: the Branches it let go of and the Supports that went back to the Collection, either of which may be none. It replaces the true or false results, `Lowered`, and `choose_branch()`'s handed-in list. A refused change changes nothing.
2. **Each refusal is one sentence, written once in the Build**, checked in this order within a change, the lock first:

   | Change | When | Sentence |
   |---|---|---|
   | Any | `can_customise` is false | `Changes wait until you are outside a Dungeon` (`LOCKED`, as today) |
   | Raise | at the highest Skill level | `<Skill> is at its highest Skill level, <n>` (as today) |
   | Raise | no points | `No points left: each Character level gives one` |
   | Lower | at Skill level 1 | `<Skill> is at Skill level 1, the lowest` (the Console's, as today) |
   | Branch | its Fork follows a Branch not chosen | `This Fork follows <Branch>: choose <Branch> first` |
   | Branch | its Fork isn't open yet | `This Fork opens at Skill level <n>` |
   | Socket | the Support doesn't fit | `<Support> doesn't fit <Skill>: not <tags>` (the Console's, as today) |
   | Socket | no copy in the Collection, nor on this Skill | `No copy of <Support> in the Collection` (reworded after the build: a Support's title is a sentence of its own) |

   Titles are the Skill's, the Branch's and the Support's `title`. Emptying a Socket is refused only by the lock; emptying an empty one is done and takes nothing out. Choosing in a Fork what is already chosen there, or none where none is, is done and takes nothing out.
3. **The Console commands ask the Build and show its answer.** They lose their own copies of the checks in the table. They keep what only a typed command can get wrong (the usage lines, an unknown Skill, a Socket, Fork or Branch number it doesn't have) and their replies when a change is done. Two add a hint after the Build's sentence: no points, `Grant some with \`points <n>\``; no copy, `Add one with \`support <name>\``.
4. **The Skill page shows the Build's answer on its Read-out line**: the refusal, or what the change took out (`took_out()`'s wording, unchanged). Three things read differently:
   - − at Skill level 1 says `<Skill> is at Skill level 1, the lowest`, where it said nothing.
   - A refused Branch shows the Build's sentence, without the Branch's title in front.
   - "No points left" no longer names the `points` command.
5. **The page's fades ask the Build.** − and + keep their rule (faded only for their own reasons, never for the Dungeon lock: `.scratch/ui-overhaul/spec.md`, Q52), so the Build can say whether raising or lowering has a reason of its own, the lock left aside. The page restates no rule.
6. **What stays on the page**: the Branch button's label ("Follows <Branch>", "Closed until Skill level <n>") and the Socket picker's tile captions ("on <Skill>", "not <tags>") describe a state, not a refusal. The picker's Dungeon lock line stays.
7. **`Build.supports` is renamed `Build.collection`**, as the glossary names it. It finishes with a search for the old word in code, tests and docs. `add_support()` and `socketed_elsewhere()` keep their names.

## Settled with the developer (2026-12-10, round 3)

1. One answer shape for all five changes.
2. The eight sentences above, the lock first; the Console adds its own hints.
3. The three wording changes on the Skill page, with no separate design pass: the Read-out line exists and takes its text's size. Up to three screenshots are shown once the PR is open.
4. `supports` becomes `collection` in this step.

Decided by the agent, not objected to: mistakes only a typed command can make stay in the Console commands; new tests for the answers run against the Build alone, without the player's scene; the shared test fixture (candidate 5) is a separate step.

## Tests

- New `tests/test_build.gd`, against a Build made on its own (as `tests/test_skill_bar.gd` makes a Skill bar), for each row of the table: the sentence, and that nothing changed; for the order: the lock before every other reason, the highest Skill level before no points, a Fork that follows before one not open, a Support that doesn't fit before no copy; and for a change that is done: what it took out.
- Existing tests that assert on the old results change to the new answer; none loses what it checked.
- `tests/test_player.gd` (the Console's replies) and `tests/test_skill_page.gd` follow the new sentences, with one new test for − at Skill level 1.
- `tools/check.sh` is green.

## Out of scope

- Saving the Build. The tree's shape on the Skill page (candidate 2). A shared test fixture (candidate 5).
- Any change to a rule: which changes are refused is exactly as today.
- New layout on the Skill page.
