# Rounds: Dungeons after the first act

Status: ready-for-agent. The developer asked for Dungeons to go into with the same Character once the end boss is beaten,
and left every choice below to us. Each has its reason, so it can be overturned. Codex reviewed the first draft; where a
rule follows from that, its reason says so.

A postman's work is never done: the gardens past the Sorting room have had no post for years. From the **Depot** the
player goes out on a **Round**: three Dungeons in a row at one **Depth**, with a Guardian at the end. Finish it and the
next Depth opens.

## The rules

### The Depot

1. The Depot is a small Level with no Enemies: a Postbox, the postmaster bunny and two stairs. It comes after the ending of the act.
   *Why a place: walking up a stair is the game's own way of going somewhere, and the Postbox already makes a safe
   spot.*
2. One of the stairs goes to the next Depth, one past the deepest finished. The other goes two Depths above that,
   never above Depth 1, and isn't there until Depth 1 is finished. Beside each stands its Depth, its Seal and what the
   Seal does.
   *Why only two: "harder" and "easier" is the whole choice, and needs no menu. Why two Depths easier: a lucky Seal can
   carry a player deeper than they can hold, and one Depth easier would not free them (Codex).*
3. Points, Supports and Gear are changed here, as at any Postbox, and not inside a Round, as in any Dungeon.

### A Round

4. A Round is three Dungeons, each smaller than the test Dungeon: 3 to 5 rooms on the main path and 1 to 2 beside it. The
   stairs of the first two lead on to the next.
   *Why three small ones: about 6 to 8 minutes in all, a length for a phone.*
5. Every Exit is closed by a ribbon until the Registered Enemy in its room is dead.
   *Why: otherwise burrowing past everything to the last room is the best way to play (Codex).*
6. In the third Dungeon that Enemy is the Guardian: never staggered, with a longer Wind-up, twice the Health of a Registered
   one, and its Health on the Boss bar. From Depth 3 on it is the Hedge Warden or the Heron instead, and at every fifth
   Depth the Undelivered. These stand alone, with only the Depth's Health on top of what they have in the act.
   *Why never staggered: a bigger Enemy that can be kept staggered only takes longer to die (Codex). Why the old Boss: the
   player knows the fight, and sees how much stronger they are now. Why no more Health than the Depth's: the act's Bosses
   have plenty. A scripted player with every Skill beats the Undelivered of Depth 5 in a little over a minute, and with
   twice the Health it took more than two with one Skill.*
7. The Guardian leaves the Round's reward. Its stairs lead up to the Depot, and leaving by them finishes the Depth. The
   Depot then says how long the Round took and what it earned.
8. Health is full again in each Dungeon, as in every Level.
9. Death ends the Round and leads back to the Depot. The player keeps all they earned and picked up. Only the Round is
   lost. Dying on the way out counts as dying.
   *Why so mild: the lost time is enough, and nobody should fear trying one Depth deeper.*
10. The pause menu has a way back to the Depot inside a Round, which ends it as death does.
11. Skills, points and Gear can't be changed inside a Round, whatever the testing-aid Setting says.

### Depth

12. Each Depth past the first adds 20% of the kind's Health and 8% of its Damage, the Damage up to twice as much in all.
    *Why added and not multiplied: multiplied, Depth 10 has six times the Health, and fights only get longer (Codex). Why
    Damage slower: the player's Health hardly grows.*
13. A kill earns as much Experience as at Depth 1 times the Depth.
14. Enemy kinds join by Depth, each with a weight. Each Pack draws its kinds by the Dungeon's Seed.
    Scraps stand in twos where another kind has one. A room holds at most one bell ringer, two paper-plane throwers,
    two big hares, three rollers and three poppers.
    *Why so few: a room of throwers leaves nowhere to stand, and two bells call the whole Dungeon.*
15. A Registered Enemy is bigger, with red wax at its feet, three times the Health and half as much Damage again. It
    leaves the Drops of an elite; the Guardian those of a Boss, and from Depth 3 on Gear found nowhere else. Besides the one that keeps the Exit, one stands in a side room of each Dungeon, and one more every
    three Depths, as long as there are Packs to hold them.
    *Why in a side room: a reason to go there (Codex).*
16. Drops roll with the Depth as their level.

### Places

17. Every two Depths a Round goes to another place: the garden, the garden snowed in, a rabbit burrow full of mushrooms,
    and the garden at night with its lanterns still burning. From Depth 9 on they come round again. Only the prints, the
    paving and the light change, not the rooms.
    *Why two Depths each: a new place is a reward for going deeper, and nobody waits long for it. Why the floors stay calm
    and light: carrots, warning shapes and Drops have to be read on them.*

### Seals

18. From Depth 2 on, each Round carries one Seal, shown as each Dungeon begins:

| Seal | What it does |
|---|---|
| Express | Enemies walk 25% faster |
| Fragile | Enemies have 25% less Health and deal 30% more Damage |
| Bulk post | Packs hold 2 Enemies more, each with 20% less Health |
| Registered | Two more Registered Enemies in each Dungeon |

    *Why no Seal that only adds Health: it asks for nothing new, only for time (Codex).*
19. A Depth keeps its Seal until a Round is finished.
    *Why: else walking out and in again until an easy one comes is the best way to play (Codex).*

### Saving

20. One save, written by itself at every Level change, and when a Postbox is left or the game is closed or sent to the background.
21. It holds the Character level and Experience, the points left, the Skills with their points and Supports, the Skill
    bar, the Collection, Gear, the act's Level, the deepest Depth finished and how many Rounds were.
22. The title screen shows Continue when there is a Save. It leads to the start of the act's Level, or to the Depot once
    the act is finished. Start begins a new game, and asks once before it replaces a save.
23. A Round isn't saved: closing the game inside one leads back to the Depot.
    *Why: saving inside a Round would need every Enemy's state.*
24. A Node that no longer exists gives its points back, and anything else a newer version doesn't know is left out. A save
    that can't be read is set aside under another name, never deleted.

## What the balance was tried with

A scripted player that walks, keeps its distance and throws, but dodges no Wind-up, played whole Rounds with each Skill on
its own and with all five, two Seeds each, at Depths 1, 3, 6 and 10, with points and Gear as a player would have by then
(10, 16, 24 and 36 points). A Round took 2 to 6 minutes, with Burrow alone up to 11.

- Depth 1: nobody died. Depth 3: most died once. Depths 6 and 10: nought to three times, no more at 10 than at 6. So the
  Damage was raised from 6% to 8% a Depth.
  Played again with 8%, Depth 10 costs nought to four deaths, Carrot Throw alone the most.
- Sprout is the safest Skill and finishes among the fastest. Carrot Throw loses the most Health deeper down, and Burrow
  is the slowest. None of them is stuck.
- Without Gear, Carrot Throw alone can't get past a lid hare unless it lets itself be attacked first, which is that
  Enemy's lesson.
- All five together are clearly stronger than any one, as they should be.

## Order of building

1. Saving. 2. The Depot and Rounds with Depth. 3. Registered Enemies, the Guardian and Seals. 4. Balance over Depths 1
to 10, with all five Skills.
