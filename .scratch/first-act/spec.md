# The first act

Status: ready-for-agent. The four questions under "Settled" were settled with the developer on 24 December 2026,
from a clickable sketch of the whole act.

The demo's first act: from the title screen, through picking a Class, to the first Boss, in about 20 minutes. Each
Level teaches one thing by letting the player do it, and the Boss asks for all of it again.

## Settled by the developer

1. The Boss is a giant hare folded out of letters that were never delivered. It is beaten, and then its letter is
   delivered.
2. The player starts with Carrot Throw alone. Burrow, then Sprout, arrive by post. Carrot Rain is the Boss's reward.
   Carrot Patch waits for the second act.
3. The red postboxes are the safe spots: death leads back there, and points are spent and Gear is changed there.
4. The Class screen shows the Carrotmancer alone, beside two empty stands.
5. Codex makes the art of the whole act, and its sounds.

Every name, text and number below is a draft.

## The seven steps

Each is a pull request of its own.

1. **The rough act**: title, Class screen, four plain Levels, Burrow and Sprout by post, the Boss with only its slam,
   its bar, and an ending. This file's rules are for this step.
2. The postboxes: safe spots, points and Gear only there.
3. The teaching Levels, up to ten, with new Enemy kinds.
4. The whole Boss: its plane and ball forms, and the letter.
5. The first Gear, on the approved Gear screen.
6. The look: Levels that fold open, sound, texts, the ending.
7. Saving.

## Step 1: rules

### Title and Class screen

1. The game opens on the title screen, with two buttons. Start leads to the Class screen. Dungeon leads to the game as
   it was before this step, a Dungeon with all the Skills, so nothing that could be played is lost.
2. The Class screen shows three stands: the Carrotmancer in the middle, and an empty one on either side. The empty ones
   can't be chosen. Set out starts the act. Back, or the cancel button, returns to the title.
3. Both work by touch, mouse, keys and controller.

### The act

4. The act is four Levels, each its own scene, in a fixed order. A Level names the next one.
5. The player starts the act with Carrot Throw in the main slot and nothing else, neither on the Skill bar nor in the
   Skill drawer.
6. A Level's Exit is closed by a ribbon until every Enemy in it is dead and its Parcel is taken, so no Skill is
   left behind. Then the ribbon tears and the Exit leads to
   the next Level.
7. The last Level's Exit leads to the ending, which leads back to the title.
8. Kills leave no Drops in the act: every Support there is today is a placeholder. They earn Experience as always.
9. Skills, points, Character level and Experience carry over from Level to Level. Health is full again in each.

| Level | Enemies | Parcel |
|---|---|---|
| Garden gate | 5 zombies, the first alone | |
| Fallen arch | 5 zombies | Burrow |
| Long garden | 7 zombies in three clusters | Sprout |
| Sorting room | The Boss | |

### Parcels

10. A Parcel holds one Skill. Walking over it gives the player that Skill, in the first empty slot in fan order.
11. With no empty slot, the Skill only goes to the Skill drawer.
12. A Parcel whose Skill the player already has isn't there. So a Level restarted after death has none if it was
    picked up, and a Parcel that wasn't still lies there.

### The Boss

13. It is an Enemy kind, never staggered, with 400 Health. It notices the player
    from 10 away, farther than Carrot Throw reaches with every Range Node, so it can't be hit before it does.
14. Its slam: a Wind-up of 0.9 s crouched, with a full circle of 2.6 on the ground, then 25 Damage to everything of the
    player's in it.
15. The Boss bar shows its name and Health at the bottom of the screen from the moment its Level starts until it dies. It
    has no Health bar over its head.
16. The camera shows more of the Boss's Level than of any other, 9 world units from top to bottom instead of 6, so the
    whole Boss is in view while the player stands clear of its slam.

### Death

17. As anywhere else, the Level restarts 1.5 s after the player has sunk. The Boss is then whole again.

## Step 2: rules

18. Each Level of the act has one red Postbox, a few steps from its Entrance. The one that stands beside every other
    Exit as scenery isn't there in the act, so a red postbox always works.
19. Within 1.2 of it, a hint says "Gear & Skills" and the main slot opens the pause menu instead of activating its Skill
    (`.scratch/gear-and-loot/spec.md`, rule 21). The game stops, as for any menu. Back, Esc, Start or B there lets it run again.
20. In the act, points are spent and taken back, and Supports, Gear and Stamps changed, only within reach of a Postbox. Elsewhere everything
    can be looked at, and a refused change says why, as inside a Dungeon. Which Skill sits in which slot can change
    anywhere, also as inside a Dungeon.
21. It is a safe spot: from anywhere within its reach, no Enemy that hasn't noticed the player does. An Enemy that has
    can follow there.
22. Death leads back to the Level's Entrance, beside its Postbox, with the Skills and points the player had.
23. The testing-aid Setting that allows changes inside a Dungeon, on for now, changes nothing in the act.

## Left for later, on purpose

- Gear joins the Postbox with step 5: there is none in the act yet.
- Leaving for the title from the pause menu comes with saving, step 7.
- Beating the Boss gives nothing yet: Carrot Rain comes with the letter, step 4.
