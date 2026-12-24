# Hold to aim on a controller

Status: built, waiting for playtest

On a controller a press of a Skill slot activated its Skill at once, straight ahead or auto-aimed. That is too coarse for a Skill that lands on a spot, such as Burrow. Holding the button now aims it first, by the rule touch already has.

## The rules

1. **Only a controller's button, and only a Skill whose Aim mode waits for the lift** (Line and Spot: Carrot Throw, Fireball, Burrow, Sprout, Carrot Patch, Carrot Rain). The Attack still goes off on the press and repeats while held. Keys and mouse still activate on the press, as the cursor already aims.
2. **A quick press** (let go within 0.2 s) activates the Skill as a tap on touch does: auto-aimed, and a movement Skill straight ahead, its full Range. It goes off as the button is let go of, not as it goes down.
3. **Holding longer shows the aim**, with touch's own marker, and letting go activates the Skill there.
4. **The left stick aims**, because the right thumb is on the button. The right stick aims too, and leads while it is pushed. A Skill aimed in a direction goes the way the stick points. One aimed at a spot goes as far as the stick is pushed: all the way is the full Range.
5. **The Character stands still while its aim shows**, and turns to where the stick points. Before that (the first 0.2 s) it keeps walking, so a quick press never breaks its stride.
6. **With both sticks at rest** the marker shows where a quick press would go, and letting go does that. A stick let go together with the button springs back a moment earlier: a push within the last 0.1 s still counts, so the Skill goes where the marker was, not to the Character's feet. Let go of earlier, the stick has still turned the Character, so the Skill goes straight ahead that way.
7. **LB cancels.** An "LB Cancel" Controller hint shows by the Skill bar while an aim shows. The button that was held then does nothing until it is pressed again.
8. **One aim at a time.** Pressing another Skill's button, the Attack's too, lets go of the first, which goes off where it was aimed. Two quick presses that overlap so both count, in order. A button whose Skill can't activate now (its Cooldown) changes nothing and starts no aim.
9. **A pause, the app losing focus, a controller that disconnects, death, or a change of the slot's Skill** ends the aim and activates nothing.
10. **Within reach of a Villager** the main slot talks on the press, whatever its Skill. A press that began out of reach still activates its Skill when let go of within reach.

## Where it lives

- `Controls` says whether a slot was pressed on a controller, reads which way the sticks aim (`aim_push()`), and hears `cancel_aim` (LB).
- `ControllerAim`, a new component of the Player, knows which slot's button is held to aim and for how long. It knows nothing of Skills.
- `Player` turns the push into an Aim with `AimMode.aim_from_drag()`, the function touch uses, and shows it with `show_aim()`.
- `SkillBarHud` shows the hint.

## For the playtest

Whether 0.2 s, standing still and the left stick's precision feel right can only be judged with a controller in hand. The time is `ControllerAim.hold_time`.
