# Five Preview plans from the fourth study

These plans produced the study’s five extra silent films. Keep the existing recordings for the other four Skills and 23 Nodes. The filmed actions use the study’s version of the game at `bafc3896`. Confirm the Skill names, Node numbers and timing against the current tree when filming again.

During the Preview step, use the paths below for the plans and follow [the filming script](../../tools/film_previews.sh) and [stage directions](../../tools/preview/stage.gd). Attach the resulting local film to its Skill or Node. Keep the filename and the content reference together. The plans below are documentation. This spec adds no playable assets.

| Skill | Film | Check in the player |
| --- | --- | --- |
| Attack | Attack | Three satchel swings are visible. |
| Carrot Throw | Carrot Throw | Two straight throws land on the hare. |
| Fireball | Fireball | The flaming letter reaches the pair and bursts. |
| Carrot Throw | Rapid carrots | Two throws, then four over the same interval. The second half carries the Node picture. |
| Carrot Patch | Golden bed | Compare enemies walking through the bed before and after a Super carrot is spent. |

## `skills/attack/previews/attack.cfg`

```ini
[film]
level="res://scenes/first_act/garden_gate.tscn"
spot=Vector2(5.5, 28.5)
size=3.6
ahead=0.6
skill="Attack"

[without]
seconds=2.35
enemies=[["bell_hare", 1.15, 0.0, 200.0]]
steps=[[0.35, "use 1 0"], [1.00, "use 1 0"], [1.70, "use 1 0"]]
```

## `skills/carrot_throw/previews/carrot_throw.cfg`

```ini
[film]
level="res://scenes/first_act/garden_gate.tscn"
spot=Vector2(5.5, 28.5)
size=4.2
ahead=1.6
skill="Carrot Throw"

[without]
seconds=2.8
enemies=[["bell_hare", 2.7, 0.0, 200.0]]
steps=[[0.40, "use 1 0"], [2.00, "use 1 0"]]
```

## `skills/fireball/previews/fireball.cfg`

```ini
[film]
level="res://scenes/first_act/garden_gate.tscn"
spot=Vector2(5.5, 28.5)
size=4.2
ahead=1.6
skill="Fireball"

[without]
seconds=2.8
enemies=[["bell_hare", 2.85, 0.0, 200.0], ["bell_hare", 3.45, 0.65, 200.0]]
steps=[[0.40, "use 1 0"]]
```

## `skills/carrot_throw/previews/rapid_carrots.cfg`

```ini
[film]
level="res://scenes/first_act/garden_gate.tscn"
spot=Vector2(5.5, 28.5)
size=4.2
ahead=1.6
skill="Carrot Throw"
node=2

[without]
seconds=2.65
enemies=[["bell_hare", 2.7, 0.0, 400.0]]
steps=[[0.2, "use 1 0"], [1.73, "use 1 0"]]

[with]
seconds=2.65
enemies=[["bell_hare", 2.7, 0.0, 400.0]]
steps=[[0.2, "use 1 0"], [0.85, "use 1 0"], [1.5, "use 1 0"], [2.15, "use 1 0"]]
```

## `skills/carrot_patch/previews/golden_bed.cfg`

```ini
[film]
level="res://scenes/first_act/garden_gate.tscn"
spot=Vector2(5.5, 28.5)
size=4.6
ahead=1.7
skill="Carrot Patch"
node=3

[without]
seconds=3.0
enemies=[["zombie", 4.6, 0.1, 200.0, true], ["zombie", 4.3, -0.8, 200.0, true]]
steps=[[0.2, "use 2.4 0"]]

[with]
seconds=3.0
enemies=[["zombie", 4.6, 0.1, 200.0, true], ["zombie", 4.3, -0.8, 200.0, true]]
steps=[[0.0, "supercarrots 1"], [0.2, "use 2.4 0"]]
```
