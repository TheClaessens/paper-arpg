# Concept B: Skill trees

Status: design exploration, one of three concepts (A socketed supports, B Skill trees, C hybrid). All example nodes are **placeholders**, labelled as such, for the developer to replace. New words are proposed in section 8.

## 1. Pitch

Every Skill owns one small **Skill tree**: nine **Nodes** on three **Tiers**, the same shape for every Skill. The player earns **Skill points** for a Skill by using it, and spends them on its Nodes. Each Node is a Modifier that applies to that Skill only, so the low Tiers change numbers and the top Tier, a **Fork** of two Nodes where only one may hold points, changes behaviour. Points can be taken back for free whenever the game is paused, so trying a build costs nothing but a minute. Most Nodes come from a shared library; a Skill needs only two or three Nodes written just for it.

## 2. How the player customises a Skill

- **What they acquire.** Skill points, per Skill. Using a Skill fills its **Skill experience**; each full bar gives that Skill one point. Points can't move between Skills.
- **Where it goes.** Into a Node of that Skill's tree. A Node has 1 to 3 **Ranks**; each point buys one Rank.
- **Shape (fixed for every Skill).**
  - Tier 1: four Nodes, open from the start, mostly number changes.
  - Tier 2: three Nodes, open once 4 points are in Tier 1; numbers that lean the Skill one way (wider, faster, further), plus one tag change.
  - Tier 3: a Fork of two Nodes, open once 8 points are in the tree. One Rank each, and taking one locks the other.
  - That is about 18 Ranks in all against a cap of **12 points per Skill**, so a full tree never happens and every tree is a choice.
- **Undoing a change.** In the pause menu, any Node can be emptied and its points come back at once, for free. Points above a Tier that loses its opening count come back with it. Nothing in the world (a vendor, a currency) is needed. Because each activation fixes its Modifiers in a Snapshot, a refund never touches a ball already in flight.

Why this, not Last Epoch's version: Last Epoch's trees are around twenty Nodes laid out freely, with 20 points and paid respec. A fixed nine-Node shape fits one screen on a phone, is walked with a d-pad in a few presses, and lets one UI and one set of rules serve every Skill. Free refunds suit ten-minute sessions: the player experiments inside a session instead of planning outside it.

## 3. Range, from damage to behaviour

All rows are placeholders. "Today" means the engine as it stands expresses it with a Modifier file, no new code.

| # | Skill | Placeholder Node | Kind | Engine today? |
|---|---|---|---|---|
| 1 | Fireball | "+20% increased Damage", 3 Ranks | number | Today: one Increased NumberChange on Damage, listed once per Rank |
| 2 | Attack | "+20° Sweep" | number | Today: Flat change to Attack's Sweep number |
| 3 | Teleport | "+1.5 Range, 20% reduced Cooldown" | numbers | Today: two NumberChanges in one Modifier |
| 4 | Fireball | "50% more Projectile speed, 20% less Damage" | trade-off | Today: two More changes, one negative |
| 5 | Fireball | "Pierces an Enemy" | tag change, behaviour | Today: adds Pierce, which Fireball's projectile already honours (`skills/modifiers/pierce.tres`) |
| 6 | Attack | "Melee only: +1 Range" (a Node with a filter) | conditional number | Today: the Node's Modifier keeps a tag filter, so it does nothing if a Weapon makes Attack ranged |
| 7 | Fireball | "Fires 3 balls in a fan, 30% less Damage each" | more projectiles | Needs a new number, Projectile count, and Fireball code that reads it |
| 8 | Fireball | "Chains to 2 more Enemies" | chain | Needs a Chain number and projectile code that picks the next Hurtbox after its Hit lands |
| 9 | Teleport | "Choose where you land: drag to a spot" | changed Aim mode | Needs Teleport to take its Aim mode from its tags (a new tag such as a placeholder "Aimed"), read from a Snapshot made while aiming, as the player already does to check Movement |
| 10 | Teleport | "Deals Damage around the Landing spot" | new effect | Needs Teleport code that lands a Hit around its Landing spot; the Damage number already exists on every Skill (0 on Teleport) |
| 11 | Fireball | "Deals frost damage instead of fire" | Damage type | Needs Damage types and the conversion pool of ADR 0002, neither built yet |
| 12 | Teleport | "On landing, activate Fireball along Facing" | a Skill set off by another event | Needs a Trigger: an event on the Character, a Skill to activate, and rules for its Cooldown and Snapshot |

Rows 1 to 6 work today. Rows 7 to 10 each need one number or tag plus that Skill's code to honour it, once, after which gear Modifiers can use it too. Rows 11 and 12 need new engine pieces.

## 4. Fit with the engine

What maps as it is:

- **A Node is a Modifier.** `Modifier` already has a title, a filter, number changes and tag changes; a Node needs nothing else.
- **Ranks are free.** ADR 0003 says the same Modifier listed twice applies twice. A Node at Rank 3 is its Modifier listed three times.
- **Tag changes from a tree go through the Tag pass** with every other Modifier. A Node that adds Pierce to Fireball makes gear's "Pierce Skills…" Modifiers apply to it. Trees and gear meet through tags without knowing of each other.
- **The Snapshot** fixes tree Modifiers like any other, and its why list already explains each Node's effect: "Pierces an Enemy: applied, adds Pierce".
- **Before/after preview** in the tree screen is `Skill.snapshot()` with and without the Node, which the engine already does for aiming.

The smallest new pieces:

1. **Scope to one Skill.** Today every Modifier sits in `Character.modifiers` and picks Skills only by tag. The tree's Modifiers instead live on the Skill: `try_activate` and `snapshot` hand `Snapshot.of` the Character's Modifiers plus the Skill's tree Modifiers. No new filter kind, and no fake per-Skill tag.
2. **`SkillTree` resource**: the nine Nodes (each a Modifier, its Rank cap and its Tier) and the Fork pair. One per Skill, edited in the inspector.
3. **Allocation state**: Ranks spent per Node, per Skill, and Skill experience. Saved with the player.
4. **Per behaviour**: one number or tag and the Skill code that honours it (rows 7 to 10).
5. **Later, Triggers** (row 12): the largest piece, with its own design session (loops, Cooldown, which Snapshot).

## 5. Fit with the game's goals

**The screen.** From the Skill bar view, choosing a Skill tile offers its tree. The tree fills the screen over the dimmed game: three rows of hexagon tiles, matching Skill tiles, Tier 1 at the bottom, the Fork at the top, the Skill's points left in a corner. On controller, the stick or d-pad moves between the nine tiles, A adds a Rank, B (or X, to decide) takes one back. On touch, tapping a tile shows its lines and a before/after of the Skill's numbers ("Damage 20 → 24") in a side panel, and a button there adds or takes a Rank, so no tap spends by accident. Nine large tiles fit a phone in landscape without scrolling.

**A ten-minute session.** Target: each Skill on the bar earns one or two points per Dungeon, so a session ends with two to four new Ranks and, every few sessions, a Tier opening. Free refunds mean a session can also be spent trying the other side of a Fork.

**Extending.** A new Skill needs one `SkillTree`: about six Nodes picked from the shared library (Damage, Cooldown, Range, Projectile speed, Sweep…) and two or three signature Nodes, the Fork being the only behaviour work. A new class brings its Skills, each with its tree. A new Weapon changes what Attack is through its tags, so Attack's tree uses filtered Nodes (row 6) rather than one tree per Weapon; the developer decides whether that's enough (section 7).

## 6. Progression and sources

Options for points, which can combine:

- **Skill use** (recommended as the main source): the Skills the player likes grow; no menu chore. Risk: a Skill not on the bar never grows, so a new Skill starts behind.
- **Character level**: each level gives a point to spend on any Skill. Lets a new Skill catch up.
- **Drops**: a rare item that gives one Skill a point, or raises its cap.

Depth late in the game:

- **Raising the cap** (12 → 15 → 18) from drops or milestones, so the late game fills more of the tree, never all of it.
- **Gear that speaks to trees**: Modifiers that need a tag a Node adds ("Pierce Skills have…"), so the tree choice changes which gear is good.
- **Cross-Skill Nodes** at the Fork: "after Teleport, your next Fireball…" style Nodes, which need Triggers.
- **A second Fork** or a fourth Tier for a Skill, added later without changing the shape of the first three.

## 7. Risks and open questions

Risks:

- **Authoring scales with Skills.** Every Skill needs a tree, and every Fork needs behaviour code. The shared library and the fixed shape cut this, but twenty Skills still mean forty signature Nodes and twenty Forks to balance. Biggest risk.
- **Shallow combinations.** Each tree only touches its own Skill, so builds are the sum of separate trees. Without gear that reads tree tags or cross-Skill Nodes, two players with the same Skills end up alike.
- **Same-y Tier 1.** Shared library Nodes make every tree open the same way ("+Damage, −Cooldown"). Fine for speed, dull if it is all there is.
- **Skill-use points punish swapping.** A Skill left off the bar stays behind, which fights the free Skill bar.
- **Attack and Weapons.** One Attack tree with filtered Nodes may feel thin for a sword versus a bow.

Decisions for the developer:

1. Points from Skill use, character level, drops, or a mix?
2. Tree shape: nine Nodes on three Tiers, or another fixed shape?
3. Cap per Skill, and whether it rises late.
4. Free refunds anywhere when paused, or a cost?
5. One Attack tree with filtered Nodes, or a tree per Weapon kind?
6. Are Triggers in scope for the first trees, or a later step?
7. What a shared library Node may do, and what must be signature.

## 8. Proposed glossary terms

**Skill tree**: The Nodes a Skill owns, on three Tiers, that the player spends that Skill's Skill points in. _Avoid_: talent tree, specialisation tree, passive tree.

**Node**: One choice in a Skill tree: one Modifier that applies only to that Skill, taken up to its Rank cap. _Avoid_: talent, perk, passive.

**Rank**: How many Skill points a Node holds; each Rank lists its Modifier once more. _Avoid_: level (a Level is a place), point (alone).

**Tier**: A row of a Skill tree, open once enough points are in the Tiers below. _Avoid_: row, ring, layer.

**Fork**: The top Tier of a Skill tree: two Nodes of which only one may hold points. _Avoid_: capstone, keystone, choice node.

**Skill point**: What the player spends on Nodes; each belongs to one Skill. _Avoid_: talent point, specialisation point.

**Skill experience**: What using a Skill fills, giving it a Skill point each time it is full. _Avoid_: skill level, skill XP, mastery.

**Refund**: Taking Ranks out of a Node and getting their Skill points back. _Avoid_: respec, reset, unlearn.

**Trigger** (already reserved under Activate): A Skill set off by another event, such as a Landing spot reached, rather than by a Skill slot. _Avoid_: proc, on-hit effect.
