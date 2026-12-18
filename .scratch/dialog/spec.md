# Conversations with a Villager

Status: needs-triage (edge cases below wait on the developer)

The player walks up to a **Villager**, presses the main slot, and a **Conversation** plays: a paper ribbon along the bottom of the screen, the fox's **Portrait** on the left, the Villager's on the right, one **Line** at a time, each Portrait showing an **Expression**. A console command `talk` changes to a small Level with one Villager, the bunny, so the feature can be tried without a Dungeon. Settled with the developer on 2026-12-18, with the sketch "Conversation Ribbon Sketch" (the ribbon, Portraits, name tab and text laid out as in the developer's mockup).

This sits outside the README's numbered steps and is shipped like one: its own branch (`claude/dialog`), a PR merged with a merge commit.

## New words (GLOSSARY.md, on this branch)

- **Villager**: a Standee the player can talk to. It has no Faction, so it is not a Character.
- **Conversation**: one talk between the player and a Villager, from the first Line to the last.
- **Line**: what one speaker says in one ribbon, with the Expression each Portrait shows meanwhile.
- **Portrait**: the cut-out head of the fox or of a Villager, shown beside the ribbon.
- **Expression**: one of a Portrait's six faces: neutral, smirk, angry, surprised, worried, laughing.

## Rules

1. **A Villager is not a Character.** It is a Standee with a Blob shadow, a body the player can't walk through, and no Faction, Health, Hurtbox, Skills, Aggro or Chase. No Skill hits it and Auto-aim never picks it. `Faction` does not change.
2. **The bunny is the first Villager.** It uses the hare print the zombie uses (`characters/standee/frames/zombie.tres`), standing in its idle pose. It does not walk.
3. **Talking reach.** The player is within reach of a Villager when the centres of the two are within `talk_reach` on the ground (an export on the Villager, 1.6 m to start, tuned in play). With several in reach, the nearest counts.
4. **The hint.** While the player is within reach, a small Sticker floats over the Villager's head with the word "Talk". While a controller is the **Device in use**, the main slot's controller button (A) stands in front of the word, drawn as the Controller hints draw it. It disappears when the player leaves reach or a Conversation starts.
5. **The main slot talks.** While the player is within reach, pressing the main slot starts that Villager's Conversation instead of activating the Skill in it. This holds for every binding of the main slot: the left mouse button, the controller's A, and a thumb landing on the main slot on touch. Slots 2 to 5 work as always.
6. **A Conversation stops the game.** The tree pauses as the pause menu pauses it. The HUD hides: the Skill bar, the Health and Experience, the Minimap and the Map overlay. The Conversation runs while paused. The pause button does nothing while it shows; the Console still opens.
7. **The fox is on the left, the Villager on the right**, as in the sketch: the ribbon across the bottom nearly the full width, each Portrait overlapping its end of the ribbon and standing above it, the name tab (a red label with the speaker's name, "FOX" or the Villager's name) at the top edge of the ribbon beside whoever speaks, the Line centred between the Portraits in at most two rows.
8. **Each Line sets both Expressions.** The one not speaking stays as it is (developer: "as is", like the mockup). To try in play, a console command `listener none|dim|sink|pop` switches to the sketch's other styles: dimmed, sunk and shrunk, or the speaker popping up and tilting. The default is `none`.
9. **The text types out.** A Line appears letter by letter at `letters_per_second` (an export, 40 to start). Pressing while it types shows the whole Line at once. Pressing when it is whole shows the next Line. A small mark at the ribbon's lower right bobs while the Line is whole.
10. **What presses.** The main slot's bindings, `ui_accept` (Enter, Space, A) and a tap anywhere on the screen on touch.
11. **The last Line ends it.** Pressing on the whole last Line closes the Conversation, shows the HUD and unpauses the game. `ui_cancel` (Escape, B) closes it at any Line.
12. **The same Conversation every time.** Talking again starts at the first Line. Nothing is remembered.
13. **No choices.** A Conversation is a straight list of Lines.

## Content

- **`Conversation`** is a Resource holding `lines: Array[Line]`.
- **`Line`** is a Resource: `speaker` (the player or the Villager), `player_expression`, `villager_expression` (both an `Expression` enum: NEUTRAL, SMIRK, ANGRY, SURPRISED, WORRIED, LAUGHING) and `text`.
- **`Portrait`** is a Resource: the speaker's name for the name tab and one texture per Expression.
- The player's Portrait is an export on the Player. A Villager exports its own `portrait` and its `conversation`.
- **The text is the developer's.** The README rules out AI-written text. The build ships the bunny's Conversation as a `.tres` with six Lines, alternating speakers and walking through the Expressions, whose `text` is left empty for the developer to write in the Inspector before the PR.

## Art

- The fox and bunny Portraits come from the developer's two sheets of six (row by row: neutral, smirk, angry, surprised, worried, laughing). The sheets are JPEGs on white: the build cuts each head out to a transparent PNG along its Cut edge, twelve files in `standin_art/briar/portraits/`.
- The ribbon is the developer's folded paper strip, in `standin_art/briar/ribbon.png`, warmed toward cream as in the sketch.
- `standin_art/README.md` lists both as stand-ins, like the Briar Post sheets.
- The text uses the theme's fonts for now. A bold serif like the mockup's waits for a later theme pass.

## The test Level and command

- **`scenes/villager_garden.tscn`**: one small garden room built like `scenes/sandbox.tscn` (Garden, Entrance, navmesh), with no Enemies and the bunny a few metres in front of the Entrance.
- **`talk`** is registered by `Game` beside `level` and `dungeon`: `talk` changes to that Level and answers like `level` does. `level res://scenes/villager_garden.tscn` works too.

## Edge cases (proposed; the developer settles them before the build)

1. **Enemies nearby.** Talking is allowed even with an aggroed Enemy close by: the game pauses, so it is safe. Proposed: allowed.
2. **The press that ends a Conversation** is spent on ending it. A main slot still held afterwards does not swing, and does not start the Conversation again until it is let go and pressed anew.
3. **Touch drag.** On touch the Attack goes off as the thumb lands (Steer). Within reach, the landing starts the Conversation and the drag does nothing.
4. **During a Skill.** A press within reach while a Skill is still going (a Cooldown, a swing in flight) starts the Conversation anyway, and the Skill finishes after it.
5. **Facing.** When a Conversation starts, the player's Standee turns toward the Villager and the Villager's toward the player.
6. **Map overlay.** If it was on, it comes back on after the Conversation.

## Tests (GUT, `tests/`)

- A Villager is on no Hurtbox layer, and the player's Attack aimed at it hits nothing.
- Pressing the main slot within reach starts the Conversation and activates nothing; out of reach it activates the Attack.
- The hint shows within reach and hides outside it and during a Conversation.
- A press while typing shows the whole Line; a press on a whole Line shows the next; a press on the last closes it and unpauses the game; `ui_cancel` closes it at any Line.
- Each Line sets both Portraits to its Expressions and the name tab beside its speaker.
- The press that ends a Conversation does not activate the Attack (edge case 2).
- `talk` changes to the villager garden.

## Out of scope

Choices, voices and sound, remembered Conversations, Villagers that walk, Villagers in Dungeons, the bold serif font, the Portrait art itself (stand-ins only).
