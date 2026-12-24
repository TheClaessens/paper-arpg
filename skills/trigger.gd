class_name Trigger
extends Resource
## A Trigger (see GLOSSARY.md): "when this happens, do that", carried by a Modifier. At its moment it
## bursts there (see Burst), gives a Timed Modifier (see Character.give()), leaves something in the
## world, or several of these, or it gives Super carrots. It fires from an activation's Snapshot, for
## the Modifiers that applied (see Snapshot.triggers()). Each moment is one place in the code, which
## calls fire() or, after an activation, give_all().

## The moments a Trigger fires at. Saved as numbers: only ever added to at the end.
enum When {
	ACTIVATION, ## A Skill activated, after it did what it does (see Skill.try_activate()).
	KILL, ## Its Hit killed a Character, where that Character stood.
	END, ## Its projectile ended, on the ground under it.
	CARROT_PICKUP, ## The player's Character picked up a carrot (see Player.pick_up_carrot()). Only in a Node.
	CARROT_SET_OFF, ## Burrow set off a left-behind carrot, at that carrot (see LeftBehindCarrot.go_off()).
}

## When it fires.
@export var when := When.ACTIVATION
## Whether it bursts at its moment. An activation has no Hit to burst with, so never there.
@export var burst := false
## The Timed Modifier it gives the Character that activated, or null.
@export var give: Modifier
## What it leaves on the ground behind the first Character its projectile's Hit landed on, a scene whose
## root is a Node3D, such as Carrot Throw's left-behind carrot; or null. Only at END, and nothing
## for a projectile that hit no one (see Projectile).
@export var leaves: PackedScene
## How many Super carrots it gives the player's Character. Only at CARROT_PICKUP, where it is all a
## Trigger does.
@export var super_carrots := 0


## Fires `hit`'s Triggers for `when` at `point`, on the ground: one Burst if any of them bursts
## (see Burst.land() for `beside`, `along` and `skip`), unless a Burst is landing right now, so
## nothing a Burst sets off bursts; then each Timed Modifier they give, to the Hit's dealer.
static func fire(when: When, hit: Hit, beside: Node3D, point: Vector3, along: Vector3, skip: Array[Hurtbox] = []) -> void:
	var triggers := hit.snapshot.triggers(when)
	if not Burst.is_landing() and triggers.any(func(trigger: Trigger) -> bool: return trigger.burst):
		Burst.land(hit, beside, point, along, skip)
	give_all(triggers, hit.dealer)


## Gives `receiver` the Timed Modifier of each of `triggers` that gives one, in order. A null
## receiver (a dealer freed since) is given nothing.
static func give_all(triggers: Array[Trigger], receiver: Character) -> void:
	if receiver == null:
		return
	for trigger in triggers:
		if trigger.give:
			receiver.give(trigger.give)


## Leaves what each of `triggers` leaves at `at`, on the ground, in the world beside `beside`.
static func leave_all(triggers: Array[Trigger], beside: Node3D, at: Vector3) -> void:
	for trigger in triggers:
		if trigger.leaves:
			var left: Node3D = trigger.leaves.instantiate()
			beside.add_sibling(left)
			left.global_position = at
