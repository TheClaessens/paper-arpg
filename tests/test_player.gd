extends GutTest
## The Player: its Facing, aiming and Auto-aim, the console commands it registers while in the
## tree, and the Villager within its reach.

const Fixture := preload("res://tests/fixture.gd")

var player: Player


func before_each() -> void:
	player = Fixture.player(self)


## The balls a Fireball threw live beside the player, not under it: free them, or they go on into
## the next test.
func after_each() -> void:
	Fixture.free_thrown(self)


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


func _tilted_camera() -> Camera3D:
	var camera := Camera3D.new() # tilted down like the game's: up the screen is -Z on the ground
	camera.position = Vector3(0.0, 10.0, 6.0)
	camera.rotation_degrees.x = -60.0
	add_child_autofree(camera)
	camera.make_current()
	return camera


func test_the_cursor_leads_facing_while_the_keys_walk() -> void:
	var camera := _tilted_camera()
	player.set_physics_process(true)
	var motion := InputEventMouseMotion.new()
	motion.position = camera.unproject_position(Vector3(3.0, 0.0, 0.0)) # cursor right of the player
	get_viewport().push_input(motion, true)
	Input.action_press(&"move_up")
	await wait_physics_frames(2)
	Input.action_release(&"move_up")
	assert_almost_eq(player.facing, Vector3(1.0, 0.0, 0.0), Vector3.ONE * 0.05)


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
	assert_eq(titles, ["Attack", "Fireball", "Carrot Throw", "Burrow", "Sprout", "Carrot Patch", "Carrot Rain"] as Array[String])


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


func test_it_starts_with_the_attack_in_the_main_slot_and_four_class_skills_in_the_others() -> void:
	player.free() # the fixture's has Fireball there, and two would both register the Console commands
	var fresh: Player = add_child_autofree(Fixture.PlayerScene.instantiate())
	fresh.set_physics_process(false)
	assert_eq(fresh.skill_bar.skill_in(0).title, "Attack")
	assert_eq(fresh.skill_bar.skill_in(1).title, "Carrot Throw")
	assert_eq(fresh.skill_bar.skill_in(2).title, "Burrow")
	assert_eq(fresh.skill_bar.skill_in(3).title, "Sprout")
	assert_eq(fresh.skill_bar.skill_in(4).title, "Carrot Patch")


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
	controls.slot_pressed.emit(0, false) # the Attack: repeats while held
	_elapse(0.016)
	_elapse(0.4) # its Cooldown ends
	assert_eq(activated, [0, 0] as Array[int], "pressed, then repeated while held")
	controls.slot_released.emit(0)
	_elapse(1.0)
	assert_eq(activated.size(), 2, "let go")


func test_a_requested_skill_is_activated_with_the_players_modifiers() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	player.skill_bar.set_skill(1, fireball)
	Console.execute("modifier spell-cooldown on")
	player.skill_bar.press(1, Vector3.RIGHT)
	_elapse(0.016)
	assert_eq(fireball.cooldown_left, 2.0, "Spells have 50% reduced cooldown")


# The `modifier` command switches the proof Modifiers on the player, for trying them in game.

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
		"Attack › Spells have 50% reduced cooldown: missed, not Spell",
		"Attack › Projectiles pierce an Enemy: missed, not Projectile",
		"Fireball › Spells have 50% reduced cooldown: applied",
		"Fireball › Projectiles pierce an Enemy: applied",
		"Carrot Throw › Spells have 50% reduced cooldown: applied",
		"Carrot Throw › Projectiles pierce an Enemy: applied",
		"Burrow › Spells have 50% reduced cooldown: applied",
		"Burrow › Projectiles pierce an Enemy: missed, not Projectile",
		"Sprout › Spells have 50% reduced cooldown: applied",
		"Sprout › Projectiles pierce an Enemy: missed, not Projectile",
		"Carrot Patch › Spells have 50% reduced cooldown: applied",
		"Carrot Patch › Projectiles pierce an Enemy: missed, not Projectile",
		"Carrot Rain › Spells have 50% reduced cooldown: applied",
		"Carrot Rain › Projectiles pierce an Enemy: missed, not Projectile",
	]))


func test_modifier_switches_a_proof_modifier_on_and_off() -> void:
	var fireball := Fixture.skill_titled(player, "Fireball")
	assert_eq(Console.execute("modifier spell-cooldown on"), "modifier spell-cooldown on")
	assert_eq(fireball.snapshot(player.modifiers).number(Skill.COOLDOWN), 2.0)
	Console.execute("modifier spell-cooldown on")
	assert_eq(player.modifiers.size(), 1, "switching on twice adds it once")
	assert_eq(Console.execute("modifier spell-cooldown off"), "modifier spell-cooldown off")
	assert_eq(fireball.snapshot(player.modifiers).number(Skill.COOLDOWN), 4.0)
	assert_eq(Console.execute("modifier pierce on"), "modifier pierce on")
	assert_eq(fireball.number(Projectile.PIERCE, player.modifiers), 1.0)
	Console.execute("modifier pierce off")
	assert_eq(fireball.number(Projectile.PIERCE, player.modifiers), 0.0)


func test_modifier_needs_a_known_name_and_on_or_off() -> void:
	assert_eq(Console.execute("modifier bounce on"), "Usage: modifier [<spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill> on|off]")
	assert_eq(Console.execute("modifier spell-cooldown maybe"), "Usage: modifier [<spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill> on|off]")
	assert_eq(player.modifiers.size(), 0)


# Supports: the `support` command adds a copy of a proof Modifier to the collection, `socket` puts
# one in a Skill's Socket or empties it, and the `modifier` listing shows each Skill's Sockets.
# Fireball's test tree: Node 1 is Longer reach, Node 2 the Socket it opens at 2 points.

const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")


## Grants three points and invests them in Fireball up to its first Socket, Node 2.
func _open_first_socket() -> void:
	assert_eq(Console.execute("grant 3"), "Points left: 3")
	for node: String in ["1", "1", "2"]:
		Console.execute("invest fireball " + node)
	assert_eq(Console.execute("tree fireball").get_slice("\n", 2), "2 Support socket 1/1")


func test_support_and_socket_put_a_copy_in_a_socket_and_the_listing_shows_it() -> void:
	_open_first_socket()
	assert_eq(Console.execute("support pierce"), "support pierce")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "a copy in the collection")
	assert_eq(Console.execute("socket fireball 2 pierce"), "socket Fireball 2 pierce")
	var listing := Console.execute("modifier")
	assert_string_contains(listing, "Fireball › Node 2: Projectiles pierce an Enemy")
	assert_false(listing.contains("Node 11"), "a Socket without its point isn't listed")
	assert_string_contains(listing, "Fireball › Projectiles pierce an Enemy: applied")
	assert_string_contains(Console.execute("tree fireball"), "2 Support socket 1/1, holds Projectiles pierce an Enemy")
	assert_eq(Console.execute("socket fireball 2 empty"), "socket Fireball 2 empty. Back in the collection: Projectiles pierce an Enemy")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "back in the collection")


func test_socket_prints_the_tag_a_support_lacks() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	Fixture.socket(attack)
	Console.execute("support pierce")
	assert_eq(Console.execute("socket attack 1 pierce"), "Projectiles pierce an Enemy doesn't fit Attack: not Projectile")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "it stays in the collection")


func test_socket_refuses_what_it_cant_do() -> void:
	var usage := "Usage: socket <skill> <node> <spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill|empty>"
	assert_eq(Console.execute("socket fireball 2"), "Usage: socket <skill> <node> <modifier|empty>", "too few words: the Console answers")
	assert_eq(Console.execute("socket fireball 2 bounce"), usage)
	assert_string_starts_with(Console.execute("socket hammer 2 pierce"), "Unknown Skill 'hammer'")
	assert_eq(Console.execute("socket fireball 1 pierce"), "Fireball's Sockets are Nodes 2, 11, 17")
	assert_eq(Console.execute("socket fireball 40 pierce"), "Fireball's Sockets are Nodes 2, 11, 17")
	assert_eq(Console.execute("socket attack 1 pierce"), "Attack has no Sockets")
	assert_eq(Console.execute("socket fireball 2 pierce"), "Invest in Support socket first")
	_open_first_socket()
	assert_eq(Console.execute("socket fireball 2 pierce"), "No copy of Projectiles pierce an Enemy in the Collection. Add one with `support pierce`")
	assert_eq(Console.execute("support bounce"), "Usage: support <spell-cooldown|pierce|spell-range|projectile-count|chain|burst-at-end|burst-on-kill|health-cost|after-kill>")


# The Skill tree: `grant` gives points (the stand-in for Character levels), `tree` lists its
# Nodes, `invest` puts a point in one and `takeback` takes one back.

func test_no_changes_inside_a_dungeon() -> void:
	_open_first_socket()
	var fireball: Skill = player.get_node("Skills/Fireball")
	var socket := fireball.tree_nodes()[1]
	player.build.collection.append_array([PIERCE, SPELL_COOLDOWN])
	player.build.socket_support(fireball, socket, PIERCE)
	Console.execute("grant 1")
	player.build.can_customise = false
	assert_eq(player.build.socket_support(fireball, socket, SPELL_COOLDOWN).refusal, Build.LOCKED, "socketing is refused")
	assert_eq(player.build.unsocket_support(fireball, socket).refusal, Build.LOCKED, "and so is unsocketing")
	assert_eq(player.build.invest(fireball, fireball.tree_nodes()[0]).refusal, Build.LOCKED, "and investing")
	assert_eq(player.build.take_back(fireball, fireball.tree_nodes()[0]).refusal, Build.LOCKED, "and taking back")
	assert_eq(fireball.socketed, {socket: PIERCE} as Dictionary[TreeNode, Modifier], "nothing moved")
	assert_eq([fireball.rank(fireball.tree_nodes()[0]), player.build.points], [2, 1])
	assert_eq(player.build.collection, [SPELL_COOLDOWN] as Array[Modifier])
	for command: String in ["socket fireball 2 spell-cooldown", "socket fireball 2 empty", "invest fireball 1", "takeback fireball 1"]:
		assert_eq(Console.execute(command), "Changes wait until you are outside a Dungeon", command)


func test_grant_invest_and_takeback_move_points() -> void:
	assert_eq(Console.execute("invest fireball 1"), "No points left: each Character level gives one. Grant some with `grant <n>`")
	assert_eq(Console.execute("grant 2"), "Points left: 2")
	assert_eq(Console.execute("invest fireball 1"), "Longer reach: 1/5. Points left: 1")
	assert_eq(Console.execute("invest fireball 5"), "Quick ember: 1/3. Points left: 0")
	assert_eq(Console.execute("takeback fireball 1"), "Longer reach: 0/5. Points left: 2. Cleared Quick ember")
	assert_eq(Console.execute("takeback fireball 1"), "Longer reach holds no points")
	assert_eq(Console.execute("invest fireball 6"), "Needs 2 points in Quick ember")
	assert_string_starts_with(Console.execute("tree fireball"), "Fireball: 0/%d. Points left: 2\n1 Longer reach 0/5\n2 Support socket 0/1, not open" % player.skill_named("Fireball").most_points())


func test_the_tree_commands_refuse_what_they_cant_do() -> void:
	for command: String in ["grant 0", "grant two"]:
		assert_eq(Console.execute(command), "Usage: grant <n>", command)
	assert_eq(Console.execute("invest fireball"), "Usage: invest <skill> <node>")
	assert_eq(Console.execute("takeback fireball"), "Usage: takeback <skill> <node>")
	assert_eq(Console.execute("tree"), "Usage: tree <skill>")
	assert_eq(Console.execute("invest fireball 19"), "Fireball has 18 Nodes: list them with `tree fireball`")
	assert_eq(Console.execute("takeback attack 1"), "Attack has 0 Nodes: list them with `tree attack`")
	assert_eq(Console.execute("invest hammer 1").get_slice(".", 0), "Unknown Skill 'hammer'")


func test_the_listing_shows_a_synergy_from_two_slots_once() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var fire_nova := Fixture.node_titled(fireball, "Fire nova") # its point's Synergy: Spells' Cooldown
	fireball.ranks[fire_nova] = 1 # set straight: the Nodes before it don't matter here
	Console.execute("bar 3 fireball")
	Console.execute("bar 4 fireball")
	var listing := Console.execute("modifier")
	assert_eq(listing.count("Fireball › Spells have 50% reduced cooldown: applied"), 1)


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
	Fixture.zombie_at(self, Vector3(1.5, 0.0, 0.7)) # 25° off Facing, centre 1.66 away, body inside the Range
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
	(player.get_node("Controls") as Controls).slot_pressed.emit(0, false)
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


# Rules 3 to 5: within reach of a Villager, its hint shows and the main slot talks to it.

func _hint_of(villager: Villager) -> CanvasLayer:
	return villager.get_node("Hint")


func test_within_reach_the_villager_shows_its_hint_and_the_main_slot_talks() -> void:
	var bunny := Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	player.update_reach()
	assert_true(_hint_of(bunny).visible, "the hint shows")
	assert_true(player.skill_bar.main_slot_uses, "the main slot talks")
	player.global_position = Vector3(-1.0, 0.0, 0.0) # 2 m away
	player.update_reach()
	assert_false(_hint_of(bunny).visible, "hidden out of reach")
	assert_false(player.skill_bar.main_slot_uses, "the main slot activates again")


func test_the_hint_moves_to_the_nearer_villager() -> void:
	var near := Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	var nearer := Fixture.bunny_at(self, Vector3(0.0, 0.0, 0.5))
	player.update_reach()
	assert_true(_hint_of(nearer).visible, "the nearest shows its hint")
	assert_false(_hint_of(near).visible, "the other doesn't")
	player.global_position = Vector3(0.8, 0.0, -0.5)
	player.update_reach()
	assert_true(_hint_of(near).visible, "now that one is nearer")
	assert_false(_hint_of(nearer).visible)


func test_pressing_the_main_slot_within_reach_asks_to_talk_and_out_of_reach_activates_the_attack() -> void:
	var bunny := Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	var asked: Array[Reachable] = []
	player.use_requested.connect(func(thing: Reachable) -> void: asked.append(thing))
	var activated: Array[int] = []
	player.skill_activated.connect(func(slot: int) -> void: activated.append(slot))
	player.update_reach()
	Console.execute("activate 1")
	_elapse(0.016)
	assert_eq(asked, [bunny] as Array[Reachable], "its Conversation is asked for")
	assert_eq(activated, [] as Array[int], "and the Attack doesn't swing")
	player.global_position = Vector3(-2.0, 0.0, 0.0)
	player.update_reach()
	Console.execute("activate 1")
	_elapse(0.016)
	assert_eq(activated, [0] as Array[int], "out of reach the Attack swings")
	assert_eq(asked.size(), 1, "and nothing is asked")


func test_a_villager_gone_with_its_level_is_talked_to_no_more() -> void:
	var bunny := Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	var asked: Array[Reachable] = []
	player.use_requested.connect(func(thing: Reachable) -> void: asked.append(thing))
	player.update_reach()
	remove_child(bunny) # as a Level change takes its Level out of the tree
	player.skill_bar.press(0) # before the next physics frame looks again
	assert_eq(asked, [] as Array[Reachable], "no Conversation with a Villager that is gone")
	player.update_reach()
	assert_false(player.skill_bar.main_slot_uses, "the main slot activates again")
	add_child(bunny)


func test_a_dead_player_reaches_no_villager() -> void:
	var bunny := Fixture.bunny_at(self, Vector3(1.0, 0.0, 0.0))
	player.update_reach()
	player.health.damage(player.health.max_health)
	assert_false(_hint_of(bunny).visible, "no hint")
	assert_false(player.skill_bar.main_slot_uses, "the main slot doesn't talk")
	player.update_reach()
	assert_false(_hint_of(bunny).visible, "nor after looking again")


# Edge case 5: at a Conversation's start the player turns toward the Villager, and its Facing stays.
func test_face_toward_turns_the_players_facing_to_the_spot() -> void:
	player.global_position = Vector3(1.0, 0.0, 1.0)
	player.face_toward(Vector3(1.0, 5.0, -2.0))
	assert_almost_eq(player.facing, Vector3.FORWARD, Vector3.ONE * 0.001, "on the ground, toward it")


# A Boss that rolls onto it in a corner overlaps it, and the physics engine pushes it out of that body,
# into the wall behind it.
func test_a_big_body_on_it_in_a_corner_leaves_it_out_of_the_wall() -> void:
	for wall: Vector3 in [Vector3(-0.5, 0.5, 0.5), Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, -0.5)]:
		Fixture.wall_at(self, wall)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 1.0
	var big := StaticBody3D.new()
	big.collision_layer = LandingSpot.ENEMIES
	big.add_child(shape)
	add_child_autofree(big)
	player.set_physics_process(true)
	for at: Vector3 in [Vector3(0.3, 0.0, 0.5), Vector3(0.38, 0.0, 0.3), Vector3(0.44, 0.0, 0.5), Vector3(0.6, 0.0, 0.3)]:
		big.global_position = Vector3(5.0, 0.0, 5.0)
		player.global_position = Vector3(0.3, 0.0, 0.37)
		await wait_physics_frames(2)
		big.global_position = at
		for i in 15:
			await wait_physics_frames(1)
			assert_false(LandingSpot.in_obstacle(player.get_world_3d().direct_space_state, player.global_position),
					"with it at %s, the player at %s" % [at, player.global_position])
	assert_eq(player.collision_mask & LandingSpot.ENEMIES, LandingSpot.ENEMIES, "Enemies still block it")
