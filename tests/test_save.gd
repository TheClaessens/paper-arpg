extends GutTest
## The Save (.scratch/rounds/spec.md, rules 19 to 23): what is kept, what a later version of the game does
## with what it no longer has, and what the title screen offers.

const Fixture := preload("res://tests/fixture.gd")
const FIRST_ACT := preload("res://scenes/first_act/first_act.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")
const TITLE_SCREEN := preload("res://ui/title_screen.tscn")
const CARROT_THROW := preload("res://skills/carrot_throw/carrot_throw.tscn")
const BURROW := preload("res://skills/burrow/burrow.tscn")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const FALLEN_ARCH := "res://scenes/first_act/fallen_arch.tscn"
const FOLDER := "user://test_save"

var _real_path := SaveGame.path


var _in_tree: Player
var _socket: TreeNode # the Node a test made a Socket: every Carrot Throw shares it


func before_each() -> void:
	_in_tree = null
	DirAccess.make_dir_recursive_absolute(FOLDER)
	SaveGame.path = FOLDER + "/save.json"


func after_each() -> void:
	if _socket:
		_socket.is_socket = false
		_socket = null
	SaveGame.current = null
	SaveGame.path = _real_path
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(FOLDER)


# A new player in the tree, in place of the one before: only one can hold the Console's commands.
func _player(scenes: Array[PackedScene] = []) -> Player:
	if _in_tree:
		remove_child(_in_tree)
	var player: Player = PlayerScene.instantiate()
	add_child(player)
	autofree(player)
	_in_tree = player
	player.start_with(scenes)
	return player


# Writes what `player` has and reads it into a new player.
func _through_the_file(player: Player) -> Player:
	var save := SaveGame.new()
	save.keep(player)
	assert_eq(save.write(), OK)
	var other := _player()
	SaveGame.read().give_to(other)
	return other


# Puts every point it can into `skill`, the Sockets' too.
func _fill(player: Player, skill: Skill) -> void:
	player.build.points = 200
	var going := true
	while going:
		going = false
		for node in skill.tree_nodes():
			while player.build.invest(skill, node).refusal.is_empty():
				going = true


func test_everything_the_player_has_comes_back() -> void:
	var player := _player([CARROT_THROW, BURROW])
	var throw := player.skills[0]
	_fill(player, throw)
	player.build.points = 3
	player.character_level.earn(17)
	var points := player.build.points
	player.build.add_support(PIERCE)
	player.skill_bar.set_skill(0, player.skills[1])
	player.skill_bar.set_skill(1, null)
	player.skill_bar.set_skill(4, throw)

	var back := _through_the_file(player)
	assert_eq(back.character_level.current, player.character_level.current)
	assert_eq(back.character_level.experience, player.character_level.experience)
	assert_eq(back.build.points, points)
	assert_eq(back.build.collection, [PIERCE] as Array[Modifier])
	assert_eq(back.skills.size(), 2)
	assert_eq(back.skills[0].ranks, throw.ranks)
	assert_eq(back.skill_bar.skill_in(0), back.skills[1])
	assert_null(back.skill_bar.skill_in(1))
	assert_eq(back.skill_bar.skill_in(4), back.skills[0])


func test_the_gear_and_its_stamps_come_back() -> void:
	var player := _player([CARROT_THROW])
	var paw: GearPiece = load("res://characters/player/gear/pieces/zombie_hare_paw.tres")
	var thorn: Stamp = load("res://loot/stamps/thorn_1.tres")
	player.satchel.start_anew()
	Fixture.gear(player, &"zombie", Rarity.Tier.RARE)
	player.satchel.gain(thorn)
	assert_eq(player.satchel.wear(player.satchel.first(paw)), "")
	var back := _through_the_file(player)
	assert_true(back.satchel.is_worn(back.satchel.first(paw)))
	assert_eq(back.satchel.stamps, [thorn] as Array[Stamp])


# No tree of the game's own has a Socket yet, so one of Carrot Throw's Nodes is one for this test.
func test_a_socketed_support_comes_back_in_its_socket() -> void:
	var player := _player([CARROT_THROW])
	var throw := player.skills[0]
	_socket = throw.tree_nodes()[0]
	_socket.is_socket = true
	player.build.points = 1
	player.build.add_support(PIERCE)
	assert_eq(player.build.invest(throw, _socket).refusal, "")
	assert_eq(player.build.socket_support(throw, _socket, PIERCE).refusal, "")
	var back := _through_the_file(player)
	assert_eq(back.skills[0].socketed, {_socket: PIERCE} as Dictionary[TreeNode, Modifier])
	assert_eq(back.build.collection, [] as Array[Modifier])


# Rule 24.
func test_points_of_a_node_that_is_gone_come_back() -> void:
	var player := _player([CARROT_THROW])
	player.build.points = 2
	assert_eq(player.build.invest(player.skills[0], player.skills[0].tree_nodes()[0]).refusal, "")
	var save := SaveGame.new()
	save.keep(player)
	var skills: Array = save.character["skills"]
	(skills[0]["ranks"] as Dictionary)["gone"] = 4
	skills.append({"scene": "res://skills/gone.tscn", "ranks": {"a": 2, "b": 1}, "sockets": {}})
	(save.character["collection"] as Array).append("res://gone.tres")
	assert_eq(save.write(), OK)
	var back := _player()
	SaveGame.read().give_to(back)
	assert_eq(back.build.points, 1 + 4 + 3)
	assert_eq(back.skills.size(), 1)
	assert_eq(back.build.collection.size(), 0)


# Every Node of every tree has an id of its own, and an exported game's packed trees keep them.
func test_nodes_keep_their_ids_when_packed() -> void:
	var player: Player = PlayerScene.instantiate()
	add_child_autofree(player)
	for skill in player.skills:
		if skill.tree == null:
			continue
		var ids := skill.tree.nodes.map(func(node: TreeNode) -> String: return node.resource_scene_unique_id)
		assert_false("" in ids, skill.title)
		var packed := FOLDER + "/tree.res"
		assert_eq(ResourceSaver.save(skill.tree, packed), OK)
		var tree := ResourceLoader.load(packed, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as SkillTree
		assert_eq(tree.nodes.map(func(node: TreeNode) -> String: return node.resource_scene_unique_id), ids, skill.title)


func test_a_file_that_cannot_be_read_is_set_aside() -> void:
	for text: String in ["", "not json", "[1]", "{}"]:
		var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		assert_null(SaveGame.read(), text)
		assert_false(SaveGame.exists(), text)
	assert_gt(DirAccess.get_files_at(FOLDER).size(), 0, "still there under another name")


func test_values_of_a_wrong_type_do_no_harm() -> void:
	var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_string('{"version":1,"level":3,"deepest":"x","act_finished":1,"character":{"level":[],"experience":-4,"points":null,"skills":[1,{"scene":7}],"bar":"no","collection":{}}}')
	file.close()
	var back := _player()
	SaveGame.read().give_to(back)
	assert_eq(back.character_level.current, 1)
	assert_eq(back.build.points, 0)
	assert_eq(back.skills.size(), 0)


func test_the_game_goes_on_in_the_level_it_was_left_in() -> void:
	SaveGame.current = SaveGame.new()
	var game := await _start_act()
	assert_true(SaveGame.exists(), "written as the Level starts")
	game.player.learn(BURROW)
	game.player.build.points = 2
	game.change_level((load(FALLEN_ARCH) as PackedScene).instantiate() as Node3D)
	game.get_parent().free()

	SaveGame.current = SaveGame.read()
	game = await _start_act()
	assert_eq((game.world.get_node("FallenArch") as Node3D).scene_file_path, FALLEN_ARCH)
	assert_true(game.player.knows(BURROW))
	assert_eq(game.player.build.points, 2)


func test_a_save_of_an_older_version_is_copied_before_it_changes() -> void:
	var old := JSON.stringify({"version": 1, "character": {"satchel": {"gear": {"zombie": ["thorn_1"]}, "worn": {"paw": "zombie"}}}})
	for text: String in [old, old, old + " "]: # read twice, then another one
		var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SaveGame.read()
	var player := _player()
	SaveGame.read().give_to(player)
	var save := SaveGame.new()
	save.keep(player)
	save.write()
	SaveGame.read() # of this version: no copy
	var files := Array(DirAccess.get_files_at(FOLDER))
	files.sort()
	assert_eq(files, ["save.json", "save.json.version-1-1", "save.json.version-1-2"])
	assert_eq(FileAccess.get_file_as_string(SaveGame.path + ".version-1-1"), old, "as it was")
	assert_ne(FileAccess.get_file_as_string(SaveGame.path), old)


func test_a_copy_that_cannot_be_written_leaves_the_older_save() -> void:
	var old := JSON.stringify({"version": 1, "level": FALLEN_ARCH})
	var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_string(old)
	file.close()
	var in_the_way := SaveGame.path + ".version-1-1.new"
	DirAccess.make_dir_absolute(in_the_way) # a folder can't be opened as a file
	assert_eq(SaveGame.read().level, FALLEN_ARCH)
	assert_push_error("Couldn't copy the old Save")
	DirAccess.remove_absolute(in_the_way)
	assert_eq(FileAccess.get_file_as_string(SaveGame.path), old)
	assert_eq(DirAccess.get_files_at(FOLDER), PackedStringArray(["save.json"]))


func test_a_save_that_cannot_be_written_leaves_the_old_one() -> void:
	var save := SaveGame.new()
	save.rounds = 1
	assert_eq(save.write(), OK)
	var in_the_way := SaveGame.path + ".new"
	DirAccess.make_dir_absolute(in_the_way) # a folder can't be opened as a file
	save.rounds = 2
	assert_ne(save.write(), OK)
	DirAccess.remove_absolute(in_the_way)
	assert_eq(SaveGame.read().rounds, 1)


func test_the_satchel_comes_back() -> void:
	SaveGame.current = SaveGame.new()
	var game := await _start_act()
	var piece: GearPiece = game.player.appearance.body.pieces.filter(func(each: GearPiece) -> bool: return not each.is_natural() and not game.player.satchel.owns(each))[0]
	Fixture.gear(game.player, piece.word)
	game.player.satchel.gain(Stamp.named(Stamp.KINDS[0], 2))
	game.save()
	game.get_parent().free()

	SaveGame.current = SaveGame.read()
	game = await _start_act()
	assert_true(game.player.satchel.owns(piece))
	assert_eq(game.player.satchel.stamps.size(), 1)


# The ending goes on with the Save in memory, not the one in the file.
func test_going_on_without_reading_the_file_keeps_everything() -> void:
	SaveGame.current = SaveGame.new()
	var game := await _start_act()
	game.player.character_level.earn(30)
	game.player.build.points = 3
	var level := game.player.character_level.current
	game.save()
	game.get_parent().free()

	game = await _start_act()
	assert_gt(level, 1)
	assert_eq(game.player.character_level.current, level)
	assert_eq(game.player.build.points, 3)


func test_scenes_of_the_wrong_kind_and_missing_skills_start_the_act() -> void:
	var save := SaveGame.new()
	save.level = "res://ui/title_screen.tscn"
	save.character = {"level": 5.0, "skills": [{"scene": "res://characters/enemy/zombie.tscn", "ranks": {"a": 2.0}}]}
	SaveGame.current = save
	var game := await _start_act()
	assert_true(game.world.has_node("GardenGate"))
	assert_eq(game.player.skills.size(), 1, "the Act's first Skill")
	assert_eq(game.player.build.points, 2, "the points of the other come back")


func test_what_lies_on_the_ground_comes_along_when_the_level_restarts() -> void:
	var game := await _start_act()
	var level: WeakRef = weakref(game.world.get_child(-1))
	game.player.drops._put([Stamp.named(Stamp.KINDS[0], 1)], 9, level, Vector3(50, 0, 50))
	await get_tree().process_frame
	assert_eq(game.player.satchel.stamps.size(), 0)
	game._restart_level()
	assert_eq(game.player.satchel.stamps.size(), 1)
	assert_eq(game.player.satchel.gold, 9)


func test_leaving_with_the_special_piece_on_the_ground_shows_it_first() -> void:
	SaveGame.current = SaveGame.new()
	var game := await _start_act()
	var special: GearPiece = game.player.appearance.body.pieces.filter(func(each: GearPiece) -> bool: return each.is_special)[0]
	var level: WeakRef = weakref(game.world.get_child(-1))
	game.player.drops._put([Gear.rolled(special, Rarity.Tier.LEGENDARY, 0, game.player.drops.rolls)], 0, level, Vector3(50, 0, 50))
	await get_tree().process_frame
	game._leave()
	assert_true(game.gear_reveal.is_waiting())
	assert_true(game.is_inside_tree(), "the title waits")
	assert_true(game.player.satchel.owns(special))


func test_a_level_that_is_gone_starts_the_act_with_what_was_earned() -> void:
	var save := SaveGame.new()
	save.level = "res://scenes/first_act/gone.tscn"
	save.keep(_player([CARROT_THROW, BURROW]))
	remove_child(_in_tree)
	SaveGame.current = save
	var game := await _start_act()
	assert_true(game.world.has_node("GardenGate"))
	assert_true(game.player.knows(BURROW))


func test_closing_the_menu_writes_the_save() -> void:
	SaveGame.current = SaveGame.new()
	var game := await _start_act()
	game.pause_menu.open()
	game.player.build.points = 5
	game.pause_menu.close()
	assert_false(get_tree().paused)
	assert_eq(int(SaveGame.read().character["points"] as float), 5)


func test_a_game_without_a_save_writes_nothing() -> void:
	await _start_act()
	assert_false(SaveGame.exists())


func test_the_title_offers_continue_and_asks_before_replacing() -> void:
	var screen := _title()
	assert_true((screen.get_node("%Start") as Button).visible)
	assert_false((screen.get_node("%Continue") as Button).visible)
	assert_eq(SaveGame.new().write(), OK)
	screen.show_title()
	assert_false((screen.get_node("%Start") as Button).visible)
	assert_true((screen.get_node("%Continue") as Button).has_focus())
	(screen.get_node("%NewGame") as Button).pressed.emit()
	(screen.get_node("%SetOut") as Button).pressed.emit()
	assert_eq((screen.get_node("%SetOutWord") as Label).text, TitleScreen.REPLACE)
	assert_null(SaveGame.current, "not yet")
	screen.show_title()
	screen.show_classes()
	assert_eq((screen.get_node("%SetOutWord") as Label).text, TitleScreen.SET_OUT, "asked anew")


func _title() -> TitleScreen:
	var screen: TitleScreen = TITLE_SCREEN.instantiate()
	add_child_autofree(screen)
	return screen


func _start_act() -> Game:
	var act := FIRST_ACT.instantiate()
	add_child_autofree(act)
	await wait_physics_frames(2)
	return act.get_node("Game")
