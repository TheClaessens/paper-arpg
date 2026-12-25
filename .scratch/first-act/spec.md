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
3. The red postboxes are where death leads back to. Points are spent and Gear is changed anywhere (changed on
   2026-12-25, after the developer played the act).
4. The Class screen shows the Carrotmancer alone, beside two empty stands.
5. Codex makes the art of the whole act, and its sounds.

Every name, text and number below is a draft.

## The seven steps

Each is a pull request of its own.

1. **The rough act**: title, Class screen, four plain Levels, Burrow and Sprout by post, the Boss with only its slam,
   its bar, and an ending. This file's rules are for this step.
2. The postboxes: where death leads back to.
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
15. The Boss bar shows its name and Health at the bottom of the screen from the moment it notices the player until it dies, for a mini-boss too. It
    has no Health bar over its head.
16. The camera shows more of the Boss's Level than of any other, 9 world units from top to bottom instead of 6, so the
    whole Boss is in view while the player stands clear of its slam.

### Death

17. As anywhere else, the Level restarts 1.5 s after the player has sunk. The Boss is then whole again.

## Step 2: rules

18. Each Level of the act has one red Postbox, a few steps from its Entrance. The one that stands beside every other
    Exit as scenery isn't there in the act, so a red postbox always works.
19. It is a landmark: it has no hint and takes no press, and the main slot always activates its Skill beside it.
20. Points are spent and taken back, and Supports, Gear, Stamps and the Skill bar changed, anywhere and at any time from
    the pause menu, on a Round and in a fight too. *Why: the developer played the act and didn't like having to go to a
    postbox. The game stops while the menu is open, so a change is never a race.*
21. No Enemy notices the player at the Entrance, so coming back is safe.
22. Death leads back to the Level's Entrance, beside its Postbox, with the Skills and points the player had. Its flap
    rattles as they do.
23. (Gone: the testing-aid Setting that allowed changes inside a Dungeon went with the lock.)

## The bigger act: choices and reasons

Decided while building it overnight. Each can still be changed; the reason says what it would cost.

| Choice | Why |
|---|---|
| Nine Levels instead of four | One new thing per Level: first alone, then together with what came before. |
| Every new Enemy asks for another answer, not for more Damage | A tougher zombie teaches nothing. Each kind makes one Skill the player already has shine. |
| The ground shows every Skill of an Enemy before it lands, and most leave it helpless after | On a phone the ground is easier to read than a pose. Being helpless after is what rewards the dodge. |
| Rollers and poppers hurt other Enemies too | The player's cleverest kills come from the Enemies themselves. Those kills are the player's. |
| Side rooms never hold the ribbon shut | A hard or hidden fight is a gift, never a wall. |
| Health is full in every Level | As it was. The challenge climbs inside a Level, and each new one is a breather. |

### Levels

| Level | New here | Enemies | Off the path |
|---|---|---|---|
| Garden gate | moving, throwing | zombies, the first alone | |
| Fallen arch | Burrow | zombies, then rollers | a chest behind rubble |
| Kitchen garden | the first Stamp and Gear | scraps, the first big hare | a chest behind the pots |
| Greenhouse | Sprout | plane throwers behind pillars | a big hare guarding a chest |
| Hedge maze | choosing a way | lid hares, diggers | two dead ends with chests; the Hedge Warden at the end |
| Mill pond | who to hit first | poppers, bell hares | an island only Burrow reaches; the Heron at the end |
| Long garden | everything together, tougher | all kinds | a hard fight for the best chest |
| Sorting hall | a quiet room | none | a Postbox and a chest |
| Sorting room | the end | The Undelivered | |

### Open ground

The Levels were closed rooms joined by passages three or four tiles wide. The developer asked to open them up, so in
the Garden gate, the Fallen arch, the Kitchen garden, the Greenhouse, the Mill pond and the Long garden the rooms run
into each other through broad openings, and the outer walls step in and out. What a Level teaches kept its walls: the
rubble to burrow under, the chests' side rooms, and the Heron's own place behind its gateway, because the Heron fights
harder where it notices the player from the pond. The Hedge maze stays narrow, as a maze, and the Sorting hall and the
Boss's room stay one room each.

A Level's navmesh is a file beside its scene, baked with its stairs as flat floor.

## Rules for Enemies

24. An Enemy can have several Skills. Of those it can use now it uses the first, in the order of its scene. How it uses
    one is its SkillUse: how long the Wind-up is, what the ground shows, how long its Recovery is, from how near and
    below what share of its Health.
25. Recovery: after such a Skill the Enemy stands helpless for a while. It doesn't walk, start a Skill or guard.
26. A Skill can go on after its activation and move its Enemy: a roll, a dig, a leap. Until it ends the Enemy does nothing
    else and isn't staggered.
27. A Guard stops a Hit that comes from where it is held: no Damage, no push, and a ball ends there. An Enemy with a
    lid holds it in front, turns it slowly and drops it in a Wind-up and a Recovery. A rolling one guards all round.
28. Of Enemies that throw, one at a time winds up.
29. An Enemy killed by another Enemy counts as killed by the Character that one was after, so by the player.

| Enemy | What it does | The answer |
|---|---|---|
| Zombie | swings | step out |
| Scrap | tiny, in swarms, quick bite | keep moving, one carrot each |
| Roller | rolls along a lane to a wall, flattens Enemies in it, then is dizzy | step aside or Burrow, line it up |
| Big hare | smashes the spot where the player stood, then its paws are stuck | walk on, then hit |
| Plane thrower | keeps away and throws along a line | stand behind a pillar, or a Sprout |
| Lid hare | a lid stops carrots from the front | make it bash, or come up behind it |
| Popper | runs up, its fuse burns, it bursts on everybody | shoot it among its friends |
| Digger | goes under, follows, and comes up where its earth lies still | walk away when the earth stops |
| Bell hare | never fights; its bell makes the others faster, with » over their heads | get to it first |

30. A popper killed before its fuse ran out bursts too, but then only on other Enemies.
31. The Hedge Warden, a mini-boss, 420 Health: a ring of thorns with gaps, three times, each turned into the gaps
    of the last. Below 60% it also rolls and bounces off three hedges before it is dizzy.
32. The Heron, a mini-boss, 480 Health: a long stab along a lane, after which its beak is stuck. Come too near and
    it leaps away. Below 60% it also throws a fan of feathers.
33. The Undelivered has 1300 Health and three shapes. Whole, it slams. Below 70% it also folds itself into a paper plane
    and sweeps a broad lane to the wall, where its nose is stuck. Below 35% it also crumples into a ball that bounces
    and shakes a scrap loose at every wall. The slam stays, so the player never unlearns it.
34. Its letter is delivered when it dies: it leaves its own Gear, Return to sender. Carrot Rain waits by post at the
    Depot, so the way on starts with something new to try.

### How hard it is

Three scripted players went through the act with what they found on the way, three times each: a careful one, one that
misses and dawdles, and one that walks into things, skips the side rooms and dodges less than half. In the first
version even the last one never died and the Boss fell in half a minute. Now:

| Player | Deaths in the act | The Boss takes |
|---|---|---|
| Careful | 0 | 65 to 85 s |
| Average | 0 or 1 | 75 to 110 s |
| Clumsy | 1 to 6, spread over the act | about 125 s |

The Hedge Warden has 420 Health for that, the Heron 480 and the Undelivered 1300, and from the Greenhouse on each Level
has more Enemies and makes them tougher: Health times 1.15 to 1.6, Damage times 1.1 to 1.4. People are slower than
scripts, so these are the first numbers to change after somebody has played it.

## Rules for Tips

35. A Tip is one line at the top of the screen, and arrows in the pause menu on what to press next. It never stops
    the game, takes no button away and has no Next to press: doing the thing is what ends it.
36. One shows at a time, the first of these that can be done now: walk, throw a carrot, Burrow once it came by post,
    spend the first point, put on the first Gear, stick in the first Stamp, open the Skill bar with three Skills.
37. What the player did by themselves counts, so somebody who knows the game sees few of them.
38. A tap on the line skips that one. "Tips" on the More page turns them all off, and on again.
39. A Tip that is done in the menus comes the moment it can be done, wherever the player is. Its line says how to pause
    and what for, and on a touch screen an arrow points at the Pause button. The menu's own arrows lead on from there.
40. Which were done is saved. They show in the act and the Depot only.
41. On a Skill page every Node the point can go in has an arrow: the opening choice stays the player's.

| Choice | Why |
|---|---|
| Arrows instead of texts in the menus | The menus are full on a phone, and an arrow needs no reading. |
| No arrow says which slot to put a Skill in | Following it could cost the player their attack. The Tip only shows where the Skill bar is. |
| The words follow the device in use | "Press A" is wrong on a phone. Keys are named where the screen can't be touched. |

## Rules for the Level up

42. Each Character level gained shows over the game, which goes on: a paper rosette with the new Character level at the
    top of the screen, paper scraps from the fox, and "+1 skill point". It takes 2.4 seconds and no presses.
43. The "+1 skill point" flies to the Points badge, which jumps. *Why: it shows where the point is kept, so the badge
    means something afterwards.*
44. Character levels gained together, or before the point has flown, count as one: "+2 skill points".
45. A Tip waits until it is over. The first one then says how to spend the point.
46. It never covers the fox. On a device that asks for less motion it only fades in and out.

### Moments that may have a Sound

Shield block, dig, come up, fuse, pop, bell, scurry, secret found, thorns, roll, wall bump, smash, plane thrown, stab, leap,
fold into a plane, crumple into a ball.

## Left for later, on purpose

- Leaving for the title from the pause menu comes with saving, step 7.
