# Enemy attack

Status: done (merged with PR #112 on 2026-12-17)

Enemies hurt the player. The zombie gets the **Attack** and activates it when the player is within its **Range**, after a **Wind-up** (a new glossary term) that the player can read on the ground and step out of. Until now nothing in a **Dungeon** could lower the player's **Health**: the zombie's `Skills` node is empty, and `.scratch/combat/spec.md` left "Enemies hurting the player" out.

Most of what a **Hit** on the player needs is already built: **Factions** decide what a Skill hits, `Character._on_hit_taken()` takes the Damage, the player's **Standee** flashes and rocks without freezing the world (`.scratch/hit/spec.md`), the HUD shows the Health, and the game restarts the **Level** when the player dies (`scenes/game.gd`). One piece was missing: the player had no **Hurtbox**, so nothing could reach them. This step adds it to `characters/player/player.tscn`, an instance of `characters/hurtbox/hurtbox.tscn` with the same capsule as the player's body, as `.scratch/factions-health/spec.md` planned ("the player's Hurtbox is added in the same step that first lets an Enemy deal Damage"). Beyond that it adds only who activates the zombie's Skill, and when.

(Corrected after the build, 2026-12-16: the first version of this spec said everything was already built and missed the Hurtbox. The build added it.)

## Rules (settled with the developer, 2026-12-16)

1. **The zombie has the Attack**: the existing `skills/attack/attack.tscn`, instanced under the zombie's `Skills` node with the zombie's own numbers. No new Skill script.
2. **It starts a Wind-up** when all of these hold: it has a Skill, that Skill's **Cooldown** has run out, it is not staggered or already winding up, its target is alive, and the target's centre is within the Skill's Range of its own, measured on the ground.
3. **During the Wind-up it stands still** and faces the **Aim**. The Aim is the direction to the target at the moment the Wind-up starts and does not change after (developer: "Locked at the start"). The player can walk out of it.
4. **The ground shows what the Skill will reach** for the whole Wind-up (developer: "Wind-up, wedge on ground"): the Attack's own wedge, at the Skill's Range and **Sweep** along the Aim, fading in from nothing to the strength the swing's flash starts at. When the Skill activates, the existing swing flash takes over from there and fades out, so the wedge is brightest at the moment the Hit lands.
5. **When the Wind-up ends the Skill activates** along that Aim (`try_activate()`), and lands its Hit on whoever is inside then. Its Cooldown starts at that moment, as for every activation.
6. **A Stagger ends the Wind-up** (developer: "Stagger cancels it"): nothing is activated, no Cooldown starts, the wedge disappears. After the Stagger the zombie starts over by rule 2. A Hit whose Stagger is 0 does not end it.
7. **Dying ends the Wind-up** the same way.
8. **The player dying does not end it.** The Wind-up runs out and the swing hits nothing: a dead **Hurtbox** is on no layer. No code for this case.

Two edge rules added after code review (2026-12-16), both following from the rules above:

9. **A Wind-up of no length activates at once.** A `WindUp` whose `seconds` is 0 or less behaves as no `WindUp` at all, so setting it to 0 in the editor is a way to try the zombie without one. As first built, it made the zombie stand with the wedge lit and never attack.
10. **An activation that is refused leaves nothing on the ground.** If the Skill doesn't activate when the Wind-up runs out (a Health cost it can't pay), the wedge disappears. And a Wind-up never starts on a target standing exactly on the Enemy, where there is no direction to aim along.

A consequence of rule 6 to check in play: the player's Attack staggers (0.05 s) and has a Cooldown of 0.4 s, shorter than the Wind-up, so a player who keeps swinging at one zombie keeps it from ever attacking. The rest of its **Pack** still does.

## What to build

### `WindUp` component (`characters/wind_up/wind_up.gd`, `class_name WindUp`, a `Node`)

One job: it counts a Wind-up down. Modelled on `Stagger`.

- `@export var seconds := 0.5`: how long this Enemy's Wind-up lasts.
- `var aim: Vector3`: the Aim fixed at `start()`.
- `start(aim: Vector3) -> void`, `cancel() -> void`, `is_active() -> bool`.
- `advance(delta: float) -> bool`: runs it on, and answers true exactly once, on the call it runs out. A `delta` of 0 (a frozen frame, see "Frozen frames" in the conventions) changes nothing.

It is each Enemy kind's own node, as `Stagger` is: `enemy.gd` looks it up with `get_node_or_null(^"WindUp")`. An Enemy with a Skill and no `WindUp` activates the Skill at once by the same rules (a Wind-up of no length). Add one sentence on this to "Enemy kinds" in `docs/agents/godot-conventions.md`, next to the one about `Stagger`, and add the node to step 4 of "To add an Enemy kind".

### `Skill` (`skills/skill.gd`): showing a Wind-up

Two functions that do nothing in the base, so no existing Skill changes:

- `show_wind_up(aim: Vector3, seconds: float, modifiers: Array[Modifier]) -> void`: shows on the ground what an activation along `aim` would reach, building up over `seconds`.
- `hide_wind_up() -> void`: takes it away at once.

`Attack` implements both with its `Swing` wedge: it reads Range and Sweep from `snapshot(modifiers)`, places the wedge as `_show_swing()` does, and tweens the shader's `alpha` from 0 to 0.55 over `seconds`. `Attack` keeps its one running fade in a variable and kills it before starting another (the Wind-up's, the swing's, or on `hide_wind_up()`), so two tweens never write `alpha` in the same frame. 0.55, which `_show_swing()` also uses, becomes one constant.

The Wind-up stays outside `_activate()`, which still means "what the Skill does happens at that moment" (`.scratch/future-proofing-review/plan.md`, decision 6).

### `Enemy` (`characters/enemy/enemy.gd`)

In `_physics_process`, in this order:

1. Staggered (`_slide()` answers true): end any Wind-up (rule 6), then as today.
2. Winding up: stand still on `idle`, facing the Aim, without asking the `Chase` for a direction. When `advance(delta)` answers true, `try_activate(aim, activation_modifiers())`.
3. Rule 2 holds: `start()` the Wind-up, `show_wind_up()` on the Skill, and stand as in 2. Without a `WindUp` node, activate at once instead.
4. Otherwise chase, as today.

"Its Skill" is the first Skill under its `Skills` node. `_die()` ends any Wind-up (rule 7). Ending one is a single private function: `cancel()` on the component and `hide_wind_up()` on the Skill.

Rule 2's Range is the Skill's `range` as its scene writes it, not a Snapshot's: asking for a Snapshot every physics frame for every chasing Enemy costs a tag pass each time, and no Enemy has Modifiers today. Mark it in the code as `# shortcut: the Range as written, not the Snapshot's; change when an Enemy's Modifiers can change Range`.

### The zombie (`characters/enemy/zombie.tscn`)

- `Skills/Attack`: an instance of `attack.tscn` with `cooldown = 1.5`, `range = 1.4`, `sweep = 90.0`, `damage = 10.0`, `knockback = 0.0`, `stagger = 0.0`.
- `WindUp`: the component, `seconds = 0.5`.

These are starting numbers for the developer to tune in the editor. Two of them are constrained: the Range must be at least the `Chase`'s `resume_distance` (1.3), or a zombie standing between the two would neither walk nor attack; and the player has no `Stagger` node, so knockback and Stagger on a Hit to the player do nothing yet (glossary: "The player, for now, isn't staggered").

Written as text, so the editor resaves the scene once ("The open editor" in the conventions).

## Tests

- `tests/test_wind_up.gd`: active after `start()`; `advance()` answers true once, on the call that runs it out, and false after; `cancel()` ends it without `advance()` ever answering true; `advance(0.0)` changes nothing.
- `tests/test_enemy.gd`, with `Fixture.player()` and `Fixture.zombie_at()`:
  - a zombie with the player within Range starts a Wind-up and doesn't move;
  - with the player out of Range it starts none;
  - when the Wind-up runs out the player's Health is lower by the Attack's Damage, and the Attack is on Cooldown;
  - a player who left the wedge during the Wind-up keeps their Health (rule 3);
  - a staggering Hit on the zombie during the Wind-up: no Damage to the player, the Attack is not on Cooldown, the wedge's `alpha` is 0 (rule 6);
  - a Hit with a Stagger of 0 during the Wind-up doesn't end it;
  - a zombie killed during the Wind-up deals nothing (rule 7).
- `tests/test_attack.gd`: `show_wind_up()` places the wedge along the Aim at the Snapshot's Range; `hide_wind_up()` sets `alpha` to 0.
- `tools/check.sh` green. `tools/play_check.sh` on the branch and on `master`: report which cases' checksums changed. A case where a zombie reaches the player is expected to change; `swing`, `ball`, `pierce`, `fan`, `chain` and `burst` change only if a zombie gets within Range in them, so say for each changed case why.

## Left out

- A second **Enemy kind**, ranged Enemies, an Enemy with more than one Skill, and how an Enemy picks between Skills.
- A Stagger or knockback for the player.
- A pose for the zombie's Wind-up or swing: the Standee keeps `idle`. Art is the developer's.
- A colour of its own for an Enemy's wedge: it is the Attack's wedge as the player's swing draws it. If it is hard to tell from the player's own swing in play, that is a look for the developer to settle.
- Sound.
- Wind-ups for the player's Skills, and the Wind-up as a number **Modifiers** can change.

## Left for the developer

- A look in game: `dungeon` in the console, walk into a Pack. Tune the zombie's Cooldown, Range, Sweep, Damage and Wind-up in `zombie.tscn`.
- Reload the project in the editor and resave `zombie.tscn` once.
- Confirm the glossary's Wind-up entry.
