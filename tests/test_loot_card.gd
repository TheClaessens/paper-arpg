extends GutTest
## The Loot card and the reveal of the Act's special piece (.scratch/gear-and-loot/spec.md).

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
	player.satchel.gain(_piece(&"zombie"))
	card._process(0.0)
	assert_eq(_text(card, "Name"), "Thorn stamp")
	assert_eq((card.get_node("%Stars") as GradeStars).grade, 2)
	assert_false((card.get_node("%Where") as Control).visible)
	card._process(LootCard.STAMP_SECONDS + 0.1)
	assert_eq(_text(card, "Name"), "Zombie hare paw")
	assert_true((card.get_node("%Where") as Control).visible, "where to put it on")
	card._process(LootCard.GEAR_SECONDS + 0.1)
	assert_false((card.get_node("Card") as Control).visible)


func test_another_copy_says_it_opened_a_socket() -> void:
	player.satchel.gain(_piece(&"postal"))
	card._process(0.0)
	assert_string_contains(_text(card, "Line"), "opened a socket")
	assert_eq((card.get_node("%Sockets") as SocketMarks).count(), 1)
	assert_false((card.get_node("%HasSocket") as Control).visible, "said already")


func test_a_new_piece_shows_whether_it_has_a_socket() -> void:
	player.satchel.gain(_piece(&"zombie"), true)
	player.satchel.gain(_piece(&"airmail"))
	card._process(0.0)
	assert_true((card.get_node("%HasSocket") as Control).visible)
	assert_eq((card.get_node("%Sockets") as SocketMarks).count(), 1)
	card._process(LootCard.GEAR_SECONDS + 0.1)
	assert_eq(_text(card, "Name"), "Airmail hat")
	assert_false((card.get_node("%HasSocket") as Control).visible)
	assert_false((card.get_node("%Sockets") as Control).visible)


func test_the_special_piece_is_revealed_and_worn_right_there() -> void:
	player.build.can_customise = false
	player.satchel.gain(_piece(&"sender"))
	reveal._process(0.0)
	assert_true(reveal.visible)
	assert_true(get_tree().paused)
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
	player.satchel.gain(_piece(&"sender"))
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


func test_a_new_piece_and_its_copy_at_once_each_say_their_own() -> void:
	player.satchel.gain(_piece(&"zombie"))
	player.satchel.gain(_piece(&"zombie"))
	card._process(0.0)
	assert_eq(_text(card, "Line"), _piece(&"zombie").power_line)
	card._process(LootCard.GEAR_SECONDS + 0.1)
	assert_string_contains(_text(card, "Line"), "opened a socket")
