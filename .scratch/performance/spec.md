# Performance: no freezes, and a cool phone

The first demo froze as a game started and when something appeared for the first time, and the phone grew
warm. This spec says what was measured, what causes it and the rules the game now keeps. The look does not
change: pictures from before and after were compared.

## Targets

- No frame longer than 100 ms once the title screen shows, and none longer than 34 ms while a Level goes on.
- A steady 60 frames a second on an iPhone, for as long as a session lasts, without the phone's thermal state
  leaving "nominal".
- Nothing is drawn on a screen where nothing changes.

## What it was

Measured on an iPhone 17 Pro and an M5 Pro Mac, on the first act and the Rounds.

| What | Before |
| --- | --- |
| Starting a game, phone | one frame of 885 to 920 ms |
| Starting a Round's Dungeon, phone | one frame of 183 to 616 ms |
| Loading the act, Mac | 1040 ms, nearly all of it decoding pictures |
| Pictures in memory | the whole act's, from its first Level on |
| Processor, phone | 57% of a core, over half of it drawing the map again each frame |
| Battery, phone | 17 to 26% an hour at 120 frames a second, 11% at 60 |

## What it is now

Measured on the same iPhone with the same script. "First run" is the first after an install, with every shader
cache cleared.

| Longest frame, or as named | Before | After |
| --- | --- | --- |
| Starting a game, first run | 3621 ms | 51 ms |
| Starting a game, later runs | 865 ms | 61 ms |
| The first Burrow and Sprout, first run | 503, 425 ms | 22, 23 ms |
| Changing to the next Level, first run | 25 to 450 ms | 24 to 67 ms |
| Starting a Round's Dungeon, first run | 476, 177, 185 ms | 85, 102, 100 ms |
| Opening the pause menu, first run | 74 ms | 99 ms |
| Graphics memory at the end of the script | 916 MB | 693 MB |
| Battery an hour: Dungeon, mill pond, pause menu | 26%, 18%, 19% | 10%, 10%, 6% |

The battery was measured before rule 9 was added. The 34 ms target isn't met as a Level changes: one frame of
up to about 100 ms is left there, for making the Level's nodes.

## Rules

1. What comes next is loaded on another thread while the player looks at what comes before it
   (`LoadAhead`): the title screen loads the Act and the Level the Save goes on in, each Level loads the
   next, the Depot loads the Dungeons its stairs lead to, a Round's Dungeon loads the next one and the Depot.
2. Leaving a screen before that is done waits on it, and not in one long frame. It stands still and takes no
   other press until the next one shows.
3. Only the Level the player is in, for a restart, and what may come next are held. A Level names the next by its file, so the first Level doesn't hold
   the rest of the Act.
4. The maps' floor and walls are drawn once for each cell the Character enters, and moved in between.
5. The painted art is stored in the graphics card's own format, so it needs no decoding. Except the wear maps
   (`standin_art/sprout/leaves.png`, `big_leaves.png`), whose pixels are numbers that must stay exact. New art
   is imported with Compress › Mode "VRAM Compressed" and High Quality on.
6. Under the pause menu, which hides it, the world isn't drawn. There, on the title screen and on the
   ending the screen is drawn only when something on it changes. The Standee in the pause menu's pictures stands
   still once its picture is drawn.
7. The phone draws 60 frames a second. The world moves in 60 physics steps a second, so at 120 every other
   frame showed the same world again. More than 60 only makes sense together with physics interpolation.
8. The iOS build brings its shaders ready made (`shader_baker/enabled`), so the phone doesn't compile them the
   first time something shows. The export then needs a window: `tools/deploy_ios.sh` runs Godot without
   `--headless`, which would leave them out without a word. It also needs Apple's Metal Toolchain on the Mac;
   without it only half the work is done ahead, and the script says so.

9. What loads ahead is also made ready by the graphics card ahead (`WarmUp`): each kind of material and mesh in
   those scenes comes into a small world out of sight once, on the title screen, on the ending and during the Level before.
   A shader that only a script names goes on the `also` list of `rendering/warm_up.tscn`.
10. The project's own 3D anti-aliasing setting is the same as that of the views that draw the world (4x).
   Godot makes the graphics card's programs ready for that setting; with another one it made the wrong ones.

## Edge cases

- **Setting out before the graphics card is ready**, in the first seconds after an install: the next screen's `WarmUp` goes on where the title's stopped, and what
  shows before its turn is waited for, as before.

- **Going back to the title and on again quickly:** a load can't be called off. One nothing wants any more
  finishes and is let go; wanted again, it is joined.
- **A Save that names a Level the game no longer has:** nothing is loaded for it, and the game starts the Act's
  first Level, as before.
- **The Console's `level` and `dungeon`:** not known ahead, so they load as they did, in one frame.
- **The Console over the game:** it pauses the game but doesn't hide it, so the world is still drawn.
