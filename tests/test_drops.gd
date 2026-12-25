extends GutTest
## What a Drop table leaves (.scratch/gear-and-loot/spec.md): how often, how rare, which piece, how
## much Gold, and that bad luck ends. Every roll is seeded. Chests too, and what a Boss surely leaves.

const Fixture := preload("res://tests/fixture.gd")
const ChestScene := preload("res://props/loot_chest.tscn")
const ELITE := preload("res://loot/tables/elite.tres")
const BOSS := preload("res://loot/tables/boss.tres")
const GUARDIAN := preload("res://loot/tables/guardian.tres")
const END_BOSS := preload("res://loot/tables/undelivered.tres")
const FIRST_GEAR := preload("res://loot/tables/first_gear.tres")
const NONE := preload("res://loot/tables/none.tres")

var player: Player
var drops: Drops


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)
	drops = player.drops
	drops.rolls.seed = 11


func after_each() -> void:
	for drop in find_children("*", "Drop", true, false) + find_children("*", "Gold", true, false):
		drop.free()


func after_all() -> void:
	Appearance.forget_session()


func _gear_in(items: Array[Resource]) -> Array[Resource]:
	return items.filter(func(item: Resource) -> bool: return item is Gear)


func _piece(word: StringName) -> GearPiece:
	return player.appearance.body.piece_called(word)


func test_a_dry_spell_of_ordinary_kills_ends_with_a_drop() -> void:
	var dry := 0
	var longest := 0
	var found := 0
	for kill in 4000:
		if drops.roll(Drops.ORDINARY, 1).is_empty():
			dry += 1
			longest = maxi(longest, dry)
		else:
			found += 1
			dry = 0
	assert_eq(longest, Drops.DRY_SPELL)
	assert_between(found, 230, 330, "about one in 14 in all")


func test_what_each_table_leaves() -> void:
	var from_elites := 0
	var gear := 0
	for turn in 400:
		assert_eq(drops.roll(NONE, 5), [] as Array[Resource])
		from_elites += drops.roll(ELITE, 5).size()
		var from_boss := drops.roll(BOSS, 5)
		assert_eq(from_boss.size(), 1)
		gear += _gear_in(from_boss).size()
	assert_between(from_elites, 130, 190, "4 in 10")
	assert_between(gear, 170, 230, "half of it Gear")


func test_the_same_seed_rolls_the_same() -> void:
	var saved: Array[Array] = []
	for time in 2:
		drops.rolls.seed = 11
		saved.append(drops.roll(END_BOSS, 3).map(func(item: Resource) -> Variant:
			return (item as Gear).save_data() if item is Gear else (item as Stamp).word()))
	assert_eq(saved[0], saved[1])


func test_a_table_without_a_pool_never_leaves_a_special_piece_or_the_foxs_own() -> void:
	for turn in 200:
		var piece := drops.roll_gear(Drops.ORDINARY, 1).piece
		assert_false(piece.is_special or piece.is_natural() or piece.is_starting or piece.is_dungeon_only)


func test_a_pool_is_all_a_table_picks_from() -> void:
	var table := DropTable.new()
	table.pool = [_piece(&"candle"), _piece(&"sender")]
	var found: Dictionary[GearPiece, bool] = {}
	for turn in 60:
		var gear := drops.roll_gear(table, 5)
		found[gear.piece] = true
		assert_eq(gear.has_power(), gear.piece.is_special)
	assert_eq(found.size(), 2)


# How many of 4000 are of each Rarity.
func _rarities(table: DropTable, level: int) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0]
	for turn in 4000:
		counts[drops.roll_rarity(table, level)] += 1
	return counts


func test_rarities_come_as_the_table_says_and_more_often_deeper() -> void:
	var halfway := _rarities(BOSS, Drops.LEVEL_AS_WRITTEN)
	assert_between(halfway[Rarity.Tier.RARE], 1200, 1440)
	assert_between(halfway[Rarity.Tier.EPIC], 220, 340)
	assert_eq(halfway[Rarity.Tier.LEGENDARY], 0)
	assert_lt(_rarities(BOSS, 1)[Rarity.Tier.RARE], 1050)
	assert_gt(_rarities(BOSS, 12)[Rarity.Tier.EPIC], 360)
	assert_between(_rarities(GUARDIAN, Drops.LEVEL_AS_WRITTEN)[Rarity.Tier.LEGENDARY], 330, 470)


func test_a_stamps_grade_is_its_rarity() -> void:
	var table := DropTable.new()
	table.rare = 1.0
	table.epic = 0.0
	assert_eq(drops.roll_stamp(table, 1).grade, 2)


func test_one_in_ten_pieces_has_a_socket() -> void:
	var with_one := 0
	for turn in 2000:
		with_one += drops.roll_gear(Drops.ORDINARY, 5).stamps.size()
	assert_between(with_one, 150, 250)


func test_the_end_boss_always_leaves_its_legendary_piece() -> void:
	for turn in 3:
		var gear := _gear_in(drops.roll(END_BOSS, 9))[0] as Gear
		assert_eq(gear.piece, _piece(&"sender"))
		assert_true(gear.has_power())
		assert_eq(gear.stamps.size(), 1)
		player.satchel.gain(gear)


func test_the_piece_that_teaches_is_rare_with_a_socket_and_comes_once() -> void:
	var gear := drops.roll(FIRST_GEAR, 1)[0] as Gear
	assert_eq([gear.piece, gear.rarity, gear.stamps.size()], [_piece(&"zombie"), Rarity.Tier.RARE, 1])
	player.satchel.gain(gear)
	assert_true(drops.roll(FIRST_GEAR, 1)[0] is Stamp)


func test_a_guardian_leaves_what_the_player_lacks_from_the_dungeons_first() -> void:
	for word: StringName in [&"flowerpot", &"hedgehog"]:
		Fixture.gear(player, word)
	for turn in 10:
		assert_eq(drops.roll_gear(GUARDIAN, 4).piece, _piece(&"slingshot"))


func test_gold_comes_as_the_table_says() -> void:
	var piles := 0
	for turn in 400:
		var amount := drops.roll_gold(Drops.ORDINARY)
		piles += int(amount > 0)
		assert_true(amount == 0 or (amount >= 2 and amount <= 6))
		assert_between(drops.roll_gold(BOSS), 30, 50)
	assert_between(piles, 160, 240)
	drops.luck = 0.0
	assert_eq(drops.roll_gold(BOSS), 0)


func test_the_level_says_how_hard_it_counts() -> void:
	var level: ActLevel = autofree(ActLevel.new())
	level.drop_level = 4
	var inside := Node3D.new()
	level.add_child(inside)
	assert_eq(Drops.level_of(inside), 4)
	assert_eq(Drops.level_of(player), 1)


func test_a_chest_opens_once_as_the_player_walks_up() -> void:
	var chest: LootChest = add_child_autofree(ChestScene.instantiate())
	watch_signals(chest)
	await wait_physics_frames(4)
	assert_true(chest.is_open)
	chest.open(player)
	assert_signal_emit_count(chest, "opened", 1)
	await wait_process_frames(2)
	assert_gt(player.satchel.gold + find_children("*", "Gold", true, false).size(), 0, "its Gold, on the ground or taken")


func test_a_boss_killed_by_no_one_still_leaves_what_it_surely_does_once() -> void:
	var boss := Fixture.zombie_at(self, Vector3(6.0, 0.0, 0.0), true)
	boss.drops = BOSS
	boss.health.damage(99999.0)
	await wait_process_frames(2)
	assert_eq(find_children("*", "Drop", true, false).size(), 1)
	assert_eq(find_children("*", "Gold", true, false).size(), 1)
	drops.leave(boss)
	await wait_process_frames(2)
	assert_eq(find_children("*", "Drop", true, false).size(), 1, "once")
