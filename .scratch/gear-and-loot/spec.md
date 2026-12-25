# Gear, Stamps and what drops

Status: ready-for-agent. Written on the night of 24 December 2026, when the developer handed over the design choices.
Every choice below has its reason beside it, so it can be changed later. Names, texts and numbers are drafts.

It builds on the approved [Pause and Gear screens](../fox-gear-mvp2/spec.md) and settles what they left open.

## The idea in four sentences

Each piece of **Gear** found is a piece of its own, with a **rarity**, one to three **stats** and sometimes a
**Socket**, so you can own several alike and choose. Only a **legendary** one also has a **power**, which changes how you
play. A Socket holds a **Stamp**, a postage stamp that changes how every Skill behaves. Enemies leave **gold** often,
Stamps now and then and Gear rarely.

## Rules

### Gear

1. Three areas, as before: Headwear, casting paw, Back. One piece in each.
2. **Only a legendary piece has a power**, in one sentence. *Why: the developer: a power "is reserved for the highest
   rarity". One sentence, as it is read on a phone in a fight.* Below that, two pieces differ in their looks and stats.
3. The fox starts with the postal cap: no stats, no Socket, and it never drops.
4. The natural paw, the natural tail and the bare head have no power and no Sockets.
5. **Every piece found is its own**: a second candle helmet is a second candle helmet, with its own rarity, Sockets and
   Stamps. Nothing is merged, upgraded or sold. *Why: the developer: "a better copy is just a new piece of gear".*
6. **A Socket is luck of its own**, 1 in 10 (`Drops.SOCKET_CHANCE`), whatever the rarity. *Why: the developer: loot
   with Sockets is rarer still.* Always with one: the tutorial's first piece and every legendary one.
7. A Socket shows wherever the piece does, as the same small blue stamp's outline with a red ring: on the ground, on the
   piece and in its title; by its name on the Loot card and the Reveal, with a line that says so; and on its tile on the
   Gear screen, where a filled one shows its Stamp. *Why: the developer asked for it to be clear on the item.*
8. A Save from before rules 2 and 5 keeps every piece with the Sockets and Stamps it had, each as one piece of Gear. It
   is rare, with a prefix and a suffix rolled for the power it loses; the postal cap stays common, and the special piece
   is legendary and keeps its power. So a piece may have up to 3 Sockets, though none is found with more than one.
   The game first copies the old Save beside it (`save.json.version-1-1`). *Why: the change can't be undone.*

### Rarity

A. Four rarities: **common**, **rare**, **epic** and **legendary**. A Stamp's is its grade: 1, 2 and 3 stars. A piece of
   Gear's is rolled as it drops.
B. It says how many stats a piece has: common 1, rare 2 (a prefix and a suffix), epic 3 (a second of either). A legendary
   one has a prefix and a suffix, its power and a Socket. Epic and legendary ones roll the upper half of each stat.
   *Why a common one has any: the developer: "give common 1 stat".*
C. The rarity shows as a colour, sand, blue, purple and gold: on the ground, on the Loot card and on the Gear screen,
   there with the word too. *Why the word: a colour alone is lost on some eyes.*

### Stats, prefixes and suffixes

F. The fox has eight **stats**. A piece of Gear raises them by its **prefixes**, which help it hit, and its **suffixes**,
   which help it last. *Why: the developer asked for a traditional system.* A stat's word is in the piece's name, the first
   prefix before it and the first suffix after: "Sharp candle helmet of Roots". A legendary one keeps its own name.

| Stat | Starts at | Word | Roll |
|---|---|---|---|
| Damage | 100% | Sharp | +6 to 12% |
| Critical chance | 5% | Keen | +2 to 5% |
| Critical damage | 150% | Fierce | +10 to 25% |
| Cooldown | 100% | Brisk | -3 to 6% |
| Health | 100 | of Roots | +8 to 20 |
| Armour | 0% | of Bark | +3 to 6% |
| Speed | 100% | of the Hare | +3 to 6% |
| Health per kill | 0 | of Dew | +1 to 2 |

G. A Hit is **critical** by chance, rolled for each Character it lands on: its Damage counts critical damage. Its number
   is the big one. A Burst it sets off is not rolled again. The fox's Sprouts have the same chance.
H. Damage is Increased, one of a kind with the Nodes'; Cooldown is Less, so no number of pieces takes it to nothing.
   Armour is a share off every Hit on the fox.
I. A Character level gives a point and no stats. *Why: the points are the choice; stats are what Gear is for.*

### Stamps

9. A Stamp changes how every Skill of the fox behaves, or what a kill does. Plain numbers are for stats. Three of its
   kind in three Sockets add up.
10. A Stamp has a grade, 1 to 3, shown as stars. *Why stars: pips would look like Sockets.*
11. Three Stamps alike can be pressed into one of the next grade. *Why: it clears out small ones, and gives a
   duplicate a use.* It is the player's choice, never automatic.
12. Taking a Stamp out costs nothing and never breaks it. *Why: trying things out is the fun part.*

| Stamp | Grade 1 | Grade 2 | Grade 3 |
|---|---|---|---|
| Thorn | Your Hits stop Enemies 30% longer | 50% | 80% |
| Swallow | Each kill makes you 15% faster for 3 seconds | 22% | 30% |
| Compass | 15% increased Range | 25% | 40% |
| Needle | 1 more Pierce | 2 more | 3 more |
| Pumpkin | 20% bigger projectiles, Bursts and Patches | 35% | 55% |
| Heart | Your Patches, Rains and Sprouts last 25% longer | 45% | 70% |
| Clover | 6% of the time, a Skill is ready again at once | 10% | 15% |

### The pieces

A power works only on a legendary one. "Anywhere" is where the piece itself drops.

| Piece | Area | Power when legendary | Where |
|---|---|---|---|
| Postal cap | Headwear | none | from the start |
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

13. What came back hits half as hard, and doesn't come back again.
14. The game stops for it, as for every legendary piece: a full screen with the piece, its name, its power and its stats,
    and two buttons, Wear it and Later. *Why: it is the reward of the act.*

### Drops

15. A Drop is a Stamp or a piece of Gear on the ground. **Its name shows only while the fox is near**, on the nearest one
    alone. Then the **pick-up button** shows between the main slot and the small ones, and a press takes that Drop. F does
    it on a keyboard, the right trigger on a controller. *Why: the developer: no names until you are near, then a special
    button near the main combat button. Why one name: it is the one the button takes.* Supports no longer drop: no Skill
    tree in the game has a Socket for them.
16. A rare, epic or legendary Drop stands in a **beam** of its colour, taller the rarer, seen from as far as the screen
    goes and also over a wall. A legendary one has rays around its foot.
17. What drops is rolled in four steps, each with a number of its own in the **Drop table**: does it drop, Gear or Stamp,
    how rare, and which one. *Why steps: each can be changed without moving the others.*

| Table | For | Drops | Of that Gear | Rare | Epic | Gold |
|---|---|---|---|---|---|---|
| ordinary | most Enemies | 5% | 15% | 9% | 1% | half of them, 2 to 6 |
| elite, side_chest | tougher Enemies, chests | 40% | 25% | 19% | 3% | 10 to 20 |
| boss | mini-bosses | always | 50% | 33% | 7% | 30 to 50 |
| guardian | the last Enemy of a Round | always | 75%, from the Dungeons first | 33% | 7%, and 10% legendary | 30 to 50 |
| undelivered | the end Boss | a Stamp | none | 33% | 7% | 80 to 120, and its special piece |
| none | what a Boss calls up | never | | | | none |

18. A table can name a **pool**: the pieces it picks from, special ones too. Without one it is every piece but the special
    ones and those of the Dungeons. *Why: a Boss's own pool is what makes it worth going back to. None has one yet but
    the end Boss, which always leaves its one piece.*
    *Where the powers are: the Act gives one legendary piece, from its end Boss, each time it is beaten. The others come
    from the last Enemy of a Round, 1 in 10 at drop level 5 and likelier deeper. Later a Boss's pool can hold one.*
18b. A table can also list what it always drops: teaching moments and the end Boss use that. Such a Drop comes however
    the Enemy died.
18c. **No dry spell**: after 25 kills of ordinary Enemies without a Drop, the next one drops.
19. A rolled piece is three times as often one of which the player has none.
20. Each Level says how good its Drops are, its **drop level**. At 5, halfway the Act, the rare and epic chances are the
    table's own; each level above or below adds or takes 8% of them, up to three times. A Depth is a drop level too.
21. What lies on the ground as the player leaves a Level comes along, gold too. *Why: a thing seen and not taken is a
    nuisance, not a choice.* Death still leaves it.
22. A **chest** opens as the player walks into it, and what is in it jumps out. It asks its own table. In an Act it stays
    open when the Level restarts. *Why: dying would otherwise fill the Satchel.*

Simulated, an act where every Enemy is killed and every chest opened gives about 5 pieces of Gear and 9 Stamps, with
some 470 gold. It was 9 and 23 before. *Why: the developer: loot has to be rarer, and "I think it's too much loot at the
moment".*

### Gold

D. Enemies and chests leave **gold**, coins on the ground that fly to the fox once it is near. *Why no button: it drops
   often.* The total shows under the Status HUD and on the Gear screen, and the Save keeps it.
E. It buys nothing yet. Later: crafting and buying Gear.

### Changing Gear

23. Gear and Stamps change anywhere and at any time, as points do (`.scratch/first-act/spec.md`, rule 20).
24. The pause menu leads there, with its Gear and Skill bar tags.
25. What a Drop is, shows as it is taken on a **Loot card** at the bottom of the screen, between the thumbs: a Stamp
    small for 1.6 seconds, a piece of Gear larger for 4, with its stats and where to put it on. They wait for each other.
    A legendary piece gets a **Reveal** instead: the game pauses, the piece fills half the screen, and "Wear it" puts it
    on right there. *Why the one exception to rule 23: the best thing in the act has to be tried out at once.*

### The Gear screen

26. As approved, with under the piece's stats its Sockets in a row. Pressing a Socket opens the Stamps in the place of
    the pieces, first what the Socket holds; the action sticks one in or takes it out, and three loose ones alike can be
    pressed. The arrows go from Socket to Socket. On a controller X opens the first empty Socket, A sticks, Y presses, B
    returns. An empty Socket has a red dot while there is a loose Stamp.
27. What is new has a red dot until it is selected, and so has the arrow toward its area. The screen opens on a new
    piece, so it is one press from being worn. The Gear tag of the pause menu says how many are new.
28. The eight stats stand under the fox. While a Spare is selected, what it would add or take shows beside each, green
    for better and red for worse. When the worn piece is legendary, a Spare also says what power it would replace.
28b. Spares of a kind stand together, the rarest first, and a tile's edge has the colour of its rarity. The selected one
    says its rarity in words, and what it replaces.
29. (Gone with the Postbox rule: the action's place always holds an action when there is one.)

## Saving

The Satchel gives and takes its contents as plain values (`save_data()`, `load_data()`). A word it doesn't know is
left out.
