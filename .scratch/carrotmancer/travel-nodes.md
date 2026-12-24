# Travel nodes

Status: ready-for-agent. The developer agreed to the layout on 24 December 2026 ("Looks good"), from a
[clickable prototype](https://claude.ai/artifact/2y3WFg6A9VWzSX2PfqHTSA) that started on these settings.

**The layout changed on 24 December 2026**: see [the five trees](../five-trees/spec.md). The bonuses are the same, but Heavy
carrots is called Sharper carrots, and Burrow's stand behind its big Nodes.

Small Nodes between the big ones of Carrot Throw's and Burrow's Skill trees, each with a minor bonus.

## Settled by the developer

1. A few travel nodes sit between the big Nodes. Their bonuses are a mix that needs no theme.
2. Points come one per Character level, from one pool shared by all Skills. That is
   a step of its own, and merges first.

## The prototype's settings, agreed

```text
                                  ┌─ Nimble paws ───┐
             ┌── Leftover carrot ─┤                 ├─ Super carrots
             │                    └─ Heavy carrots ─┘
Carrot Throw ┤
             │                    ┌─ Long arm ──────┐
             └── Sharper carrots ─┤                 ├─ Skewer
                                  └─ Fast carrots ──┘

Burrow ┬── Quick paws ─── Popping carrot
       └── Long tunnel ── Plough
```

| Travel node | Skill | Each of its 2 points |
|---|---|---|
| Nimble paws | Carrot Throw | 5% reduced Cooldown |
| Heavy carrots | Carrot Throw | 8% increased Damage |
| Long arm | Carrot Throw | 8% increased Range |
| Fast carrots | Carrot Throw | 10% increased Projectile speed |
| Quick paws | Burrow | 5% reduced Cooldown |
| Long tunnel | Burrow | 8% increased Range |

3. Between two big Nodes of Carrot Throw two travel nodes stand side by side. One point in **either** opens the
   next big Node. Both can be taken.
4. The first big Nodes of Carrot Throw stay one point away. Burrow has one travel node before each big Node.
5. The mix is written by hand and the same for every player, not rolled per Character.
6. No mana cost: the game has no mana.

## What it does to the Character level needed

Going straight there, at one point per Character level:

| | Before | Now |
|---|---|---|
| Leftover carrot, Sharper carrots | 2 | 2 |
| Super carrots, Skewer | 3 | 4 |
| Popping carrot, Plough | 2 | 3 |
| All six big Nodes | 7 | 11 |
| Every point of both trees | 9 | 21 |

## Claude's choices

- **Burrow's travel nodes come before any Damage**, so they change its Cooldown and Range: without a big Node Burrow
  hits nobody, and a Damage bonus would do nothing.
- **No Pierce** on a travel node: one more Enemy hit is a big Node's worth.
- The percentages are Increased and Reduced, so they add up with Sharper carrots and with Leftover carrot's 50%
  increased Cooldown.
- Taking back works as for any Node: the next big Node stays open while the other way still holds a point.
- On the Skill page a travel node is a smaller disc, with a press counted across the whole touch target, with its bonus under it in place
  of its title. Its panel shows the title. `TreeNode.is_travel` says which Nodes are drawn so; no rule reads it.
- Names, texts and all numbers are placeholders.
- Nothing of the Build is saved to disk, so no saved points need moving.
