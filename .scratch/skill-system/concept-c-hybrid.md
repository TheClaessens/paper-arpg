# Concept C: the hybrid ("Forks and Sockets")

Status: design exploration, for comparison with concepts A (socketed supports) and B (per-Skill trees). Nothing here is decided. Every example customisation is a plainly-labelled placeholder; names, numbers and flavour are the developer's to write.

## 0. The combinations considered

**What each reference does best and worst for this game** (touch and controller, ten-minute sessions, one developer writing all content, a tag-filtered Modifier engine that already exists):

| | Best for this game | Worst for this game |
|---|---|---|
| **Path of Exile support gems** | A support is written once and works on every Skill whose tags match: exactly what `Modifier.filter` already does. Behaviour changes (more projectiles, chains, triggers) come as collectable items, so every drop can matter. | Sockets, links and colours on gear are inventory admin: slow on a touch screen, and gear swaps break builds. Unbounded combinations are hard for one person to balance. |
| **Last Epoch skill trees** | Each Skill has its own identity and its own behaviour changes, chosen on one screen. Skills grow by being used, which suits short sessions. | Around 20 hand-made nodes per Skill, for every Skill, every class: the costliest content to write, and none of it carries over to a new Skill. Many small nodes are fiddly under a thumb. |
| **Diablo 2 talents and synergies** | Synergies make Skills reinforce each other, so a build is a set of Skills, not one. One point at a time is the simplest input there is. | Almost pure numbers, little behaviour. Synergies push points into Skills the player never uses, and early points are lost to bad choices. |

**Combinations weighed:**

1. **Forks and Sockets (chosen).** Each Skill has a few fixed choice points (Last Epoch, but three instead of twenty) and a small number of Sockets for collected, tag-filtered Modifiers (Path of Exile, but on the Skill instead of on gear). Diablo 2 synergies come in as one kind of Branch: a Modifier that one Skill's choice gives to the player's other Skills by tag.
2. **Synergy web.** No per-Skill choices; each Skill, as it levels, gives tag-filtered Modifiers to the others, and gear adds the rest. *Lost because:* it is almost all numbers, so it fails "from damage to behaviour". It also keeps Diablo 2's worst habit, levelling Skills only for what they give others.
3. **Behaviour on the Skill, numbers from gear.** The player picks one behaviour variant per Skill; every number comes from gear Modifiers, as the engine does today. *Lost because:* depth is one choice per Skill, so late-game depth falls entirely on gear. Gear becomes plain stat items, and every behaviour is still per-Skill authoring.
4. **Supports anywhere, no per-Skill content.** Path of Exile's supports put straight on Skills, nothing else. *Lost because:* this is concept A without its sockets on gear; Skills lose their own identity, and the hybrid would add nothing to compare.

**Why 1 won.** It puts each reference where it is strong: per-Skill identity in a handful of hand-written Branches (cheap to write, easy to read), reusable depth in Supports that fit any Skill by tag (written once, collected for ever), and Skill-to-Skill synergy from the engine as it already is. Every choice is one tap or one button press on one screen.

## 1. Pitch

Every Skill has three Forks, each a choice between two or three Branches written for that Skill, and they open as the Skill levels. Every Skill also has two Sockets, which take Supports: dropped Modifiers that fit any Skill whose tags match. Branches give a Skill its identity, sometimes changing what it does, and some of them reach out to the player's other Skills as Synergies. Supports give it reusable depth. Both can be changed back at any time out of combat, so a session's finds can be tried at once.

## 2. How the player customises a Skill

- **What they acquire.** Skill levels, which open Forks and later a third Socket (section 6 lists where they could come from). Supports, which drop and are kept in a list of their own, every copy kept.
- **Where it goes.** On the Skill itself, never on gear, so changing gear never breaks a build. A Fork holds one chosen Branch. A Socket holds one Support. The same Support can't sit twice on one Skill, but two copies can sit on two Skills.
- **The limits.** Three Forks per Skill (placeholder: they open at Skill levels 2, 5 and 9). Two Sockets, a third late (section 6). A Support fits a Socket only if its filter matches the Skill's tags as they stand with the Skill's chosen Branches (so a Branch that adds Projectile to the Attack opens projectile Supports to it). Several Supports changing one number stack as every Modifier does: Increased summed, each More on its own (ADR 0002).
- **Undoing a change of mind.** Free and instant out of combat: pick another Branch, or take a Support out and it goes back to the list. Nothing is destroyed. Whether this should cost anything is an open question (section 7).

## 3. Range, from damage to behaviour

All entries are placeholders to show the range, not proposed content. "Branch" means chosen at a Fork of that Skill; "Support" means socketed, and fits other Skills with the same tags too.

| # | Skill | Placeholder customisation | Where | Today's engine |
|---|---|---|---|---|
| 1 | Attack | 30% increased Damage | Support (filter: Attack) | **Number change**, as is. |
| 2 | Teleport | +3 Range | Branch | **Number change**, as is. |
| 3 | Fireball | 40% reduced Cooldown, 20% less Damage | Branch | **Number change**, as is (Increased and More on one Modifier). |
| 4 | Attack | 60% increased Sweep, 15% reduced Range | Branch | **Number change**, as is: Sweep is already the Attack's own number. |
| 5 | Fireball | Projectiles pierce an Enemy | Support (filter: Projectile) | **Tag change**, as is: `skills/modifiers/pierce.tres` already does it. |
| 6 | Attack | "Fire Skills deal 20% increased Damage" while the Attack has this Branch (a Synergy) | Branch | **Number change with a filter**, as is, once a Branch can hand a Modifier to the Character's list (section 4). |
| 7 | Fireball | Deals cold damage instead of fire | Support | Needs **Damage types** and the conversion pool (ADR 0002, not built yet). |
| 8 | Fireball | Fires three balls in a fan | Branch or Support | Needs a new number, *Projectile count*, that Fireball reads when it makes its balls. The number itself stacks as is. |
| 9 | Fireball | The ball jumps to one more Enemy after its Hit | Support (filter: Projectile) | Needs a new Skill tag, *Chain*, that the projectile reads, as it reads Pierce today. |
| 10 | Teleport | Aimed: drag to choose where to land | Branch | Needs a **changed Aim mode** (Around to Spot), read before activation; Teleport must use the Aim's length as its line. |
| 11 | Attack | Spins all round, no Aim | Branch | Sweep to 360 is a number change as is; the **Aim mode change** (Steer to Around) needs the same new piece as #10. |
| 12 | Teleport | Landing sets off a free Fireball at the nearest Enemy | Branch | Needs a **Trigger**: a Skill set off by another event (here: Teleport landing), with Auto-aim. |
| 13 | Teleport | For 3 s after landing, Spells have 50% more Damage | Branch | Needs a **timed Modifier**, added to the Character's list for a while. |

Rows 1 to 6 work today; 7 waits on damage; 8 and 9 are the Pierce pattern again (a number or tag plus a few lines in the Skill); 10 to 13 need the new pieces below.

## 4. Fit with the engine

**Maps onto what exists, unchanged:**

- A **Branch** and a **Support** are each a `Modifier` file: title, filter, number changes, tag changes. No new resource type is needed for the effect itself.
- **Tag-filtered fit** for a Support is `Modifier.missing()` run against the Skill's tags after the tag pass.
- **Tag changes** from Branches and Supports (adding Projectile, Pierce, Chain) resolve in the **Tag pass** in rounds, so a Branch can open a Support's filter, in any order (ADR 0003).
- **Stacking** of everything is `Snapshot._stack()`; the **Snapshot** fixes it all at activation, including for balls in flight; its why list already says which Branch or Support applied.
- **Synergies** are ordinary Character-wide Modifiers with a filter, the only kind the engine has today.

**Smallest new pieces, in the order they'd be needed:**

1. **Modifiers of one Skill.** Today every Modifier lives on the Character and reaches any Skill whose tags match. Branches and Supports must reach only their own Skill: give `Skill` its own list of Modifiers (its chosen Branches and socketed Supports), and have `Skill.snapshot()` pass the Character's list plus its own to `Snapshot.of()`. About two lines. A Synergy Branch is the exception: its Modifier goes on the Character's list while the Branch is chosen.
2. **Forks and Sockets as data.** Per Skill: which Branches each Fork offers, and the Skill level each opens at. Per player: which Branch is chosen and which Support sits in each Socket. Data only; no rules beyond "one per Fork, one per Socket, filter must match".
3. **Skill-side behaviour reads**, one per behaviour, like Pierce today: a number (Projectile count) or a tag (Chain) that the Skill's own code reads from its Snapshot.
4. **Aim mode from Modifiers.** Aim happens before activation, so it can't come from the Snapshot; it would follow the Skill's Modifiers the way `Skill.number(name, modifiers)` already does for aiming. Simplest: a Branch can name an Aim mode that replaces the Skill's own.
5. **Trigger** and **timed Modifiers** (rows 12 and 13), only when the first such Branch is wanted. Each needs its own rules settled first (section 7).

## 5. Fit with the game's goals

**The screen.** From the Skill bar view, choosing a Skill opens its page (a new screen, beside the Skill drawer). The top shows the Skill and its level. Below it, three rows, one per Fork; each row shows its two or three Branches as hexagon tiles like Skill tiles, the chosen one lit, an unopened Fork dimmed with the level it opens at. Below those, the Sockets as two or three larger hexagons. Choosing a Socket opens a list of Supports, those that don't fit greyed out with the tag they lack. That is at most about a dozen large targets on one screen. A controller moves between rows with the stick or d-pad and picks with the face button; touch taps. Each tile, when in focus, shows its full text in one panel, so no hover is needed. No dragging, no inventory grid.

**A ten-minute session** (a Dungeon or two) can progress: a Support or two found and socketed at once; a Skill level gained, sometimes opening a Fork; a Branch swapped to try a new Support's tag combination. Every session ends with something to try next time.

**Extending it.**
- *A new Skill:* its scene, plus three Forks of two or three Branches (six to nine Modifier files, a few with Skill-side code for behaviour). Every existing Support works on it at once, by its tags.
- *A new Weapon:* the Attack changes with the Weapon, so the Attack's Forks could come from the Weapon's kind (open question). Supports filtered on Attack or Melee carry over.
- *A new class:* brings its Skills and their Forks, and can add Supports with filters only its Skills' tags match.

## 6. Progression and sources

Options for each piece, to be chosen:

- **Skill levels:** (a) from using the Skill, like Last Epoch, so leveling follows play; (b) from the Character's level, each level giving a point to put in a Skill, like Diablo 2; (c) from a drop. Option (a) suits short sessions best and avoids putting points into Skills nobody uses.
- **Supports:** (a) Enemy drops, with rarer Supports carrying tag changes and behaviour; (b) a reward at the Exit of a Dungeon, a choice of one from three; (c) bought or crafted from duplicates.
- **Gear:** stays the source of Character-wide Modifiers, as now. Optionally a rare gear Modifier gives one Skill an extra Socket.

**Depth late in the game:** a third Socket at a high Skill level; a fourth, late Fork with build-defining Branches; Supports that come in higher grades (bigger numbers, same effect), so the same Support is found again and is still worth picking up; and Synergy Branches that tie two or three Skills into one build.

## 7. Risks and open questions

**Weaknesses.**
- **Two layers per Skill** (Branches and Supports) give the most to balance of the three concepts, and the combinations multiply across Skills through Synergies.
- **Behaviour still costs code.** The engine carries numbers and tags; every behaviour (count, chain, Aim mode, Trigger) is code in the Skill or a new piece. The hybrid doesn't make behaviour cheaper; it only lets Supports share it across Skills.
- **Free undo weakens choices.** If every Branch can be swapped for nothing, a Fork is a setting, not a commitment.
- **Branch versus Support confusion.** A player may not see why "pierce" is a Support but "three balls" is a Branch. Each effect should live in one place, on a rule the developer writes down.

**Decisions for the developer.**
1. Fork and Socket counts, and the Skill levels they open at.
2. Whether undoing costs anything, and whether only out of combat.
3. Where Skill levels come from (section 6).
4. Which effects are Branch-only, Support-only, or both.
5. Whether Synergies apply while the giving Skill is on the Skill bar, or whenever the Character has it.
6. For Triggers: does a triggered Skill use its own Cooldown, can a triggered activation trigger another, and how is it aimed?
7. Whether the Attack's Forks belong to the Attack or to the Weapon's kind.

## 8. Proposed glossary terms

**Fork**:
One of a Skill's choice points: when it opens, the player chooses one of its Branches, and can choose again later.
_Avoid_: Node, talent, choice point. A projectile that splits is not a fork: give that behaviour another name.

**Branch**:
One of a Fork's options, written for that Skill: a Modifier that applies only to its Skill, or, as a Synergy, to other Skills.
_Avoid_: Node, perk, upgrade, talent

**Socket**:
A place on a Skill that holds one Support or is empty.
_Avoid_: Slot (that is the Skill slot), link, gem socket

**Support**:
A Modifier the player collects and puts in a Socket. It fits a Skill whose tags match its filter, and applies only to that Skill.
_Avoid_: Gem, rune, augment, mod

**Skill level**:
How far a Skill has grown. It opens its Forks and Sockets.
_Avoid_: Rank, mastery, skill points (alone)

**Synergy**:
A Branch whose Modifier applies to the player's other Skills by their tags, while that Branch is chosen.
_Avoid_: Link, aura, combo

**Trigger** (already reserved under Activate):
An event that activates a Skill without a Skill slot, such as Teleport landing.
_Avoid_: Proc, on-hit, auto-cast
