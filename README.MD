Paper ARPG is a working title.

Engine: Godot
Reason: Lightweight, Open Source, Moddable with Plugins, Free

AI can assist with implementation and artwork. The developer must understand all shipped code.
Game design, world building and writing remain with the developer.
Keep the source and intended use of replaceable prints in [the art inventory](standin_art/README.md).

This project has 3 distinct goals:

- Create an ARPG that can be enjoyed on the go (iOS, Steam Deck, Nintendo Switch 2)
- Have deep and meaningful progression in builds, gear and content you can pursue
- Be easily extendible both vertically (harder bosses, higher level-cap) and horizontally (new classes, new weapons, new builds)

The prototype of this game should be a vertical slice of the early game content of the game.
It should prove the following concepts:

- Can the UI be tailor made to Controller and/or Touch controls as the main driver?
- Can the game be enjoyed in bite-size sessions, with each session offering some sort of possibility to progress in the game.
- Does the game feel snappy and well-made

The [Briar Post experiment](docs/adr/0005-briar-post.md) puts cardboard Standees in a ruined garden. Their prints change pose while the whole piece tips on a slotted foot. The maps and menus use the same postal stationery as the fox courier.

The [illustrated art guide](docs/art/ART_DIRECTION.md) pairs the original studies with Godot captures and has briefs for new Enemies and regions. The project skill [`$paper-art-director`](.agents/skills/paper-art-director/SKILL.md) uses the same references.

To play the fishing village, open [scenes/fishing_village.tscn](scenes/fishing_village.tscn) in Godot and press **F6**. Follow the pier up and right to the three hares. Take the stairs by the postbox to continue in a garden Dungeon. **F5** still starts the normal game.

In terms of prototype development, I think we should develop the game step-by-step

1. Movement
   - Movement Abilities
     - Basic Movement
     - Blink/Teleport Abilities
     - Leap Abilities
   - Movement Animations and feedback
2. Spawning Basic Enemies
   - Enemies have an aggro radius
   - Once in aggro, they will pathfind to the player
   - They will pathfind around obstacles, through corridors and might even have movement abilities of their own
3. Basic Combat
   - What will our combat system be?
   - Will we use telegraphed abilities (ie. Wild Star, League of Legends, ...)
   - How will it fit in the control scheme
   - A Fireball skill that can be aimed
   - A curse skill that must be targeted

At the end of these 3 steps we do a first playtest. The game will be very basic, but the controls should be validated. Only if they feel good, will we continue.
