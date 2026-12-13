# The Skill page draws the Skill tree

Status: ready-for-agent

Blocked by: 01, 02

Build rules 19 to 25 of `../spec.md` with settled edge cases 1 to 4, 6 and 10, from the eight frames the spec links (four reference frames, four for the edge cases).

- The frames show interaction and what is prominent. Build from the game's own Sticker theme, fonts and existing widgets, not from the frames' markup; ship none of their words, icons or drawn examples beyond what the test tree already has.
- The page has the pencil-drawn look of the rest of the UI: every piece is a Sticker (`ui/sticker.gd`, `ui/theme/pencil.gdshader`) with Hatching, Connections included. The two pencil-drawn frames in the spec show it; the other six show layout and behaviour only.
- No preview is built (rule 27): a Node's panel has no example box and no Replay.
- The Read-out line carries refusals, what a change cleared and the Dungeon lock, as the strip under the panel in the Dungeon frame.
- The Socket picker is the list inside the Socket's panel (see `GLOSSARY.md`).
- A Skill tile whose Skill has points left shows their number in a small badge. Nothing else outside the Skill page changes.
- Touch and controller both reach everything, inside the landscape safe area.
