# Teleport

Status: done (merged with PR #43 on 2026-12-08)

README step 1, "Blink/Teleport Abilities". The first movement Skill, used to test traversal. Agreed in a grilling session on 2026-12-06. Sneak, the second movement Skill, gets its own session and branch after this one is merged.

## The rules

1. **Teleport puts the player on a Landing spot, instantly.** It is a Skill with the Skill tags **Movement** and **Spell**, Range 4.8 and Cooldown 0.5 s, both tuned in the editor (Range was 6 until the first playtest on mobile, 2026-12-06). Range Modifiers lengthen the teleport.
2. **It goes the whole Range along Facing, on every Controls scheme.** The player doesn't choose the distance. The direction is Facing as the glossary has it: the mouse cursor once the mouse moves, otherwise the right stick, otherwise the walking direction, keeping its last direction when let go. Standing still, it goes where the player last faced.
3. **Its Aim mode is Around** (`skills/aim_modes/around.tres`): it goes off on the press, and on touch as the thumb lands. No drag and no Auto-aim. `Player._aim_for()` already sends `facing * Range` for Around.
4. **The Landing spot** (see GLOSSARY.md) is worked out from the line: the player's position, plus Range along Facing.
   - If the end of the line falls inside something that blocks walking (a wall, a half wall or a prop: the `world` physics layer), measure that obstacle along the line, from where the line enters it to where it leaves. If the end is short of the middle, land just before it. At the middle or beyond, land just past it: on the first floor along the line past the obstacle, however steeply the line meets it.
   - "Floor the player could walk on" means on the navmesh, which keeps a body's width from every wall, so a Landing spot is never flush against a wall.
   - If there is no floor just past the middle (within `LandingSpot.LOOK_PAST`: the Dungeon's edge, or another wall straight behind), land before the obstacle instead.
   - If the end of the line isn't inside an obstacle but is off the floor beside one (within a body's width of a wall), land on the nearer floor: past the wall if the end is past it, before it otherwise. (Code review, 2026-12-06.)
   - If the end of the line is off the floor with no floor just ahead (the void past the Dungeon's edge, with or without a wall in between), the spot backs along the line to the floor's edge. The playtest of 2026-12-06 found a teleport over a wall into the void left the player outside the Level.
   - Enemies don't stop the line. If the Landing spot would overlap an Enemy's body, land at the nearest spot short of it, back along the line, that is clear of Enemies and on the floor.
   - Rooms that aren't Explored can be teleported into. Cells become Explored as usual once the player is there.
   - Later movement Skills share this rule, so it lives in one place both can call (see "Code").
5. **Everything else carries through unchanged.** The player's walking velocity stays as it was. The camera stays locked to the player, so it snaps along with them. Aggroed Enemies re-path to the new position, and Aggro works as it always does.
6. **No activation squash.** Every other activation squashes the Standee (`ACTIVATE_STRETCH`). Teleport doesn't: its hinge-flip replaces the squash.
7. **Teleport starts in Slot 2.** It is under the player's Skills, so it is also in the Skill drawer.

## The animation

Decoration only. It starts the moment the player is already on the Landing spot, nothing waits for it, and nothing about play changes while it runs. The design is the Paraframe board **Paper ARPG Teleport animation**, frame [Teleport animation study](https://paraframe.app/boards/01m96e22fbz1dfazvydb5nzkt8?frame=01m96gsbh8fhew1dced41j28y7). It is a guide for which parts play, when and for how long. It isn't a pixel target, because the game draws through a perspective camera and a pixelation pass.

| Part | Where | When | What |
|---|---|---|---|
| Pop-up | Landing spot | 0–120 ms | The Standee flips up from flat on the floor, hinged at its feet, to standing. It stays rigid, with no stretch or squash. |
| Ring | Landing spot | 0–200 ms | Kenney `circle_03`, flat on the floor, grows out from the feet and fades. |
| Scraps | Landing spot | 0–200 ms | Three small pieces of Kenney `dirt_02` kick out from the feet and fall. |
| Empty cut-out | Start spot | 0–300 ms | A copy of the player's cut-out, greyed and quieter than the landing, tips over flat and is gone. It lasts longer than the rest so it can be seen (playtest, 2026-12-06). |

- **Drawn like paper.** Every Kenney sprite is cut with alpha scissor (hard edges, no glow, no additive blend), in one flat warm cream (the aim marker's colour), with a white Cut edge about half as thick as the Standee's. Reuse `standee.gdshader`'s `tex`, `pad_px` and `cut_edge_px` uniforms for this rather than writing a new shader.
- **Numbers in the editor.** Sizes, colour, Cut edge width and the durations are exported numbers, tuned in the editor.
- **A new teleport cuts the old animation off.** Only possible if a Modifier brings the Cooldown under the animation's length: the old parts disappear and the new ones start.
- The empty cut-out is called that, in plain words, in code and comments. It has no glossary term.

## Assets

Kenney **Particle Pack** 1.1 (CC0), downloaded by the developer on 2026-12-06. Vendor `PNG (Transparent)/`, `License.txt` and `Preview.png` into `assets/kenney/kenney_particle-pack/`. Leave out `PNG (Black background)/` and `Unity samples/`. Only `circle_03` and `dirt_02` are used now; Fireball may use others later (see `.scratch/kenney-vfx/findings.md`).

## Code

- `skills/teleport/teleport.tscn` + `teleport.gd`: the Skill. `_activate()` works out the Landing spot, moves the Character there and plays the animation.
- **The Landing spot** is one static function that a later movement Skill can call too. It takes the start, the end of the line and the world it reads (physics space and navigation map), and returns the spot. It gets GUT tests in `tests/` for: open floor; the end short of a wall's middle; at or past the middle; past the middle with no floor beyond; the end overlapping an Enemy.
- `skills/skill_tag.gd`: add `MOVEMENT := &"Movement"` to the constants and to `ALL`.
- `characters/standee/standee.gd`: the hinge-flip pop-up, as a timed tween like `sink()`.
- `characters/player/player.gd`: skip `_standee.squash(ACTIVATE_STRETCH)` for Teleport. How it knows (a Skill setting, or the Movement tag) is settled when it is built.
- `skills/skill_bar.gd` only sets the main slot today. Add a way for the player's scene to start Teleport in Slot 2.
- `characters/player/player.tscn`: Teleport under Skills, in Slot 2.

## Out of scope

- Sneak.
- Fireball's Kenney VFX.
- Moving the camera smoothly. Revisit if the snap reads as jarring once the animation is in.
