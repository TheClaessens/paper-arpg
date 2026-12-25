extends Node
## Starts the game in the Level named by the environment variable PLAY_LEVEL, set by the Level panel. It is not
## a session of the player's: there is no Save.

const GAME := preload("res://scenes/game.tscn")
const FIRST_LEVEL := "res://scenes/first_act/garden_gate.tscn"
const CARROT_THROW := preload("res://skills/carrot_throw/carrot_throw.tscn")


func _ready() -> void:
	var path := OS.get_environment("PLAY_LEVEL")
	SaveGame.current = null
	var game := GAME.instantiate() as Game
	game.opening_level = load(path) as PackedScene
	game.starting_skills = skills_before(path)
	add_child(game)


## The Skills the player has when the act gets to the Level at `path`: Carrot Throw and those that came by post
## in the Levels before it. All of the act's when it never gets there.
static func skills_before(path: String) -> Array[PackedScene]:
	var skills: Array[PackedScene] = [CARROT_THROW]
	var at := FIRST_LEVEL
	while at != path and at != "":
		var level := (load(at) as PackedScene).instantiate() as ActLevel
		var parcel := level.get_node_or_null(^"Parcel") as Parcel
		if parcel:
			skills.append(parcel.skill)
		at = level.next
		level.free()
	return skills
