extends GutTest
## The Player: its Facing, aiming and Auto-aim, and the console commands it registers while
## in the tree.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")
const Floor := preload("res://tests/floor.gd")

var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on


## The balls a Fireball threw, and Teleport's animations, live beside the player, not under it: free
## them, or they go on into the next test.
func after_each() -> void:
	for ball in find_children("*", "Projectile", false, false):
		ball.free()
	for animation in find_children("*", "TeleportAnimation", false, false):
		animation.free()


func test_tp_moves_the_player() -> void:
	Console.execute("tp 3 -4.5")
	assert_eq(player.global_position, Vector3(3.0, 0.0, -4.5))


func test_tp_needs_two_numbers() -> void:
	assert_eq(Console.execute("tp 3"), "Usage: tp <x> <z>")
	assert_eq(Console.execute("tp a b"), "Usage: tp <x> <z>")
	assert_eq(player.global_position, Vector3.ZERO)


func test_tp_leaves_and_returns_with_the_player() -> void:
	remove_child(player)
	assert_string_starts_with(Console.execute("tp 1 1"), "Unknown command")
	add_child(player)
	assert_eq(Console.execute("tp 1 1"), "tp 1 1", "re-entering registers it again")


func test_facing_toward_a_point_lies_on_the_ground() -> void:
	var facing := Player.facing_toward(Vector3(1.0, 0.0, 1.0), Vector3(1.0, 0.5, 4.0), Vector3.RIGHT)
	assert_almost_eq(facing, Vector3(0.0, 0.0, 1.0), Vector3.ONE * 0.001)


func test_facing_toward_the_spot_underfoot_keeps_the_facing() -> void:
	var facing := Player.facing_toward(Vector3(1.0, 0.0, 1.0), Vector3(1.0, 0.3, 1.0), Vector3.LEFT)
	assert_eq(facing, Vector3.LEFT)


func test_facing_follows_the_stick_and_stays_when_let_go() -> void:
	var camera := Camera3D.new() # unrotated: screen right is +X, screen up is -Z
	add_child_autofree(camera)
	camera.make_current()
	player.set_physics_process(true)
	Input.action_press(&"move_up")
	await wait_physics_frames(2)
	assert_almost_eq(player.facing, Vector3(0.0, 0.0, -1.0), Vector3.ONE * 0.001)
	Input.action_release(&"move_up")
	await wait_physics_frames(2)
	assert_almost_eq(player.facing, Vector3(0.0, 0.0, -1.0), Vector3.ONE * 0.001, "let go: Facing stays")


func test_the_cursor_leads_facing_while_the_keys_walk() -> void:
	var camera := Camera3D.new() # tilted down like the game's: up the screen is -Z on the ground
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	player.set_physics_process(true)
	var motion := InputEventMouseMotion.new()
	motion.position = camera.unproject_position(Vector3(3.0, 0.0, 0.0)) # cursor right of the player
	get_viewport().push_input(motion, true)
	Input.action_press(&"move_up")
	await wait_physics_frames(2)
	Input.action_release(&"move_up")
	assert_almost_eq(player.facing, Vector3(1.0, 0.0, 0.0), Vector3.ONE * 0.05)


func _tilted_camera() -> Camera3D:
	var camera := Camera3D.new() # tilted down like the game's: up the screen is -Z on the ground
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	return camera


func test_the_right_stick_aims_apart_from_walking() -> void:
	_tilted_camera()
	player.set_physics_process(true)
	Input.action_press(&"move_up")
	Input.action_press(&"aim_right")
	await wait_physics_frames(2)
	Input.action_release(&"move_up")
	Input.action_release(&"aim_right")
	assert_almost_eq(player.facing, Vector3(1.0, 0.0, 0.0), Vector3.ONE * 0.05, "aims right while walking up")

func test_its_skills_are_the_skill_nodes_it_holds() -> void:
	var titles: Array[String] = []
	for skill in player.skills:
		titles.append(skill.title)
	assert_eq(titles, ["Attack", "Fireball", "Teleport", "Spark", "Shards", "War cry", "Nova", "Leap", "Raise"] as Array[String])


func test_its_skills_stand_where_it_stands() -> void:
	player.global_position = Vector3(3.0, 0.0, -2.0)
	for skill in player.skills:
		assert_eq(skill.global_position, Vector3(3.0, 0.0, -2.0), "%s stands with the player" % skill.name)


func test_its_skills_come_before_its_skill_bar() -> void:
	assert_lt(player.get_node("Skills").get_index(), player.skill_bar.get_index(), "so a Skill's Cooldown runs before the Skill bar asks")


func test_bar_finds_a_skill_by_its_node_name() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	fireball.title = "Ball of fire"
	assert_eq(Console.execute("bar 2 fireball"), "bar 2 Ball of fire")
	assert_eq(player.skill_bar.skill_in(1), fireball)



func test_every_skill_of_the_player_names_an_aim_mode() -> void:
	for skill in player.skills:
		assert_not_null(skill.aim_mode, "%s names an Aim mode" % skill.name)
	assert_eq((player.get_node("Skills/Attack") as Skill).aim_mode, load("res://skills/aim_modes/steer.tres"))
	assert_eq((player.get_node("Skills/Fireball") as Skill).aim_mode, load("res://skills/aim_modes/line.tres"))


func test_after_an_activation_the_player_faces_the_aim_for_a_moment() -> void:
	_tilted_camera()
	player.set_physics_process(true)
	Input.action_press(&"move_up")
	player.skill_bar.press(0, Vector3(3.0, 0.0, 0.0)) # the Attack, aimed to the right
	await wait_physics_frames(4)
	assert_almost_eq(player.facing, Vector3(1.0, 0.0, 0.0), Vector3.ONE * 0.05, "faces the aim while walking up")
	await wait_seconds(0.5)
	Input.action_release(&"move_up")
	assert_almost_eq(player.facing, Vector3(0.0, 0.0, -1.0), Vector3.ONE * 0.05, "then the walk takes Facing back")


# The `bar` and `activate` console commands, for driving Skills from tools/screenshot.gd and simulate.gd.

func test_bar_puts_a_skill_in_a_slot_and_empties_it() -> void:
	assert_eq(Console.execute("bar 2 fireball"), "bar 2 Fireball")
	assert_eq(player.skill_bar.skill_in(1), player.get_node("Skills/Fireball"))
	assert_eq(Console.execute("bar 2 empty"), "bar 2 empty")
	assert_null(player.skill_bar.skill_in(1))


func test_bar_rejects_bad_slots_and_unknown_skills() -> void:
	assert_eq(Console.execute("bar 6 attack"), "Usage: bar <1-5> <skill|empty>")
	assert_string_starts_with(Console.execute("bar 2 hammer"), "Unknown Skill 'hammer'")


## `seconds` pass: the player's Skills cool down (as each does in its own physics step), then
## its Skill bar works through its presses and holds.
func _elapse(seconds: float) -> void:
	for skill in player.skills:
		skill.cool_down(seconds)
	player.skill_bar.advance()


## Open floor 40 wide around the player (see tests/floor.gd). A Landing spot is always on floor, so
## a teleport needs one under it. Free it with Floor.remove(), or Enemies in later tests walk on it.
func _open_floor() -> NavigationRegion3D:
	return await Floor.add(self, [Rect2(-20, -20, 40, 40)])


func test_teleport_starts_in_slot_2_and_goes_its_whole_range_along_facing() -> void:
	var floor := await _open_floor()
	assert_eq(player.skill_bar.skill_in(1).title, "Teleport")
	player.facing = Vector3.BACK
	Console.execute("activate 2")
	_elapse(0.0)
	var reach := player.skill_bar.skill_in(1).range
	assert_almost_eq(player.global_position, Vector3(0.0, 0.0, reach), Vector3.ONE * 0.01, "open floor")
	await Floor.remove(self, floor)


func test_a_new_teleport_cuts_the_old_animation_off() -> void:
	var floor := await _open_floor()
	Console.execute("activate 2 1 0")
	_elapse(0.0)
	_elapse(1.0) # past the Cooldown, but not the animation: _process hasn't run
	Console.execute("activate 2 1 0")
	_elapse(0.0)
	var reach := player.skill_bar.skill_in(1).range
	assert_almost_eq(player.global_position, Vector3(2.0 * reach, 0.0, 0.0), Vector3.ONE * 0.01, "teleported twice")
	assert_eq(find_children("*", "TeleportAnimation", false, false).size(), 1)
	await Floor.remove(self, floor)


func test_activate_presses_a_slot_with_or_without_an_aim() -> void:
	var aims: Array[Vector3] = []
	player.skill_bar.activation_requested.connect(func(_slot: int, aim: Vector3) -> void: aims.append(aim))
	assert_eq(Console.execute("activate 1 3 -1"), "activate 1 at 3 -1")
	_elapse(0.016)
	_elapse(1.0)
	assert_eq(Console.execute("activate 1"), "activate 1")
	_elapse(0.016)
	assert_eq(aims, [Vector3(3.0, 0.0, -1.0), SkillBar.NO_AIM] as Array[Vector3])
	assert_eq(Console.execute("activate x"), "Usage: activate <1-5> [<x> <z>]")


# The Controls' signals reach the Skill bar: a press activates the slot's Skill and holds the
# slot, and letting go stops the repeats.

func test_the_controls_press_hold_and_let_go_of_a_slot() -> void:
	var activated: Array[int] = []
	player.skill_activated.connect(func(slot: int) -> void: activated.append(slot))
	var controls: Controls = player.get_node("Controls")
	controls.slot_pressed.emit(0) # the Attack: repeats while held
	_elapse(0.016)
	_elapse(0.4) # its Cooldown ends
	assert_eq(activated, [0, 0] as Array[int], "pressed, then repeated while held")
	controls.slot_released.emit(0)
	_elapse(1.0)
	assert_eq(activated.size(), 2, "let go")


func test_a_requested_skill_is_activated_with_the_players_modifiers() -> void:
	var fireball := _fireball()
	player.skill_bar.set_skill(1, fireball)
	Console.execute("modifier spell-cooldown on")
	player.skill_bar.press(1, Vector3.RIGHT)
	_elapse(0.016)
	assert_eq(fireball.cooldown_left, 2.0, "Spells have 50% reduced cooldown")


# The `modifier` command switches the proof Modifiers on the player, for trying them in game.

func _fireball() -> Skill:
	for skill in player.skills:
		if skill.title == "Fireball":
			return skill
	return null


func test_modifier_lists_the_proof_modifiers_and_why_each_applies() -> void:
	assert_eq(Console.execute("modifier"), "\n".join([
		"spell-cooldown: off (Spells have 50% reduced cooldown)",
		"pierce: off (Projectiles pierce an Enemy)",
		"spell-range: off (Placeholder: Spells have 100% more range)",
		"projectile-count: off (Placeholder: +2 Projectile count, 40% less Damage)",
		"chain: off (Placeholder: +2 Chain)",
		"burst-at-end: off (Placeholder: the ball bursts where it ends)",
		"burst-on-kill: off (Placeholder: kills burst)",
		"health-cost: off (Placeholder: Spells cost 10 Health, shortest Cooldown)",
		"after-kill: off (Placeholder: kills give Projectiles +2 Projectile count for 4 s)",
		"Attack › Socket 1: empty",
		"Attack › Socket 2: empty",
		"Fireball › Socket 1: empty",
		"Fireball › Socket 2: empty",
		"Teleport › Socket 1: empty",
		"Teleport › Socket 2: empty",
		"Spark › Socket 1: empty",
		"Spark › Socket 2: empty",
		"Shards › Socket 1: empty",
		"Shards › Socket 2: empty",
		"War cry › Socket 1: empty",
		"War cry › Socket 2: empty",
		"Nova › Socket 1: empty",
		"Nova › Socket 2: empty",
		"Leap › Socket 1: empty",
		"Leap › Socket 2: empty",
		"Raise › Socket 1: empty",
		"Raise › Socket 2: empty",
	]))
	Console.execute("modifier spell-cooldown on")
	Console.execute("modifier pierce on")
	assert_eq(Console.execute("modifier"), "\n".join([
		"spell-cooldown: on (Spells have 50% reduced cooldown)",
		"pierce: on (Projectiles pierce an Enemy)",
		"spell-range: off (Placeholder: Spells have 100% more range)",
		"projectile-count: off (Placeholder: +2 Projectile count, 40% less Damage)",
		"chain: off (Placeholder: +2 Chain)",
		"burst-at-end: off (Placeholder: the ball bursts where it ends)",
		"burst-on-kill: off (Placeholder: kills burst)",
		"health-cost: off (Placeholder: Spells cost 10 Health, shortest Cooldown)",
		"after-kill: off (Placeholder: kills give Projectiles +2 Projectile count for 4 s)",
		"Attack › Socket 1: empty",
		"Attack › Socket 2: empty",
		"Attack › Spells have 50% reduced cooldown: missed, not Spell",
		"Attack › Projectiles pierce an Enemy: missed, not Projectile",
		"Fireball › Socket 1: empty",
		"Fireball › Socket 2: empty",
		"Fireball › Spells have 50% reduced cooldown: applied",
		"Fireball › Projectiles pierce an Enemy: applied, adds Pierce",
		"Teleport › Socket 1: empty",
		"Teleport › Socket 2: empty",
		"Teleport › Spells have 50% reduced cooldown: applied",
		"Teleport › Projectiles pierce an Enemy: missed, not Projectile",
		"Spark › Socket 1: empty",
		"Spark › Socket 2: empty",
		"Spark › Spells have 50% reduced cooldown: applied",
		"Spark › Projectiles pierce an Enemy: applied, adds Pierce",
		"Shards › Socket 1: empty",
		"Shards › Socket 2: empty",
		"Shards › Spells have 50% reduced cooldown: applied",
		"Shards › Projectiles pierce an Enemy: applied, adds Pierce",
		"War cry › Socket 1: empty",
		"War cry › Socket 2: empty",
		"War cry › Spells have 50% reduced cooldown: missed, not Spell",
		"War cry › Projectiles pierce an Enemy: missed, not Projectile",
		"Nova › Socket 1: empty",
		"Nova › Socket 2: empty",
		"Nova › Spells have 50% reduced cooldown: applied",
		"Nova › Projectiles pierce an Enemy: missed, not Projectile",
		"Leap › Socket 1: empty",
		"Leap › Socket 2: empty",
		"Leap › Spells have 50% reduced cooldown: missed, not Spell",
		"Leap › Projectiles pierce an Enemy: missed, not Projectile",
		"Raise › Socket 1: empty",
		"Raise › Socket 2: empty",
		"Raise › Spells have 50% reduced cooldown: applied",
		"Raise › Projectiles pierce an Enemy: missed, not Projectile",
	]))


func test_modifier_switches_a_proof_modifier_on_and_off() -> void:
	assert_eq(Console.execute("modifier spell-cooldown on"), "modifier spell-cooldown on")
	assert_eq(_fireball().snapshot(player.modifiers).number(Skill.COOLDOWN), 2.0)
	Console.execute("modifier spell-cooldown on")
	assert_eq(player.modifiers.size(), 1, "switching on twice adds it once")
	assert_eq(Console.execute("modifier spell-cooldown off"), "modifier spell-cooldown off")
	assert_eq(_fireball().snapshot(player.modifiers).number(Skill.COOLDOWN), 4.0)
	assert_eq(Console.execute("modifier pierce on"), "modifier pierce on")
	assert_has(_fireball().snapshot(player.modifiers).tags, &"Pierce")
	Console.execute("modifier pierce off")
	assert_does_not_have(_fireball().snapshot(player.modifiers).tags, &"Pierce")


func test_modifier_needs_a_known_name_and_on_or_off() -> void:
	assert_eq(Console.execute("modifier bounce on"), "Usage: modifier [<spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill> on|off]")
	assert_eq(Console.execute("modifier spell-cooldown maybe"), "Usage: modifier [<spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill> on|off]")
	assert_eq(player.modifiers.size(), 0)


# Supports: the `support` command adds a copy of a proof Modifier to the collection, `socket` puts
# one in a Skill's Socket or empties it, and the `modifier` listing shows each Skill's Sockets.

const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")


func test_support_and_socket_put_a_copy_in_a_socket_and_the_listing_shows_it() -> void:
	assert_eq(Console.execute("support pierce"), "support pierce")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "a copy in the collection")
	assert_eq(Console.execute("socket fireball 1 pierce"), "socket Fireball 1 pierce")
	var listing := Console.execute("modifier")
	assert_string_contains(listing, "Fireball › Socket 1: Projectiles pierce an Enemy")
	assert_string_contains(listing, "Fireball › Projectiles pierce an Enemy: applied, adds Pierce")
	assert_eq(Console.execute("socket fireball 1 empty"), "socket Fireball 1 empty")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "back in the collection")


func test_the_projectile_count_support_goes_in_a_socket_by_its_console_name() -> void:
	assert_eq(Console.execute("support projectile-count"), "support projectile-count")
	assert_eq(Console.execute("socket fireball 1 projectile-count"), "socket Fireball 1 projectile-count")
	assert_string_contains(Console.execute("modifier"), "Fireball › Socket 1: Placeholder: +2 Projectile count, 40% less Damage")


func test_the_chain_support_goes_in_a_socket_by_its_console_name() -> void:
	assert_eq(Console.execute("support chain"), "support chain")
	assert_eq(Console.execute("socket fireball 1 chain"), "socket Fireball 1 chain")
	assert_string_contains(Console.execute("modifier"), "Fireball › Socket 1: Placeholder: +2 Chain")


func test_the_burst_supports_go_in_a_socket_by_their_console_names() -> void:
	assert_eq(Console.execute("support burst-at-end"), "support burst-at-end")
	assert_eq(Console.execute("socket fireball 1 burst-at-end"), "socket Fireball 1 burst-at-end")
	assert_eq(Console.execute("support burst-on-kill"), "support burst-on-kill")
	assert_eq(Console.execute("socket attack 1 burst-on-kill"), "socket Attack 1 burst-on-kill")
	assert_string_contains(Console.execute("modifier"), "Attack › Socket 1: Placeholder: kills burst")
	assert_eq(Console.execute("branch teleport 1 1"), "branch Teleport 1: Placeholder: arrival burst")


func test_socket_prints_the_tag_a_support_lacks() -> void:
	Console.execute("support pierce")
	assert_eq(Console.execute("socket attack 1 pierce"), "Projectiles pierce an Enemy doesn't fit Attack: not Projectile")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "it stays in the collection")


func test_socket_refuses_what_it_cant_do() -> void:
	var usage := "Usage: socket <skill> <1-n> <spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill|empty>"
	assert_eq(Console.execute("socket fireball 1"), usage)
	assert_eq(Console.execute("socket fireball 1 bounce"), usage)
	assert_string_starts_with(Console.execute("socket hammer 1 pierce"), "Unknown Skill 'hammer'")
	assert_eq(Console.execute("socket fireball 3 pierce"), "Fireball has 2 Sockets")
	assert_eq(Console.execute("socket fireball 1 pierce"), "No copy of Projectiles pierce an Enemy in the Collection. Add one with `support pierce`")
	assert_eq(Console.execute("support bounce"), "Usage: support <spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill>")


func test_no_changes_inside_a_dungeon() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.build.collection.append_array([PIERCE, SPELL_COOLDOWN])
	player.build.socket_support(fireball, 0, PIERCE)
	player.build.can_customise = false
	assert_eq(player.build.socket_support(fireball, 1, SPELL_COOLDOWN).refusal, Build.LOCKED, "socketing is refused")
	assert_eq(player.build.unsocket_support(fireball, 0).refusal, Build.LOCKED, "and so is unsocketing")
	assert_eq(fireball.socketed, [PIERCE, null] as Array[Modifier], "nothing moved")
	assert_eq(player.build.collection, [SPELL_COOLDOWN] as Array[Modifier])
	assert_eq(Console.execute("socket fireball 2 spell-cooldown"), "Changes wait until you are outside a Dungeon")
	assert_eq(Console.execute("socket fireball 1 empty"), "Changes wait until you are outside a Dungeon")


# Forks and Branches: `points` grants points (the stand-in for Character levels), `raise` and
# `lower` change a Skill level, and `branch` chooses a Branch in a Fork or empties it.

func test_no_branch_changes_inside_a_dungeon() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.build.points = 2
	player.build.raise_skill_level(fireball)
	player.build.can_customise = false
	player.build.choose_branch(attack, 0, attack.forks[0].branches[0])
	assert_null(attack.chosen[0], "choosing a Branch is refused")
	assert_eq(player.build.raise_skill_level(attack).refusal, Build.LOCKED, "raising is refused")
	assert_eq(player.build.lower_skill_level(fireball).refusal, Build.LOCKED, "and lowering")
	assert_eq([fireball.skill_level, player.build.points], [2, 1], "nothing changed")
	assert_eq(Console.execute("branch attack 1 1"), "Changes wait until you are outside a Dungeon")
	assert_eq(Console.execute("raise fireball"), "Changes wait until you are outside a Dungeon")
	assert_eq(Console.execute("lower fireball"), "Changes wait until you are outside a Dungeon")


func test_points_raise_and_lower_change_a_skill_level() -> void:
	assert_eq(Console.execute("raise fireball"), "No points left: each Character level gives one. Grant some with `points <n>`")
	assert_eq(Console.execute("points 1"), "Points: 1")
	assert_eq(Console.execute("raise fireball"), "Fireball: Skill level 2. Points: 0")
	assert_eq(Console.execute("points 3"), "Points: 3")
	assert_eq(Console.execute("raise fireball"), "Fireball: Skill level 3. Points: 2")
	assert_eq(Console.execute("raise fireball"), "Fireball: Skill level 4. Points: 1")
	assert_eq(Console.execute("raise fireball"), "Fireball is at its highest Skill level, 4")
	for skill_level: int in [3, 2]:
		assert_eq(Console.execute("lower fireball"), "Fireball: Skill level %d. Points: %d" % [skill_level, 5 - skill_level])
	assert_eq(Console.execute("lower fireball"), "Fireball: Skill level 1. Points: 4")
	assert_eq(Console.execute("lower fireball"), "Fireball is at Skill level 1, the lowest")
	assert_eq(Console.execute("points"), "Usage: points <n>")
	assert_eq(Console.execute("raise hammer").get_slice(".", 0), "Unknown Skill 'hammer'")


func test_branch_chooses_a_branch_and_lower_says_what_it_cleared() -> void:
	assert_eq(Console.execute("branch fireball 1 1"), "This Fork opens at Skill level 2")
	Console.execute("points 1")
	Console.execute("raise fireball")
	assert_eq(Console.execute("branch fireball 1 1"), "branch Fireball 1: Placeholder: wide swings")
	assert_eq(Console.execute("lower fireball"), "Fireball: Skill level 1. Points: 1. Cleared Placeholder: wide swings")
	assert_eq(Console.execute("branch attack 1 2"), "branch Attack 1: Placeholder: counts as a Spell")
	Console.execute("support spell-range")
	Console.execute("socket attack 1 spell-range")
	assert_eq(Console.execute("branch attack 1 1"), "branch Attack 1: Placeholder: lance. Back in the collection: Placeholder: Spells have 100% more range")
	assert_eq(Console.execute("branch attack 1 none"), "branch Attack 1: none")


func test_branch_refuses_what_it_cant_do() -> void:
	var usage := "Usage: branch <skill> <fork> <n|none>"
	assert_eq(Console.execute("branch attack 1"), usage)
	assert_eq(Console.execute("branch attack one 1"), usage)
	assert_eq(Console.execute("branch attack 1 3"), "Fork 1 of Attack has 2 Branches")


func test_the_listing_shows_a_synergy_from_two_slots_once() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	Console.execute("points 1")
	Console.execute("raise fireball")
	Console.execute("branch fireball 1 1")
	Console.execute("bar 3 fireball")
	Console.execute("bar 4 fireball")
	var listing := Console.execute("modifier")
	assert_eq(listing.count("Attack › Placeholder: wide swings: applied"), 1)
	assert_eq(fireball.skill_level, 2)


# Auto-aim: the nearest hostile Hurtbox within 60° of Facing, no farther than the Range; with none, along
# Facing. Its caller hands it the hostile Hurtboxes within Range.

func test_auto_aim_picks_the_nearest_hurtbox_near_facing() -> void:
	var near := Vector3(2.0, 0.0, 0.5)
	var far := Vector3(4.0, 0.0, 0.0)
	assert_eq(Player.auto_aim(Vector3.RIGHT, 5.0, [far, near]), near)


func test_auto_aim_ignores_hurtboxes_behind_or_wide_of_facing() -> void:
	var behind := Vector3(-1.0, 0.0, 0.0)
	var wide := Vector3(1.0, 0.0, 2.0) # 63° off Facing
	assert_eq(Player.auto_aim(Vector3.RIGHT, 5.0, [behind, wide]), Vector3.RIGHT * 5.0, "along Facing, as far as the Range")


func test_auto_aim_ignores_height() -> void:
	assert_eq(Player.auto_aim(Vector3.RIGHT, 5.0, [Vector3(2.0, 0.5, 0.0)]), Vector3(2.0, 0.0, 0.0))


func test_auto_aim_at_a_body_in_range_goes_as_far_as_the_range() -> void:
	var attack: Skill = player.get_node("Skills/Attack") # Range 1.6, which a 32-bit length can't hold exactly
	player.facing = Vector3.RIGHT
	var zombie: Enemy = ZombieScene.instantiate()
	add_child_autofree(zombie)
	zombie.global_position = Vector3(1.5, 0.0, 0.7) # 25° off Facing, centre 1.66 away, body inside the Range
	await wait_physics_frames(2)
	var aim := player._aim_for(attack)
	assert_almost_eq(aim, Vector3(1.5, 0.0, 0.7).normalized() * 1.6, Vector3.ONE * 0.001, "at the Enemy, not along Facing")


func test_the_players_skills_never_aim_at_the_players_faction() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	player.facing = Vector3.RIGHT
	var friend: Hurtbox = preload("res://characters/hurtbox/hurtbox.tscn").instantiate()
	friend.collision_layer = Faction.layer(Faction.Id.PLAYER)
	add_child_autofree(friend)
	friend.global_position = Vector3(1.0, 0.0, 0.0)
	await wait_physics_frames(2)
	assert_eq(player._aim_for(attack), Vector3.RIGHT * 1.6, "along Facing, as far as the Range")
	assert_null(Hurtbox.nearest(player.get_world_3d(), friend.global_position, 1.0, Faction.hostile_mask(player.faction)), "nothing to ring")


# `damage` and `heal` change the player's Health, which stays between 0 and 100, and healing
# doesn't restore it from 0.

func test_damage_and_heal_change_the_players_health() -> void:
	assert_eq(Console.execute("damage 12.4"), "Health 88")
	assert_eq(Console.execute("heal 5"), "Health 93")
	assert_eq(Console.execute("heal 50"), "Health 100", "no higher than 100")
	assert_eq(Console.execute("damage 150"), "Health 0", "no lower than 0")
	assert_eq(Console.execute("heal 30"), "Health 0", "healing doesn't restore the player")


func test_damage_and_heal_need_an_amount() -> void:
	assert_eq(Console.execute("damage"), "Usage: damage <amount>")
	assert_eq(Console.execute("heal lots"), "Usage: heal <amount>")
	assert_eq(Console.execute("damage -5"), "Usage: damage <amount>", "not below 0")


# Rule 27: at 0 Health the player dies, once, as an Enemy does, but isn't freed. Rule 30: restoring
# their Health ends their death.

func test_at_0_health_the_player_dies_and_sinks_but_stays() -> void:
	watch_signals(player)
	player.health.damage(40.0)
	Console.execute("damage 60")
	assert_eq(player.collision_layer, 0, "their body blocks no one and draws no Aggro")
	assert_signal_not_emitted(player, "sunk", "still sinking")
	await wait_seconds(Standee.SINK_TIME + 0.05)
	assert_signal_emit_count(player, "sunk", 1)
	assert_not_freed(player, "the player's Character carries over")


func test_a_dead_player_activates_no_skill() -> void:
	var activated: Array[int] = []
	player.skill_activated.connect(func(slot: int) -> void: activated.append(slot))
	Console.execute("damage 100")
	(player.get_node("Controls") as Controls).slot_pressed.emit(0)
	assert_eq(Console.execute("activate 1"), "activate 1")
	_elapse(0.016)
	assert_eq(activated, [] as Array[int])


# Rule 27: a dead player's Controls and Skills stop. A key press, a hold or an aim the HUD sends
# while dead does nothing, then or once restored, and the Cooldowns hold where they were.
func test_a_dead_players_controls_and_skills_stop() -> void:
	var activated: Array[int] = []
	player.skill_activated.connect(func(slot: int) -> void: activated.append(slot))
	var fireball: Skill = player.get_node("Skills/Fireball")
	assert_true(fireball.try_activate(Vector3.RIGHT, player.modifiers), "a Cooldown under way")
	var controls: Controls = player.get_node("Controls")
	watch_signals(controls)
	Console.execute("damage 100")
	var key := InputEventAction.new()
	key.action = Controls.SLOT_ACTIONS[0]
	key.pressed = true
	get_viewport().push_input(key, true)
	assert_signal_not_emitted(controls, "slot_pressed", "the Controls hear no key")
	player.skill_bar.set_held(0, true) # as the HUD does for a thumb on the main slot
	player.skill_bar.press(0)
	player.show_aim(fireball, Vector3.RIGHT, false)
	assert_false((player.get_node("AimMarker") as Node3D).visible, "no aim shows")
	var cooldown_left := fireball.cooldown_left
	await wait_physics_frames(3)
	assert_eq(fireball.cooldown_left, cooldown_left, "the Cooldown holds")
	player.health.restore()
	player.skill_bar.advance()
	assert_eq(activated, [] as Array[int], "nothing pressed or held while dead goes off")


func test_a_restored_player_is_alive_again() -> void:
	var layer := player.collision_layer
	Console.execute("damage 100")
	player.health.restore()
	assert_eq(player.collision_layer, layer, "back on their layer")
	assert_true(player.is_physics_processing(), "walking again")
	var activated: Array[int] = []
	player.skill_activated.connect(func(slot: int) -> void: activated.append(slot))
	Console.execute("activate 1 1 0")
	_elapse(0.016)
	assert_eq(activated, [0] as Array[int], "activating Skills again")
	watch_signals(player)
	await wait_seconds(Standee.SINK_TIME + 0.05)
	assert_signal_not_emitted(player, "sunk", "the sink was called off")


# Rule 31: `immortal` keeps the player's Health at 1 or above, until it is toggled off.

func test_immortal_keeps_the_player_alive_and_toggles_off() -> void:
	assert_eq(Console.execute("immortal"), "immortal on")
	assert_eq(Console.execute("damage 150"), "Health 1")
	assert_false(player.health.is_dead())
	assert_eq(Console.execute("immortal"), "immortal off")
	assert_eq(Console.execute("damage 5"), "Health 0")
	assert_true(player.health.is_dead())
	assert_eq(Console.execute("immortal now"), "Usage: immortal")
