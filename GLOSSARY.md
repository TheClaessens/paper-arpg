# Paper ARPG

An action RPG for handheld play, where 2D characters stand as paper cut-outs in a 3D world.

## Language

**Standee**:
A rigid illustration printed on cardboard and set upright in a slotted foot. The print faces the camera, with a Cut edge and a visible thickness. A Standee can rock on its foot and change printed poses.
_Avoid_: Card, sprite, billboard, paper doll

**Character**:
Anything that moves through the world as a Standee and has a Faction: the player's hero, an Ally and the Enemies. It has its Skills, and the Modifiers that change them. A Villager is not one.
_Avoid_: Actor, entity, unit

**Class**:
A kind of playable Character, with Skills and a resource of its own. The Carrotmancer is the only one so far.
_Avoid_: Hero type, job, archetype

**Carrotmancer**:
The first Class: it fights with carrots. Its Skills are Carrot Throw, Burrow, Sprout, Carrot Patch and Carrot Rain, and its resource is the Super carrot.

**Super carrot**:
The Carrotmancer's resource, held as charges. It belongs to the Class, not to one Skill: a Skill spends one when it activates, once a Node of its own switches that on, and says itself what that changes. Picking up a carrot gives one as soon as any of the player's Skills can spend it, and none before. The ones held show over the player's Standee, and a Skill slot gets a yellow ring while its Skill's next activation spends one.
_Avoid_: Mana, energy, combo point

**Left-behind carrot**:
A carrot that waits on the ground, once a Node leaves it there: behind the Enemy a thrown one hit (the first, if it hit several), grown on a Patch, or one of Carrot Rain's that stayed. The player's Character picks it up by walking over it, which heals a little and gives a Super carrot if one of its Skills can spend it. Burrow can harvest those it tunnels under, with a Node for it. With Burrow's Node for it, popping up near one sets it off instead, as a Patch's end does with its Node: it still heals, gives no Super carrot, and bursts, which sets off every other one the Burst reaches. It fades after a while, and a Level change takes it away. It is no Drop.
_Avoid_: Pickup, dropped carrot, health orb

**Patch**:
The round bed of carrots Carrot Patch puts on the ground. While it lies there, every hostile Character on it is Slowed, more so if a Super carrot was spent on it. With Nodes for it, carrots grow on it, it holds each of them in place for a moment as they step on it, nettles on it sting them, and its carrots burst as it ends. A Character has one at a time. The ground a carrot of Carrot Rain breaks, with the Node for it, is a small one that only slows: a Crater.
_Avoid_: Garden, field, zone, trap

**Cut edge**:
The light paper left around a printed Standee or outside the ink line of a Sticker.
_Avoid_: Outline, stroke, border (alone)

**Gear**:
The interchangeable pieces of paper a playable Character wears. The fox can wear Headwear, replace its casting paw or attach a piece to its Back. Its natural paw and tail belong to the fox and return when the replacement comes off. The player finds it in the world, as a **Drop**. Every one found is a piece of its own, with its own **Rarity**, **Prefixes**, **Suffixes** and Stamps, so the player can have several of a kind. Only a legendary one has a power, which changes how the Skills behave while it is worn.
_Avoid_: Weapon (the item used for the Attack)

**Gear screen**:
The Menu screen opened by the Gear Postal tag on the pause menu. It shows the fox's Appearance, the pieces for the chosen area with the current one first and its Spares after it, and the selected piece's name, Rarity, Stats, Sockets and any active power. Under the fox stand its **Stats**, with what the selected piece would change. Pressing one of the piece's Gear Sockets shows the Stamps in place of the pieces. Under the grid it counts the Stamps that sit in no Socket. After Equip, its Confirmation stamp holds the result.

**Confirmation stamp**:
The ink stamp reading "Equipped" that takes the place of the Gear screen's action button just after Equip, until another piece is selected, so a second tap in the same place cannot undo the change.

**Spare**:
A piece of Gear in the **Satchel** that the fox isn't wearing. The fox's natural paw and tail and its bare head are never Spares.
_Avoid_: Item, loot, inventory slot

**Satchel**:
All the Gear and Stamps the player has found. Things go into it, are put on and are stuck in Sockets anywhere, at any time, from the pause menu.
_Avoid_: Inventory, bag, stash

**Loot card**:
The card that shows for a moment what the player just gained: a **Stamp** with what it does, or a piece of **Gear** with its Stats and where to put it on.
_Avoid_: Toast, popup, notification

**Reveal**:
The full screen that shows a legendary piece of **Gear**, such as the one an Act ends with, as it is gained. The player can put it on right there.
_Avoid_: Loot card (the small one), cutscene

**Rarity**:
How rare a **Stamp** or a piece of **Gear** is: common, rare, epic or legendary. A Stamp's is its grade. A piece's is rolled as it drops, and says how many **Prefixes** and **Suffixes** it has; a legendary one has a power too. It shows as a colour, and as a **Beam** over a Drop that is rare or better.
_Avoid_: Quality, tier, grade (that is a Stamp's stars)

**Stat**:
One of eight numbers of the player's Character that worn Gear raises: damage, critical chance, critical damage, cooldown, health, armour, speed and health per kill. A Character level raises none.
_Avoid_: Attribute, property, number (that is a Skill's)

**Prefix**:
A word before a piece of Gear's name that raises one Stat, such as Sharp for damage. A prefix helps the fox hit.
_Avoid_: Affix (the code's word for both), enchantment

**Suffix**:
Words after a piece of Gear's name that raise one Stat, such as "of Roots" for health. A suffix helps the fox last.
_Avoid_: Affix (the code's word for both), enchantment

**Armour**:
The Stat that takes a share off the Damage of every Hit on the player's Character.
_Avoid_: Defence, resistance

**Gold**:
Coins the player finds and keeps. Enemies and Chests leave them on the ground, and they fly to the fox once it is near. It buys nothing yet.
_Avoid_: Money, coins (alone), currency, Drop (that is a Stamp or Gear)

**Gear Socket**:
A place on a piece of Gear for one **Stamp**. The Stamp works while the piece is worn, and comes out again for free. About one in ten of the pieces found has one, and every legendary one. It shows as a small stamp's outline wherever the piece does.
_Avoid_: Socket (alone, where a Skill tree's Socket could be meant), slot, hole

**Stamp**:
A postage stamp the player finds and puts in a Gear Socket. Its kind says what it changes about how the Skills behave, such as a Needle stamp that lets them pierce, and it does that for every Skill. It never raises a plain Stat. Its **grade**, one to three stars, says how much.
_Avoid_: Gem, rune, jewel, Support (that changes one Skill), Confirmation stamp (that is ink on the Gear screen)

**Press**:
To make three loose Stamps of the same kind and grade into one of the next grade.
_Avoid_: Craft, merge, upgrade

**Headwear**:
Gear worn above the face. The fox can go bareheaded. Its postal cap is removable.

**Back**:
Where Gear replaces the fox's tail. The cape and satchel stay with the fox.

**Appearance**:
What the fox wears for the play session: its Headwear, casting paw and Back, each Gear or the natural part, and how its Joins are shown, Distinct or Exaggerated. Every view of the fox shows the same Appearance.
_Avoid_: Outfit, loadout, skin

**Join**:
Where a piece of Gear meets the fox. A Join shows torn paper fibres and a close shadow, with handmade repairs when Exaggerated. A bare head and the natural paw and tail have no Join.
_Avoid_: Seam, socket, attachment point

**Sticker**:
A piece of UI drawn as a die-cut sticker. A printed face, an ink line and a paper Cut edge surround text or an icon. In Briar Post the pieces look like stamps, seals and labels. Text and icons stay steady.
_Avoid_: Card, panel (alone), badge, chip

**Hatching**:
Slanted ink marks used to shade paper, including empty Skill slots and the ground under a Drop.
_Avoid_: Shading (alone), shadow, texture

**Blob shadow**:
The soft dark ellipse on the ground beneath a Standee that grounds it in the world.
_Avoid_: Drop shadow, shadow decal

**Ally**:
A Character of the player's Faction that fights along with the player's Character by itself for a while, such as the living carrot Sprout grows. It goes for the nearest Enemy in sight and stays on that one until it is dead, or walks with the Character when there is none. Its Health runs out over its Lifetime. Its kills count as the player's.
_Avoid_: Minion, summon, pet, companion

**Lifetime**:
How long an Ally lives when nothing hits it. It loses all of its Health over that time, so its Health bar is also the time it has left.
_Avoid_: Duration, timer

**Draw radius**:
How near an Ally an Enemy that has noticed someone goes for the Ally first, even with the player's Character nearer. 0 without Sprout's Node for it.
_Avoid_: Taunt, threat, aggro radius

**Sprout**:
The Carrotmancer's Skill that grows an Ally out of the ground, one at a time, or two with a Node for it. One that spends a Super carrot grows a bigger one, which slams everyone around it. With Nodes for it, it throws carrots instead, or bursts as it dies.
_Avoid_: Conjure, summon

**Enemy**:
A Character of the Enemies' Faction, hostile to the player. Every Enemy is of an Enemy kind, such as the zombie. Later Enemies also come in rarities.
_Avoid_: Monster, mob, creep

**Enemy kind**:
A sort of Enemy, such as the zombie: how it looks, how fast it walks, how much Health it has, its Skills and how it behaves. Every Enemy of a kind starts out the same.
_Avoid_: Enemy type, monster type, archetype, variant

**Boss**:
The one Enemy at the end of an **Act**, of an Enemy kind of its own, such as the Undelivered: big, never staggered, with its Health on the **Boss bar**.
_Avoid_: Elite, champion, miniboss

**Villager**:
A Standee the player can talk to, such as the bunny. It has no Faction, so it is not a Character: it has no Health, Hurtbox or Skills, and nothing hits it. Pressing the main slot within reach of it starts its Conversation.
_Avoid_: NPC, friendly, neutral, townsfolk

**Conversation**:
One talk between the player and a Villager, from its first Line to its last, shown on a paper ribbon along the bottom of the screen with the fox's Portrait on the left and the Villager's on the right. The game stops while it shows. It is the same every time, a straight list of Lines with no choices.
_Avoid_: Dialog, dialogue, chat, cutscene

**Line**:
What one speaker says in one ribbon of a Conversation, with the Expression each Portrait shows meanwhile. It types out letter by letter; a press shows it whole, the next press the next Line.
_Avoid_: Message, text box, page

**Portrait**:
The cut-out head of the fox or of a Villager, beside the ribbon of a Conversation, in one of its Expressions.
_Avoid_: Avatar, bust, face (alone), headshot

**Expression**:
One of a Portrait's six faces: neutral, smirk, angry, surprised, worried or laughing.
_Avoid_: Emotion, mood, emote

**Faction**:
The side a Character fights on: the player's or the Enemies'. Characters of different Factions are hostile, so their Skills hit each other.
_Avoid_: Team, allegiance, alignment, side

**Aggro**:
The state of an Enemy that has noticed the player's Character or its Ally and chases them. It goes for whichever of the two is nearer. Once an Enemy is aggroed, it stays aggroed.
_Avoid_: Alert, agitated, hostile

**Aggro radius**:
The distance from an Enemy within which the player's Character or its Ally draws its Aggro.
_Avoid_: Detection range, sight radius

**Chase**:
A Character walking along the navmesh to a target picked by something else, standing once within reach and walking again once the target moves out of it. An aggroed Enemy chases the player's Character or its Ally, and an Ally chases an Enemy or its Character.
_Avoid_: Pathfinding, pursuit

**Level**:
One place the player plays through, with its own ground, walls, props, light and Enemies. The player's Character, the camera and the HUD are not part of a Level: they carry over from one Level to the next. A Character's level is always said in full, Character level; Level alone is a place.
_Avoid_: Map, stage, zone, scene

**Dungeon**:
A **Level** the game lays out by itself from a **Seed**: rooms joined by corridors, with an **Entrance** and an **Exit**. Its Exit leads to the Boss arena on a map, or to a fresh Dungeon in the standalone mode.
_Avoid_: Floor (a floor is a tile), run, generated map, procedural level

**Act**:
A chapter of the game: hand-built **Levels** played in a fixed order, the last one holding a **Boss**.
_Avoid_: Chapter, campaign, world, run

**Depot**:
The safe **Level** after Act I. Talk to the postmaster, trade, use the Workbench or choose where to go next.

**Workbench**:
The place in the Depot to upgrade Gear, salvage a Spare, move a Socket, use Stamps and craft a Boss power.
Each upgrade adds a rank to one piece. Each of its three ranks can be changed separately.

**Scrap** (material):
What salvaging a Spare gives the player. Spent with Gold on Gear upgrades. The Enemy of the same name is a Character.

**Boss power**:
Shell or Echo, learned by defeating an Act Boss and crafted once at the Workbench. Only one can be active at a time.

**Map device**:
Where the player opens a destination after Act III. Each attempt leads through one Dungeon to its Boss.
Clearing Ferry Basin and Signal Tower opens Floodgate. The map HUD still shows the layout of a Dungeon.

**Seal**:
An optional change to the Boss and clear reward of a map. Express and Fragile cost Gold. A plain map is free.

**Overprint**:
A single-use Floodgate map earned by clearing Floodgate. It replaces the Seal and awards a Clover stamp.

**Registered Enemy**:
An Enemy in a map Dungeon that is bigger and tougher than its kind, with red wax at its feet. One keeps the Exit closed until it dies.

**Seed**:
The number a **Dungeon** is laid out from. The same Seed always lays out the same Dungeon. The pause menu's More page shows it.
_Avoid_: Map code, dungeon id

**Entrance**:
Where the player's **Character** starts in a **Level**.
_Avoid_: Spawn point, start, start marker

**Exit**:
The place in a **Dungeon** or a **Level** of an **Act** the player is trying to reach.
_Avoid_: Goal, end, portal, finish

**Ribbon**:
The airmail ribbon across the **Exit** of a **Level** of an **Act**. It tears once every Enemy in the Level is dead, and the Exit is open. In a map Dungeon it tears once the Registered Enemy in its room is dead. A Conversation's paper ribbon is a different thing, and is always called the Conversation's.
_Avoid_: Gate, door, barrier, lock

**Pack**:
**Enemies** placed together in a **Dungeon** as one cluster. Each Enemy of a Pack still takes **Aggro** on its own.
_Avoid_: Group, cluster, squad, mob, spawn

**Controls**:
How the player tells their Character what to do: where to walk, where to aim and which Skill slot to activate, by keys and mouse, a controller or touch.
_Avoid_: Input, player input, input handler

**Touch stick**:
The on-screen stick a thumb drags to move the player. It appears where the thumb lands on the left half of the screen and acts like the controller's left stick.
_Avoid_: Virtual joystick, thumbstick, d-pad

**Facing**:
The direction on the ground a Character points, at any angle. The player's Facing follows the mouse cursor once the mouse moves, and otherwise the stick, keeping its last direction when the stick is let go.
_Avoid_: Heading, orientation

**Skill**:
Something a Character activates, such as Fireball or Attack; the player activates theirs from Skill slots. The Character has its Skills; the Skill bar is only where the player's are slotted.
_Avoid_: Ability, spell, action, power

**Activate**:
To set a Skill off: it checks its Cooldown, makes a Snapshot, pays the Snapshot's Health cost, starts the Snapshot's Cooldown and does what it does. One such time is an activation.
_Avoid_: Use, cast, invoke, trigger (that is a Trigger's: a Skill set off by another event would be a Trigger that activates it)

**Skill tag**:
A word on a Skill that says what kind of Skill it is, such as Spell, Projectile or Fire. Some Skill tags imply others: a Fire Skill is also Elemental.
_Avoid_: Keyword, category, skill type

**Pierce**:
A number of a Skill that has a projectile: how many Enemies its projectile passes through, each taking its Hit with its full Damage, before it stops at the next one its Hit lands on. 0 unless Modifiers change it, rounded down and never below 0. An Enemy it touches without its Hit landing, such as one killed a moment before, doesn't count. It never passes through a wall, and still ends at its Range. A projectile that can both pierce and chain spends its Pierce first.
_Avoid_: Penetrate, pass-through

**Movement**:
A Skill tag for a Skill that moves its own Character. A movement Skill, such as Burrow, controls the pose of the Standee during activation and puts its Character on a Landing spot.
_Avoid_: Mobility, dash, traversal skill

**Landing spot**:
Where a movement Skill puts its Character: at the spot it is aimed at, within its Range. If that is inside something that blocks walking, the Character lands on whichever side of it is nearer, or before it if there is no floor past it. If it would overlap an Enemy, it lands at the nearest free spot short of it. A Landing spot is always on floor the Character could walk on.
_Avoid_: Destination, target point, landing (alone)

**Underground**:
The state of a Character that a Skill has taken into the ground, as Burrow does, from digging in until it has popped up. Nothing can hit it or notice it, and it neither walks nor activates a Skill. An Enemy that chased it goes for its Ally, or with none stops and looks around until shortly after it is up. An Ally is Underground as it grows.
_Avoid_: Burrowed, hidden, invisible, invulnerable, stealth

**Damaging**:
A Skill tag for a Skill whose activation lands its Hit itself, such as the Attack and Fireball, not only through a Burst. Supports that act where a Hit lands, such as one that bursts on a kill, filter by it.
_Avoid_: Offensive, harmful, attack (the Attack is a Skill)

**Modifier**:
A change that a game system, such as gear, a Support or a Node, makes to Skills. It picks the Skills it applies to by their Skill tags, or applies to every Skill. A Support's or a Node's own Modifier changes only its own Skill. A Modifier can also be given to a Character for a while, as a Timed Modifier, and can carry Triggers.
_Avoid_: Mod, affix, stat

**Timed Modifier**:
A Modifier a Character is given for a while, by a Trigger, such as after one of its Skills activates or after its Hit kills a Character. Every activation of the Character's Skills made meanwhile is made with it, by its filter, and once its time is up it is gone. How long it lasts is its own, not a number Modifiers change; given again while it lasts, its time starts over. Its time stops while the game does, and death ends it. A Skill already in flight keeps its Snapshot, so it never counts there.
_Avoid_: Buff, aura, effect, status

**Socket**:
A Node of a Skill tree that, once it holds its one point, holds one Support or is empty. Empty, it still counts as invested for the Connections out of it, and changing its Support leaves its point where it is. Where it sits decides only what it costs to reach.
_Avoid_: Slot (that is the Skill slot), link, gem socket

**Support**:
A Modifier the player owns and puts in a Socket. It fits a Skill whose tags, with the Nodes of that Skill that hold points, match its filter, and then changes only that Skill. A Skill holds one copy of a Support; other copies can sit on other Skills.
_Avoid_: Gem, rune, augment, mod

**Collection**:
The Supports the player owns that sit in no Socket, one entry per copy. Socketing a copy takes it out; unsocketing it puts it back. Nothing in play adds one yet.
_Avoid_: Inventory, stash, bag

**Build**:
What the player has made of their Character's Skills: the Rank of each Node of each Skill tree and the Supports in its Sockets, with the Collection. The Character level, the Experience and what sits in each Skill slot are not part of it.
_Avoid_: Loadout, spec, progression, setup

**Skill tree**:
The Nodes of one Skill and the Connections between them, written for that Skill and starting at the Skill itself. Every Skill tree takes its points from the same pool, the player's, so a point in one is a point less for the others. Paths through it do not exclude each other. It is kept in a file of its own, set on its Skill, and drawn in the editor's Skill tree tab.
_Avoid_: Talent tree, passive tree, Fork

**Node**:
A place in a Skill tree that takes points, from none up to its own highest Rank. Each point adds to its effect: a Modifier for its own Skill, a Synergy, or both, written for that point. It is **open**, and can take a point, when one Connection into it is met. A Socket is a Node too.
_Avoid_: Talent, perk, upgrade, Branch

**Travel node**:
A small Node between the big ones of a Skill tree, never on the way to the first: a tree opens with a choice between two big ones. Each point gives a minor bonus to one number of its Skill, such as 5% reduced Cooldown, and one point opens the way on. Two can stand side by side as a choice of way: either opens the next Node. The Skill page draws it smaller, with its bonus under it in place of its title.
_Avoid_: Minor node, filler, passive, stat node

**Rank**:
How many points a Node holds. A point is **invested** in an open Node, anywhere, and can be **taken back**: every Node no longer open then loses its points too, all the way down, and each point returns to the player's points left, for any Skill.
_Avoid_: Level (that is a place), Skill level, tier, stack

**Connection**:
The line from a Skill, or from one of its Nodes, to a Node, with the number of points the Node it comes from must hold: one unless written otherwise. One from the Skill itself is always met.
_Avoid_: Link, edge, path, requirement

**Character level**:
How far the player's Character has grown, from 1 up, with no highest. Enough Experience raises it by one, and each Character level gained gives the player one point, to invest in the Skill tree of any of their Skills. Nothing else gives points.
_Avoid_: Level (alone), experience level, XP level

**Character card**:
The left side of the pause menu: the player's Standee itself, in 3D, in its current Appearance, standing in the courtyard, and under it the Level badge and the Experience toward the next Character level with five pips.
_Avoid_: Character panel, stats card, profile

**Experience**:
What the player earns for each Character their Hits kill, toward the next Character level. What is past the next one counts toward the one after.
_Avoid_: XP, exp, souls

**Experience bar**:
The bar under the player's Health in the HUD that shows the Experience gained toward the next Character level.
_Avoid_: XP bar, progress bar

**Level badge**:
The round Sticker that shows the player's Character level, in the HUD beside the Health and on the pause menu's Character card.
_Avoid_: Level icon, rank badge, LV

**Drop**:
A Stamp or a piece of Gear lying on the ground, where an Enemy the player killed stood or beside a **Chest** they opened. The nearest one shows its name once the player's Character is near it, and the **Pick-up button** then puts it in the Satchel, inside a Dungeon too. What still lies in a Level when the player leaves it comes along, whichever way they leave and also when it restarts.
_Avoid_: Loot, pickup, item (alone), reward

**Beam**:
The light that stands over a rare, epic or legendary **Drop**, in the colour of its **Rarity** and taller the rarer it is, so the player sees it from afar.
_Avoid_: Pillar, glow, ray (a legendary one has those round its foot)

**Pick-up button**:
The round button between the main Skill slot and the small ones, there only while a **Drop** is near enough to pick up. A press takes the Drop that shows its name. F and the right trigger do the same.
_Avoid_: Interact button, use button, loot button

**Drop table**:
What an Enemy or a Chest can leave, rolled in steps: whether something drops, whether it is Gear or a Stamp, its **Rarity**, and which one. A table may name its own **pool** of pieces, list what it always drops, and says how much Gold it leaves. Every ordinary Enemy shares one. After 25 ordinary kills without a Drop, the next always leaves one.
_Avoid_: Loot table, drop list

**Drop level**:
How hard a Level counts for its Drops: the higher it is, the likelier a rare or an epic one.
_Avoid_: Item level, area level

**Chest**:
A red trunk in a Level that opens as the player's Character walks up to it, and leaves what its Drop table rolls. In an Act it opens once, even if the Level restarts.
_Avoid_: Crate, box

**Postbox**:
The red postbox near the **Entrance** of each **Level** of an **Act**, and the one in the **Depot**. In an Act the player comes back beside it after dying. It does nothing else: Skills and Gear change anywhere.
_Avoid_: Checkpoint (that is a Character level), save point, shrine, waypoint

**Synergy**:
A Node's Modifier that applies by its filter to every Skill of the Character, its own Skill included, while that Node holds the point it is written for and its Skill sits in a Skill slot.
_Avoid_: Link, aura, combo

**Tag pass**:
The first step of making a Snapshot: Modifiers that add, replace or remove Skill tags apply round after round, each once, so every other Modifier is judged on the final tags. A removed tag can't come back in the same activation.
_Avoid_: Tag resolution, tag phase

**Damage**:
How much Health a Skill's Hit takes away. A number of the Skill that Modifiers change, separate from its Damage type.
_Avoid_: Power, attack value

**Damage type**:
What kind of damage a Hit deals, such as fire. It is separate from the Skill's Skill tags: a Fire Skill can deal frost damage, and a tag never sets the damage.
_Avoid_: Element, damage tag

**Increased**:
A Modifier's percentage that is added to every other increased or reduced percentage on the same number, before they change it together.
_Avoid_: Additive, bonus

**More**:
A Modifier's percentage that changes a number on its own, after every Increased percentage. Less is its negative.
_Avoid_: Multiplicative, compound

**Weapon**:
The item a Character fights with, such as a sword or a bow. Using it is the Attack.
_Avoid_: Gear, equipment

**Attack**:
The Skill that uses the equipped Weapon: a sword swings, a bow shoots. The player always has it and can always slot it.
_Avoid_: Basic attack, auto-attack, default attack

**Skill slot**:
A place on the Skill bar that holds one Skill or is empty, with its own button. Pressing the slot activates the Skill in it; an empty slot does nothing. The same Skill may sit in several slots.
_Avoid_: Hotbar, action slot, button

**Skill bar**:
The player's five Skill slots: the main slot, and four smaller ones fanned around it. The small ones are Slot 2 to Slot 5, in fan order from the lowest up; the main slot is slot 1 where a number is needed.
_Avoid_: Hotbar, action bar, loadout

**Main slot**:
The large Skill slot of the Skill bar, under the right thumb. It works the same as the others.
_Avoid_: Primary slot, attack button

**Skill bar view**:
The Menu screen, opened from the pause menu, where the player changes what is in each Skill slot: the five slots in a row, and under them the Skill drawer, always open for the chosen slot. It opens with the main slot chosen.
_Avoid_: Loadout screen, edit mode, Skill menu

**Skill drawer**:
The Skill tiles under the slots in the Skill bar view, in rows of five with two rows in view, scrolling a row at a time to follow focus, open for the chosen slot, to pick what goes in it. Its page button, at the top right of the screen, opens the Skill page of the Skill whose tile has focus.
_Avoid_: Skill picker, spellbook, inventory

**Skill tile**:
One Skill in the Skill drawer, a rectangle with the Skill's colour disc, its title and how many points it holds out of what its Skill tree takes in all, which puts it in the chosen slot. The Empty tile empties the slot instead. The tile of what is already in the slot is ivory and marked "IN SLOT"._Avoid_: Skill card, Skill icon, cell

**Skill colour**:
The one colour a Skill owns, such as blue for the Attack. The colour appears on its Skill slot's face, its Skill tile's disc, its Cooldown wedge, and on its Skill page the Nodes that hold points and the Connections between them.
_Avoid_: Element colour, Skill tint, theme colour

**Preview**:
A short, silent film of a Skill played with one of its Nodes, looping at the top of that Node's panel on the Skill page, so the player can watch what the Node does before a point goes in. It shows the Skill first without the Node and then with it, from where the Node's icon stands in the film's corner. It is filmed in the real game from a written plan, so it can be filmed again. Meant for Nodes that change what a Skill does, not for one that only changes a number, as a Travel node does. A Skill has a Preview of its own too, on its card in the Learn screen, which shows only the Skill.
_Avoid_: Demo, example, trailer, clip

**Skill page**:
The screen for one of the player's Skills, opened from the Skill drawer, where the player invests points in its Skill tree and puts Supports in its Sockets. It draws the Skill tree as a map the player drags, with a Socket square and every other Node round, and shows the Character level, the Experience and the player's points left above it. Pressing a Node moves it to the left and opens its panel on the right: its name, what it does, its Rank, and Invest and a smaller Take back, each while it applies, or for a Socket its Support. Pressing a Node changes nothing by itself. A refused change says why.
_Avoid_: Skill screen, Skill menu, talent screen

**Socket picker**:
The list of Supports that opens inside a Socket's panel on the Skill page, one row per Support the player owns: its icon, its title and what it does, with the one in the Socket marked and one that does not fit saying why. Choosing a row puts its Support in the Socket. The Empty row comes first: choosing it takes the Support out and leaves the Socket its point.
_Avoid_: Tray, Collection (that is the Supports in no Socket), inventory

**Read-out line**:
The plate along the bottom of the Skill page while it has something to say: why a change was refused, and what a change cleared or took out. What a Node or Socket is, its panel says.
_Avoid_: Tooltip, status bar, caption

**System button**:
A square Sticker for a game control such as Pause, Map or Back. Its shape distinguishes it from a Skill slot.
_Avoid_: Nav button, menu button, corner button

**Menu screen**:
A screen that fills the whole game screen while the game is paused, on dotted paper with an airmail stripe, with a title and, below the first, a Back button: the pause menu, the Gear screen, the More page, the Skill bar view and the Skill page.
_Avoid_: Overlay, popup, panel, modal

**Title screen**:
What the game opens on: its name over a painting, and the buttons that start it.
_Avoid_: Main menu, start screen, home

**Save**:
What one player keeps between sessions: their Character level, points, Skills, Supports and Skill bar, and their Act, cleared destinations and Overprints. The game writes it by itself; there is one.
_Avoid_: Slot, profile, checkpoint

**Banner**:
A few words on a paper plate at the top of the screen for a moment, over the game, which goes on.
_Avoid_: Toast, notification, popup

**Level up**:
The moment the player gains a **Character level**, shown over the game, which goes on: a paper rosette with the new Character level at the top of the screen, paper scraps bursting from the fox, and how many points it gave, which fly to the **Points badge**. At a **Checkpoint** a Skill to learn flies to the **Learn button** too.
_Avoid_: Ding, toast, popup

**Checkpoint**:
A **Character level** at which the player learns a Skill, one of their choice among those open. Each Checkpoint opens Skills of its own, and what the player passes over stays open. The first opens only Burrow.
_Avoid_: Unlock, milestone, tier, skill gate

**Learn button**:
The button under the player's Health at the top left, there while a Skill waits to be learned. It opens the **Learn screen**.
_Avoid_: Unlock button, notification

**Learn screen**:
The Menu screen where the player learns a Skill: a card for each Skill of every **Checkpoint**, then the five Skill slots to put the chosen one in.
_Avoid_: Skill shop, unlock screen, Skill picker

**Tip**:
The next thing to try, taught in one line on a paper plate at the top of the screen while the game runs, and by arrows on what to press: the Learn button, or the Pause button first and then in the pause menu. It never stops the game, goes once its thing was done, and a tap skips it.
_Avoid_: Tutorial (for one of them), hint, quest, popup

**Class screen**:
Where the player picks a **Class** before an **Act**: a stand for each, the empty ones for Classes still to come.
_Avoid_: Character select, hero picker

**Postal tag**:
One of the three paper tags on the pause menu, in order Gear, Skill bar and More, each tied by a short cord through its punched eyelet to the binding beside the Character card. Pressing one opens its Menu screen. "More" here is the tag's word, not the Modifier's More.
_Avoid_: Tile, menu item, row, More (alone, for the tag)

**Controller hint**:
A controller button's glyph followed by its word, such as a green A and "Select", in a row at the bottom right of a Menu screen, or in the HUD in place of a button a controller doesn't press. Shown only while a controller is in use.
_Avoid_: Button prompt, prompt bar, tooltip

**Device in use**:
Whether the player is on a controller or on touch, from the last input that says which: a controller button, or a stick pushed past half way, means a controller; a touch or a click means touch. A key press changes nothing, so keyboard and mouse play counts as touch.
_Avoid_: Input mode, input method, platform

**Button badge**:
The small badge on a Skill slot that names the controller button which activates it. Shown only while a controller is in use.
_Avoid_: Glyph, key label, Controller hint (that is a hint on its own, with a word)

**Points badge**:
The small gold badge with how many points the player has left to invest: the number alone on the HUD's Level badge, and "2 POINTS" on the pause menu's Skill bar Postal tag. A **Level up** ends in it.
_Avoid_: Notification dot, counter, alert

**Cooldown**:
How long after an activation starts before a Skill can be activated again, from any slot it sits in. Every Skill has one, and it is the one limit on how often a Skill is activated that every Skill has; a Health cost can limit it too. Modifiers such as attack speed change it, down to a shortest Cooldown that is the same for every Skill.
Carrot Throw accepts one press in the last 0.15 seconds of its Cooldown. It still waits for the Cooldown to end.
_Avoid_: Recharge, refresh, timer, global cooldown, use time

**Health cost**:
How much Health one activation of a Skill takes from the Character that activates it. A number of every Skill, 0 unless Modifiers or the Skill change it, read from the activation's Snapshot. An activation whose Health cost is not below the Health left is refused, so a cost never kills. It is plain Health loss, not a Hit: nothing staggers, bursts or shows Hit feedback.
_Avoid_: Life cost, blood cost, price

**Path width**:
How far to each side of the path it tunnels, and around its two holes, Burrow's Hit reaches. A number of Burrow, 0 until its Node for it holds its point: then nobody is hit. A Hurtbox is within it when any part of it is, and in sight of the path.
_Avoid_: Trail, tunnel width, Range (Range is how far Burrow goes)

**Snapshot**:
A Skill with every Modifier that applied when it was activated, fixed from that moment for everything the activation causes, such as a projectile in flight, even after its Skill and Character are gone, or a burn left on an Enemy.
_Avoid_: Activation, cast, invocation, instance

**Range**:
How far a Skill reaches from the centre of the Character that has it: the length of a swing, how far a projectile's front gets, or how far a movement Skill moves its Character. A Hurtbox is within Range when any part of it is. A projectile that chains reaches its Range again from where it chained.
_Avoid_: Reach, distance, radius

**Projectile speed**:
How fast a Skill's projectile flies, such as Fireball's ball. A number of the Skill that Modifiers change, named the same on every Skill that has a projectile, so one Modifier can speed them all. At 0 the projectile doesn't fly: it ends where it starts.
_Avoid_: Speed, ball speed, velocity

**Projectile size**:
How big a Skill's projectile is, in look and in how near a Character it must pass to touch it. A number of the Skill, named the same on every Skill that has a projectile: 1 unless Modifiers change it. Walls and props stop a big one no sooner than an ordinary one.
_Avoid_: Scale, radius, area

**Projectile count**:
How many projectiles one activation of a Skill sends out, such as Fireball's balls: one unless Modifiers change it, rounded down and never below 1. A number of the Skill, named the same on every Skill that has a projectile. Every projectile of an activation carries its one Hit, with its full Damage, and they fan out around the Aim a fixed angle apart, never past a full circle.
_Avoid_: Multishot, extra projectiles, ball count

**Chain**:
A number of a Skill that has a projectile: how many times its projectile flies on to another Enemy after its Hit lands, rounded down and never below 0. It turns toward the Enemy nearest the one it just hit that its Hit hasn't landed on, in sight and within its Range of where it is, and flies straight at where that Enemy stood. With none, it ends even with chains left. A Hurtbox it touches without its Hit landing doesn't count. Pierce is spent before Chain.
_Avoid_: Bounce (a bounce is off a wall), jump, ricochet, arc

**Burst**:
One Hit landed at once on every hostile Hurtbox within a Burst radius of a point, pushing each away from it, shown as a paper ring on the ground. It is the activation's own Hit, landed again. A Skill bursts where its Triggers say: where its projectile ends, where its Hit kills a Character, or where Burrow pops up and at each Left-behind carrot that sets off; once at one place, however many Triggers say so. It reaches only what is in sight of its point. A projectile's Burst skips what that projectile's Hit already landed on, and a Burst's kills don't burst. A Left-behind carrot that another one's Burst reaches does burst, a moment later.
_Avoid_: Explosion, nova, area of effect, AoE, blast

**Trigger**:
A "when this happens, do that" a Modifier carries. When (its moment): a Skill activates, its Hit kills a Character, its projectile ends, its Character pops up out of the ground (Burrow's), or a Left-behind carrot is set off. Do: burst there, give a Timed Modifier to the Character that activated, or, where a projectile ends, leave something on the ground behind the last Character it hit, such as a Left-behind carrot. Leaving something can be left to chance. At those last two it only bursts. It fires from the activation's Snapshot, for the Modifiers that applied, so a Support's Trigger fires only for its own Skill, and a projectile in flight still fires it after the Support is taken out. Nothing a Burst sets off bursts, but for a Left-behind carrot. An activation Trigger doesn't burst.
_Avoid_: Proc, on-hit, event, hook

**Burst radius**:
How far a Skill's Burst reaches from its point. A number of every Skill, so one Modifier widens every Burst. A Hurtbox is within it when any part of it is.
_Avoid_: Radius (alone), area, AoE size, Range (Range is how far a Skill reaches from its Character)

**Sweep**:
The angle a melee swing covers, centred on Facing.
_Avoid_: Arc, cone, angle

**Hit**:
What one activation of a Skill does to each Hurtbox it reaches. It carries the activation's Snapshot and the Character that dealt it, and lands unchanged on every Hurtbox the activation reaches, but for a **Critical Hit**: each Character hit works out what it does to them. A projectile carries its Hit and lands it itself, even after the Skill and the Character that dealt it are gone. Every projectile of an activation carries the same Hit. A Burst lands it again on what it reaches.
_Avoid_: Strike, damage event, attack (the Attack is a Skill)

**Critical Hit**:
A Hit of the player's Character that by luck does more Damage, by default half as much again. Each Character a Hit lands on has its own chance. Its number shows big.
_Avoid_: Crit

**Hit feedback**:
How the game shows the moment a Hit lands. The Standee rocks on its foot. When the Hit deals Damage the print also flashes and sheds paper scraps. For an Enemy, the world freezes for an instant and the screen shakes. A projectile's Hit doesn't freeze the world, so a ball flying on through Enemies doesn't stutter, and a Hit on the player shows only on the player's Standee, so the game keeps running however many Enemies hit them. A Burst plays its own impact, as any landing does. It is the same for every Skill, except that the Hit of an activation that spent a Super carrot can show heavier: Carrot Throw's freezes the world a little longer, though it is a projectile's, shakes the screen more, and the golden carrot breaks to pieces. How far the Character hit is knocked back, and its Stagger, belong to the Skill.
_Avoid_: Juice, game feel, impact effects

**Sound**:
A short noise the game makes at one moment, such as a carrot thrown, a Hit on an Enemy or a Character level gained. It has up to three takes, played in turns so that a repeated Sound doesn't bore. A Hit's Sound is part of its Hit feedback; the player's own is different, so being hit is told apart from hitting. How loud Sounds are is one setting, on a slider in the pause menu.
_Avoid_: SFX, sound effect, audio

**Music**:
What plays on under the game: one theme, "The last round", played differently on the title screen, in the Levels, against the Boss and at the ending. It loops, and gives way slowly when the place changes. The Boss's starts when the Boss notices the player and ends as it dies. How loud Music and Air are is one setting, apart from the Sounds'.
_Avoid_: soundtrack, song, BGM

**Air**:
The quiet noise of the place itself, under the Music: wind in a paper hedge, a sheet turning over, card that creaks.
_Avoid_: ambience, background noise

**Floating number**:
The number that pops up over a Character for a moment: the Damage of a Hit on it, or, green and with a plus, the Health healing gave it back. It is the whole Hit, also when less Health was left, but only the healing really gained, so none at full Health. Hits that follow each other within 0.3 seconds add up in one number. The player's own Damage is red, and a Super carrot's Hit can stand out, bigger and gold. A Hit with no Damage and a Health cost show none.
_Avoid_: Damage number (Damage is a number of a Skill), popup, combat text

**Stagger**:
The short time after a Hit when a Character slides with the knockback and doesn't walk. Another Hit restarts it, but a Hit whose Stagger is 0 doesn't stagger at all. The player, for now, isn't staggered.
_Avoid_: Stun, hitstun, flinch

**Slowed**:
The state of a Character that walks at a part of its speed, such as on a Patch. Of several slows only the strongest counts. It doesn't change how fast its Skills are.
_Avoid_: Chilled, crippled, snared

**Wind-up**:
The time between an Enemy starting a Skill and activating it. The Enemy stands still, the Skill's Aim is fixed when the Wind-up starts, and the ground shows what the Skill will reach, so the player can step out of it. A Stagger ends the Wind-up with nothing activated. The bigger Ally has one too, a leap that lands its Skill, and shows nothing on the ground. The player's Skills have none.
_Avoid_: Telegraph, cast time, charge, anticipation, tell

**Recovery**:
The time after some Skills of an Enemy in which it stands helpless. It doesn't walk, start a Skill or guard. A **Boss** takes 70% more Damage during Recovery. The gold strip on its **Boss bar** shows the time left.
_Avoid_: Vulnerable phase, punish window, stun, cooldown

**Guard**:
What stops Hits that come from where a Character holds it, such as a lid in front. A stopped Hit does nothing, and a ball ends there. An Enemy's is down during its Wind-up and its Recovery.
_Avoid_: Shield, block, armour, parry

**Mini-boss**:
A Boss in the middle of an Act, at the end of a Level that goes on after it. It has the Boss bar as any Boss does.
_Avoid_: Elite, champion

**Health**:
How much more Damage a Character can take before it dies. Damage and Health costs lower it, and healing raises it up to its maximum. At 0 a Character dies, once: an Enemy is then gone, and the player is restored when their Level restarts.
_Avoid_: HP, hit points, life

**Health bar**:
The small strip over an Enemy's or an Ally's Standee that shows its Health, red for an Enemy and green for an Ally. It shows only while Health is below its maximum. The player's Character has none: the HUD shows the player's Health.
_Avoid_: Life bar, HP bar

**Boss bar**:
The strip at the bottom of the screen with a **Boss**'s name and Health, from when it notices the player until it dies. Marks show when its attacks change. If it takes extra Damage during Recovery, a gold strip shows the bonus and how long it lasts.
_Avoid_: Health bar (that is over a Standee), boss HUD

**Hurtbox**:
The part of a Character that Skills hit. A Character without one can't be hit.
_Avoid_: Hitbox, collider, hit area

**In sight**:
A Hurtbox is in sight of a point when nothing that blocks walking stands between them at body height: a wall or a tall prop blocks, a low one such as a table doesn't. A Burst reaches and a Chain turns to only what is in sight.
_Avoid_: Line of sight, LOS, visible, seen (Explored is the map's)

**Aim**:
Where an activation of a Skill is sent: a direction on the ground, and for a Skill that lands on a spot, also how far. The mouse cursor, a stick or a drag off the Skill slot sets it; otherwise Auto-aim does. A Skill activated around the player has none. What a Skill's Aim holds is its Aim mode's to say.
_Avoid_: Target, heading, direction

**Aim mode**:
How a Skill is aimed, shared by every Skill aimed the same way. It says what the Skill's Aim holds (nothing, a direction, or a spot), whether on touch the Skill waits for the thumb to lift so a drag off its slot can aim it, and whether holding its slot repeats it. A Skill that waits for the lift waits on a controller too: a quick press activates it as a tap does, and holding its button aims it with a stick until the button is let go of. There are four. Steer: the Skill, such as the Attack, goes off as the thumb lands, repeats while held, and a drag steers it. Line: a drag aims Fireball's direction and the lift activates it. Spot: a drag aims a spot and the lift activates the Skill there, as for Burrow. Around: the Skill goes off from the player with no Aim, along Facing for a Skill that goes somewhere; no Skill in the game uses it yet either.
_Avoid_: Targeting mode, aim type, cast mode

**Auto-aim**:
Aim chosen for the player: the nearest hostile Hurtbox within the Skill's Range and near Facing, or straight along Facing when there is none. A Throw considers only Hurtboxes in sight. A movement Skill goes its full Range along Facing. While turning back from a throw, Burrow follows the player's movement.
_Avoid_: Aim assist, lock-on, soft target

**Minimap**:
The small map of the **Dungeon** at the HUD's top right, drawn as the **Map overlay** is, centred on the player's **Character**, showing only what is within **Map reach**. It sits beside the Map button while touch is the **Device in use**, and in the corner on a controller, over the "BACK Map" **Controller hint**. It turns the same way as the camera, so up on the map is up on the screen.
_Avoid_: Radar, mini-map, map (alone)

**Map overlay**:
The large map of the **Dungeon**, drawn over play while the game keeps running, centred on the player's **Character**, showing every **Explored** cell and the **Enemies** within **Map reach**. It is see-through, and draws nothing in a clear zone around the Character, so the fight shows under it. The Map button, Tab or the controller's Back button turns it on and off, the Map button latched while it shows. While it shows, the **Minimap** doesn't.
_Avoid_: Map (alone), Map screen, big map, full map, world map

**Map reach**:
How far from the player's **Character** the **Minimap** draws the **Dungeon**, and how far cells become **Explored**.
_Avoid_: Map range, map radius, view distance (**Range** is a Skill's)

**Explored**:
A floor or wall cell of a **Dungeon** that has been within **Map reach** of the player's **Character**. The **Map overlay** draws only Explored cells.
_Avoid_: Discovered, revealed, seen, visited

**Fog of war**:
The part of a **Dungeon** that isn't **Explored**, or lies beyond **Map reach** on the **Minimap**. The Minimap fades out where it meets the Fog of war, sparing the room the **Character** is in; the **Map overlay** stops at it, drawing every Explored cell alike, see-through. A map draws a solid **Cut edge** only along walls, so a wall and the Fog of war never look alike.
_Avoid_: Fog (alone), shroud, darkness, unexplored area
