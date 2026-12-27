extends GutTest
## The Loot card and the Reveal of a legendary one (.scratch/gear-and-loot/spec.md).

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var card: LootCard
var reveal: GearReveal


func before_each() -> void:
	Appearance.forget_session()
	player = Fixture.player(self)
	card = (load("res://ui/loot_card.tscn") as PackedScene).instantiate()
	card.player = player
	reveal = (load("res://ui/gear_reveal.tscn") as PackedScene).instantiate()
	reveal.player = player
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.add_child(card)
	layer.add_child(reveal)


func after_each() -> void:
	get_tree().paused = false
	Appearance.forget_session()


func _piece(word: StringName) -> GearPiece:
	return player.appearance.body.piece_called(word)


func _text(of: Control, unique: String) -> String:
	return (of.get_node("%" + unique) as Label).text


func test_a_stamp_and_a_piece_show_one_after_the_other() -> void:
	player.satchel.gain(Stamp.named(&"thorn", 2))
	Fixture.gear(player, &"zombie")
	card._process(0.0)
	assert_eq(_text(card, "Name"), "Thorn stamp")
	assert_eq((card.get_node("%Stars") as GradeStars).grade, 2)
	assert_false((card.get_node("%Where") as Control).visible)
	card._process(LootCard.STAMP_SECONDS + 0.1)
	assert_eq(_text(card, "Name"), "Zombie hare paw")
	assert_true((card.get_node("%Where") as Control).visible, "where to put it on")
	card._process(LootCard.GEAR_SECONDS + 0.1)
	assert_false((card.get_node("Card") as Control).visible)


func test_a_new_piece_shows_whether_it_has_a_socket() -> void:
	Fixture.gear(player, &"zombie", Rarity.Tier.COMMON, 1)
	Fixture.gear(player, &"airmail")
	card._process(0.0)
	assert_true((card.get_node("%HasSocket") as Control).visible)
	assert_eq((card.get_node("%Sockets") as SocketMarks).count(), 1)
	card._process(LootCard.GEAR_SECONDS + 0.1)
	assert_eq(_text(card, "Name"), "Airmail hat")
	assert_false((card.get_node("%HasSocket") as Control).visible)
	assert_false((card.get_node("%Sockets") as Control).visible)


func test_the_reveal_outlines_its_button_after_a_key_and_not_after_a_tap() -> void:
	Fixture.gear(player, &"sender", Rarity.Tier.LEGENDARY)
	reveal._input(InputEventScreenTouch.new())
	reveal._process(0.0)
	assert_false((reveal.get_node("%WearIt") as Button).has_focus(true))
	reveal._process(2.0)
	(reveal.get_node("%Later") as Button).pressed.emit()
	Fixture.gear(player, &"sender", Rarity.Tier.LEGENDARY)
	reveal._input(InputEventKey.new())
	reveal._process(0.0)
	assert_true((reveal.get_node("%WearIt") as Button).has_focus(true))


func test_the_special_piece_is_revealed_and_worn_right_there() -> void:
	var gear := Fixture.gear(player, &"sender", Rarity.Tier.LEGENDARY, 1)
	gear.affixes = {Affix.named(&"sharp"): 10, Affix.named(&"roots"): 15}
	reveal._process(0.0)
	assert_true(reveal.visible)
	assert_eq(_text(reveal, "Power"), gear.piece.power_line + "\n+10% damage\n+15 health")
	assert_true(get_tree().paused)
	assert_true((reveal.get_node("%WearIt") as Button).has_focus())
	(reveal.get_node("%WearIt") as Button).pressed.emit()
	assert_true(reveal.visible, "a press meant for a Skill doesn't answer it")
	reveal._process(2.0)
	(reveal.get_node("%WearIt") as Button).pressed.emit()
	assert_false(reveal.visible)
	assert_false(get_tree().paused)
	assert_eq(player.appearance.worn(GearPiece.Area.BACK), _piece(&"sender"))
	card._process(0.0)
	assert_false((card.get_node("Card") as Control).visible, "no card for it as well")


func test_the_reveal_waits_while_the_game_is_paused_and_later_leaves_it_off() -> void:
	get_tree().paused = true
	Fixture.gear(player, &"sender", Rarity.Tier.LEGENDARY, 1)
	reveal._process(0.1)
	assert_false(reveal.visible)
	get_tree().paused = false
	reveal._process(0.1)
	reveal._process(2.0)
	(reveal.get_node("%Later") as Button).pressed.emit()
	assert_true(player.appearance.worn(GearPiece.Area.BACK).is_natural())
	assert_true(player.satchel.owns(_piece(&"sender")))


func test_what_the_player_has_looked_at_meanwhile_shows_no_card() -> void:
	player.satchel.gain(Stamp.named(&"thorn", 1))
	player.satchel.see(Stamp.named(&"thorn", 1))
	card._process(0.0)
	assert_false((card.get_node("Card") as Control).visible)


func test_a_piece_shows_its_rarity_and_its_stats() -> void:
	var gear := Gear.plain(_piece(&"zombie"))
	gear.rarity = Rarity.Tier.RARE
	gear.affixes = {Affix.named(&"sharp"): 8, Affix.named(&"roots"): 12}
	player.satchel.gain(gear)
	card._process(0.0)
	assert_eq(_text(card, "Name"), "Sharp zombie hare paw of Roots")
	assert_eq(_text(card, "Line"), "+8% damage\n+12 health")
	assert_eq((card.get_node("%Rarity") as RarityMark).rarity, Rarity.Tier.RARE)
