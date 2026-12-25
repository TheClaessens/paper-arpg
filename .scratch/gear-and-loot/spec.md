# Gear, Stamps and what drops

Status: ready-for-agent. Written on the night of 24 December 2026, when the developer handed over the design choices.
Every choice below has its reason beside it, so it can be changed later. Names, texts and numbers are drafts.

It builds on the approved [Pause and Gear screens](../fox-gear-mvp2/spec.md) and settles what they left open.

## The idea in four sentences

Each piece of **Gear** has one **power** that changes how you play. Each piece also has one to three **Sockets**. A
Socket holds a **Stamp**, a postage stamp with a small bonus for every Skill. Finding a piece you already own opens
another Socket on it.

## Rules

### Gear

1. Three areas, as before: Headwear, casting paw, Back. One piece in each.
2. A piece has one power, in one sentence. *Why: the developer wants Gear that changes play, and one sentence can be
   read on a phone in a fight.*
3. The fox starts with the postal cap: no power, one empty Socket. *Why: the first Stamp then has a place to go before
   the first piece of Gear is found.*
4. The natural paw, the natural tail and the bare head have no power and no Sockets.
5. A piece is owned once. Finding it again opens another Socket on it, up to 3. *Why: nothing found is junk, there is
   nothing to sort or sell, and the number of Sockets shows at a glance how good a piece is.* So there is no limit on
   how much the fox carries, and the "7 / 30" of the approved design goes.

### Stamps

6. A Stamp changes every Skill of the fox that has the number it changes. Three of its kind in three Sockets add up.
7. A Stamp has a grade, 1 to 3, shown as stars. *Why stars: pips would look like Sockets.*
8. Three Stamps alike can be pressed into one of the next grade. *Why: it clears out small ones, and gives a
   duplicate a use.* It is the player's choice, never automatic.
9. Taking a Stamp out costs nothing and never breaks it. *Why: trying things out is the fun part.*

| Stamp | Grade 1 | Grade 2 | Grade 3 |
|---|---|---|---|
| Thorn | 12% increased Damage | 20% | 30% |
| Swallow | 7% less Cooldown | 12% | 17% |
| Compass | 15% increased Range | 25% | 40% |
| Needle | 1 more Pierce | 1 more Pierce, 15% increased Damage | 2 more Pierce, 15% increased Damage |
| Pumpkin | 20% bigger projectiles, Bursts and Patches | 35% | 55% |
| Heart | 12 more Health | 22 | 35 |
| Clover | 1 Health for each kill | 2 | 3 |

Swallow is Less, not reduced: nine of them would otherwise take a Cooldown to nothing.

### The pieces

| Piece | Area | Power | Where |
|---|---|---|---|
| Postal cap | Headwear | boss_second | the second mini-boss | the same, but its piece surely opens a Socket on Gear you wear |
| none | from the start |
| Airmail hat | Headwear | Everything you throw flies 40% farther and through 1 more Enemy | anywhere |
| Candle helmet | Headwear | Enemies you kill burst | anywhere |
| Zombie hare paw | Casting paw | Everything you throw leaps on to 1 more Enemy | anywhere |
| Postmark paw | Casting paw | What you throw is huge, hits twice as hard and shoves far, with 50% more Cooldown | anywhere |
| Clockwork tail | Back | After you burrow, the next Skill you use is ready again at once | anywhere |
| Carrot basket | Back | About 1 in 4 thrown carrots stays behind, and each carrot you pick up flies at the nearest Enemy | anywhere |
| **Return to sender** | Back | Everything you send out comes back once, at half strength | the end Boss |
| Flowerpot | Headwear | Each kill makes you hit 1% harder, up to 40%, until the Round ends | Dungeons |
| Slingshot paw | Casting paw | Every Hit also takes 5% of the Health the Enemy has left | Dungeons |
| Hedgehog coat | Back | When you are hit, your quills hit everyone around you | Dungeons |

Codex criticised the first list, and these changed because of it: the airmail hat was faster as well, which nobody
would have felt; the postmark paw was a plain trade of Damage against Cooldown; the clockwork tail was a buff to
keep up, and is now one clear moment; the slingshot counted Health in a way nobody can see.

### Return to sender

A peacock's tail of letters that were never delivered. *Why this one: it is what the Boss was folded from, it is the
biggest change of silhouette the fox has, and one rule changes all five Skills, so every build has a reason to try it.*

| Skill | With Return to sender |
|---|---|
| Carrot Throw | At the end of its flight the carrot flies back to the fox, through every Enemy on the way |
| Burrow | 2.5 s to burrow once more before the Cooldown |
| Sprout | Grows back once where it died, with half its Health |
| Carrot Patch | Grows back once as it ends, for half as long |
| Carrot Rain | Falls once more |

10. What came back hits half as hard, and doesn't come back again.
11. The game stops for it: a full screen with the piece, its name and its power, and two buttons, Wear it and Later.
    *Why: it is the reward of the act. It is also the one time Gear goes on away from a Postbox, as there is none after
    the Boss.*

### Drops

12. A Drop is a Stamp or a piece of Gear on the ground. Walking over it takes it. Supports no longer drop: no Skill tree
    in the game has a Socket for them.
13. Each Enemy has a **Drop table**. Five come with the game:

| Table | For | What it drops |
|---|---|---|
| ordinary | most Enemies | 20% chance of a Drop, 1 in 12 of those is Gear |
| elite | tougher Enemies, chests | always one Drop, 1 in 3 is Gear |
| boss | mini-bosses | a piece of Gear and two Stamps |
| none | what a Boss calls up | nothing |

14. A table can also list what it always drops: teaching moments and the end Boss use that. A piece the player already
    has, after a death, comes as a Stamp instead. Such a Drop comes however the Enemy died.
15. **No dry spell**: after 8 kills of ordinary Enemies without a Drop, the next one drops. *Why: at 20% one player in
    six would otherwise go 8 kills without.*
16. A rolled piece is one the player doesn't own, three times as often as one that opens a Socket. With every piece
    owned and every Socket open, a Stamp one grade higher drops in its place.
17. Each Level says how good its Drops are, its **drop level**. Up to 2 every Stamp is grade 1. Each one above adds 7% of
    grade 2, to 50%, and from 8 on 4% of grade 3, to 35%. An elite counts 2 higher, a mini-boss 4.
18. What lies on the ground as the player leaves a Level comes along. *Why: a thing seen and not taken is a
    nuisance, not a choice.* Death still leaves it.
19. A **chest** opens as the player walks into it, and what is in it jumps out. It asks its own table. In an Act it stays
    open when the Level restarts. *Why: dying would otherwise fill the Satchel.*

Rolled 200 times over, an act of 40 ordinary kills, nine elites or chests, two mini-bosses and the end Boss gives 18
Stamps on average (11 at the least), 15 of them of the first grade, and 6 of the 11 pieces (4 at the least). After three
Rounds of three Dungeons with 25 ordinary kills each it is 76 Stamps, 2 of them of the third grade, and every piece.

### Changing Gear

20. In a Level of an Act, Gear and Stamps change at a red Postbox, as points do. In a Dungeon nowhere. Elsewhere
    everything can be looked at, and a refused change says why.
21. A Postbox opens the pause menu, with its Gear and Skill bar tags. *Why: two things change there now, and the menu
    already leads to both.*
22. What a Drop is, shows as it is taken on a **Loot card** at the bottom of the screen, between the thumbs: a Stamp
    small for 1.6 seconds, a piece of Gear larger for 4, with its power and where to put it on. They wait for each other.
    The special piece gets a **Reveal** instead: the game pauses, the piece fills half the screen, and "Wear it" puts it
    on right there. *Why the one exception to rule 20: the best thing in the act has to be tried out at once.*

### The Gear screen

23. As approved, with under the piece's power its Sockets in a row. Pressing a Socket opens the Stamps in the place of
    the pieces, first what the Socket holds; the action sticks one in or takes it out, and three loose ones alike can be
    pressed. The arrows go from Socket to Socket. On a controller X opens the first empty Socket, A sticks, Y presses, B
    returns. An empty Socket has a red dot while there is a loose Stamp.
24. What is new has a red dot until it is selected, and so has the arrow toward its area. The screen opens on a new
    piece, so it is one press from being worn. The Gear tag of the pause menu says how many are new.
25. A Spare says under its power what the worn piece does instead. *Why: comparing two powers needs both sentences, not
    numbers.*
26. Away from a Postbox the action's place says why nothing can change.

## Saving

The Satchel gives and takes its contents as plain values (`save_data()`, `load_data()`). A word it doesn't know is
left out.
