# Concept A: socketed Supports

Direction A of three for how players customise their Skills (B: per-skill trees, C: hybrid). Design exploration only. Every Support name and number below is a **placeholder** for the developer to replace; none is a design decision.

## 1. Pitch

Each Skill has a few Sockets, and the player puts Supports in them. A Support is a Modifier that changes only the Skill it sits in. Simple Supports change numbers, others change Skill tags, and the rarest change what the Skill does: more projectiles, a chain, another Aim mode, or a Skill that one of this Skill's events sets off. Supports are found and collected, they never break, and moving one costs nothing, so trying a build takes a few seconds in the pause menu. Every new Skill takes every Support whose filter its tags match, and every new Support fits every matching Skill, so content multiplies without extra work.

## 2. How the player customises a Skill

- **What they get:** Supports, as pickups in a Dungeon and as rewards (see 6). Each is a Modifier file with a title the player reads, such as "Placeholder: Projectiles pierce an Enemy".
- **Where it goes:** into a Socket on a **Skill**, not on gear. PoE's sockets on items tie skills to armour, colours and links. That is too much to manage on a handheld, so this direction leaves it out. Skills keep their Supports wherever they are slotted on the Skill bar, because the Supports belong to the Skill and the Skill bar only shows it.
- **How many:** a Skill starts with 1 Socket and opens more as the game goes on, up to a cap. Placeholder: 4. The cap is the main tuning knob.
- **What fits what:** a Support's filter is its fit rule. "Projectiles pierce" fits a Skill with the Projectile tag. A Support that doesn't match can still be put in a Socket. It shows as "missed, not Projectile", read from the Snapshot's why list, because another Support in the same Skill may add the tag it needs. The Tag pass already settles that: a Support that adds Projectile to the Attack makes a pierce Support in the same Skill match.
- **Changing your mind:** taking a Support out is free and loses nothing. It goes back to the collection. This works from the pause menu at any time. The Snapshot keeps anything already in flight as it was activated. The cost of a build is in finding Supports, not in moving them.
- **Copies:** decision (see 7). Recommended: a Support sits in one Socket at a time, and a second copy lets it sit in a second Skill. The same Support twice in one Skill is not allowed, so ADR 0003's "listed twice applies twice" never comes up from Sockets.

## 3. Range, from damage to behaviour

| # | Skill | Placeholder Support | Kind | Today's engine? |
|---|---|---|---|---|
| 1 | Fireball | 30% increased Damage | number | **Yes**: NumberChange INCREASED on Damage |
| 2 | Attack | 25% reduced Cooldown | number | **Yes**: NumberChange on Cooldown, floored by the shortest Cooldown |
| 3 | Attack | 40% more Damage, 30% less Range (a trade-off) | number | **Yes**: two NumberChanges, MORE and a negative MORE |
| 4 | Teleport | 50% increased Range | number | **Yes**: Range already drives the Landing spot |
| 5 | Fireball | Projectiles pierce an Enemy | tag, behaviour | **Yes**: `skills/modifiers/pierce.tres`. The projectile reads Pierce from the Snapshot's tags |
| 6 | Fireball | 2 extra projectiles in a spread | behaviour | **Needs** a new number, Projectile count, on Skills with a projectile, and Fireball firing that many |
| 7 | Fireball | Chains to 2 more Enemies after a Hit | behaviour | **Needs** a Chain tag plus a Chains number, and the projectile reading them as it reads Pierce |
| 8 | Attack | The Attack is thrown (adds Projectile) | tag, behaviour | Tag change: **yes**. Behaviour: **needs** the Attack to throw when its Snapshot has Projectile. After that, rows 5 to 7 fit the Attack too |
| 9 | Teleport | Deals Damage around the Landing spot | behaviour | Flat Damage on Teleport: **yes** (Teleport has a Damage number, 0 by default). **Needs** Teleport to land a Hit at the Landing spot when its Damage is above 0 |
| 10 | Fireball | Aimed at a spot and bursts there | Aim mode | **Needs** a rule that some tag picks the Spot Aim mode, worked out before aiming the way `Skill.number(name, modifiers)` already works outside an activation |
| 11 | Teleport | When you land, activate your Fireball at the nearest Enemy | trigger | **Needs** a new kind of effect: an event of this Skill (landed, Hit landed, killed) that sets off another Skill with Auto-aim, through `try_activate`, so the set-off Skill still checks its own Cooldown and makes its own Snapshot |
| 12 | Attack | Every Enemy killed sets off a placeholder burst | trigger | Same as row 11, with a kill event. The burst is a hidden Skill that the Support brings with it |

Rows 1 to 5 need only Modifier files. Rows 6 to 10 follow the pattern Pierce and Movement already use: a tag or number the Skill's own code reads. Rows 11 and 12 are the one real new mechanism.

## 4. Fit with the engine

**Maps as it is.**
- A Support *is* a `Modifier`: same file, same `title`, `filter`, `number_changes`, `tag_changes`. No new resource type.
- Scope is the only difference. Today `Character.modifiers` applies to every matching Skill. A Support applies to one Skill because that Skill alone adds it to the list.
- Skill tags are the fit rule, and `Modifier.missing()` already says why something doesn't fit.
- The Tag pass already orders tag changes between Supports in one Skill and between Supports and gear Modifiers, with no dependence on the order they were put in (ADR 0003).
- The Snapshot already fixes everything per activation, and its `why` list is the player-facing explanation of what each Support did.
- Increased and More stacking (ADR 0002) needs nothing new: Supports stack with gear exactly as two gear Modifiers do.

**Smallest new pieces, in the order they'd be needed.**
1. **Sockets on a Skill:** a list of Modifiers on `Skill` (the Supports) and a Socket count. `Skill.snapshot()` passes `modifiers + supports` to `Snapshot.of()`, a change of about one line. This alone delivers rows 1 to 5.
2. **Socket screen** (see 5): UI that reads `Modifier.missing()` and the why list, and compares Snapshots from before and after for the number preview.
3. **New numbers and behaviour tags** per Skill (Projectile count, Chain). Each is named once for every Skill, as Projectile speed is.
4. **Aim mode from tags:** a small table from tag to Aim mode, worked out before aiming. It also decides whether touch waits for the lift.
5. **Trigger effects:** a third effect list on `Modifier` (event, Skill to set off), signals for the events on Skill or Character, and a rule against loops. Cooldown already limits it to 10 a second. Proposed: an activation set off this way doesn't set off others.

Nothing in the pools, the Tag pass or the Snapshot has to change.

## 5. Fit with the game's goals

**The screen, in words.** From the pause menu, the Skill bar view gains one step. Choosing a slot's Skill opens its **Skill sheet**: the Skill's hexagon in the middle, its Sockets as smaller hexagons around it (a locked Socket shows dimmed), and its numbers in a list beside it. Tapping a Socket, or moving to it with the d-pad and pressing A, opens a drawer of Supports in the Skill drawer's style. Supports that fit come first. Those that don't are dimmed but can still be picked, with their "not Projectile" reason. While one is focused, the number list shows the change ("Range 10 → 15") and the tag row shows what it adds. On touch, everything is a large tap target, there's no dragging, and nothing needs a long press. On controller, the d-pad moves round the ring of Sockets, A opens, X takes out, and B goes back. Five Skills with up to 4 Sockets each is at most 20 places, all reachable in two presses from the Skill bar view.

**A ten-minute session.** A typical run through one Dungeon finds one or two Supports, or opens a Socket, and ends with one choice at the Exit or in the pause menu: put it in, swap, or keep it for later. Because moving a Support is free, a short session can also be used only to try a new combination on the same Dungeon.

**Extending it.**
- *New Skill:* give it tags, and every existing Support whose filter matches fits it on the first day. Behaviour Supports work if its code reads the tags it claims, such as a new projectile Skill reading Projectile count.
- *New Weapon:* the Attack's tags follow the Weapon. A bow Attack with Projectile takes the projectile Supports automatically.
- *New class:* a class is mostly a set of Skills plus class-only Supports (filtered on a class tag). The shared pool of Supports carries over.
- *New Support:* one Modifier file when it uses existing numbers and tags, and no code at all.

## 6. Progression and sources (options, not decisions)

- **Drops:** Supports as rare pickups in a Dungeon, with Enemy rarity raising the chance. Placeholder: one guaranteed at the Exit.
- **Levels:** reaching a player level opens a Socket, or offers one Support out of three.
- **Skill use:** a Skill opens its own next Socket after enough activations or kills. This rewards sticking with a Skill.
- **Gear:** gear affixes that are Modifiers for every matching Skill (already supported), plus rare affixes such as "+1 Socket to Projectile Skills". Risk: taking the gear off has to say what happens to a Support in the lost Socket. Recommended: it returns to the collection.
- **Depth late in the game:** rarer Supports with behaviour and triggers. Upgraded Supports, such as a placeholder "Chains to 2" becoming "Chains to 3". Supports with a downside (row 3). Class-only Supports. The fourth Socket kept for the late game. Breadth grows through more Skills that each accept the whole collection.

## 7. Risks and open questions

**Weaknesses.**
- **Menus on a handheld.** This is the most menu-heavy of the three directions: inventory, a collection and a screen per Skill. It contradicts "snappy" unless the Skill sheet stays two presses deep and the collection stays small.
- **Behaviour costs code per Skill.** Every behaviour tag is a promise each Skill must keep: Chain does nothing on a Skill whose code ignores it. Filters must require only tags that Skills actually honour, or the fit rule lies to the player.
- **Stat sticks.** If most Supports are rows 1 to 4, Sockets feel like spreadsheets. The interesting part (rows 6 to 12) is also the expensive part.
- **Little class identity.** A shared pool makes builds feel alike across classes unless class-only Supports carry identity.
- **Combinations explode.** N Skills × M Supports × triggers is great for depth and hard to balance and test. Triggers in particular can form chains that are only limited by the Cooldown.
- **Word collision:** "slot" already means a Skill slot. Sockets must never be called slots in the UI or the code.

**Decisions for the developer.**
1. Copies: is a Support one item in one Socket, or an unlock used in every Skill at once?
2. Socket count: start, cap, and what opens a Socket (level, Skill use, gear, Dungeon rewards).
3. Can a Support that doesn't fit be put in a Socket, as recommended here, or is it hidden?
4. Triggers: does the Support set off another Skill the player has (pick it in a second step), or a hidden Skill it brings along? Is there a loop rule beyond the Cooldown?
5. Can a Support change the Aim mode at all, given that Aim modes are tuned to Controls?
6. Can gear add Sockets, or only Modifiers?
7. Do Enemies get Supports too, for rarities? This direction allows it for free.
8. Is moving Supports free everywhere, or only outside a Dungeon?

## 8. Proposed glossary terms

**Support**:
A Modifier put into one of a Skill's Sockets. It changes only that Skill, and only while it sits there. Its filter says which Skills it fits.
_Avoid_: Gem, rune, augment, mod, link

**Socket**:
A place on a Skill that holds one Support or is empty. A Skill's Sockets go with it to every Skill slot it sits in.
_Avoid_: Slot (that is a Skill slot), link, hole

**Skill sheet**:
The screen showing one Skill with its Sockets and numbers, where the player puts Supports in and takes them out. It opens from the Skill bar view.
_Avoid_: Skill menu, gem screen, Skill page

**Trigger** (the word the glossary already keeps for this):
To activate a Skill because of an event of another Skill, such as landing or a kill, instead of a button. A triggered activation checks its Cooldown and makes its own Snapshot like any other.
_Avoid_: Proc, cast on, auto-cast

**Projectile count**:
How many projectiles one activation of a Skill sends out. It is a number of the Skill that Modifiers change, named the same on every Skill that has a projectile.
_Avoid_: Extra projectiles, multishot, projectiles (alone)

**Chain**:
A Skill tag that is also a behaviour: after its Hit lands, the projectile flies on to the nearest other Enemy, as many times as its Chains number says.
_Avoid_: Bounce, ricochet, jump
