extends Node
## Starts the game in the Level named by the environment variable PLAY_LEVEL, set by the Level panel. It is not
## a session of the player's: there is no Save.

const GAME := preload("res://scenes/game.tscn")
const FIRST_LEVEL := "res://scenes/first_act/garden_gate.tscn"
const PLAYER := preload("res://characters/player/player.tscn")
const CARROT_THROW := preload("res://skills/carrot_throw/carrot_throw.tscn")


func _ready() -> void:
	var path := OS.get_environment("PLAY_LEVEL")
	SaveGame.current = null
	var game := GAME.instantiate() as Game
	game.opening_level = load(path) as PackedScene
	game.starting_skills = skills_before(path)
	add_child(game)


## The Skills the player can have when the act gets to the Level at `path`: Carrot Throw and one for each
## Checkpoint the Enemies of the Levels before it lead to, in the order of the Checkpoints. All of the act's when
## it never gets there.
static func skills_before(path: String) -> Array[PackedScene]:
	var player := PLAYER.instantiate() as Player # only to read from
	var level := player.get_node(^"CharacterLevel") as CharacterLevel
	var at := FIRST_LEVEL
	while at != path and at != "":
		var before := (load(at) as PackedScene).instantiate() as ActLevel
		level.earn(before.get_node(^"Enemies").get_child_count() * level.experience_per_kill)
		at = before.next
		before.free()
	var skills: Array[PackedScene] = [CARROT_THROW]
	var picks := 0
	var opened: Array[PackedScene] = []
	for checkpoint in (player.get_node(^"Learning") as Learning).checkpoints:
		if checkpoint.level <= level.current:
			picks += 1
			opened.append_array(checkpoint.skills)
	player.free()
	skills.append_array(opened.slice(0, picks))
	return skills
