extends GutTest
## The Skill page: it opens from the Skill drawer's page button, shows each Socket, and opens the
## list for the chosen one in the right-hand column, putting the Support tapped or chosen with A in
## at once. It shows the Skill level, the points left and each Fork with its Branches: a tap or A
## chooses a Branch, and on the chosen one empties the Fork; + and − change the Skill level. Inside
## a Dungeon every change is refused, and the read-out line says why.

const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_RANGE := preload("res://skills/modifiers/placeholder_spell_range.tres")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var page: SkillPage


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	hud = HudScene.instantiate()
	hud.player = player
	menu = MenuScene.instantiate()
	menu.player = player
	menu.hud = hud
	# On a layer of their own, as in the game, and above GUT's window (layer 128), so clicks reach them.
	var layer: CanvasLayer = add_child_autofree(CanvasLayer.new())
	layer.layer = 129
	layer.add_child(menu)
	layer.add_child(hud)
	page = menu.get_node("%SkillPage")


func after_each() -> void:
	get_tree().paused = false


## Opens the Skill page from the Skill bar view's drawer for `slot`, by its page button, which names
## the slot's Skill: its tile has focus.
func _open_page(slot: int) -> void:
	_choose_slot(slot)
	(menu.get_node("%SkillBarView/%Page") as Button).pressed.emit()


## Opens the Skill bar view with its drawer on `slot`.
func _choose_slot(slot: int) -> void:
	menu.open()
	(menu.get_node("%SkillBarTile") as Button).pressed.emit()
	(menu.get_node("%%SkillBarView/%%Content/Tray/Cell%d" % slot) as Button).pressed.emit()


func _shown_skill() -> String:
	return (page.get_node("%SkillName") as Label).text if page.is_visible_in_tree() else ""


## Each tile of the page's `grid` (Sockets or Supports), as it reads out in full.
func _readings(grid: String) -> Array[String]:
	var readings: Array[String] = []
	for tile: SkillPageTile in page.get_node("%" + grid).get_children():
		if not tile.is_queued_for_deletion():
			readings.append(tile.tooltip_text)
	return readings


## The tile of the page that reads `reading`: a Branch, a Socket or a Support.
func _tile(reading: String) -> SkillPageTile:
	for tile: SkillPageTile in page.find_children("*", "SkillPageTile", true, false):
		if tile.tooltip_text == reading and not tile.is_queued_for_deletion():
			return tile
	return null


## Each Fork as the page shows it: its heading and caption, then each Branch tile as it reads out
## in full.
func _forks() -> Array[String]:
	var shown: Array[String] = []
	for fork: Control in page.get_node("%Forks").get_children():
		if fork.is_queued_for_deletion():
			continue
		var head := fork.get_child(0)
		shown.append("%s, %s" % [(head.get_child(0) as Label).text, (head.get_child(1) as Label).text])
		for tile: SkillPageTile in fork.get_child(1).get_children():
			shown.append(tile.tooltip_text)
	return shown


## Shows the player's Skill called `title` on the page, as the page button would.
func _show(title: String) -> void:
	page.show_skill(player.get_node("Skills/" + title) as Skill)


func _said(label: String) -> String:
	return (page.get_node("%" + label) as Label).text


func _pad(button: JoyButton, pressed := true) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _press_pad(button: JoyButton) -> void:
	_pad(button)
	_pad(button, false)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


# The way in: the Skill drawer's page button, or Y, on the focused tile's Skill (Q35).

func test_the_drawer_opens_the_page_on_the_slots_skill() -> void:
	_open_page(1) # holds Teleport
	assert_eq(_shown_skill(), "Teleport")
	assert_eq(_focused(), _tile("Socket 1: empty"), "its first Socket has focus")


func test_y_opens_the_page_and_lb_and_rb_no_longer_step() -> void:
	_choose_slot(0) # holds the Attack
	_press_pad(JOY_BUTTON_Y)
	assert_eq(_shown_skill(), "Attack")
	_press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_press_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(_shown_skill(), "Attack", "one Skill per page: no Previous or Next (Q36)")


func test_its_own_back_steps_out_as_the_pause_menu_does() -> void:
	_open_page(1)
	_tile("Socket 1: empty").pressed.emit()
	(page.get_node("%Back") as Button).pressed.emit()
	assert_eq(_shown_skill(), "Teleport", "first the Socket's list closes")
	(page.get_node("%Back") as Button).pressed.emit()
	assert_eq(_shown_skill(), "", "then the page")


func test_back_steps_out_one_level_at_a_time() -> void:
	_open_page(1)
	_tile("Socket 1: empty").pressed.emit()
	menu.back()
	assert_eq((page.get_node("%ListTitle") as Label).text, "Collection", "first the Socket's list closes")
	assert_eq(_shown_skill(), "Teleport", "on the page")
	menu.back()
	assert_eq(_shown_skill(), "", "then the page")
	assert_true((menu.get_node("%SkillBarView/%Page") as Button).is_visible_in_tree(), "back in the drawer")
	assert_eq((menu.get_node("%SkillBarView/%DrawerTitle") as Label).text, "Slot 2", "of the same slot")


# Its Sockets, and the list of Supports for one.

func test_it_shows_each_socket_and_what_it_holds() -> void:
	player.supports.append(PIERCE)
	player.socket_support(player.get_node("Skills/Fireball") as Skill, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	assert_eq(_readings("Sockets"), ["Socket 1: Projectiles pierce an Enemy", "Socket 2: empty"] as Array[String])


func test_the_list_dims_a_support_that_doesnt_fit_with_the_tag_it_lacks() -> void:
	player.supports.append_array([PIERCE, SPELL_RANGE])
	_open_page(0) # the Attack: neither a Projectile nor a Spell
	_tile("Socket 1: empty").pressed.emit()
	assert_eq(_readings("Supports"), [
		"Empty",
		"Projectiles pierce an Enemy: not Projectile",
		"Placeholder: Spells have 100% more range: not Spell",
	] as Array[String])
	assert_eq(_tile("Projectiles pierce an Enemy: not Projectile").modulate, SkillPage.DIM)
	_tile("Projectiles pierce an Enemy: not Projectile").pressed.emit()
	assert_eq((player.get_node("Skills/Attack") as Skill).socketed, [null, null] as Array[Modifier], "it can't be chosen")
	_show("Fireball") # which both fit
	_tile("Socket 1: empty").pressed.emit()
	assert_eq(_tile("Projectiles pierce an Enemy").modulate, Color.WHITE, "a Support that fits is not dimmed")


func test_a_copy_on_another_skill_is_listed_dimmed_with_where_it_is_and_cant_be_chosen() -> void:
	var teleport: Skill = player.get_node("Skills/Teleport")
	player.supports.append_array([SPELL_RANGE, PIERCE])
	player.socket_support(teleport, 0, SPELL_RANGE)
	player.socket_support(player.get_node("Skills/Fireball") as Skill, 0, PIERCE)
	_open_page(0) # the Attack
	_tile("Socket 1: empty").pressed.emit()
	assert_eq(_readings("Supports"), [
		"Empty",
		"Projectiles pierce an Enemy: on Fireball, not Projectile",
		"Placeholder: Spells have 100% more range: on Teleport, not Spell",
	] as Array[String], "where each is, and the tag it lacks here too")
	_show("Fireball")
	_tile("Socket 2: empty").pressed.emit()
	var faded := _tile("Placeholder: Spells have 100% more range: on Teleport")
	assert_eq(faded.modulate, SkillPage.DIM)
	faded.pressed.emit()
	assert_eq(teleport.socketed[0], SPELL_RANGE, "it stays on Teleport")
	assert_eq((player.get_node("Skills/Fireball") as Skill).socketed[1], null)


func test_a_tap_on_a_support_sockets_it_at_once_and_empty_takes_it_out() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	await _tap(_tile("Socket 1: empty"))
	await _tap(_tile("Projectiles pierce an Enemy"))
	assert_eq(fireball.socketed[0], PIERCE, "in at once")
	assert_eq(_readings("Supports"), [] as Array[String], "and the list closes")
	assert_eq(_focused(), _tile("Socket 1: Projectiles pierce an Enemy"), "back on its Socket")
	assert_false(_focused().has_focus(true), "with focus hidden after a tap")
	await _tap(_tile("Socket 1: Projectiles pierce an Enemy"))
	await _tap(_tile("Empty"))
	assert_eq(fireball.socketed[0], null)
	assert_eq(player.supports, [PIERCE] as Array[Modifier], "back in the collection")


func test_a_chooses_the_focused_tile() -> void:
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	_press_pad(JOY_BUTTON_A) # on Socket 1, focused as the page opens
	assert_eq(_focused(), _tile("Empty"), "the list opens with focus on Empty")
	await get_tree().process_frame # focus moves by where the new tiles were laid out
	_press_pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focused(), _tile("Projectiles pierce an Enemy"))
	assert_eq((page.get_node("%Detail") as Label).text, "Projectiles pierce an Enemy", "read out in full")
	_press_pad(JOY_BUTTON_A)
	assert_eq((player.get_node("Skills/Fireball") as Skill).socketed[0], PIERCE)


func test_choosing_the_support_in_the_other_socket_moves_it() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append(PIERCE)
	player.socket_support(fireball, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	_tile("Socket 2: empty").pressed.emit()
	_tile("Projectiles pierce an Enemy").pressed.emit()
	assert_eq(fireball.socketed, [null, PIERCE] as Array[Modifier])
	assert_eq(_readings("Sockets"), ["Socket 1: empty", "Socket 2: Projectiles pierce an Enemy"] as Array[String])


func test_inside_a_dungeon_it_opens_to_look_only() -> void:
	player.supports.append(PIERCE)
	player.can_customise = false
	_open_page(0)
	var lock := page.get_node("%Lock") as Label
	assert_true(lock.is_visible_in_tree(), "it says why")
	assert_eq(lock.text, "Changes wait until you are outside a Dungeon")
	_show("Fireball")
	_tile("Socket 1: empty").pressed.emit()
	_tile("Projectiles pierce an Enemy").pressed.emit()
	assert_eq((player.get_node("Skills/Fireball") as Skill).socketed[0], null, "nothing changes")
	assert_not_null(_tile("Projectiles pierce an Enemy"), "and the list stays open to read")
	player.can_customise = true
	_show("Teleport")
	assert_false(lock.is_visible_in_tree(), "outside a Dungeon, no lock")


## Taps `control` as a click does, once the page has laid out its new tiles.
func _tap(control: Control) -> void:
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		get_viewport().push_input(event, true)


# Its Skill level and Forks (step 2).

const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")


func test_it_shows_the_skill_level_the_points_and_each_fork_with_its_branches() -> void:
	player.points = 3
	_open_page(0)
	assert_eq([_said("SkillLevel"), _said("Points")], ["1", "3"], "the Skill level and the Points pill (Q51)")
	assert_eq(_forks(), ["Fork 1, Choose one Branch", "Placeholder: lance", "Placeholder: counts as a Spell"] as Array[String])
	_show("Fireball")
	assert_eq(_forks(), [
		"Fork 1, Closed until Skill level 2",
		"Placeholder: wide swings: closed",
		"Placeholder: the ball pierces: closed",
		"Placeholder: where a ball ends, Melee Skills swing all round for 3 s: closed",
	] as Array[String])
	assert_eq(_tile("Placeholder: wide swings: closed").modulate, SkillPage.DIM, "a closed Fork's Branches are dimmed")
	_show("Teleport")
	assert_eq(_forks(), ["Fork 1, Choose one Branch", "Placeholder: arrival burst", "Placeholder: departure burst", "Placeholder: after Teleport, Melee Skills swing all round for 3 s"] as Array[String])


func test_a_tap_chooses_a_branch_another_replaces_it_and_the_chosen_one_empties_the_fork() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	_open_page(0)
	await _tap(_tile("Placeholder: lance"))
	assert_eq(attack.chosen, [attack.forks[0].branches[0]] as Array[Branch], "chosen at once")
	assert_true(_tile("Placeholder: lance").current, "and shown as chosen")
	assert_eq(_focused(), _tile("Placeholder: lance"), "focus stays on it")
	assert_false(_focused().has_focus(true), "hidden after a tap")
	await _tap(_tile("Placeholder: counts as a Spell"))
	assert_eq(attack.chosen, [attack.forks[0].branches[1]] as Array[Branch], "replaced")
	assert_false(_tile("Placeholder: lance").current)
	await _tap(_tile("Placeholder: counts as a Spell"))
	assert_eq(attack.chosen, [null] as Array[Branch], "a tap on the chosen one empties the Fork")


func test_a_chooses_the_focused_branch() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	_open_page(0)
	_tile("Placeholder: lance").grab_focus()
	_press_pad(JOY_BUTTON_A)
	assert_eq(attack.chosen, [attack.forks[0].branches[0]] as Array[Branch])
	assert_eq(_focused(), _tile("Placeholder: lance"))
	assert_true(_focused().has_focus(true), "focus shows after a press")


func test_raise_spends_a_point_and_lower_gives_it_back_saying_what_it_cleared() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.points = 1
	_open_page(0)
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(fireball.skill_level, 2)
	assert_eq([_said("SkillLevel"), _said("Points")], ["2", "0"])
	assert_eq(_forks(), [
		"Fork 1, Choose one Branch",
		"Placeholder: wide swings",
		"Placeholder: the ball pierces",
		"Placeholder: where a ball ends, Melee Skills swing all round for 3 s",
	] as Array[String], "the Fork opened")
	_tile("Placeholder: wide swings").pressed.emit()
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(fireball.skill_level, 2, "no higher: no Fork opens above it")
	(page.get_node("%Lower") as Button).pressed.emit()
	assert_eq([fireball.skill_level, player.points], [1, 1], "the point is back")
	assert_eq(fireball.chosen, [null] as Array[Branch])
	assert_eq(_said("Report"), "Cleared Placeholder: wide swings", "it says what lowering took out")
	_show("Teleport")
	assert_eq(_said("Report"), "", "said once, for that Skill")


func test_a_branch_change_says_which_supports_came_out() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	player.supports.append(SPELL_RANGE)
	_open_page(0)
	_tile("Placeholder: counts as a Spell").pressed.emit()
	_tile("Socket 1: empty").pressed.emit()
	_tile("Placeholder: Spells have 100% more range").pressed.emit()
	assert_eq(attack.socketed[0], SPELL_RANGE, "it fits once the Attack counts as a Spell")
	_tile("Placeholder: lance").pressed.emit()
	assert_eq(_readings("Sockets"), ["Socket 1: empty", "Socket 2: empty"] as Array[String])
	assert_eq(_said("Report"), "Back in the collection: Placeholder: Spells have 100% more range")


func test_inside_a_dungeon_branches_and_skill_levels_dont_change() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var attack: Skill = player.get_node("Skills/Attack")
	player.points = 2
	player.raise_skill_level(fireball)
	player.can_customise = false
	_open_page(0)
	_tile("Placeholder: lance").pressed.emit()
	assert_eq(attack.chosen, [null] as Array[Branch], "no Branch is chosen")
	_show("Fireball")
	(page.get_node("%Lower") as Button).pressed.emit()
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq([fireball.skill_level, player.points], [2, 1], "nor does the Skill level change")
	assert_true((page.get_node("%Lock") as Label).is_visible_in_tree(), "and it says why")


func test_socketing_or_unsocketing_clears_what_the_last_change_said() -> void:
	player.points = 1
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	_tile("Placeholder: wide swings").pressed.emit()
	(page.get_node("%Lower") as Button).pressed.emit()
	assert_eq(_said("Report"), "Cleared Placeholder: wide swings")
	_tile("Socket 1: empty").pressed.emit()
	_tile("Projectiles pierce an Enemy").pressed.emit()
	assert_eq(_said("Report"), "", "socketing clears it")
	(page.get_node("%Raise") as Button).pressed.emit()
	(page.get_node("%Raise") as Button).pressed.emit() # refused: says why
	assert_ne(_said("Report"), "")
	_tile("Socket 1: Projectiles pierce an Enemy").pressed.emit()
	_tile("Empty").pressed.emit()
	assert_eq(_said("Report"), "", "and so does unsocketing")


func test_a_refused_raise_says_why() -> void:
	_open_page(0) # the Attack: its Fork opens at Skill level 1
	player.points = 1
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(_said("Report"), "Attack is at its highest Skill level, 1")
	player.points = 0
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(_said("Report"), "No points left: each Character level gives one, or grant some with `points <n>`")


# The settled questions: one line for the lock (Q52), tokens (Q47), the chosen mark (Q48), tags
# (Q49), the column with no Socket chosen (Q50), the Skill level and points (Q51).

func test_inside_a_dungeon_a_refused_change_says_the_lock_once() -> void:
	player.points = 1
	player.can_customise = false
	_open_page(0)
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_true((page.get_node("%Lock") as Label).is_visible_in_tree())
	assert_false((page.get_node("%Report") as Label).is_visible_in_tree(), "the report would only say it again")


func test_minus_and_plus_fade_only_for_their_own_reasons_and_stay_pressable() -> void:
	var raise := page.get_node("%Raise") as Button
	var lower := page.get_node("%Lower") as Button
	_open_page(0)
	_show("Fireball") # Skill level 1 of 2, no points
	assert_eq([lower.modulate, raise.modulate], [SkillPage.DIM, SkillPage.DIM], "− faded at Skill level 1, + with no points")
	player.points = 1
	_show("Fireball")
	assert_eq(raise.modulate, Color.WHITE, "+ with a point to spend")
	_show("Attack") # Skill level 1 of 1
	assert_eq(raise.modulate, SkillPage.DIM, "+ faded at its highest Skill level, even with a point")
	player.can_customise = false
	_show("Fireball")
	assert_eq(raise.modulate, Color.WHITE, "the Dungeon lock fades nothing (Q52)")
	assert_false(lower.disabled or raise.disabled, "and both stay pressable")
	raise.pressed.emit()
	assert_eq((player.get_node("Skills/Fireball") as Skill).skill_level, 1, "a press is refused")
	assert_true((page.get_node("%Lock") as Label).is_visible_in_tree(), "and the read-out line says why")


func test_the_page_has_no_character_level_line() -> void:
	_open_page(0)
	for label: Label in page.find_children("*", "Label", true, false):
		assert_false(label.text.contains("Character level"), "the pause menu shows it (Q51): %s" % label.name)


func test_the_panel_shows_the_slot_the_skill_sits_in_and_its_numbers() -> void:
	_open_page(1) # Teleport, in Slot 2
	assert_eq(_said("SkillTitle"), "Teleport")
	assert_eq(_said("SlotName"), "SLOT 2")
	_show("Attack")
	assert_eq(_said("SlotName"), "MAIN")
	_show("Fireball")
	assert_false((page.get_node("%SlotChip") as Control).is_visible_in_tree(), "in no slot, no chip")
	assert_eq([_said("Cooldown"), _said("Damage")], ["4 s", "20"], "Fireball's own numbers, whole without \".0\"")


func test_a_socket_tile_carries_its_tag_and_a_collection_tile_none() -> void:
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	var socket := _tile("Socket 2: empty")
	assert_true((socket.get_node("%Tag") as Control).visible)
	assert_eq((socket.get_node("%TagName") as Label).text, "SOCKET 2")
	socket.pressed.emit()
	for reading in _readings("Supports"):
		assert_false((_tile(reading).get_node("%Tag") as Control).visible, "no tag on %s (Q49)" % reading)


func test_every_support_token_is_white_and_the_empty_ones_dashed() -> void:
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	_tile("Socket 1: empty").pressed.emit()
	var token := _tile("Projectiles pierce an Enemy").get_node("%Token/Sticker") as Sticker
	assert_true(token.visible)
	assert_eq(token.face, &"cut_edge", "white, not the Skill's colour (Q47)")
	assert_false((_tile("Empty").get_node("%Token/Sticker") as Control).visible, "the Empty tile's is only dashes")


func test_the_chosen_socket_and_branch_carry_the_white_edge_and_tick() -> void:
	_open_page(0)
	_tile("Placeholder: lance").pressed.emit()
	_tile("Socket 1: empty").pressed.emit()
	for reading: String in ["Placeholder: lance", "Socket 1: empty"]:
		var tile := _tile(reading)
		assert_true(tile.current, reading)
		assert_true((tile.get_node("Sticker") as Sticker).edged, "a white Cut edge on %s (Q48)" % reading)
		assert_true((tile.get_node("Tick") as Control).visible, "and the tick")
	var other := _tile("Placeholder: counts as a Spell")
	assert_false((other.get_node("Sticker") as Sticker).edged or (other.get_node("Tick") as Control).visible)


func test_with_no_socket_chosen_the_collection_shows_the_supports_in_no_socket() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append_array([PIERCE, SPELL_RANGE])
	player.socket_support(fireball, 0, SPELL_RANGE)
	_open_page(0) # the Attack, which neither fits
	assert_eq(_said("ListTitle"), "Collection")
	assert_eq(_readings("Supports"), ["Projectiles pierce an Enemy"] as Array[String], "no Empty tile, none in a Socket (Q50)")
	assert_eq(_tile("Projectiles pierce an Enemy").modulate, Color.WHITE, "unfaded")
	_tile("Projectiles pierce an Enemy").pressed.emit()
	assert_eq(_said("ListTitle"), "Collection", "choosing one does nothing")
	assert_eq(player.supports, [PIERCE] as Array[Modifier])


func test_on_a_controller_it_shows_select_and_back() -> void:
	var hints := page.get_node("%Hints") as ControllerHints
	_open_page(0)
	assert_false(hints.visible, "not by touch")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_true(hints.visible)
	assert_eq(hints.hints, {"A": "Select", "B": "Back"} as Dictionary[String, String])


func test_every_tile_and_button_is_72_tall_and_support_titles_read_in_full() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var longest := preload("res://skills/modifiers/placeholder_after_kill.tres")
	player.supports.append_array([longest, PIERCE, SPELL_RANGE])
	player.socket_support(fireball, 0, longest)
	_open_page(0)
	_show("Fireball")
	_tile("Socket 2: empty").pressed.emit()
	await get_tree().process_frame
	for button: Button in page.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.is_queued_for_deletion():
			assert_gte(button.size.y, 72.0, "%s is a touch target" % button.tooltip_text)
	for tile: SkillPageTile in page.find_children("*", "SkillPageTile", true, false):
		if tile.support and not tile.is_queued_for_deletion():
			var title := tile.get_node("%Title") as Label
			assert_eq(title.get_visible_line_count(), title.get_line_count(), "%s reads in full" % tile.tooltip_text)


func test_the_columns_keep_their_place_whatever_the_page_holds() -> void:
	_open_page(0)
	var places := _places()
	player.supports.append_array([PIERCE, SPELL_RANGE])
	_show("Fireball")
	_tile("Socket 1: empty").pressed.emit()
	await get_tree().process_frame
	assert_eq(_places(), places)


## Where the page's columns and read-out line sit, and how big they are.
func _places() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for part: String in ["Panel", "Middle", "Collection", "Readout"]:
		rects.append((page.get_node("%Content/Body/" + part) as Control).get_rect())
	return rects
