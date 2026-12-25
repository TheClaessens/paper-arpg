extends GutTest
## The Satchel (.scratch/gear-and-loot/spec.md): the Gear and the Stamps the player finds, what goes in a
## Socket and comes out, what that changes on Skills and Health, and what a save keeps.

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var satchel: Satchel
var thorn := Stamp.named(&"thorn", 1)
var heart := Stamp.named(&"heart", 1)


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)
	satchel = player.satchel


func after_all() -> void:
	Appearance.forget_session()


func _piece(word: StringName) -> GearPiece:
	return player.appearance.body.piece_called(word)


func test_the_fox_starts_with_the_postal_cap_and_no_socket() -> void:
	assert_eq(satchel.pieces(), [_piece(&"postal")] as Array[GearPiece])
	assert_eq(satchel.sockets(_piece(&"postal")), [] as Array[Stamp])
	assert_false(satchel.has_sockets())
	assert_eq(satchel.modifiers(), [] as Array[Modifier])


func test_gear_goes_on_only_where_the_build_may_change() -> void:
	satchel.gain(_piece(&"zombie"))
	player.build.can_customise = false
	player.build.why_locked = Build.NOT_AT_POSTBOX
	assert_eq(satchel.wear(_piece(&"zombie")), Build.NOT_AT_POSTBOX)
	assert_false(satchel.is_worn(_piece(&"zombie")))
	assert_eq(satchel.wear(_piece(&"zombie"), true), "", "but for the piece the end of an Act gives")
	player.build.can_customise = true
	assert_ne(satchel.wear(_piece(&"clockwork")), "", "not without having it")
	assert_eq(satchel.take_off(GearPiece.Area.CASTING_PAW), "")
	assert_false(satchel.is_worn(_piece(&"zombie")))


func test_worn_gear_changes_what_the_skills_do() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var chains := fireball.number(Projectile.CHAIN, player.activation_modifiers())
	satchel.gain(_piece(&"zombie"))
	assert_eq(fireball.number(Projectile.CHAIN, player.activation_modifiers()), chains, "not while it is in the Satchel")
	satchel.wear(_piece(&"zombie"))
	assert_eq(fireball.number(Projectile.CHAIN, player.activation_modifiers()), chains + 1.0)


func test_a_stamp_in_a_socket_changes_every_skill_and_comes_out_again() -> void:
	satchel.gain(_piece(&"postal")) # another copy, which opens a Socket
	var fireball: Skill = player.get_node("Skills/Fireball")
	var before := fireball.number(Skill.DAMAGE, player.activation_modifiers())
	satchel.gain(thorn)
	watch_signals(satchel)
	assert_eq(satchel.stick(_piece(&"postal"), thorn), "")
	assert_signal_emitted_with_parameters(satchel, "stamped", [_piece(&"postal"), thorn])
	assert_eq(satchel.stamps, [] as Array[Stamp])
	assert_almost_eq(fireball.number(Skill.DAMAGE, player.activation_modifiers()), before * 1.12, 0.01)
	satchel.gain(heart)
	assert_ne(satchel.stick(_piece(&"postal"), heart), "", "its one Socket is taken")
	assert_eq(satchel.stick(_piece(&"postal"), heart, 0), "", "unless it is the one asked for")
	assert_eq(satchel.stamps, [thorn] as Array[Stamp], "what sat there is back")
	assert_eq(satchel.take_out(_piece(&"postal"), 0), "")
	assert_eq(satchel.stamps, [thorn, heart] as Array[Stamp])
	assert_ne(satchel.take_out(_piece(&"postal"), 0), "", "nothing left in it")


func test_a_heart_stamp_raises_the_highest_health_while_its_piece_is_worn() -> void:
	satchel.gain(_piece(&"postal")) # another copy, which opens a Socket
	var most := player.health.max_health
	satchel.gain(heart)
	satchel.stick(_piece(&"postal"), heart)
	assert_eq([player.health.max_health, player.health.current], [most + 12.0, most + 12.0])
	satchel.take_off(GearPiece.Area.HEADWEAR)
	assert_eq([player.health.max_health, player.health.current], [most, most])


func test_a_clover_stamp_heals_on_a_kill() -> void:
	satchel.gain(_piece(&"postal")) # another copy, which opens a Socket
	satchel.gain(Stamp.named(&"clover", 2))
	satchel.stick(_piece(&"postal"), Stamp.named(&"clover", 2))
	player.health.damage(10.0)
	player.killed.emit(Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true))
	assert_eq(player.health.current, player.health.max_health - 8.0)


func test_another_copy_of_a_piece_opens_a_socket_up_to_three() -> void:
	var paw := _piece(&"zombie")
	satchel.gain(paw)
	assert_eq(satchel.sockets(paw).size(), 0)
	for copy in 3:
		satchel.gain(paw)
	assert_eq(satchel.sockets(paw).size(), 3)
	assert_eq(satchel.stamps.size(), 0)
	satchel.gain(paw)
	assert_eq(satchel.sockets(paw).size(), 3, "no fourth")
	assert_eq(satchel.stamps.map(func(stamp: Stamp) -> int: return stamp.grade), [2], "a Stamp instead")


func test_three_alike_are_pressed_into_the_next_grade() -> void:
	satchel.gain(thorn)
	satchel.gain(thorn)
	assert_ne(satchel.press(thorn), "", "two are too few")
	satchel.gain(thorn)
	assert_eq(satchel.press(thorn), "")
	assert_eq(satchel.stamps, [Stamp.named(&"thorn", 2)] as Array[Stamp])


func test_a_save_brings_everything_back_and_passes_over_what_is_gone() -> void:
	satchel.gain(_piece(&"zombie"), true)
	satchel.gain(_piece(&"zombie"))
	satchel.gain(_piece(&"airmail"))
	satchel.wear(_piece(&"zombie"))
	satchel.gain(thorn)
	satchel.gain(heart)
	satchel.stick(_piece(&"zombie"), thorn, 1)
	satchel.opened["somewhere:Chest"] = true
	var data: Dictionary = JSON.parse_string(JSON.stringify(satchel.save_data()))
	satchel.start_anew()
	assert_eq(satchel.pieces(), [_piece(&"postal")] as Array[GearPiece], "a new start has nothing")
	assert_false(satchel.is_worn(_piece(&"zombie")))
	(data["gear"] as Dictionary)["melted"] = ["thorn_1"]
	(data["stamps"] as Array).append("moon_9")
	satchel.load_data(data)
	assert_true(satchel.is_worn(_piece(&"zombie")))
	assert_eq(satchel.sockets(_piece(&"zombie")), [null, thorn] as Array[Stamp])
	assert_true(satchel.owns(_piece(&"airmail")))
	assert_eq(satchel.sockets(_piece(&"airmail")), [] as Array[Stamp], "still without a Socket")
	assert_eq(satchel.stamps, [heart] as Array[Stamp])
	assert_true(satchel.opened.has("somewhere:Chest"))
	satchel.load_data({})
	assert_eq(satchel.pieces(), [_piece(&"postal")] as Array[GearPiece], "an empty save is a new start")


func test_a_save_from_when_every_piece_had_a_socket_keeps_them() -> void:
	satchel.load_data({"gear": {"postal": ["heart_1"], "zombie": [""]}, "worn": {"headwear": "postal"}, "stamps": []})
	assert_eq(satchel.sockets(_piece(&"postal")), [heart] as Array[Stamp])
	assert_eq(satchel.sockets(_piece(&"zombie")), [null] as Array[Stamp])


# The pieces' powers.

func _wear(word: StringName) -> void:
	satchel.gain(_piece(word))
	assert_eq(satchel.wear(_piece(word)), "")


func _hit_of(damage: float, health_share := 0.0) -> Hit:
	var numbers: Dictionary[StringName, float] = {
		Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0, Skill.BURST_RADIUS: 2.0,
		Skill.HEALTH_SHARE: health_share,
	}
	return Hit.new(Snapshot.new([], numbers, [], []), null, false)


func test_every_piece_but_the_cap_says_what_it_does_and_does_it() -> void:
	for piece in player.appearance.body.pieces:
		if piece.is_natural():
			continue
		var does := not piece.power.is_empty() or piece.grows_to > 0.0 or piece.quills > 0.0
		assert_eq(does, piece.word != &"postal", piece.title)
		assert_eq(piece.power_line.is_empty(), piece.word == &"postal", piece.title)


func test_the_flowerpot_grows_with_each_kill_until_the_next_round() -> void:
	_wear(&"flowerpot")
	var fireball: Skill = player.get_node("Skills/Fireball")
	var before := fireball.number(Skill.DAMAGE, player.activation_modifiers())
	for kill in 50:
		satchel.on_killed(null)
	assert_almost_eq(fireball.number(Skill.DAMAGE, player.activation_modifiers()), before * 1.4, 0.01, "to 40% and no more")
	satchel.start_round()
	assert_eq(fireball.number(Skill.DAMAGE, player.activation_modifiers()), before)


func test_a_share_of_the_health_left_is_capped_by_the_hit() -> void:
	var zombie := Fixture.zombie_at(self, Vector3(3.0, 0.0, 0.0), true)
	zombie.health.set_most(200.0)
	assert_almost_eq(zombie.damage_of(_hit_of(10.0, 5.0).snapshot), 10.0 + zombie.health.current * 0.05, 0.01)
	zombie.health.set_most(20000.0)
	assert_eq(zombie.damage_of(_hit_of(10.0, 5.0).snapshot), 30.0, "a Boss doesn't melt")


func test_quills_answer_a_hit_once_a_second() -> void:
	_wear(&"hedgehog")
	var zombie := Fixture.zombie_at(self, Vector3(1.2, 0.0, 0.0), true)
	await wait_physics_frames(2)
	player.hurtbox.take_hit(_hit_of(1.0), Vector3.RIGHT)
	player.hurtbox.take_hit(_hit_of(1.0), Vector3.RIGHT)
	await wait_process_frames(2)
	assert_eq(zombie.health.current, zombie.health.max_health - 25.0)
	for ring in find_children("*", "Burst", false, false):
		ring.free()


func test_after_burrowing_the_next_skill_is_ready_again_at_once() -> void:
	_wear(&"clockwork")
	var burrow := Fixture.skill_titled(player, "Burrow")
	var fireball: Skill = player.get_node("Skills/Fireball")
	assert_true(burrow.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	player.come_up()
	player._on_activation_requested(1, Vector3.RIGHT)
	assert_lte(fireball.cooldown_left, Skill.SHORTEST_COOLDOWN)
	fireball.cooldown_left = 0.0
	player._on_activation_requested(1, Vector3.RIGHT)
	assert_gt(fireball.cooldown_left, 1.0, "only the next one")
	Fixture.free_thrown(self)


func test_with_the_basket_a_picked_up_carrot_flies_at_the_nearest_enemy() -> void:
	Fixture.zombie_at(self, Vector3(0.0, 0.0, 4.0), true)
	await wait_physics_frames(2)
	player.pick_up_carrot(1.0)
	assert_eq(find_children("*", "Projectile", false, false).size(), 0, "not without it")
	_wear(&"basket")
	player.pick_up_carrot(1.0)
	await wait_process_frames(1)
	var thrown := find_children("*", "Projectile", false, false)
	assert_eq(thrown.size(), 1)
	assert_almost_eq((thrown[0] as Projectile).global_position.x, 0.0, 0.01, "toward it")
	Fixture.free_thrown(self)


func test_the_loot_command_gives_what_it_names() -> void:
	assert_eq(Console.execute("loot gear zombie"), "Gained Zombie hare paw")
	assert_eq(Console.execute("loot stamp thorn_2"), "Gained Thorn stamp")
	assert_true(satchel.owns(_piece(&"zombie")))
	assert_eq(satchel.stamps.size(), 1)
	assert_string_starts_with(Console.execute("loot gear nonsense"), "Usage")


func test_a_heart_stamp_in_and_out_heals_nothing() -> void:
	var cap := player.appearance.worn(GearPiece.Area.HEADWEAR)
	satchel.gain(Stamp.named(&"heart", 1))
	player.health.damage(50.0)
	for time in 3:
		satchel.stick(cap, Stamp.named(&"heart", 1))
		satchel.take_out(cap, 0)
	assert_eq(player.health.current, 50.0)
	assert_eq(player.health.max_health, 100.0)


func test_the_wound_up_bonus_is_not_for_burrowing_again() -> void:
	_wear(&"clockwork")
	var burrow := Fixture.skill_titled(player, "Burrow")
	assert_true(burrow.try_activate(Vector3.RIGHT, player.activation_modifiers()))
	player.come_up()
	assert_gt(burrow.number(Skill.COOLDOWN, player.activation_modifiers()), 1.0)


func test_the_flowerpot_counts_only_while_worn() -> void:
	for kill in 40:
		satchel.on_killed(null)
	_wear(&"flowerpot")
	assert_eq(satchel.modifiers(), [] as Array[Modifier])


func test_what_comes_back_takes_half_the_share_of_health_too() -> void:
	assert_eq(_hit_of(10.0, 5.0).snapshot.echo().number(Skill.HEALTH_SHARE), 2.5)


func test_a_sprouts_kill_bursts_and_its_hits_take_a_share_with_the_gear_for_it() -> void:
	_wear(&"candle")
	_wear(&"slingshot")
	var sprout := Fixture.skill_titled(player, "Sprout")
	assert_true(sprout.try_activate(Vector3(2.0, 0.0, 0.0), player.activation_modifiers()))
	var ally := find_children("*", "Ally", false, false)[0] as Ally
	var made := ally.skills[0].snapshot(ally.activation_modifiers())
	assert_eq(made.number(Skill.HEALTH_SHARE), 5.0)
	assert_eq(made.triggers(Trigger.When.KILL).size(), 1)
	ally.free()
	Fixture.free_thrown(self)


func test_a_save_with_wrong_types_keeps_the_rest() -> void:
	satchel.load_data({"gear": {"zombie": [null, 3]}, "stamps": 5, "opened": ["here:Chest"], "worn": {"paw": 7}})
	assert_true(satchel.owns(_piece(&"zombie")))
	assert_eq(satchel.stamps, [] as Array[Stamp])
	assert_true(satchel.opened.has("here:Chest"))
