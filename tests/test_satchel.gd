extends GutTest
## The Satchel (.scratch/gear-and-loot/spec.md): the Gear and the Stamps the player finds, what goes in a
## Socket and comes out, what Stats, powers and Stamps change, and what a save keeps.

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


func _gear(word: StringName, rarity := Rarity.Tier.COMMON, sockets := 0) -> Gear:
	return Fixture.gear(player, word, rarity, sockets)


func _cap() -> Gear:
	return satchel.worn(GearPiece.Area.HEADWEAR)


# A cap with one empty Socket, worn.
func _socketed_cap() -> Gear:
	_cap().stamps.resize(1)
	return _cap()


func _affix(gear: Gear, id: StringName, amount: int) -> void:
	gear.affixes[Affix.named(id)] = amount


func test_the_fox_starts_with_the_postal_cap_and_no_socket() -> void:
	assert_eq(satchel.gear.size(), 1)
	assert_eq(_cap().piece, _piece(&"postal"))
	assert_eq(_cap().stamps, [] as Array[Stamp])
	assert_eq(satchel.modifiers(), [] as Array[Modifier])


func test_gear_goes_on_once_it_is_found() -> void:
	var paw := _gear(&"zombie")
	assert_eq(satchel.wear(paw), "")
	assert_true(satchel.is_worn(paw))
	assert_eq(player.appearance.worn(GearPiece.Area.CASTING_PAW), paw.piece)
	assert_ne(satchel.wear(Gear.plain(_piece(&"clockwork"))), "", "not without having it")
	assert_eq(satchel.take_off(GearPiece.Area.CASTING_PAW), "")
	assert_false(satchel.is_worn(paw))


func test_two_of_the_same_are_two_pieces() -> void:
	var one := _gear(&"zombie")
	var other := _gear(&"zombie", Rarity.Tier.RARE, 1)
	_affix(other, &"sharp", 10)
	satchel.wear(one)
	watch_signals(satchel)
	assert_eq(satchel.wear(other), "")
	assert_signal_emit_count(satchel, "worn_changed", 1)
	assert_true(satchel.is_worn(other))
	assert_false(satchel.is_worn(one))
	assert_eq(satchel.stat(Stat.Id.DAMAGE), 110.0)
	satchel.gain(thorn)
	assert_ne(satchel.stick(one, thorn), "", "the other one has the Socket")
	assert_eq(satchel.stick(other, thorn), "")
	assert_eq(satchel.gear.size(), 3)


func test_only_a_legendary_piece_has_its_power() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var chains := fireball.number(Projectile.CHAIN, player.activation_modifiers())
	satchel.wear(_gear(&"zombie", Rarity.Tier.EPIC))
	assert_eq(fireball.number(Projectile.CHAIN, player.activation_modifiers()), chains)
	var legendary := _gear(&"zombie", Rarity.Tier.LEGENDARY)
	assert_eq(fireball.number(Projectile.CHAIN, player.activation_modifiers()), chains, "not while it is in the Satchel")
	satchel.wear(legendary)
	assert_eq(fireball.number(Projectile.CHAIN, player.activation_modifiers()), chains + 1.0)


func test_each_stat_does_what_it_says() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var before := fireball.snapshot(player.activation_modifiers())
	var paw := _gear(&"zombie", Rarity.Tier.EPIC)
	for id: StringName in Affix.PREFIXES + Affix.SUFFIXES:
		_affix(paw, id, 10)
	satchel.wear(paw)
	var made := fireball.snapshot(player.activation_modifiers())
	assert_almost_eq(made.number(Skill.DAMAGE), before.number(Skill.DAMAGE) * 1.1, 0.01)
	assert_almost_eq(made.number(Skill.COOLDOWN), before.number(Skill.COOLDOWN) * 0.9, 0.01)
	assert_eq([made.number(Skill.CRITICAL_CHANCE), made.number(Skill.CRITICAL_DAMAGE)], [10.0, 160.0])
	assert_eq(player.health.max_health, 110.0)
	assert_almost_eq(player.damage_of(_hit_of(10.0).snapshot), 9.0, 0.01)
	assert_almost_eq((player.get_node("Movement") as Movement).top_speed(), 4.4, 0.01)
	player.health.damage(50.0)
	satchel.on_killed(null)
	assert_eq(player.health.current, 70.0)
	satchel.take_off(GearPiece.Area.CASTING_PAW)
	assert_eq(player.health.max_health, 100.0)
	assert_almost_eq((player.get_node("Movement") as Movement).top_speed(), 4.0, 0.01)


func test_the_fox_has_a_chance_of_a_critical_hit_without_gear() -> void:
	satchel.critical_chance = 5.0
	var fireball: Skill = player.get_node("Skills/Fireball")
	var made := fireball.snapshot(player.activation_modifiers())
	assert_eq([made.number(Skill.CRITICAL_CHANCE), made.number(Skill.CRITICAL_DAMAGE)], [5.0, 150.0])


func test_a_stamp_in_a_socket_changes_every_skill_and_comes_out_again() -> void:
	var cap := _socketed_cap()
	var fireball: Skill = player.get_node("Skills/Fireball")
	var before := fireball.number(Skill.STAGGER, player.activation_modifiers())
	satchel.gain(thorn)
	watch_signals(satchel)
	assert_eq(satchel.stick(cap, thorn), "")
	assert_signal_emitted_with_parameters(satchel, "stamped", [cap, thorn])
	assert_eq(satchel.stamps, [] as Array[Stamp])
	assert_almost_eq(fireball.number(Skill.STAGGER, player.activation_modifiers()), before * 1.3, 0.01)
	satchel.gain(heart)
	assert_ne(satchel.stick(cap, heart), "", "its one Socket is taken")
	assert_eq(satchel.stick(cap, heart, 0), "", "unless it is the one asked for")
	assert_eq(satchel.stamps, [thorn] as Array[Stamp], "what sat there is back")
	assert_eq(satchel.take_out(cap, 0), "")
	assert_eq(satchel.stamps, [thorn, heart] as Array[Stamp])
	assert_ne(satchel.take_out(cap, 0), "", "nothing left in it")


func test_a_swallow_stamp_makes_the_fox_faster_after_a_kill() -> void:
	var swallow := Stamp.named(&"swallow", 1)
	satchel.gain(swallow)
	satchel.stick(_socketed_cap(), swallow)
	var movement := player.get_node("Movement") as Movement
	assert_almost_eq(movement.top_speed(), 4.0, 0.01)
	satchel.on_killed(null)
	assert_almost_eq(movement.top_speed(), 4.6, 0.01)


func test_a_clover_stamp_makes_a_skill_ready_again_some_of_the_time() -> void:
	var clover := Stamp.named(&"clover", 3)
	satchel.gain(clover)
	satchel.stick(_socketed_cap(), clover)
	var fireball: Skill = player.get_node("Skills/Fireball")
	var ready := 0
	seed(5)
	for turn in 400:
		fireball.start_cooldown(5.0)
		player.skill_activated.emit(1)
		ready += int(fireball.cooldown_left <= Skill.SHORTEST_COOLDOWN)
	assert_between(ready, 35, 85, "15% of the time")


func test_a_clover_stamp_leaves_burrow_no_cooldown_put_off() -> void:
	var burrow := Fixture.skill_titled(player, "Burrow") as Burrow
	burrow._put_off = 4.0
	burrow._once_more_left = 1.0
	burrow.make_ready()
	burrow._wait_for_once_more(2.0)
	assert_lte(burrow.cooldown_left, Skill.SHORTEST_COOLDOWN)


func test_a_hit_of_its_own_has_the_activations_chance_of_a_critical_one() -> void:
	var made := Snapshot.new([], {Skill.CRITICAL_CHANCE: 9.0, Skill.CRITICAL_DAMAGE: 160.0} as Dictionary[StringName, float], [], [])
	assert_eq(made.with_luck({Skill.DAMAGE: 3.0}),
			{Skill.DAMAGE: 3.0, Skill.CRITICAL_CHANCE: 9.0, Skill.CRITICAL_DAMAGE: 160.0} as Dictionary[StringName, float])


func test_gold_adds_up_and_a_new_start_has_none() -> void:
	watch_signals(satchel)
	satchel.gain_gold(12)
	satchel.gain_gold(3)
	assert_eq(satchel.gold, 15)
	assert_signal_emitted_with_parameters(satchel, "gold_gained", [3])
	satchel.start_anew()
	assert_eq(satchel.gold, 0)


func test_three_alike_are_pressed_into_the_next_grade() -> void:
	satchel.gain(thorn)
	satchel.gain(thorn)
	assert_ne(satchel.press(thorn), "", "two are too few")
	satchel.gain(thorn)
	assert_eq(satchel.press(thorn), "")
	assert_eq(satchel.stamps, [Stamp.named(&"thorn", 2)] as Array[Stamp])
	assert_eq(satchel.unseen, [] as Array[Resource], "the consumed grade is gone")


func test_pressing_keeps_the_unseen_stamp_when_a_loose_copy_remains() -> void:
	for copy in Satchel.PRESSED + 1:
		satchel.gain(thorn)
	assert_eq(satchel.press(thorn), "")
	assert_eq(satchel.stamps, [thorn, Stamp.named(&"thorn", 2)] as Array[Stamp])
	assert_eq(satchel.unseen, [thorn] as Array[Resource])


func test_a_save_brings_everything_back_and_passes_over_what_is_gone() -> void:
	var gone := _gear(&"candle")
	var paw := _gear(&"zombie", Rarity.Tier.EPIC, 2)
	_affix(paw, &"sharp", 11)
	_affix(paw, &"keen", 4)
	_affix(paw, &"dew", 2)
	_gear(&"zombie")
	satchel.wear(paw)
	satchel.gain(thorn)
	satchel.gain(heart)
	satchel.stick(paw, thorn, 1)
	satchel.gain_gold(77)
	satchel.opened["somewhere:Chest"] = true
	var data: Dictionary = JSON.parse_string(JSON.stringify(satchel.save_data()))
	satchel.start_anew()
	assert_eq(satchel.gear.size(), 1, "a new start has only the cap")
	((data["pieces"] as Array)[satchel.gear.size()] as Dictionary)["piece"] = "melted" # the candle helmet
	(((data["pieces"] as Array)[2] as Dictionary)["stats"] as Array).append_array([["wooden", 3], ["keen"], 7])
	(data["stamps"] as Array).append("moon_9")
	satchel.load_data(data)
	assert_false(satchel.owns(gone.piece))
	assert_eq(satchel.gear.size(), 3)
	var back := satchel.worn(GearPiece.Area.CASTING_PAW)
	assert_eq([back.piece, back.rarity, back.stamps], [paw.piece, Rarity.Tier.EPIC, [null, thorn] as Array[Stamp]])
	assert_eq(back.affixes, paw.affixes)
	assert_eq(back.title(), "Sharp zombie hare paw of Dew", "the same name, by the order they were rolled in")
	assert_eq(satchel.stamps, [heart] as Array[Stamp])
	assert_eq(satchel.gold, 77)
	assert_true(satchel.opened.has("somewhere:Chest"))
	satchel.load_data({})
	assert_eq(satchel.gear.size(), 1, "an empty save is a new start")


func test_a_bare_head_stays_bare_through_a_save() -> void:
	satchel.take_off(GearPiece.Area.HEADWEAR)
	satchel.load_data(JSON.parse_string(JSON.stringify(satchel.save_data())) as Dictionary)
	assert_null(_cap())
	assert_eq(satchel.gear.size(), 1, "and the cap is still there")


# From before every piece found was its own: `gear` holds each piece's Stamps by its word.
func test_an_old_save_keeps_every_piece_with_its_sockets_and_stamps() -> void:
	satchel.load_data({"gear": {"postal": ["heart_1"], "zombie": ["", "thorn_1"], "airmail": [], "sender": [""]},
			"worn": {"hat": "airmail", "paw": "zombie", "back": "none"}, "stamps": ["thorn_1"]})
	assert_eq(satchel.gear.size(), 4)
	assert_eq(satchel.first(_piece(&"postal")).stamps, [heart] as Array[Stamp])
	var paw := satchel.worn(GearPiece.Area.CASTING_PAW)
	assert_eq([paw.piece, paw.stamps], [_piece(&"zombie"), [null, thorn] as Array[Stamp]])
	assert_eq([paw.rarity, paw.affixes.size()], [Rarity.Tier.RARE, 2], "Stats for the power it had")
	assert_eq(_cap().piece, _piece(&"airmail"))
	var special := satchel.first(_piece(&"sender"))
	assert_true(special.has_power())
	assert_eq(special.stamps.size(), 1)
	assert_eq(satchel.stamps, [thorn] as Array[Stamp])


func _wear(word: StringName) -> void:
	assert_eq(satchel.wear(_gear(word, Rarity.Tier.LEGENDARY)), "")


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


func test_the_flowerpot_grows_with_each_kill_until_the_next_level() -> void:
	_wear(&"flowerpot")
	var fireball: Skill = player.get_node("Skills/Fireball")
	var before := fireball.number(Skill.DAMAGE, player.activation_modifiers())
	for kill in 50:
		satchel.on_killed(null)
	assert_almost_eq(fireball.number(Skill.DAMAGE, player.activation_modifiers()), before * 1.4, 0.01, "to 40% and no more")
	satchel.start_level()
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
	assert_eq(Console.execute("loot gear zombie legendary"), "Gained Zombie hare paw")
	assert_eq(Console.execute("loot stamp thorn_2"), "Gained Thorn stamp")
	assert_eq(Console.execute("loot gold 40"), "40 Gold")
	assert_true(satchel.owns(_piece(&"zombie")))
	assert_eq(satchel.stamps.size(), 1)
	assert_string_starts_with(Console.execute("loot gear nonsense"), "Usage")


func test_health_on_gear_put_on_and_off_heals_nothing() -> void:
	var paw := _gear(&"zombie")
	_affix(paw, &"roots", 12)
	player.health.damage(50.0)
	for time in 3:
		satchel.wear(paw)
		satchel.take_off(GearPiece.Area.CASTING_PAW)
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


func test_a_save_with_wrong_types_keeps_the_rest() -> void:
	satchel.load_data({"pieces": [{"piece": "zombie", "stamps": [null, 3], "stats": 4, "rarity": 9}, "paper", {}],
			"stamps": 5, "gold": "much", "opened": ["here:Chest"], "worn": {"paw": 7, "hat": [], "back": -1}})
	assert_true(satchel.owns(_piece(&"zombie")))
	assert_eq(satchel.stamps, [] as Array[Stamp])
	assert_true(satchel.opened.has("here:Chest"))
	assert_has(satchel.gear, satchel.worn(GearPiece.Area.HEADWEAR), "the cap it leaves on is one of the Satchel's")


func test_a_save_without_the_launch_cap_gets_none_added() -> void:
	satchel.load_data({"pieces": [{"piece": "zombie"}, {"piece": "airmail"}], "worn": {"paw": 0, "hat": 1}})
	assert_eq(satchel.gear.map(func(each: Gear) -> StringName: return each.piece.word), [&"zombie", &"airmail"])
	assert_eq(_cap(), satchel.gear[1])
