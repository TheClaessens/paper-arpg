# Forks and Sockets

Status: settled, ready for step 1. Nothing is open: every edge case is answered (see "Settled edge cases").

This spec covers the system the developer chose for customising Skills ("concept C", `.scratch/skill-system/concept-c-hybrid.md`). It covers the system only, not its content: which Branches and Supports the game ships is designed later, from the menu in `behaviour-catalogue.md`. Every Branch and Support named here is a **placeholder** that exists to prove a rule. It is built as one spec in two steps, each on its own branch off `master`: **step 1, Sockets and Supports**, then **step 2, Forks and Branches**. The code facts below were checked against `master` at `6207265`.

## Settled by the developer

- A Skill has Sockets that take Supports, and Forks whose Branches the player chooses.
- **A Branch reshapes one Skill and is a build-defining choice.** It may change numbers too, but plain number changes belong to Supports and gear. **The test: after choosing the Branch, does the player use the Skill differently?**
  - A Branch built from numbers alone passes if it reshapes how the Skill is used: a long, narrow thrust passes.
  - A Synergy that only raises another Skill's numbers fails.
  - The test is a review rule, kept in the glossary's Branch entry, and not a content check.
- **A Support adds something that makes sense on any Skill with the tag** its filter names.
- A Support that doesn't fit a Skill is shown greyed, with the tag it lacks.
- Changing Branches, Supports and Skill levels is free, and allowed only outside a Dungeon.
- **Until a place between Dungeons exists, customising happens in the sandbox or by Console.** The game starts in a Dungeon and an Exit starts the next one at once, so in normal play there is nowhere to customise yet. That place is for a later step.
- Skill levels are bought with points from Character levels. Character levels don't exist yet, so here the player has points to spend, and a stand-in grants them. A Skill level can be lowered, and its point comes back.
- A Synergy applies only while its Skill sits in a Skill slot of the Skill bar.
- The words are **Skill level** and **Character level**; Level alone is still a place.
- Every edge case below was settled on its recommended answer, except whether a Skill level can be lowered, which the developer settled the other way (yes).

## The rules

Rules 1–7 come with step 1, rules 8–14 with step 2.

### Sockets and Supports (step 1)

1. **A Skill has a number of Sockets, set on the Skill as data.** Attack, Fireball and Teleport get 2 each. A Socket holds one Support or is empty. A Skill with 0 Sockets, such as an Enemy's Skill, takes no Supports.
2. **A Support is a Modifier**, an ordinary Modifier file with a title, a filter, number changes and tag changes. No new kind of file is needed. The same file can also be a gear Modifier.
3. **The player keeps every copy of every Support they own.** Each copy is either in the player's collection or in one Socket. Socketing a copy takes it out of the collection. Unsocketing it, or putting another Support in its place, puts it back. Nothing is ever destroyed.
4. **A Support fits a Skill when its filter matches the Skill's tags as the Skill stands on its own**: the Skill's own tags, the tags they imply, and (from step 2) the tag changes of its chosen Branches. The Character's Modifiers, Synergies and the other socketed Supports don't count, so fit changes only when Branches change. A Support that doesn't fit can't be socketed. The tags it lacks are its filter's `missing()` against those tags, so the UI can grey it with the reason.
5. **One copy of a Support per Skill.** A Skill can't hold the same Support in two Sockets; "the same Support" means the same Modifier file. Two copies can sit on two different Skills. Putting a Support into a Socket while it already sits in another Socket of the same Skill moves it there, and leaves the other Socket empty.
6. **A socketed Support changes only its own Skill.**
   - It reaches the Snapshot alongside the Character's Modifiers, as one more entry in the same list.
   - It goes through the same tag pass and stacks with every other entry: flat, then Increased summed, then each More (ADR 0002, ADR 0003).
   - A Support that is also switched on as a Character Modifier counts twice, because each entry counts (ADR 0003).
   - Fitting only allows socketing; whether the Support applies to an activation is the Snapshot's to say. A Support that fits can still miss if a Character Modifier removes its tag, and its why line then says so.
   - The why list keeps one line per entry, with titles only, so a Support's line reads like any Modifier's.
7. **Changes are allowed only outside a Dungeon.** (Changed on 2026-12-25: allowed anywhere, see
   `.scratch/first-act/spec.md`, rule 20.)
   - While the current Level is a Dungeon, socketing and unsocketing are refused. From step 2, so are choosing a Branch and raising or lowering a Skill level.
   - A change takes effect from the next activation: a Snapshot already made, such as a ball in flight, keeps what it had.
   - Filling Skill slots stays allowed everywhere, as today.

### Forks, Branches and Skill levels (step 2)

8. **A Skill has a list of Forks, set on the Skill as data.** The developer can start with two and add a third by editing data, with no code change. Each Fork names the **Skill level it opens at** (1 or more) and offers **two or more Branches**. A Skill may have no Forks.
9. **A Skill has a Skill level, starting at 1, which is also the lowest it can be.**
   - Raising it by one spends one of the player's points, on any Skill the Character has, slotted or not. Points are granted by a stand-in (the `points` Console command) until Character levels exist.
   - **Its highest Skill level is the one its highest Fork opens at.** Raising above it is refused, so no point is spent on a Skill level that opens nothing. A Skill with no Forks stays at Skill level 1. The highest moves with the data when a Fork is added.
   - Lowering it by one gives the point back. At Skill level 1, lowering is refused.
   - Skill level does nothing but open Forks. It changes no number: numbers come from Supports and gear.
   - **Lowering it below the Skill level a Fork opens at closes that Fork.** The Fork's chosen Branch is cleared, and its Synergy goes with it. Supports that stop fitting go back to the collection, as in rule 13. The change reports all of it: the Branches cleared and the Supports returned. A Fork that opens at Skill level 1 is always open.
10. **The player chooses one Branch in an open Fork, or none.** Choosing another Branch replaces the first, at no cost. A Fork can be left empty, and emptied again at any time.
11. **A Branch is made of a Modifier for its own Skill, a Synergy, or both** (see "The data"). Its own Modifier has no filter: it always applies to its Skill. It goes into the Skill's own entries with the socketed Supports (rule 6).
12. **A Synergy is a Branch's Modifier that applies by its filter to every Skill of the Character, while the Branch is chosen and its Skill sits in at least one Skill slot.**
    - A Skill in two slots gives its Synergy once.
    - Emptying the slot takes the Synergy away from the next activation.
    - A Synergy whose filter matches its own Skill applies to it too: it is an ordinary Character Modifier for as long as its Skill is slotted. An effect meant only for its own Skill belongs in the Branch's own Modifier.
13. **A Branch change that makes a socketed Support stop fitting puts that Support back in the collection**, and the change reports which Supports came out. So every socketed Support always fits. The same holds when lowering a Skill level clears a Branch (rule 9).
14. **Content rules**, checked by `tests/test_content.gd`:
    - a Branch has an own Modifier, a Synergy, or both;
    - a Branch's own Modifier has an empty filter;
    - a Fork has at least two Branches and opens at a Skill level of 1 or more;
    - Modifiers inside Branches pass the same checks as any Modifier file.

    Whether a Branch changes how the player uses the Skill is a review rule, not a check. A lance made of numbers changes behaviour, but code can't tell it from a plain number change.

## The data

**On the Skill (content, in each Skill's scene):**

- `sockets: int`. How many Sockets it has. Defaults to 0, so a Skill only an Enemy has gets none. Attack, Fireball and Teleport set 2 in their scenes (godot-conventions, "Saved content": a default is part of every file that doesn't set it).
- `forks: Array[Fork]` (step 2). Its Forks, in order. A Skill's Forks and their Branches are sub-resources in its scene. Each Branch's Modifiers are files in `skills/<skill>/branches/`, so the content test finds them.

**New resources (step 2)**, each a small `Resource` with `@export`s, in `skills/`:

- `Fork`: `skill_level: int` (the Skill level it opens at), and `branches: Array[Branch]`.
- `Branch`: `title: String` (what the player reads), `modifier: Modifier` (for its own Skill, or null), and `synergy: Modifier` (for the Character's Skills while slotted, or null). **Room for later:** a piece such as an Aim mode from a Branch becomes one more `@export` on `Branch`, added at the end. Nothing in this spec designs it.

**Per player (state, not content; nothing is saved, see Out of scope):**

- On each Skill: `socketed: Array[Modifier]`, one entry per Socket, null when empty. From step 2 also `chosen: Array[Branch]`, one entry per Fork, null when none, and `skill_level: int`, from 1.
- On the `Player`:
  - `supports: Array[Modifier]`, the collection, one entry per copy not socketed;
  - `points: int`, unspent (step 2);
  - `can_customise: bool`, false while the Level is a Dungeon.

## Fit with the code as it is

What the concept said "works today", checked against the code:

- **Character Modifiers reach every activation through one list, passed in.** `Character.modifiers` (`characters/character.gd:22`) is the only list.
  - `Player` passes it to `try_activate` (`player.gd:90`) and to `snapshot()` (`:96`, the Movement check; `:259`, the Console's why lines).
  - `Skill.number()` is used for aiming (`:191`).
  - All of these go through `Skill.snapshot()` (`skill.gd:134-141`).

  **So the Skill's own entries go in at one place.** `Skill.snapshot(modifiers)` passes `modifiers` followed by the Skill's own entries to `Snapshot.of()`. Activation, aiming, the Movement check and the why lines all see them without other changes. Build the joined list with `append_array` on a typed array (godot-conventions, "Static typing").
- **Each entry counts, and the order of the list doesn't change numbers** (`snapshot.gd:47-60`; ADR 0002, ADR 0003). So own entries need no new stacking rule. Their order (Character's, then Supports in Socket order, then Branches in Fork order) shows only in the why list.
- **One tag pass over all entries.** `TagPass.new(own_tags, modifiers)` (`tag_pass.gd:28`) runs the rounds over whatever list it is given. A Support's or Branch's tag change can switch a Character Modifier on, or the other way round, in any order. This holds unchanged.
- **Fit is `Modifier.missing()`** (`modifier.gd:19-24`). In step 1 it is checked against `TagPass.with_implied(skill.tags)`, and in step 2 against `TagPass.new(skill.tags, own_branch_modifiers).tags`. Both exist today.
- **A filter-less own Modifier always applies**: `missing()` of an empty filter is empty. That is why rule 14 asks for it.
- **The pierce file is a Support as is.** `skills/modifiers/pierce.tres` has filter Projectile and adds Pierce, and `projectile.gd:88` reads Pierce from the Snapshot. In Fireball's Socket it pierces; Attack and Teleport lack Projectile, so it doesn't fit them. `skills/modifiers/spell_cooldown.tres` has filter Spell and 50% reduced Cooldown, so it fits Fireball and Teleport but not the Attack.
- **What can be seen without new behaviour code.**
  - The Attack draws its swing from its Snapshot's Range and Sweep (`attack.gd:39-41`), so changes to either show in the swing.
  - The ball flies its Snapshot's Range and Projectile speed (`projectile.gd`, `launch()`).
  - Teleport's line is its Snapshot's Range.
  - A Cooldown shows as the wedge on the Skill slot's button, drawn by its Sticker (`ui/theme/pencil.gdshader`).

  A tag change shows only where code reads the tag: Pierce (the ball passes through) and Movement (no squash). Other tags show only through what they let fit or apply.
- **The Dungeon test already has a home.** `Game.change_level()` is "the one place that tells a Dungeon from other Levels" (`scenes/game.gd:44-45`). It sets `player.can_customise` there, by call down. The sandbox is a Level and not a Dungeon, so customising works there.
- **The Console is the stand-in UI.** `Player` registers its commands in `_enter_tree` (`player.gd:48-54`), and `PROOF_MODIFIERS` (`:23-26`) already names the two proof files.
- **Not true today, and new in step 2: Synergies.** Nothing puts a Modifier on the Character's list for as long as a slot holds a Skill. The smallest form computes it, with nothing to keep in sync. `Player` builds the list it passes at the four call sites from `modifiers` plus the Synergies of each distinct Skill in `skill_bar`. `SkillBar.skill_in()` (`skill_bar.gd:49`) is all it needs.
- **The Skill base script stays wiring and identity** (godot-conventions, "Composition"). Its own entries and the operations on them are a few fields and short functions. If they grow past that, they move into a component.

## Step 1: Sockets and Supports

**Files**

- `skills/skill.gd`:
  - `sockets` and `socketed`;
  - `fits(support)`, which returns the tags the Support lacks, empty when it fits;
  - `socket(index, support)` and `unsocket(index)`. They refuse by rules 1 and 4, move a Support already in another of the Skill's Sockets (rule 5), and return what came out;
  - `snapshot()` adds the own entries.
- `characters/player/player.gd`:
  - `supports` and `can_customise`;
  - `socket_support(skill, index, support)` and `unsocket_support(skill, index)`, which move copies between the collection and the Skill and refuse while `can_customise` is false;
  - a way for the Skill page to find each copy socketed on another Skill, and which Skill holds it: a walk over the Character's Skills and their Sockets, with nothing new stored;
  - the Console commands `support <name>` (adds a copy of a proof Modifier to the collection) and `socket <skill> <1-n> <name|empty>`, with the `modifier` listing extended to show each Skill's Sockets;
  - the new placeholder file added to `PROOF_MODIFIERS`.
- `scenes/game.gd`: `change_level()` sets `player.can_customise`.
- `skills/attack/attack.tscn`, `skills/fireball/fireball.tscn`, `skills/teleport/teleport.tscn`: `sockets = 2`.
- New `skills/modifiers/placeholder_spell_range.tres` (below).
- The Skill page, its Socket part (see UI): new `ui/skill_page.tscn` and `ui/skill_page.gd`, plus `ui/pause_menu.gd` and `ui/pause_menu.tscn` for the way in from the Skill drawer.
- Tests: new `tests/test_sockets.gd` and `tests/test_skill_page.gd`, plus Console tests added to `tests/test_player.gd`.
- `GLOSSARY.md`: Socket, Support and the new Modifier text, committed with this spec on the step's branch (working agreement).

**Content: the placeholder Supports, picked to be seen in the sandbox.** One new file; the other two exist already.

| Support (placeholder) | Filter, effect | Fits | What the developer sees when it works |
|---|---|---|---|
| `pierce.tres` (exists) | Projectile; adds Pierce | Fireball | In Fireball's Socket, the ball flies through the first Enemy it hits and stops at the second. |
| `placeholder_spell_range.tres` (new) | Spell; 100% more Range | Fireball, Teleport (and the Attack after its Branch in step 2) | In Teleport's Socket, Teleport jumps twice as far (4.8 → 9.6) while the ball flies its usual distance: a Support changes only its own Skill. With a second copy in Fireball's Socket, the ball also flies twice as far (10 → 20). |
| `spell_cooldown.tres` (exists) | Spell; 50% reduced Cooldown | Fireball, Teleport | In Fireball's Socket, the sweep on Fireball's Skill slot runs out in 2 s instead of 4. Switched on for the Character too (`modifier spell-cooldown on`), Fireball can be thrown as fast as it is tapped (0.1 s), because both entries count. |

**Rules that can't be seen in play**, and the cheapest way to see each:

| Rule | How to see it |
|---|---|
| A Support that doesn't fit is refused, with the tag it lacks | The Skill page greys it with the tag; the `socket` command prints it. |
| One copy per Skill; a Support chosen for the other Socket moves | `socket fireball 2 pierce` with pierce in Socket 1 moves it, and the page shows Socket 1 empty. |
| A Support's tag change meets the Character's Modifiers in one tag pass | `modifier` listing (the why lines). |
| No changes inside a Dungeon | The Skill page shows the lock; `socket` prints the refusal. |

**Tests** (in `tests/test_sockets.gd` unless marked otherwise):

| Test | Proves |
|---|---|
| `test_a_socketed_support_changes_only_its_own_skill` | spell_cooldown in Fireball's Socket: Fireball's Cooldown 4 → 2. Teleport stays 0.5. |
| `test_a_support_that_doesnt_fit_is_refused_with_the_tag_it_lacks` | pierce on the Attack is refused, and `fits()` gives `[Projectile]`. spell_cooldown on the Attack gives `[Spell]`. |
| `test_two_copies_sit_on_two_skills` | Two copies of placeholder_spell_range, one on Teleport and one on Fireball: Teleport's Range is 9.6 and Fireball's 20. |
| `test_a_support_moves_to_the_skills_other_socket` | pierce in Fireball's Socket 1, then chosen for Socket 2: it is in Socket 2, Socket 1 is empty, the collection is unchanged, and Pierce is in the tags once. |
| `test_socketing_moves_a_copy_and_unsocketing_returns_it` | The collection shrinks and grows by one. Replacing a socketed Support returns the old one. |
| `test_sockets_are_data` | A Skill with `sockets = 0` refuses socket 0. A Skill with 2 refuses socket 2. |
| `test_a_support_and_the_same_character_modifier_both_count` | spell_cooldown socketed on Fireball and switched on for the Character: 4 × (1 − 0.5 − 0.5) = 0 in the Snapshot, so the shortest Cooldown, 0.1 s, runs. Teleport is 0.25. |
| `test_a_supports_tag_change_meets_character_modifiers_in_one_tag_pass` | A Character Modifier made in the test (filter Pierce, +2 Range) applies to Fireball only once pierce is socketed: Range 10 → 12. |
| `test_fit_ignores_character_modifiers` | A Character Modifier made in the test that adds Projectile to the Attack: pierce still doesn't fit the Attack (rule 4). |
| `test_aiming_sees_socketed_supports` | `Skill.number(RANGE, modifiers)` includes a socketed Range Support. |
| `test_no_changes_inside_a_dungeon` (`test_player.gd`) | With `can_customise` false, socketing and unsocketing are refused and nothing moves. |
| Console (`test_player.gd`) | `support pierce`, then `socket fireball 1 pierce`, then the listing shows it. A refusal prints the lacked tag. |
| `test_skill_page.gd` | The page's Socket requirements (UI, items 1, 3, 5 and 6): it opens from the Skill drawer on the Skill in the slot being changed, or on the first Skill from an empty slot, and steps to every Skill the player has; it shows each Socket; it lists fitting Supports and greys the others with the lacked tag; a copy on another Skill is listed faded with "on <Skill>" and can't be chosen; a tap or A on one sockets it at once, and Empty takes it out; inside a Dungeon it opens, but nothing changes and it says why. Driven by focus and `ui_accept`, and by taps, as `test_skill_slot_button.gd` drives the HUD. |

**Done when.**
- Every test above failed before its change and passes after, `tools/check.sh` passes, and `/code-review` has run.
- In the sandbox, through the Skill page, the three Supports show what their table says. The same works through the Console.
- In a Dungeon, the page opens to look only, and `socket` is refused.
- Nothing changes in play without a Support.
- Screenshots for the PR: the ball through an Enemy, Teleport's long jump, and the page with a greyed Support.

## Step 2: Forks and Branches

**Files**

- New `skills/fork.gd` and `skills/branch.gd`.
- `skills/skill.gd`:
  - `forks`, `chosen` and `skill_level`;
  - `choose(fork, branch)`, which refuses a closed Fork or a Branch that isn't in it, takes null to empty the Fork, and returns the Supports that stopped fitting;
  - `synergies()`;
  - `fits()` now counts the chosen Branches' tag changes.
- `characters/player/player.gd`:
  - `points`, `raise_skill_level(skill)` and `lower_skill_level(skill)`. Raising is refused without a point, or at the Skill level the Skill's highest Fork opens at (rule 9). Lowering is refused at Skill level 1. Otherwise it gives the point back, closes Forks above the new Skill level, clears their Branches, and returns Supports that stop fitting, reporting both (rule 9);
  - `choose_branch()`, which returns unfit Supports to the collection;
  - the list passed at the four call sites now adds the slotted Skills' Synergies;
  - the Console commands `points <n>` (the stand-in), `raise <skill>`, `lower <skill>` and `branch <skill> <fork> <n|none>`.
- `skills/attack/attack.tscn` and `skills/fireball/fireball.tscn`: their Forks, as sub-resources. `skills/attack/branches/*.tres` and `skills/fireball/branches/*.tres`: the placeholder Modifiers.
- The Skill page, its Fork part (see UI): `ui/skill_page.tscn` and `ui/skill_page.gd`.
- `tests/test_content.gd`: rule 14.
- Tests: new `tests/test_forks.gd`, plus additions to `tests/test_player.gd` and `tests/test_skill_page.gd`.
- `GLOSSARY.md`: Fork, Branch, Skill level, Character level, Synergy, and the Level note.

**Content: the placeholder Branches, picked to be seen in the sandbox.** These are system proofs only, not proposed content. No new behaviour code: each one shows through the swing's Range and Sweep, Pierce, or a Support it lets fit.

By the Branch test ("does the player use the Skill differently?"):
- **The lance passes.** It is numbers alone, but it turns a wide swing into a long, narrow thrust that is aimed differently.
- **"The ball pierces" passes**, because lining Enemies up becomes worth doing.
- **"Counts as a Spell" fails on its own.** It only changes what fits.
- **"Wide swings" fails.** It is a Synergy that only raises another Skill's numbers (the Attack's Sweep), the case the test rules out.

The two that fail stay here only as **labelled system proofs**: one shows a Branch opening a Support's fit, the other a Synergy following the Skill bar, and both show at a glance. Neither is an example of real content.

| Skill, Fork | Branch (placeholder) | Made of | Proves | What the developer sees when it works |
|---|---|---|---|---|
| Attack, Fork 1, opens at Skill level 1 | "Placeholder: lance" | own: 150% more Range, 75% less Sweep | An own Modifier reshapes its Skill | The swing becomes a long, narrow thrust: 4 instead of 1.6 long, 30° instead of 120° wide. |
| | "Placeholder: counts as a Spell" (system proof only: fails the Branch test) | own: adds Spell | A Branch's tag opens a Support's fit | placeholder_spell_range now fits the Attack, and once socketed the swing reaches twice as far (3.2) at its usual width. Switching to the lance puts the Support back in the collection: the swing is the lance, and the Socket is empty. |
| Fireball, Fork 1, opens at Skill level 2 | "Placeholder: wide swings" (system proof only: fails the Branch test) | Synergy: filter Melee, +120 Sweep | A Synergy, only while slotted | While Fireball sits in a Skill slot, the Attack's swing covers 240° instead of 120°. Fireball out of the Skill bar: back to 120°. |
| | "Placeholder: the ball pierces" | own: adds Pierce | Own-only Branch, and a Fork that is closed until a point is spent | The ball flies through the first Enemy. With pierce also in a Socket, it still passes through only one Enemy, not two: the tag counts once. |
| Teleport | no Forks | | Fork count is data | Teleport's page shows no Forks. |

**Rules that can't be seen in play:**

| Rule | How to see it |
|---|---|
| A closed Fork, raising a Skill level spends a point, and the highest Skill level | The Skill page shows the Fork closed and the Skill level, and refuses a raise above the highest Fork; `raise` and `branch` print refusals. |
| Lowering a Skill level gives its point back and closes Forks above it | Partly visible: with "wide swings" chosen, lowering Fireball to Skill level 1 puts the Attack's swing back to 120°. The point and the cleared Branch show on the Skill page and in what `lower` prints. |
| A Synergy from a Skill in two slots counts once | `modifier` listing: one why line for it. |
| Rule 14 content checks | `tests/test_content.gd` only. |

**Tests** (in `tests/test_forks.gd` unless marked otherwise):

| Test | Proves |
|---|---|
| `test_a_closed_fork_refuses_a_branch` | Fireball's Fork at Skill level 1 refuses. After `raise_skill_level` it accepts. |
| `test_raising_a_skill_level_spends_a_point` | Fireball: points 1 → 0, Skill level 1 → 2. With 0 points it is refused. A Skill in no slot can be raised. |
| `test_raising_stops_at_the_highest_fork` | With points to spare: Fireball at Skill level 2 (its Fork opens at 2) can't be raised; the Attack (its Fork opens at 1) and Teleport (no Forks) can't be raised from 1; no point is spent. A Skill made in the test, given a Fork at Skill level 3, can then be raised to 3. |
| `test_lowering_a_skill_level_gives_its_point_back` | Skill level 2 → 1, points 0 → 1. At Skill level 1, lowering is refused. |
| `test_lowering_below_a_fork_clears_its_branch` | Fireball at Skill level 2 with "wide swings" chosen and slotted: lowering to 1 closes the Fork, clears the Branch and reports it, and the Attack's Sweep is back to 120. |
| `test_lowering_below_a_fork_returns_supports_that_stop_fitting` | A Skill made in the test with a Fork at Skill level 2 whose chosen Branch adds Spell, and placeholder_spell_range socketed: lowering to 1 returns the Support and reports it. The shipped placeholders can't show this, since the Attack's Fork opens at 1. |
| `test_a_branchs_own_modifier_changes_only_its_skill` | Attack with the lance: Range 4, Sweep 30. Fireball's and Teleport's numbers are unchanged. |
| `test_choosing_another_branch_replaces_the_first` | Lance, then "counts as a Spell": Range 1.6, Sweep 120, tags with Spell. `none` empties the Fork. |
| `test_a_branch_opens_a_supports_fit` | placeholder_spell_range is refused on the Attack with the lack of Spell, then fits after "counts as a Spell", and the Attack's Range is 3.2. |
| `test_a_branch_change_returns_supports_that_stop_fitting` | Switching to the lance returns placeholder_spell_range to the collection and reports it. |
| `test_a_synergy_applies_while_its_skill_is_slotted` | Fireball slotted: the Attack's Sweep is 240. With Fireball in two slots, there is one why line for it and the Sweep is still 240. With the slot emptied, it is 120. |
| `test_a_synergy_doesnt_apply_from_a_skill_off_the_bar` | Branch chosen, Fireball in no slot: Sweep 120. |
| `test_a_tag_from_a_branch_and_a_support_counts_once` | Fireball with "the ball pierces" and pierce socketed: Pierce once in the tags. |
| `test_skill_page.gd` additions | The page's Fork requirements (UI, items 2, 4 and 6): it shows the Skill level, the points left, every Fork with its Branches, which are open and which is chosen; a tap or A on a Branch chooses it at once, on another replaces it, and on the chosen one empties the Fork; it raises a Skill level with a point and lowers it to get the point back, showing what lowering cleared; inside a Dungeon nothing changes. |
| `test_no_branch_changes_inside_a_dungeon` (`test_player.gd`) | `choose_branch`, `raise_skill_level` and `lower_skill_level` are refused while `can_customise` is false. |
| `test_content.gd` additions | A hand-made Branch with neither part, a Branch whose own Modifier has a filter, a Fork with one Branch, and a Fork that opens at Skill level 0 each give a problem. |

**Done when.**
- Every test above failed before its change and passes after, `tools/check.sh` passes, and `/code-review` has run.
- In the sandbox, through the Skill page (or the Console), each Branch shows what its table says. `points 1` stands in for a Character level.
- Screenshots for the PR: the lance swing, the 240° swing with Fireball slotted, and the page with a closed Fork.

## UI

**Functional requirements only.** The page's look is out of scope: the developer will revisit the visual design separately. It is built from the UI pieces in `ui/` as they are, with no new visual design:

- the pause menu's screens, Strip, Back and Corner button (`pause_menu.tscn`, `pause_menu.gd`);
- `SkillTile` and a `GridContainer`, as the Skill drawer uses them, for Skills, Branches and Supports;
- the Theme's existing variations (`TitleLabel`, `CaptionLabel`, `SystemButton`, the strip's labels);
- `SafeArea`.

Step 1 builds the page with its Socket part, and step 2 adds the Fork part.

The Skill page must let the player, on touch and on controller:

1. **Reach it from the Skill bar view.** The Skill drawer gets one more item, the Skill page of the Skill in the slot being changed (Y on controller); there is no other way in. From an empty slot, it opens on the first Skill the player has, in the order of the Character's Skills node. LB and RB (a swipe or arrows on touch) step through every Skill the player has, slotted or not. Back, B or Esc go back one level at a time, as the pause menu does.
2. **See a Skill's Skill level and points left, and its Forks with their Branches**: which Forks are closed and the Skill level each opens at, and which Branch is chosen in each (step 2).
3. **See its Sockets**, and what each holds.
4. **Choose a Branch, choose another, or empty the Fork**, and **raise the Skill level** with a point or **lower it** to get the point back, seeing which Branches and Supports lowering took out (step 2).
5. **Put a Support in a Socket and take it out**, from a list of the player's Supports.
   - The list shows those that fit, and greys the others with the tag each lacks, from `Skill.fits()`. A greyed one can take focus, so its reason can be read, but can't be chosen.
   - A Support that sits in the Skill's other Socket is listed too, and choosing it moves it (rule 5).
   - A copy socketed on another Skill is listed faded, with where it is ("on Teleport"). It can take focus to be read, but can't be chosen until it is taken out there. If it also doesn't fit this Skill, it shows the lacked tag as well.
   - When a Branch change or a lowered Skill level takes Supports out (rules 9 and 13), the page says which.
6. **See that changes are locked inside a Dungeon.** The page opens there to look only: everything can take focus and be read, nothing changes, and the page says changes wait until the player is outside a Dungeon. Every change is refused while `Player.can_customise` is false.

**Input.**
- On controller, focus moves with the stick or D-pad, and A chooses.
- On touch, a tap chooses at once, as a tap on a Skill tile does: on a Branch, on a chosen Branch (which empties the Fork), and on a Support in the list. Changes are free, so a wrong tap is undone with one more.
- Focus follows the pause menu's rule: hidden after a tap until the next press.
- The page runs while the game is paused, as the pause menu does.

## Out of scope

- **Character levels and experience.** Points come from the `points` stand-in.
- **The shared behaviour pieces**: burst, Aim mode from a Branch, triggers, timed Modifiers, costs paid in Health or any other resource (`behaviour-catalogue.md`). `Branch` leaves room for them, but designs none.
- **Where Supports drop**, and any source of them besides the Console.
- **Saving** Sockets, Branches, Skill levels, points and the collection. Today all of it is lost when the game quits.
- **The Skill page's look**: shapes, layout, and before-and-after numbers. The functional page is in scope (UI).
- **Real Branches and Supports.** The ones here are placeholders that prove rules.
- **A place outside a Dungeon in normal play**: a later step.
- **Enemies with Sockets or Forks.** Their Skills default to 0 Sockets and no Forks.
- **The why list naming each line's source** ("Socket 1 ›", "Branch ›"): until the Skill page needs it.

## Settled edge cases

Numbered as they were while open, so earlier notes still match.

1. **What tags decide whether a Support fits?** The Skill's own tags plus its chosen Branches; not gear, Synergies or other Supports (rule 4).
2. **The same Support twice on one Skill?** Refused: one copy per Skill, other copies on other Skills (rule 5). This is ADR 0003's "whatever hands out Modifiers decides what stacks", decided for Sockets.
3. **Where is the player when changes are allowed?** Outside a Dungeon only. Until a place between Dungeons exists, that means the sandbox or the Console.
4. **A Branch change makes a socketed Support stop fitting?** The Support goes back to the collection, and the change reports it (rule 13).
5. **Can a Fork be left empty, once open?** Yes, and it can be emptied again (rule 10).
6. **Does Skill level change anything but which Forks are open?** No: numbers come from Supports and gear (rule 9).
7. **Can a Skill level be lowered to get its point back?** Yes, freely, outside a Dungeon. The developer chose this against the recommendation (rule 9).
8. **Does a Synergy apply to its own Skill when its filter matches?** Yes; an own-only effect belongs in the Branch's own Modifier (rule 12).
9. **How is "a Branch changes what the Skill does" enforced?** By a review rule, the confirmed test in the glossary's Branch entry, not a content check (rule 14).
10. **Where do Fork and Branch data live?** As sub-resources in the Skill's scene, with Branch Modifiers as files in `skills/<skill>/branches/` (The data).
11. **Should the why list name each line's source?** No: one line per entry, titles only, until the Skill page needs more (rule 6).
12. **Which Skills can take points?** Any Skill the Character has, slotted or not (rule 9).
13. **The way in?** From the Skill bar view: a Skill drawer item for the Skill in the slot being changed (UI 1).
14. **What does a tap on a Branch do?** It chooses at once; on the chosen Branch it empties the Fork. A Support in the list works the same way (UI, Input).
15. **Which Skills do LB and RB step through?** Every Skill the player has (UI 1).
16. **Does the page open inside a Dungeon?** Yes, to look only (UI 6).
17. **Choosing a Support that sits in the Skill's other Socket?** It moves there (rule 5).
18. **Lowering a Skill level below a Fork that has a chosen Branch?** The Fork closes and its Branch and Synergy are cleared. Supports that stop fitting return to the collection. All of it is reported (rule 9).
19. **Is Skill level 1 the floor?** Yes; a Fork that opens at 1 is always open (rule 9).
20. **Is there a highest Skill level?** Yes: the Skill level its highest Fork opens at. Raising above it is refused, a Skill with no Forks stays at 1, and the highest moves when a Fork is added (rule 9).
21. **The way in from an empty Skill slot?** The page opens on the first Skill the player has, and LB and RB step on from there (UI 1).
22. **Copies socketed on other Skills?** Listed faded, with where each is ("on Teleport"). They can take focus to be read, but can't be chosen until taken out there (UI 5).

## Glossary entries

Final text. `GLOSSARY.md` is edited on each step's branch, with the entries that step builds.

**Socket** (step 1):
A place on a Skill that holds one Support or is empty. How many Sockets a Skill has is the Skill's own.
_Avoid_: Slot (that is the Skill slot), link, gem socket

**Support** (step 1):
A Modifier the player owns and puts in a Socket. It fits a Skill whose tags, with that Skill's chosen Branches, match its filter, and then changes only that Skill. A Skill holds one copy of a Support; other copies can sit on other Skills.
_Avoid_: Gem, rune, augment, mod

**Fork** (step 2):
One of the places on a Skill where the player chooses a Branch. It opens at a Skill level and offers two or more Branches. The player chooses one or none, and can choose again outside a Dungeon.
_Avoid_: Node, talent, choice point. A projectile that splits is not a fork.

**Branch** (step 2):
One of a Fork's options, written for that Skill. It is made of a Modifier for its own Skill, a Synergy, or both. After choosing it, the player uses the Skill differently: numbers alone pass if they reshape how the Skill is used, and a Synergy that only raises another Skill's numbers does not.
_Avoid_: Node, perk, upgrade, talent

**Skill level** (step 2):
How far one of the player's Skills has grown, from 1 up to the Skill level its highest Fork opens at. Each Skill level is bought with a point, and can be given back for it outside a Dungeon. Forks open at Skill levels, and giving one back closes the Forks above it.
_Avoid_: Level (alone: that is a place), rank, mastery

**Character level** (step 2, as a word; not built):
How far the player's Character has grown. Each one will give points to buy Skill levels.
_Avoid_: Level (alone), experience level, XP level

**Synergy** (step 2):
A Branch's Modifier that applies by its filter to every Skill of the Character, its own Skill included, while that Branch is chosen and its Skill sits in a Skill slot.
_Avoid_: Link, aura, combo

**Changes to existing entries:**

- **Modifier** becomes: "A change that a game system, such as gear, a Support or a Branch, makes to Skills. It picks the Skills it applies to by their Skill tags, or applies to every Skill. A Support's or a Branch's own Modifier changes only its own Skill." (step 1 adds Support, step 2 adds Branch). _Avoid_ is unchanged.
- **Level** gains: "A Skill's or Character's level is always said in full, Skill level or Character level; Level alone is a place." _Avoid_ is unchanged.
- **Character**, "It has its Skills, and the Modifiers that change them": true as written, since Supports and Branches are Modifiers. Unchanged.
- **Tag pass**, **Snapshot**, **Increased**, **More**: true as written; own entries are Modifiers like any other. Unchanged.
