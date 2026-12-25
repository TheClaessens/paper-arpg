class_name SaveGame
extends RefCounted
## The Save (see GLOSSARY.md): what one player keeps between sessions, in one file. The title screen makes
## it `current`, a new one or the one read(); while there is one, the game scene fills it and writes it
## (Game.save()). Without one, as for the title's Dungeon button and in the tests, nothing is written.
## It names Skills, Nodes and Supports by their files and ids, so a later version of the game leaves out
## what it no longer has, and the points of a Node that is gone come back to the player.

## Version 2 has Gear with Stats, and powers on legendary Gear only.
const VERSION := 2

## The file. A test puts it elsewhere.
static var path := "user://save.json"
## The one being played, or null while nothing is to be saved.
static var current: SaveGame

## The Level to go on in: the scene of the Act's Level last entered.
var level := ""
## Whether the Act is finished: the player goes on in the Depot.
var act_finished := false
## The deepest Depth finished, or 0 for none.
var deepest := 0
## How many Rounds were finished.
var rounds := 0
## The Tips done or skipped (see Tips).
var tips: Array[String] = []
## What the player's Character has (see keep()). Empty until it was first kept.
var character := {}


## The file of the Level to go on in: the Depot after the Act. Empty for one that isn't the game's own.
func level_file() -> String:
	if act_finished:
		return Game.DEPOT
	return level if _is_the_games(level) else ""


## Whether there is a Save to go on with.
static func exists() -> bool:
	return FileAccess.file_exists(path)


## The Save in the file, or null without one that can be read. One that can't be read is set aside under
## another name, never deleted. One of an older version is copied first, since playing on changes it.
static func read() -> SaveGame:
	if not exists():
		return null
	var json := JSON.new()
	var data: Dictionary = {}
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		data = json.data
	if not data.has("version"):
		var aside := 1
		while FileAccess.file_exists("%s.unreadable-%d" % [path, aside]):
			aside += 1
		DirAccess.rename_absolute(path, "%s.unreadable-%d" % [path, aside])
		return null
	if _whole(data["version"]) < VERSION:
		_copy_aside(_whole(data["version"]))
	var save := SaveGame.new()
	save.level = str(data.get("level", ""))
	save.act_finished = _is_true(data.get("act_finished"))
	save.deepest = maxi(0, _whole(data.get("deepest")))
	save.rounds = maxi(0, _whole(data.get("rounds")))
	for tip: Variant in _array(data.get("tips")):
		save.tips.append(str(tip))
	save.character = _dictionary(data.get("character"))
	return save


# Copies the file, of version `version`, to a name beside it that holds nothing else. Once: not again while
# the file is still the same.
static func _copy_aside(version: int) -> void:
	var text := FileAccess.get_file_as_string(path)
	var number := 1
	var copy := "%s.version-%d-%d" % [path, version, number]
	while FileAccess.file_exists(copy):
		if FileAccess.get_file_as_string(copy) == text:
			return
		number += 1
		copy = "%s.version-%d-%d" % [path, version, number]
	if DirAccess.copy_absolute(path, copy) != OK:
		push_error("Couldn't copy the old Save to %s" % copy)


## Writes it to the file: whole to another file first, so a game stopped halfway leaves the old one.
func write() -> Error:
	var data := {
		"version": VERSION,
		"level": level,
		"act_finished": act_finished,
		"deepest": deepest,
		"rounds": rounds,
		"tips": tips,
		"character": character,
	}
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	var error := file.get_error()
	file.close()
	return error if error != OK else DirAccess.rename_absolute(fresh, path)


## Keeps what `player` has now: Character level, Experience, points left, Skills with their points and
## Supports, the Skill bar, the Collection and the Satchel.
func keep(player: Player) -> void:
	var skills: Array[Dictionary] = []
	for skill in player.skills:
		var ranks := {}
		for node in skill.ranks:
			ranks[node.resource_scene_unique_id] = skill.ranks[node]
		var sockets := {}
		for node in skill.socketed:
			sockets[node.resource_scene_unique_id] = skill.socketed[node].resource_path
		skills.append({"scene": skill.scene_file_path, "ranks": ranks, "sockets": sockets})
	var bar: Array[String] = []
	for slot in SkillBar.SLOTS:
		var skill := player.skill_bar.skill_in(slot)
		bar.append(skill.scene_file_path if skill else "")
	character = {
		"level": player.character_level.current,
		"experience": player.character_level.experience,
		"points": player.build.points,
		"skills": skills,
		"bar": bar,
		"collection": player.build.collection.map(func(support: Modifier) -> String: return support.resource_path),
		"satchel": player.satchel.save_data(),
	}


## Gives `player` what was kept, in place of what it has. Nothing if nothing was kept yet.
func give_to(player: Player) -> void:
	if character.is_empty():
		return
	player.start_with([])
	player.character_level.current = maxi(1, _whole(character.get("level")))
	player.character_level.experience = clampi(_whole(character.get("experience")), 0, player.character_level.needed() - 1)
	player.character_level.changed.emit()
	var points := maxi(0, _whole(character.get("points")))
	player.satchel.load_data(_dictionary(character.get("satchel")))
	player.build.collection.clear()
	for support_path: Variant in _array(character.get("collection")):
		var support := _load(support_path) as Modifier
		if support:
			player.build.add_support(support)
	for entry: Variant in _array(character.get("skills")):
		points += _give_skill(player, _dictionary(entry))
	player.build.points = points
	player.build.points_changed.emit()
	var bar := _array(character.get("bar"))
	for slot in SkillBar.SLOTS:
		player.skill_bar.set_skill(slot, _skill_of(player, bar[slot]) if slot < bar.size() else null)


# Gives `player` the Skill of `entry` with its points and Supports. Returns the points that found no Node.
# Invested one by one, so a tree that changed since holds nothing its own rules refuse.
static func _give_skill(player: Player, entry: Dictionary) -> int:
	var wanted := _dictionary(entry.get("ranks"))
	var left := 0
	for id: String in wanted:
		left += maxi(0, _whole(wanted[id]))
	var sockets := _dictionary(entry.get("sockets")).duplicate() # what finds no Socket stays in it
	var scene := scene_of(entry.get("scene"), Skill)
	if scene == null:
		for id: String in sockets:
			_give_support(player, sockets[id])
		return left
	player.learn(scene)
	var skill := _skill_of(player, scene.resource_path)
	var going := true
	while going: # a Node may come before the one that opens it
		going = false
		for node in skill.tree_nodes():
			while skill.rank(node) < _whole(wanted.get(node.resource_scene_unique_id)) and skill.invest(node):
				left -= 1
				going = true
	for node in skill.tree_nodes():
		var support := _load(sockets.get(node.resource_scene_unique_id)) as Modifier
		if support and not skill.socket(node, support):
			sockets.erase(node.resource_scene_unique_id) # it fits
	for id: String in sockets:
		_give_support(player, sockets[id])
	return left


# The Support at `file` goes to the Collection: its Socket or its Skill is gone, or it doesn't fit any more.
static func _give_support(player: Player, file: Variant) -> void:
	var support := _load(file) as Modifier
	if support:
		player.build.add_support(support)


static func _skill_of(player: Player, scene_path: Variant) -> Skill:
	for skill in player.skills:
		if skill.scene_file_path == scene_path:
			return skill
	return null


## The scene at `file` when its root is a `root`, else null.
static func scene_of(file: Variant, root: Script) -> PackedScene:
	var scene := _load(file) as PackedScene
	if scene == null:
		return null
	var probe := scene.instantiate()
	var fits := is_instance_of(probe, root)
	probe.free()
	return scene if fits else null


# The resource at `file`, or null for one the game doesn't have. Only the game's own files: a Save is only
# text.
static func _load(file: Variant) -> Resource:
	if not file is String or not _is_the_games(file as String):
		return null
	return load(file as String)


static func _is_the_games(file: String) -> bool:
	return file.begins_with("res://") and ResourceLoader.exists(file)


# What the file holds may be anything, and what keep() holds has whole numbers that aren't floats yet:
# each of these gives an empty value for one of another type.
static func _whole(value: Variant) -> int:
	if value is int:
		return value
	return int(value as float) if value is float else 0


static func _is_true(value: Variant) -> bool:
	return value is bool and value


static func _dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _array(value: Variant) -> Array:
	return value if value is Array else []
