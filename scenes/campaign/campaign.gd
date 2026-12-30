class_name Campaign
extends RefCounted
## Each departure from the Depot has a fixed approach and an arena. A replay can
## have a different checkpoint from the next encounter on the player's route.

const GOLD: Array[int] = [40, 55, 80]
const ROOT := "res://scenes/campaign/"
const APPROACHES: Array[String] = ["fishing_quay", "tide_steps", "ferry_basin", "causeway", "survey_walk", "signal_tower"]
const ARENAS: Array[String] = ["net_sheds", "breakwater", "mooring_crab", "route_archive", "binder", "blind_press"]


static func approach(act: int, encounter: int) -> String:
	return ROOT + APPROACHES[_index(act, encounter)] + ".tscn"


## What the banner says on the way in.
static func approach_title(act: int, encounter: int) -> String:
	return APPROACHES[_index(act, encounter)].capitalize()


static func arena(act: int, encounter: int) -> String:
	return ROOT + ARENAS[_index(act, encounter)] + ".tscn"


# The campaign's Acts are 2 and 3, with three encounters each.
static func _index(act: int, encounter: int) -> int:
	return (act - 2) * 3 + encounter


static func can_resume(path: String, act: int, step: int) -> bool:
	if act in [2, 3]:
		for encounter in step + 1:
			if path == approach(act, encounter) or path == arena(act, encounter):
				return true
	return false


static func gold(encounter: int, replay: bool) -> int:
	return 15 if replay else GOLD[encounter]


static func scrap(encounter: int, replay: bool) -> int:
	return 1 if replay else encounter + 2
