# Sound

Status: first set, in review. The developer asked for "really high quality sound effects, not just beeps and boops"
on 24 December 2026, heard four sets for seven moments on a listening page, and picked Codex's.

## Settled by the developer

- Codex makes the Sounds. The README's rule against AI-generated sound is gone.
- Everything so far is mixed from CC0 recordings, with part of each Sound computed in code. No beeps.

## Claude's choices

- **The first set** covers a fight: every Skill's activation, Hits, being hurt, an Enemy's death, picking up a carrot,
  gaining a Super carrot, and a Character level. Later: walking, the Wind-up, menus, Conversations, places and music.
- **Which Hit sounds how:** a Hit has the Sound of its Hit feedback, once for a landing however many Enemies it hits.
  Hits that come quickly after each other (Carrot Rain, Burrow's path, the small Sprout) have the small knock.
- **The player hurt** sounds different from an Enemy hit. An Ally hurt is silent: the crowd is busy enough.
- **Repeats:** three takes of what is heard often, never the same one twice in a row, each a little higher, lower or
  softer. One Sound at most 4 times at once, and not again within 3 physics frames.
- **Loudness:** `set volume <0-100>` in the Console, 100 at every launch, as Settings aren't saved yet. A slider belongs
  to a Settings screen, which has no design yet. A limiter keeps many Sounds at once from distorting.
- **No direction:** a Sound is as loud wherever it happens, as the camera follows the player.
- A Sound plays out when the game pauses, and hitstop doesn't stop it.
- The iPhone's silent switch mutes the game, Godot's default.

## Edge cases

- An activation that is refused is silent.
- A Super carrot over the most the player can hold gives no Sound; the pickup still does.
- Burrow bursting as it pops up, and each carrot that sets off, sounds with or without an Enemy near. The Hit adds none.
- The giant carrot of Carrot Rain lands with the Sound of a Super carrot's Hit, and a Sprout that throws sounds as Carrot
  Throw does. Carrot Patch's roots, and the carrots that grow on it, have no Sound yet.
- Several Character levels at once sound once.

## Loot

`stamp` and `gear` as one is gained, `chest` as a chest opens, `stick` as a Stamp goes in a Socket or three are pressed,
`reveal` as the Reveal of the special piece shows. Several Stamps at once each sound.

## How it fits the code

`Sounds` (`autoloads/sounds.gd`) plays; whoever has the moment exports the Sound: `HitFeedback`, `Skill`, `Burrow`,
`Rain`, `LeftBehindCarrot`, `Character`, `SuperCarrots` and `CharacterLevel`. `sounds/README.md` lists where each came from.
