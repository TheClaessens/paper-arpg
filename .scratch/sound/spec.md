# Sound

Status: first set merged; the act's set in review. The developer asked for "really high quality sound effects, not just beeps and boops"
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
- **Loudness:** two sliders in the pause menu, Sounds and Music, in steps of a tenth, remembered between launches. The
  Console's `set volume` and `set music_volume` hold until the game quits. A limiter keeps many Sounds at once from distorting.
- **No direction:** a Sound is as loud wherever it happens, as the camera follows the player.
- A Sound plays out when the game pauses, and hitstop doesn't stop it.
- The iPhone's silent switch mutes the game, Godot's default.

## Edge cases

- An activation that is refused is silent.
- A Super carrot over the most the player can hold gives no Sound; the pickup still does.
- Burrow bursting as it pops up, and each carrot that sets off, sounds with or without an Enemy near. The Hit adds none.
- The giant carrot of Carrot Rain lands with the Sound of a Super carrot's Hit, and a Sprout that throws sounds as Carrot
  Throw does.
- Several Character levels at once sound once.

## Loot

`stamp` and `gear` as one is gained, `chest` as a chest opens, `stick` as a Stamp goes in a Socket or three are pressed,
`reveal` as the Reveal of the special piece shows. Several Stamps at once each sound.

## How it fits the code

`Sounds` (`autoloads/sounds.gd`) plays; whoever has the moment exports the Sound: `HitFeedback`, `Skill`, `Burrow`,
`Rain`, `LeftBehindCarrot`, `Character`, `SuperCarrots` and `CharacterLevel`. `sounds/README.md` lists where each came from.

## The act's set

Made on the night of 24 December 2026, when the developer left every choice to Claude and Codex. All choices here are
Claude's, open to change.

- **Menus:** a button pressed, the focus moved by a key or the controller, a menu opening and closing, a step back, a
  point spent, a Skill or Support put in its place, and a change refused. A tap moves the focus in silence.
- **Walking:** the fox's steps are the quietest Sound there is, six takes in turn. Zombies walk silently: a Pack would
  patter without end. The Boss's steps are heard.
- **The Wind-up** of an Enemy creaks, so an attack can be heard coming. An Ally's is silent.
- **The Boss** sounds as it notices the player, winds up (exactly its 0.9 s), slams, steps and is beaten.
- **Places:** a Postbox opening, a Skill learned, the ribbon tearing.
- **Carrot Patch:** its roots taking hold, each carrot coming up, its nettles stinging.
- **Music:** Codex made the Air but can't compose, so Claude wrote the theme and computed its instruments
  (`make_music.js`). It was judged by measurements only: tuning within 4 cents, loudness, balance, the join of the loop.
  Nobody has listened to it yet. It is quieter than any Hit, and quietest in the Levels.
- **When it plays:** the title's on the title screen, the garden's in every Level and in a Dungeon, the Boss's from the
  Boss noticing the player until it dies, then only the Air, and the last one at the ending. A restart brings back the
  garden's.
- **The act's Enemies:** each Wind-up creaks, but for the popper's, which hisses for its one second, and the scraps', which
  is silent as they come in swarms. A popper killed while it hisses bangs at once, and the hiss runs out under it. A Guard
  that stops a Hit has its own Sound, so a throw wasted is heard: a tin clang on the lid, a dull knock on a roll. The
  mini-bosses and the Boss's folding share the crack of big creases.
- **Loot:** a Stamp lands lightly and a piece of Gear rings as it settles; taking one sounds
  with its Loot card, as below. On the Gear screen a piece put on buckles, and what comes off peels.
- **The two volumes** are on the More page of the rebuilt pause menu. *Why there: they are set once, and the menu's
  first page is for what changes how the fox plays.*
- **Waiting for its moment**, made and in `sounds/`: `secret`.

## Garden and tower revisions

- The Hedge Warden's Roll starts with a long paper tear and Thorns with a woody creak. Each of the
  three rings sounds as it flies.
- The Heron pulls back with a creak before Stab, tightens its wings before Feathers, and creaks
  briefly before Leap. The leap has a short rush on takeoff and a separate tap at landing.
- The Undelivered folds before Crumple, gathers air before Swoop, and tightens before Slam.
  Crumple starts with a roll and thumps when it hits a wall.
- A Boss's Wind-up Sound stops at release or cancellation. The Blind Press closes its frame
  with a crash, followed by separate strikes as each fold lands.
