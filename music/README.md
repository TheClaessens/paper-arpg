# Music

The game's Music and Air (see `GLOSSARY.md`), looping Ogg Vorbis files at 48 kHz.

| File | Plays | Made by |
|---|---|---|
| `title.ogg` | on the title screen | `.scratch/sound/make_music.js` |
| `garden.ogg` | in every Level | `.scratch/sound/make_music.js` |
| `boss.ogg` | against the Boss | `.scratch/sound/make_music.js` |
| `safe.ogg` | at the ending | `.scratch/sound/make_music.js` |
| `air.ogg` | under the Music in every Level | `.scratch/sound/make_air.js` |

Claude, an AI, wrote the theme, "The last round", and the script that plays it. Its instruments are computed and its drums are
takes from `sounds/takes/`. Codex, an AI, mixed the Air from the CC0 recordings 260130, 386007, 387083, 389438, 450043,
464302, 465450 and 696531, credited in `sounds/README.md`. Both scripts write WAV files, which Blender's `aud` module turned
into Ogg Vorbis.
