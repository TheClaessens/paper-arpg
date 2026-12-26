extends RefCounted
## What test files set up alike: a player, a stand-in Skill, a zombie, the bunny, a wall, a Socket on a
## Skill, a Node by its title, a piece of Gear, a finger.
## Preload it: `const Fixture := preload("res://tests/fixture.gd")`.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const BunnyScene := preload("res://characters/villager/bunny.tscn")
## Fireball's old Skill tree, kept for the tests of the tree rules while the real one is redesigned.
const FireballTestTree := preload("res://tests/fireball_test_tree.tres")


## The player's Character, added to `test` and freed after the test. Its physics is switched off
## (there is no camera to read input against) after add_child: _ready would turn it back on.
## Fireball sits in Slot 2, where the game starts with Carrot Throw: the tests know its numbers and tree.
static func player(test: GutTest) -> Player:
	var added: Player = test.add_child_autofree(PlayerScene.instantiate())
	added.set_physics_process(false)
	added.satchel.critical_chance = 0.0 # no luck in what a Hit does
	(added.get_node("Skills/Fireball") as Skill).tree = FireballTestTree
	added.skill_bar.set_skill(1, added.get_node("Skills/Fireball") as Skill)
	return added


## A piece of Gear called `word` with no Stats and `sockets` empty Sockets, in `for_player`'s Satchel. Its
## power works only when it is legendary.
static func gear(for_player: Player, word: StringName, rarity := Rarity.Tier.COMMON, sockets := 0) -> Gear:
	var made := Gear.plain(for_player.appearance.body.piece_called(word), sockets)
	made.rarity = rarity
	for_player.satchel.gain(made)
	return made


## A finger landing at `at` in `test`'s viewport, or lifting there. It goes in where the system's touches do,
## so Godot makes the click from it that a control hears, as on a phone. With `mouse` only a click, as a
## mouse gives. A list scrolls by it only while Godot thinks there is a touchscreen: set
## Input.emulate_touch_from_mouse, and unset it after.
static func finger(test: GutTest, at: Vector2, down: bool, mouse := false) -> void:
	if mouse:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		test.get_viewport().push_input(click, true)
		return
	var touch := InputEventScreenTouch.new()
	touch.pressed = down
	touch.position = test.get_viewport().get_screen_transform() * at
	Input.parse_input_event(touch)
	Input.flush_buffered_events()


## That finger, or mouse, moving `by` to `at`.
static func finger_moves(test: GutTest, at: Vector2, by: Vector2, mouse := false) -> void:
	if mouse:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = at
		motion.relative = by
		test.get_viewport().push_input(motion, true)
		return
	var drag := InputEventScreenDrag.new()
	drag.position = test.get_viewport().get_screen_transform() * at
	drag.relative = test.get_viewport().get_screen_transform().basis_xform(by)
	Input.parse_input_event(drag)
	Input.flush_buffered_events()


## Frees every ball (Projectile) left in `test`, and every carrot one left behind. They live beside
## their Character, not under it, so freeing the Character doesn't free them: free them, or they go on
## into the next test.
static func free_thrown(test: GutTest) -> void:
	for ball in test.find_children("*", "Projectile", false, false):
		ball.free()
	for carrot in test.find_children("*", "LeftBehindCarrot", false, false):
		carrot.free()


## A zombie added to `test` at `spot`, freed after the test. `standing` switches its physics off,
## after add_child as _ready would turn it back on, so it stays where it is put.
static func zombie_at(test: GutTest, spot: Vector3, standing := false) -> Enemy:
	var zombie: Enemy = test.add_child_autofree(ZombieScene.instantiate())
	zombie.global_position = spot
	if standing:
		zombie.set_physics_process(false)
	return zombie


## The bunny, a Villager with its Conversation, added to `test` at `spot`, freed after the test.
static func bunny_at(test: GutTest, spot: Vector3) -> Villager:
	var bunny: Villager = test.add_child_autofree(BunnyScene.instantiate())
	bunny.global_position = spot
	return bunny


## A box wall of `size` centred at `spot`, added to `test`, on the `world` layer as walls are.
static func wall_at(test: GutTest, spot: Vector3, size := Vector3.ONE) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	wall.add_child(shape)
	test.add_child_autofree(wall)
	wall.global_position = spot
	return wall


## A new Socket at the end of `skill`'s tree, connected from the Skill itself, with its point in:
## a place a test can put a Support on any Skill, whatever its tree. A copy of the tree is grown, so
## the scene's own stays as it is.
static func socket(skill: Skill) -> TreeNode:
	var added := TreeNode.new()
	added.title = "Test socket"
	added.is_socket = true
	added.connections = [Connection.new()]
	var grown := skill.tree_nodes().duplicate()
	grown.append(added)
	skill.tree = SkillTree.new(grown) # a tree of its own: the file stays as it is
	assert(skill.invest(added))
	return added


## `skill`'s Node titled `title`, the first if several are, or null.
static func node_titled(skill: Skill, title: String) -> TreeNode:
	for node in skill.tree_nodes():
		if node.title == title:
			return node
	return null


## Puts a point in `skill`'s Node titled `title`, and before that one in each Node on the way there that
## holds none, by the first Connection into each: the Travel nodes. Whether it did.
static func take(skill: Skill, title: String) -> bool:
	return _take_node(skill, node_titled(skill, title))


static func _take_node(skill: Skill, node: TreeNode) -> bool:
	if not skill.is_open(node) and not _take_node(skill, node.connections[0].from):
		return false
	return skill.invest(node)


## The one of `player`'s Skills whose title is `title`, or null.
static func skill_titled(player: Player, title: String) -> Skill:
	for skill in player.skills:
		if skill.title == title:
			return skill
	return null


## A Skill of nothing but `title`, `tags` and a 1 s Cooldown, given to `player`: one more Skill for a
## test that needs it, since the player has only the Attack, Fireball and the Carrotmancer's four.
static func stand_in(player: Player, title: String, tags: Array[StringName] = []) -> Skill:
	var skill := Skill.new()
	skill.title = title
	skill.tags = tags
	skill.cooldown = 1.0
	skill.aim_mode = AimMode.new()
	player.add_skill(skill)
	return skill
