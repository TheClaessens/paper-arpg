class_name Learning
extends Node
## Learning Skills (.scratch/learn-skills/spec.md): which Checkpoints (see GLOSSARY.md) the player reached,
## which Skills are open to learn now, and how many wait to be learned. All of it is worked out from the
## player's Character level and Skills, so the Save holds nothing of it. The Player hands itself over.

## Seconds between two points of Experience that top_up() earns.
const DRIP := 0.12

## The Checkpoints, from the lowest up.
@export var checkpoints: Array[Checkpoint] = []

var player: Player

var _topping_up := false


## How many Skills wait to be learned: one for each Checkpoint reached, less those learned. Never more than
## those Checkpoints have left.
func waiting() -> int:
	var left := 0
	var unknown := 0
	for checkpoint in checkpoints:
		var reached := checkpoint.level <= player.character_level.current
		if reached:
			left += 1
		for skill in checkpoint.skills:
			if player.knows(skill):
				left -= 1
			elif reached:
				unknown += 1
	return clampi(left, 0, unknown)


## The Skills the player could learn now: those of every Checkpoint reached that they don't have. Those of the
## first come alone until one of them is learned, since the Act can't be finished without Burrow.
func open() -> Array[PackedScene]:
	var skills: Array[PackedScene] = []
	for checkpoint in checkpoints:
		if checkpoint.level > player.character_level.current:
			break
		for skill in checkpoint.skills:
			if not player.knows(skill):
				skills.append(skill)
		if not has_learned():
			break
	return skills


## How many Skills came to wait with the last `gained` Character levels.
func came_with(gained: int) -> int:
	var current := player.character_level.current
	var came := 0
	for checkpoint in checkpoints:
		if checkpoint.level > current - gained and checkpoint.level <= current:
			came += 1
	return mini(came, waiting())


## Whether the player has a Skill of the first Checkpoint.
func has_learned() -> bool:
	return checkpoints.is_empty() or checkpoints[0].skills.any(player.knows)


## Learns the Skill of `scene` and puts it in `slot`. What was in there moves to the first empty slot, or
## with none stays in the Skill drawer. Nothing for a Skill that isn't open, or when none waits.
func learn(scene: PackedScene, slot: int) -> void:
	if waiting() == 0 or scene not in open():
		return
	var was: Array[Skill] = []
	for index in SkillBar.SLOTS:
		was.append(player.skill_bar.skill_in(index))
	player.learn(scene) # in the first empty slot, if any
	var learned := player.skills[-1]
	for index in SkillBar.SLOTS:
		if player.skill_bar.skill_in(index) == learned and index != slot:
			player.skill_bar.set_skill(index, was[slot])
	player.skill_bar.set_skill(slot, learned)


## Earns the player the Experience they still miss for the first Checkpoint, a point at a time as from kills.
func top_up() -> void:
	if _topping_up or has_learned():
		return
	_topping_up = true
	while player.character_level.current < checkpoints[0].level:
		player.character_level.earn(1)
		await get_tree().create_timer(DRIP, false).timeout
	_topping_up = false
