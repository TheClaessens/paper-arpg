extends GutTest
## Depot purchases, Spares, upgrades and Boss powers on the player's actual Satchel.

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var satchel: Satchel
var bench: Workbench


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)
	satchel = player.satchel
	satchel.gold = 500
	satchel.scrap = 10
	bench = Workbench.new(satchel, 2)


func after_all() -> void:
	Appearance.forget_session()


func _wear(word: StringName) -> Gear:
	var which := Fixture.gear(player, word)
	assert_eq(satchel.wear(which), "")
	return which


func _hit(damage: float) -> Hit:
	var numbers: Dictionary[StringName, float] = {
		Skill.DAMAGE: damage, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0,
	}
	return Hit.new(Snapshot.new([], numbers, [], []), null, false)


func test_trade_buys_and_sells_one_copy_and_keeps_the_speed_upgrade() -> void:
	var compass := Stamp.named(&"compass", 1)
	var movement := player.get_node("Movement") as Movement
	assert_eq(bench.buy(&"tail"), "")
	assert_ne(bench.buy(&"tail"), "")
	assert_eq(bench.buy(&"compass"), "")
	assert_eq(bench.buy(&"paw"), "")
	assert_eq(satchel.gold, 300)
	assert_almost_eq(movement.top_speed(), 4.24, 0.001)
	var paw := satchel.gear.back() as Gear
	assert_eq(paw.piece.word, &"zombie")
	assert_eq(paw.stamps.size(), 1)
	assert_eq(satchel.stick(paw, compass), "")
	assert_ne(bench.sell(compass), "")
	assert_eq(bench.sell(paw), "")
	assert_ne(bench.sell(paw), "")
	assert_does_not_have(satchel.unseen, paw)
	assert_eq(satchel.stamps, [compass] as Array[Stamp])
	assert_eq(bench.sell(compass), "")
	assert_eq(bench.sell(Fixture.gear(player, &"clockwork")), "")
	assert_eq(satchel.gold, 359)
	assert_eq(satchel.stamps.size(), 0)
	satchel.gold = 39
	assert_ne(bench.buy(&"compass"), "")
	assert_eq(satchel.gold, 39)


func test_salvage_destroys_sockets_but_returns_every_inserted_stamp_once() -> void:
	var donor := Fixture.gear(player, &"zombie", Rarity.Tier.RARE, 2)
	var stamp := Stamp.named(&"compass", 1)
	for slot in 2:
		satchel.gain(stamp)
		assert_eq(satchel.stick(donor, stamp), "")
	assert_eq(bench.salvage(donor), "")
	assert_eq(bench.salvage(Fixture.gear(player, &"clockwork")), "")
	assert_eq(satchel.scrap, 13)
	assert_ne(bench.salvage(donor), "")
	assert_ne(satchel.take_out(donor, 0), "")
	assert_eq(satchel.stamps.count(stamp), 2)


func test_protected_gear_cannot_be_consumed() -> void:
	var worn := _wear(&"postmark")
	worn.stamps.append(null)
	var legendary := Fixture.gear(player, &"clockwork", Rarity.Tier.LEGENDARY, 1)
	var special := Fixture.gear(player, &"sender", Rarity.Tier.COMMON, 1)
	var target := _wear(&"candle")
	var before := satchel.save_data()
	for which: Gear in [worn, legendary, special]:
		assert_ne(bench.sell(which), "")
		assert_ne(bench.salvage(which), "")
		assert_ne(bench.move_socket(which, target), "")
	assert_eq(satchel.save_data(), before)


func test_transfer_consumes_one_spare_returns_stamp_and_keeps_target_ranks() -> void:
	var target := _wear(&"candle")
	assert_eq(bench.upgrade(target, 0, 0), "")
	assert_eq(player.health.max_health, 111.0)
	var donor := Fixture.gear(player, &"zombie", Rarity.Tier.RARE, 1)
	var extra := Fixture.gear(player, &"zombie", Rarity.Tier.RARE, 1)
	var double := Fixture.gear(player, &"zombie", Rarity.Tier.RARE, 2)
	var stamp := Stamp.named(&"clover", 3)
	satchel.gain(stamp)
	assert_eq(satchel.stick(donor, stamp), "")
	assert_ne(bench.move_socket(donor, donor), "")
	assert_ne(bench.move_socket(double, target), "")
	satchel.gold = 99
	assert_ne(bench.move_socket(donor, target), "")
	assert_eq(satchel.gold, 99)
	assert_has(satchel.gear, donor)
	satchel.gold = 200
	assert_eq(bench.move_socket(donor, target), "")
	assert_ne(bench.move_socket(extra, target), "")
	assert_has(satchel.gear, extra)
	assert_does_not_have(satchel.gear, donor)
	assert_eq(target.stamps, [null] as Array[Stamp])
	assert_eq(satchel.stamps, [stamp] as Array[Stamp])
	assert_eq(target.ranks, [0] as Array[int])
	assert_eq(satchel.gold, 100)


func test_ranks_mix_and_one_changes_in_place_only_after_the_right_boss() -> void:
	var paw := _wear(&"postmark")
	var carrot := Fixture.skill_titled(player, "Carrot Throw")
	var fire := Fixture.skill_titled(player, "Fireball")
	assert_ne(bench.upgrade(paw, 1, 0), "")
	assert_ne(bench.upgrade(paw, 0, 2), "")
	assert_string_contains(paw.rank_preview(0, 0), "+0% → +20%")
	assert_eq(bench.upgrade(paw, 0, 0), "")
	assert_eq(bench.upgrade(paw, 1, 1), "")
	assert_ne(bench.upgrade(paw, 2, 0), "")
	assert_eq([satchel.gold, satchel.scrap], [425, 7])
	assert_almost_eq(carrot.number(Skill.DAMAGE, player.activation_modifiers()), carrot.damage * 1.2, 0.001)
	assert_almost_eq(carrot.number(Skill.COOLDOWN, player.activation_modifiers()), carrot.cooldown - 0.03, 0.001)
	assert_eq(fire.number(Skill.COOLDOWN, player.activation_modifiers()), fire.cooldown)
	bench = Workbench.new(satchel, 3)
	assert_eq(bench.upgrade(paw, 2, 0), "")
	assert_ne(bench.upgrade(paw, 3, 0), "")
	assert_ne(bench.upgrade(paw, 0, 0), "")
	assert_eq(bench.upgrade(paw, 0, 1), "")
	assert_eq(paw.ranks, [1, 1, 0] as Array[int])
	assert_eq(satchel.stat(Stat.Id.DAMAGE), 110.0)
	assert_eq([satchel.gold, satchel.scrap], [325, 4])
	_wear(&"postmark")
	assert_eq(satchel.stat(Stat.Id.DAMAGE), 100.0)
	assert_ne(bench.upgrade(paw, 0, 0), "")


func test_a_shortage_of_either_currency_keeps_both_and_the_piece() -> void:
	var tail := _wear(&"clockwork")
	satchel.scrap = 0
	assert_ne(bench.upgrade(tail, 0, 0), "")
	assert_eq(satchel.gold, 500)
	satchel.scrap = 1
	satchel.gold = 24
	assert_ne(bench.upgrade(tail, 0, 0), "")
	assert_eq(satchel.scrap, 1)
	assert_eq(tail.ranks.size(), 0)
	satchel.gold = 25
	assert_eq(bench.upgrade(tail, 0, 0), "")
	assert_ne(bench.upgrade(tail, 0, 1), "")
	assert_eq(tail.ranks, [0] as Array[int])
	assert_eq([satchel.gold, satchel.scrap], [0, 0])


func test_upgrades_powers_and_scrap_follow_the_right_piece_through_json() -> void:
	bench = Workbench.new(satchel, 4)
	_wear(&"clockwork")
	var tail := _wear(&"clockwork")
	assert_eq(bench.upgrade(tail, 0, 0), "")
	assert_eq(bench.upgrade(tail, 1, 1), "")
	assert_eq(bench.buy(&"tail"), "")
	assert_eq(bench.set_power(&"shell"), "")
	assert_eq(bench.set_power(&"echo"), "")
	var data: Dictionary = JSON.parse_string(JSON.stringify(satchel.save_data()))
	satchel.load_data(data)
	assert_eq(satchel.power, &"echo")
	assert_eq(satchel.powers, [&"shell", &"echo"] as Array[StringName])
	assert_eq(satchel.scrap, 7)
	assert_eq(satchel.first(tail.piece).ranks.size(), 0)
	assert_eq(satchel.worn(GearPiece.Area.BACK).ranks, [0, 1] as Array[int])
	assert_almost_eq((player.get_node("Movement") as Movement).top_speed(), 4.44, 0.001)
	var burrow := Fixture.skill_titled(player, "Burrow")
	assert_almost_eq(burrow.number(Skill.COOLDOWN, player.activation_modifiers()), burrow.cooldown - 0.2, 0.001)
	satchel.start_anew()
	assert_eq(satchel.scrap, 0)
	assert_eq(satchel.powers.size(), 0)
	assert_eq(satchel.power, &"")
	assert_false(satchel.tail_upgrade)


func test_invalid_save_cannot_equip_an_uncrafted_power_or_stack_extra_ranks() -> void:
	satchel.load_data({"power": "shell", "powers": ["echo", "echo", "bad"], "tail_upgrade": 1, "scrap": -1,
			"pieces": [{"piece": "postal", "ranks": [1, 1, 0, 1]}, {"piece": "zombie", "ranks": ["bad", 1]}]})
	assert_eq(satchel.scrap, 0)
	assert_eq(satchel.power, &"")
	assert_eq(satchel.powers, [&"echo"] as Array[StringName])
	assert_false(satchel.tail_upgrade)
	assert_eq(satchel.gear[0].ranks.size(), 3)
	assert_eq(satchel.gear[1].ranks.size(), 0)


func test_craft_once_after_the_boss_and_switch_or_remove_for_free() -> void:
	assert_ne(bench.set_power(&"shell"), "")
	bench = Workbench.new(satchel, 3)
	assert_eq(bench.set_power(&"shell"), "")
	assert_ne(bench.set_power(&"echo"), "")
	assert_eq(satchel.gold, 440)
	bench = Workbench.new(satchel, 4)
	satchel.gold = 59
	assert_ne(bench.set_power(&"echo"), "")
	assert_eq(satchel.power, &"shell")
	satchel.gold = 60
	assert_eq(bench.set_power(&"echo"), "")
	assert_eq(satchel.power, &"echo")
	assert_eq(bench.set_power(&"shell"), "")
	assert_eq(satchel.power, &"shell")
	assert_eq(bench.set_power(&"shell"), "")
	assert_eq(satchel.power, &"")
	assert_eq(satchel.gold, 0)


func test_a_hit_spends_shell_once_and_headwear_blocks_every_hit() -> void:
	bench = Workbench.new(satchel, 3)
	assert_eq(bench.upgrade(_wear(&"candle"), 0, 1), "")
	assert_eq(bench.set_power(&"shell"), "")
	var hit := _hit(15.0)
	assert_eq(player.damage_of(hit.snapshot), 3.0)
	player.hurtbox.take_hit(_hit(0.0), Vector3.RIGHT)
	player.hurtbox.take_hit(hit, Vector3.RIGHT)
	assert_eq(player.health.current, 97.0)
	player.hurtbox.take_hit(hit, Vector3.RIGHT)
	assert_eq(player.health.current, 84.0)
	satchel._physics_process(9.9)
	assert_eq(player.damage_of(hit.snapshot), 13.0)
	satchel._physics_process(0.2)
	player.hurtbox.take_hit(_hit(5.0), Vector3.RIGHT)
	assert_eq(player.health.current, 84.0)
	assert_eq(player.damage_of(hit.snapshot), 13.0)
	satchel.start_level()
	assert_eq(player.damage_of(hit.snapshot), 3.0)


func test_echo_repeats_only_each_fifth_successful_throw() -> void:
	bench = Workbench.new(satchel, 4)
	assert_eq(bench.set_power(&"echo"), "")
	var carrot := Fixture.skill_titled(player, "Carrot Throw")
	for turn in range(1, 11):
		carrot.cooldown_left = 0.0
		assert_true(carrot.try_activate(Vector3.RIGHT, player.activation_modifiers()))
		assert_false(carrot.try_activate(Vector3.RIGHT, player.activation_modifiers()))
		assert_eq(find_children("*", "Projectile", false, false).size(), 2 if turn % 5 == 0 else 1)
		Fixture.free_thrown(self)


func test_preview_counts_rolled_stats_and_omits_unchanged_values() -> void:
	var paw := _wear(&"postmark")
	paw.affixes[Affix.named(&"sharp")] = 8
	assert_eq(paw.rank_preview(0, 0), "Damage +8% → +28%")
	assert_eq(paw.rank_preview(0, 1), "Throw cooldown 0 s → −0.03 s")
	assert_eq(bench.upgrade(paw, 0, 0), "")
	assert_eq(paw.rank_preview(0, 1), "Damage +28% → +8%\nThrow cooldown 0 s → −0.03 s")
	assert_eq(paw.stat(Stat.Id.DAMAGE), 28)
