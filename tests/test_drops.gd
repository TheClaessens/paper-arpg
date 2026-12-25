extends GutTest
## What a Drop table leaves (.scratch/gear-and-loot/spec.md): how often, which grade, which piece, and that
## bad luck ends. Every roll is seeded. Chests too, and what a Boss surely leaves.

const Fixture := preload("res://tests/fixture.gd")
const ChestScene := preload("res://props/loot_chest.tscn")
const ELITE := preload("res://loot/tables/elite.tres")
const BOSS := preload("res://loot/tables/boss.tres")
const BOSS_SECOND := preload("res://loot/tables/boss_second.tres")
const NONE := preload("res://loot/tables/none.tres")

var player: Player
var drops: Drops


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)
	drops = player.drops
	drops.rolls.seed = 11


func after_each() -> void:
	for drop in find_children("*", "Drop", true, false):
		drop.free()


func after_all() -> void:
	Appearance.forget_session()


func _gear(items: Array[Resource]) -> Array[Resource]:
	return items.filter(func(item: Resource) -> bool: return item is GearPiece)


func test_a_dry_spell_of_ordinary_kills_ends_with_a_drop() -> void:
	var dry := 0
	var longest := 0
	var found := 0
	for kill in 2000:
		if drops.roll(Drops.ORDINARY, 1).is_empty():
			dry += 1
			longest = maxi(longest, dry)
		else:
			found += 1
			dry = 0
	assert_eq(longest, Drops.DRY_SPELL)
	assert_between(found, 260, 360, "about one in 6 or 7 in all")


func test_what_each_table_leaves() -> void:
	for turn in 30:
		assert_eq(drops.roll(NONE, 5), [] as Array[Resource])
		assert_eq(drops.roll(ELITE, 1).size(), 1)
		assert_eq(_gear(drops.roll(BOSS, 1)).size(), 1, "a piece")
		assert_eq(drops.roll(BOSS, 1).size(), 3, "and two Stamps")


func test_the_same_seed_rolls_the_same() -> void:
	var first := drops.roll(BOSS, 3)
	drops.rolls.seed = 11
	assert_eq(drops.roll(BOSS, 3), first)


func test_no_table_ever_leaves_a_special_piece_or_the_foxs_own() -> void:
	for turn in 200:
		var piece := drops.roll_piece([], false, 1) as GearPiece
		assert_false(piece == null or piece.is_special or piece.is_natural())


func _grades(level: int) -> int:
	var total := 0
	for turn in 400:
		total += drops.roll_stamp(level).grade
	return total


func test_higher_levels_leave_higher_grades() -> void:
	assert_eq(_grades(1), 400, "only the first grade at level 1")
	assert_gt(_grades(6), 450)
	assert_gt(_grades(15), 600)


func test_a_table_that_opens_sockets_picks_a_worn_piece_with_a_power() -> void:
	var paw := player.appearance.body.piece_called(&"zombie")
	player.satchel.gain(player.appearance.body.piece_called(&"airmail"))
	player.satchel.gain(paw)
	player.satchel.wear(paw)
	for turn in 10:
		assert_eq(_gear(drops.roll(BOSS_SECOND, 1)), [paw] as Array[Resource])


func test_a_third_of_new_pieces_have_a_socket_but_the_first_and_the_special_one_always() -> void:
	var body := player.appearance.body
	var found := body.piece_called(&"zombie")
	for turn in 20:
		assert_true(drops.has_socket(found), "while the player has no Socket at all")
	player.satchel.gain(body.piece_called(&"airmail"), true)
	var with_one := 0
	for turn in 1200:
		with_one += int(drops.has_socket(found))
	assert_between(with_one, 340, 460)
	assert_true(drops.has_socket(body.piece_called(&"sender")))
	player.satchel.gain(found)
	for turn in 20:
		assert_true(drops.has_socket(found), "another copy opens one")


func test_the_postal_cap_has_no_power_so_it_never_drops() -> void:
	for turn in 300:
		assert_ne(drops.roll_piece([], false, 1), player.appearance.body.piece_called(&"postal"))


func test_with_every_piece_open_a_better_stamp_comes_instead() -> void:
	player.satchel.own_everything()
	var instead := drops.roll_piece([], false, 1) as Stamp
	assert_eq(instead.grade, 2)


func test_a_piece_it_always_leaves_comes_as_a_stamp_once_owned() -> void:
	var table := DropTable.new()
	table.rolls = 0
	table.always = [player.appearance.body.piece_called(&"zombie")]
	assert_eq(drops.roll(table, 1), table.always)
	player.satchel.gain(table.always[0])
	assert_true(drops.roll(table, 1)[0] is Stamp)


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
	var laid := find_children("*", "Drop", true, false).size()
	assert_gt(laid + player.satchel.unseen.size(), 0, "on the ground, or picked up already")


func test_a_boss_killed_by_no_one_still_leaves_what_it_surely_does_once() -> void:
	var boss := Fixture.zombie_at(self, Vector3(6.0, 0.0, 0.0), true)
	boss.drops = BOSS
	boss.health.damage(99999.0)
	await wait_process_frames(2)
	assert_eq(find_children("*", "Drop", true, false).size(), 3)
	drops.leave(boss)
	await wait_process_frames(2)
	assert_eq(find_children("*", "Drop", true, false).size(), 3, "once")
