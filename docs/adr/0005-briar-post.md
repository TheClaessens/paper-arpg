# Briar Post

For this experiment we keep the fixed camera and two facing directions of [ADR 0001](0001-paper-standee-art-style.md). We change the default resolution, the way the Standees move and cast shadows, and the materials of the world.

## A rigid piece

Each Standee has a printed face, a cardboard backing and a slotted foot. They rock together. The foot lifts just enough to pivot around its rim. When a Character falls, the piece tips over and sinks. The Blob shadow stays on the ground, and the sun casts a directional shadow from the piece.

The Standee reads a pose from a sheet. The fox shows a gathered pose while aiming Fireball and changes to the release pose on activation. A tap goes straight to release. The Attack shows a satchel swing. A Hit interrupts either action with a flinch. Switching the print never delays the Skill. With a frame rate of zero, several frames are alternate prints. A hare keeps the one chosen by its starting position.

## A printed garden

The same tile meshes still give the Dungeon and sandbox their shape. The stone shader projects a continuous paving print and a leaf shadow across them. It lowers the visible tops of the walls while the collision shapes keep their heights. In the sandbox the old prop models remain hidden as source geometry for the navigation bake.

After the GridMap is populated, the garden places two batches of cutouts. One holds foliage and the other holds architecture. Each instance stores its crop in four texture coordinates. Full walls can carry windows. Low walls keep the player visible. The stairs reserve room for the arch and the postbox. Cell coordinates decide planting so generating the garden consumes no random draws.

## Legibility

The world starts at native resolution with four-sample antialiasing. The camera keeps its six-metre view height and has a shorter depth range to keep directional shadows sharp. The console command `set pixelated 1` restores the reduced resolution. The HUD stays sharp at either setting.

The cost is more pixels to shade and a shadow pass. Check frame time on the target device before treating this as a shipping default. All the replaceable prints and their provenance are listed in [standin_art](../../standin_art/README.md).
