extends GutTest
## The Skill page: it opens from the Skill drawer's page button and draws the Skill as a line from
## its disc, with its Sockets on it and each Fork fanning into its Branches. A Socket opens its
## Socket picker below it, putting the Support tapped or chosen with A in at once, and the one there
## out again. It shows the Skill level and the points left: a tap or A takes a Branch, and on the
## taken one empties the Fork; + and − change the Skill level. Inside a Dungeon every change is
## refused, and the page says why.

const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")
const PlayerScene := preload("res://characters/player/player.tscn")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_RANGE := preload("res://skills/modifiers/placeholder_spell_range.tres")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var page: SkillPage
var _test_size := Vector2i.ZERO # the test window's, while a test shows the game's shape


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
	if _test_size != Vector2i.ZERO: # a test that showed the game's shape, even one that stopped early
		get_tree().root.size = _test_size
		_test_size = Vector2i.ZERO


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


## Each piece of the page that a player presses, but − and +: the line's Sockets and Branches, and
## the picker's tiles.
func _buttons() -> Array[SkillPageButton]:
	var found: Array[SkillPageButton] = []
	for button: SkillPageButton in page.find_children("*", "SkillPageButton", true, false):
		if not button.is_queued_for_deletion():
			found.append(button)
	return found


## Each Socket on the line, as it reads out in full.
func _sockets() -> Array[String]:
	var readings: Array[String] = []
	for button in _buttons():
		if button.get_parent() == page.get_node("%Tree") and button.title.begins_with("Socket "):
			readings.append(button.tooltip_text)
	return readings


## Each Branch on the line, as it reads out in full, Fork after Fork.
func _branches() -> Array[String]:
	var readings: Array[String] = []
	for button in _buttons():
		if button.get_parent() == page.get_node("%Tree") and not button.title.begins_with("Socket "):
			readings.append(button.tooltip_text)
	return readings


## Each tile of the Socket picker, as it reads out in full; none while it is closed.
func _picker() -> Array[String]:
	var readings: Array[String] = []
	for button in _buttons():
		if button.get_parent() == page.get_node("%Grid"):
			readings.append(button.tooltip_text)
	return readings


## The piece of the page that reads `reading`: a Branch, a Socket or a picker tile.
func _reading(reading: String) -> SkillPageButton:
	for button in _buttons():
		if button.tooltip_text == reading:
			return button
	return null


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
	assert_eq(_focused(), _reading("Socket 1: empty"), "its first Socket has focus")


func test_y_opens_the_page_and_lb_and_rb_no_longer_step() -> void:
	_choose_slot(0) # holds the Attack
	_press_pad(JOY_BUTTON_Y)
	assert_eq(_shown_skill(), "Attack")
	_press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_press_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(_shown_skill(), "Attack", "one Skill per page: no Previous or Next (Q36)")


func test_its_own_back_steps_out_as_the_pause_menu_does() -> void:
	_open_page(1)
	_reading("Socket 1: empty").pressed.emit()
	(page.get_node("%Back") as Button).pressed.emit()
	assert_eq(_shown_skill(), "Teleport", "first the Socket picker closes")
	(page.get_node("%Back") as Button).pressed.emit()
	assert_eq(_shown_skill(), "", "then the page")


func test_back_steps_out_one_level_at_a_time() -> void:
	_open_page(1)
	_reading("Socket 1: empty").pressed.emit()
	menu.back()
	assert_false((page.get_node("%Picker") as Control).visible, "first the Socket picker closes")
	assert_eq(_shown_skill(), "Teleport", "on the page")
	menu.back()
	assert_eq(_shown_skill(), "", "then the page")
	assert_true((menu.get_node("%SkillBarView/%Page") as Button).is_visible_in_tree(), "back in the drawer")
	assert_eq((menu.get_node("%SkillBarView/%DrawerTitle") as Label).text, "Slot 2", "of the same slot")


func test_a_tap_on_the_scrim_closes_the_picker() -> void:
	_open_page(1)
	_reading("Socket 1: empty").pressed.emit()
	(page.get_node("%Scrim") as Button).pressed.emit()
	assert_false((page.get_node("%Picker") as Control).visible)
	assert_eq(_focused(), _reading("Socket 1: empty"), "back on its Socket")


# Its Sockets, and the Socket picker for one.

func test_it_shows_each_socket_and_what_it_holds() -> void:
	player.supports.append(PIERCE)
	player.socket_support(player.get_node("Skills/Fireball") as Skill, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	assert_eq(_sockets(), ["Socket 1: Projectiles pierce an Enemy", "Socket 2: empty"] as Array[String])
	assert_eq(_reading("Socket 1: Projectiles pierce an Enemy").look, SkillPageButton.Look.FILLED)
	assert_eq(_reading("Socket 2: empty").look, SkillPageButton.Look.EMPTY, "an empty Socket is dashed")


func test_the_picker_dims_a_support_that_doesnt_fit_with_the_tag_it_lacks() -> void:
	player.supports.append_array([PIERCE, SPELL_RANGE])
	_open_page(0) # the Attack: neither a Projectile nor a Spell
	assert_eq(_picker(), [] as Array[String], "no picker until a Socket is chosen")
	_reading("Socket 1: empty").pressed.emit()
	assert_eq(_picker(), [
		"Projectiles pierce an Enemy: not Projectile",
		"Placeholder: Spells have 100% more range: not Spell",
	] as Array[String])
	assert_eq(_reading("Projectiles pierce an Enemy: not Projectile").modulate, SkillPage.DIM)
	_reading("Projectiles pierce an Enemy: not Projectile").pressed.emit()
	assert_eq((player.get_node("Skills/Attack") as Skill).socketed, [null, null] as Array[Modifier], "it can't be chosen")
	_show("Fireball") # which both fit
	_reading("Socket 1: empty").pressed.emit()
	assert_eq(_reading("Projectiles pierce an Enemy").modulate, Color.WHITE, "a Support that fits is not dimmed")


func test_the_picker_lists_this_skills_own_then_those_that_fit_then_those_that_dont() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var melee := preload("res://skills/modifiers/placeholder_swing_all_round.tres") # Melee only
	player.supports.append_array([melee, PIERCE, SPELL_RANGE])
	player.socket_support(fireball, 0, SPELL_RANGE)
	_open_page(0)
	_show("Fireball")
	_reading("Socket 2: empty").pressed.emit()
	assert_eq(_picker(), [
		"Placeholder: Spells have 100% more range: in Socket 1",
		"Projectiles pierce an Enemy",
		"Placeholder: Melee Skills swing all round: not Melee",
	] as Array[String], "the frame's order (Q58)")
	var sunk := _reading("Placeholder: Spells have 100% more range: in Socket 1")
	assert_eq(sunk.look, SkillPageButton.Look.SUNK)
	assert_true((sunk.get_node("Pill") as Control).visible)
	assert_eq((sunk.get_node("%PillName") as Label).text, "SOCKET 1", "a pill, not a bare number")
	assert_eq(_focused(), _reading("Projectiles pierce an Enemy"), "focus on the first it can take")


func test_a_copy_on_another_skill_is_listed_dimmed_with_where_it_is_and_cant_be_chosen() -> void:
	var teleport: Skill = player.get_node("Skills/Teleport")
	player.supports.append_array([SPELL_RANGE, PIERCE])
	player.socket_support(teleport, 0, SPELL_RANGE)
	player.socket_support(player.get_node("Skills/Fireball") as Skill, 0, PIERCE)
	_open_page(0) # the Attack
	_reading("Socket 1: empty").pressed.emit()
	assert_eq(_picker(), [
		"Projectiles pierce an Enemy: on Fireball, not Projectile",
		"Placeholder: Spells have 100% more range: on Teleport, not Spell",
	] as Array[String], "where each is, and the tag it lacks here too")
	_show("Fireball")
	_reading("Socket 2: empty").pressed.emit()
	var faded := _reading("Placeholder: Spells have 100% more range: on Teleport")
	assert_eq(faded.modulate, SkillPage.DIM)
	faded.pressed.emit()
	assert_eq(teleport.socketed[0], SPELL_RANGE, "it stays on Teleport")
	assert_eq((player.get_node("Skills/Fireball") as Skill).socketed[1], null)


func test_a_tap_on_a_support_sockets_it_at_once_and_a_tap_on_it_again_takes_it_out() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	await _tap(_reading("Socket 1: empty"))
	await _tap(_reading("Projectiles pierce an Enemy"))
	assert_eq(fireball.socketed[0], PIERCE, "in at once")
	assert_eq(_picker(), [] as Array[String], "and the picker closes")
	assert_eq(_focused(), _reading("Socket 1: Projectiles pierce an Enemy"), "back on its Socket")
	assert_false(_focused().has_focus(true), "with focus hidden after a tap")
	await _tap(_reading("Socket 1: Projectiles pierce an Enemy"))
	assert_eq(_focused(), _reading("Projectiles pierce an Enemy: in Socket 1"), "the picker opens on what it holds")
	await _tap(_reading("Projectiles pierce an Enemy: in Socket 1"))
	assert_eq(fireball.socketed[0], null, "chosen again, it comes out (Q53)")
	assert_eq(player.supports, [PIERCE] as Array[Modifier], "back in the collection")


func test_a_chooses_the_focused_tile_and_the_caption_reads_it() -> void:
	player.supports.append_array([SPELL_RANGE, PIERCE])
	_open_page(0)
	_show("Fireball")
	_press_pad(JOY_BUTTON_A) # on Socket 1, focused as the page opens
	assert_eq(_focused(), _reading("Placeholder: Spells have 100% more range"), "the picker opens on its first tile")
	assert_eq([_said("PickerTitle"), _said("PickerState")], ["Placeholder: Spells have 100% more range", ""])
	await get_tree().process_frame # focus moves by where the tiles were laid out
	_press_pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focused(), _reading("Projectiles pierce an Enemy"))
	assert_eq(_said("PickerTitle"), "Projectiles pierce an Enemy", "one caption, for the focused tile")
	_press_pad(JOY_BUTTON_A)
	assert_eq((player.get_node("Skills/Fireball") as Skill).socketed[0], PIERCE)


func test_while_the_picker_is_open_only_its_tiles_take_focus() -> void:
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	_reading("Socket 1: empty").pressed.emit()
	for button in _buttons():
		var in_picker := button.get_parent() == page.get_node("%Grid")
		assert_eq(button.focus_mode, Control.FOCUS_ALL if in_picker else Control.FOCUS_NONE, button.tooltip_text)
	assert_eq((page.get_node("%Raise") as Button).focus_mode, Control.FOCUS_NONE)
	assert_eq(_reading("Socket 1: empty").z_index, 1, "the Socket being filled stands over the scrim")


func test_the_socket_being_filled_previews_the_focused_tiles_icon() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append_array([PIERCE, SPELL_RANGE])
	player.socket_support(fireball, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	_reading("Socket 1: Projectiles pierce an Enemy").pressed.emit()
	var icon := _reading("Socket 1: Projectiles pierce an Enemy").get_node("Icon") as TextureRect
	assert_eq([icon.texture, icon.modulate.a], [PIERCE.icon, 1.0], "focus starts on what it holds")
	_reading("Placeholder: Spells have 100% more range").grab_focus()
	assert_eq([icon.texture, icon.modulate.a], [SPELL_RANGE.icon, 0.75], "another Support, at three quarters")


func test_more_supports_widen_the_picker_rather_than_raise_it_over_its_socket() -> void:
	await _at_game_size()
	for index in 15:
		var support := Modifier.new()
		support.title = "Support %d" % index
		support.icon = PIERCE.icon
		player.supports.append(support)
	_open_page(1)
	_show("Teleport")
	_reading("Socket 1: empty").pressed.emit()
	await get_tree().process_frame
	var grid := page.get_node("%Grid") as GridContainer
	assert_eq(ceili(grid.get_child_count() / float(grid.columns)), 2, "still two rows, wider (Q57)")
	var picker := (page.get_node("%Picker") as Control).get_global_rect()
	assert_true((page.get_node("%Content") as Control).get_global_rect().encloses(picker), "inside the safe area")
	assert_false(picker.intersects(_reading("Socket 1: empty").get_global_rect()), "clear of its Socket")
	await _back_to_test_size()


func test_every_socket_of_every_skill_at_every_skill_level_keeps_clear_of_its_picker() -> void:
	await _at_game_size()
	var skills: Array[Skill] = [player.get_node("Skills/Attack"), player.get_node("Skills/Fireball"), player.get_node("Skills/Teleport")]
	# Supports that fit every Skill, with titles long enough to wrap the caption: the first sits in
	# Socket 1 of the Skill shown, sunk with its pill.
	var extra: Array[Modifier] = []
	for index in 3:
		var support := Modifier.new()
		support.title = "Placeholder: a Support whose title runs long enough to wrap the caption %d" % index
		support.icon = PIERCE.icon
		extra.append(support)
	# Ten tiles, where the cost pill clears too; then twelve, where it may give way.
	for more: int in [0, 2]:
		for sockets: int in [1, 2, 3]:
			for skill in skills:
				skill.sockets = sockets
			for skill in skills:
				player.supports.assign(Player.PROOF_MODIFIERS.values() + extra.slice(0, 1 + more))
				player.socket_support(skill, 0, extra[0])
				for skill_level in range(1, skill.highest_skill_level() + 1):
					skill.skill_level = skill_level
					_open_page(1)
					page.show_skill(skill)
					for socket: int in sockets:
						_socket_button(socket).pressed.emit()
						await get_tree().process_frame
						assert_eq(page.get_node("%Grid").get_child_count(), 10 + more, "tiles")
						_assert_picker_clear(skill, socket, more == 0)
						page.back()
				skill.sockets = 0 # empties its Sockets, so the next Skill has no copy elsewhere
				skill.sockets = sockets
	await _back_to_test_size()


## The open picker for Socket `socket` of `skill`: on screen, clear of its Socket (neither covers
## the other), its caption read in full above its tiles, and clear of the disc, the stepper, the
## stat line and, by PICKER_CLEAR, the Branches, and the cost pills too when `cost` says they must.
func _assert_picker_clear(skill: Skill, socket: int, cost: bool) -> void:
	var where := "%s, %d Sockets, Skill level %d, Socket %d" % [skill.title, skill.sockets, skill.skill_level, socket + 1]
	var picker := (page.get_node("%Picker") as Control).get_global_rect()
	assert_true((page.get_node("%Content") as Control).get_global_rect().encloses(picker), "%s: on screen" % where)
	# Its Sticker is tilted a few degrees: SOCKET_CLEAR keeps the drawn corner off the picker too.
	var own := _socket_button(socket).get_global_rect().grow(SkillPage.SOCKET_CLEAR - 1.0)
	assert_false(picker.intersects(own), "%s: picker and Socket apart" % where)
	var grid := (page.get_node("%Grid") as Control).get_global_rect()
	for label: Label in [page.get_node("%PickerTitle"), page.get_node("%PickerState")]:
		var bottom := label.get_global_rect().position.y + label.get_line_count() * label.get_line_height()
		assert_lte(bottom, grid.position.y, "%s: caption in full" % where)
	for name: String in ["Disc", "Lower", "Level", "Raise", "Stats"]:
		var kept := (page.get_node("%Content/" + name) as Control).get_global_rect()
		assert_false(picker.intersects(kept), "%s: clear of %s" % [where, name])
	var wider := picker.grow_individual(SkillPage.PICKER_CLEAR, 0.0, SkillPage.PICKER_CLEAR, 0.0)
	for reading in _branches():
		assert_false(wider.intersects(_reading(reading).get_global_rect()), "%s: clear of %s" % [where, reading])
	for pill: Node in page.get_node("%Tree").get_children():
		if cost and pill.name.begins_with("Cost") and not pill.is_queued_for_deletion():
			assert_false(wider.intersects((pill as Control).get_global_rect()), "%s: clear of the cost pill" % where)
	var points := (page.get_node("%Content/PointsPill") as Control).get_global_rect()
	for reading in _branches():
		assert_false(points.intersects(_reading(reading).get_global_rect()), "%s: %s clear of the Points pill" % [where, reading])


## Socket `index` on the line, whatever it holds.
func _socket_button(index: int) -> SkillPageButton:
	for button in _buttons():
		if button.title == "Socket %d" % (index + 1):
			return button
	return null


## Shows the game at its own shape, 1152 × 648, rather than the test window's.
func _at_game_size() -> void:
	_test_size = get_tree().root.size
	get_tree().root.size = Vector2i(1152, 648)
	await get_tree().process_frame


func _back_to_test_size() -> void:
	get_tree().root.size = _test_size
	_test_size = Vector2i.ZERO
	await get_tree().process_frame


func test_choosing_the_support_in_the_other_socket_moves_it() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append(PIERCE)
	player.socket_support(fireball, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	_reading("Socket 2: empty").pressed.emit()
	_reading("Projectiles pierce an Enemy: in Socket 1").pressed.emit()
	assert_eq(fireball.socketed, [null, PIERCE] as Array[Modifier])
	assert_eq(_sockets(), ["Socket 1: empty", "Socket 2: Projectiles pierce an Enemy"] as Array[String])


func test_inside_a_dungeon_a_support_stays_out_and_the_caption_says_why() -> void:
	player.supports.append(PIERCE)
	player.can_customise = false
	_open_page(0)
	var lock := page.get_node("%Lock") as Label
	assert_true(lock.is_visible_in_tree(), "it says why")
	assert_eq(lock.text, "Changes wait until you are outside a Dungeon")
	_show("Fireball")
	_reading("Socket 1: empty").pressed.emit()
	_reading("Projectiles pierce an Enemy").pressed.emit()
	assert_eq((player.get_node("Skills/Fireball") as Skill).socketed[0], null, "nothing changes")
	assert_not_null(_reading("Projectiles pierce an Enemy"), "and the picker stays open to read")
	assert_eq(_said("PickerState"), "Changes wait until you are outside a Dungeon", "its caption says why (Q54)")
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


# Its Skill level and Forks.

const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")


func test_it_shows_the_skill_level_the_points_and_each_fork_with_its_branches() -> void:
	player.points = 3
	_open_page(0)
	assert_eq([_said("SkillLevel"), _said("Points")], ["1", "3"], "the Skill level and the Points pill (Q51)")
	assert_eq(_branches(), ["Placeholder: lance", "Placeholder: counts as a Spell", "Placeholder: blood rush: closed", "Placeholder: hop and strike: closed"] as Array[String])
	_show("Fireball")
	assert_eq(_branches(), [
		"Placeholder: wide swings: closed",
		"Placeholder: the ball pierces: closed",
		"Placeholder: where a ball ends, Melee Skills swing all round for 3 s: closed",
		"Placeholder: volley: closed",
		"Placeholder: meteor: closed",
	] as Array[String])
	assert_eq(_reading("Placeholder: wide swings: closed").look, SkillPageButton.Look.CLOSED, "a closed Fork's Branches are dashed")
	assert_eq(_reading("Placeholder: wide swings: closed").state, "Closed until Skill level 2")
	_show("Teleport")
	assert_eq(_branches(), ["Placeholder: arrival burst", "Placeholder: departure burst", "Placeholder: after Teleport, Melee Skills swing all round for 3 s", "Placeholder: double hop: closed", "Placeholder: trail: closed"] as Array[String])


func test_a_closed_fork_says_what_opening_it_costs() -> void:
	_open_page(0)
	_show("Fireball") # its Forks on the line open at Skill levels 2 and 4
	assert_eq(_pills(), ["1 POINT", "3 POINTS"] as Array[String])
	player.points = 1
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(_pills(), ["2 POINTS"] as Array[String], "the open Fork's pill is gone; the Fork at 4 still costs 2")


## The text of each cost pill on the line.
func _pills() -> Array[String]:
	var said: Array[String] = []
	for pill in page.get_node("%Tree").get_children():
		if pill.name.begins_with("Cost") and not pill.is_queued_for_deletion():
			said.append((pill.find_children("*", "Label", true, false)[0] as Label).text)
	return said


func test_a_fork_of_two_takes_the_outer_rows_and_of_three_all() -> void:
	_open_page(0) # the Attack: two Branches
	var lance := _reading("Placeholder: lance")
	var spell := _reading("Placeholder: counts as a Spell")
	assert_eq(lance.position.x, spell.position.x, "one Fork, one column")
	assert_almost_eq(spell.position.y - lance.position.y, 2.0 * SkillPage.ROWS[2], 0.1)
	_show("Teleport") # three
	var rows: Array[float] = []
	for reading: String in _branches().slice(0, 3): # its first Fork's
		rows.append(_reading(reading).get_rect().get_center().y)
	assert_eq(rows, [SkillPage.LINE_Y + SkillPage.ROWS[0], SkillPage.LINE_Y, SkillPage.LINE_Y + SkillPage.ROWS[2]] as Array[float])


func test_a_tap_takes_a_branch_another_replaces_it_and_the_taken_one_empties_the_fork() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	_open_page(0)
	await _tap(_reading("Placeholder: lance"))
	assert_eq(attack.chosen[0], attack.forks[0].branches[0], "taken at once")
	assert_eq(_reading("Placeholder: lance").look, SkillPageButton.Look.TAKEN, "and shown as taken")
	assert_eq(_focused(), _reading("Placeholder: lance"), "focus stays on it")
	assert_false(_focused().has_focus(true), "hidden after a tap")
	await _tap(_reading("Placeholder: counts as a Spell"))
	assert_eq(attack.chosen[0], attack.forks[0].branches[1], "replaced")
	assert_eq(_reading("Placeholder: lance").look, SkillPageButton.Look.UNTAKEN)
	await _tap(_reading("Placeholder: counts as a Spell"))
	assert_null(attack.chosen[0], "a tap on the taken one empties the Fork")


func test_a_chooses_the_focused_branch() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	_open_page(0)
	_reading("Placeholder: lance").grab_focus()
	assert_eq(_said("Detail"), "Placeholder: lance", "the read-out line reads it")
	_press_pad(JOY_BUTTON_A)
	assert_eq(attack.chosen[0], attack.forks[0].branches[0])
	assert_eq(_focused(), _reading("Placeholder: lance"))
	assert_true(_focused().has_focus(true), "focus shows after a press")
	assert_eq(_said("DetailState"), "Taken")


func test_raise_spends_a_point_and_lower_gives_it_back_saying_what_it_cleared() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.points = 1
	_open_page(0)
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(fireball.skill_level, 2)
	assert_eq([_said("SkillLevel"), _said("Points")], ["2", "0"])
	assert_eq(_branches(), [
		"Placeholder: wide swings",
		"Placeholder: the ball pierces",
		"Placeholder: where a ball ends, Melee Skills swing all round for 3 s",
		"Placeholder: volley: closed",
		"Placeholder: meteor: closed",
	] as Array[String], "the Fork opened")
	_reading("Placeholder: wide swings").pressed.emit()
	assert_eq(_branches().slice(3, 5), ["Placeholder: scorching swings: closed", "Placeholder: fire blade: closed"] as Array[String], \
			"the Fork that follows Wide swings shows")
	(page.get_node("%Lower") as Button).pressed.emit()
	assert_eq([fireball.skill_level, player.points], [1, 1], "the point is back")
	assert_null(fireball.chosen[0])
	assert_eq(_said("Report"), "Cleared Placeholder: wide swings", "it says what lowering took out")
	_show("Teleport")
	assert_eq(_said("Report"), "", "said once, for that Skill")


func test_a_branch_change_says_which_supports_came_out() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	player.supports.append(SPELL_RANGE)
	_open_page(0)
	_reading("Placeholder: counts as a Spell").pressed.emit()
	_reading("Socket 1: empty").pressed.emit()
	_reading("Placeholder: Spells have 100% more range").pressed.emit()
	assert_eq(attack.socketed[0], SPELL_RANGE, "it fits once the Attack counts as a Spell")
	_reading("Placeholder: lance").pressed.emit()
	assert_eq(_sockets(), ["Socket 1: empty", "Socket 2: empty"] as Array[String])
	assert_eq(_said("Report"), "Back in the collection: Placeholder: Spells have 100% more range")


func test_inside_a_dungeon_branches_and_skill_levels_dont_change() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	var attack: Skill = player.get_node("Skills/Attack")
	player.points = 2
	player.raise_skill_level(fireball)
	player.can_customise = false
	_open_page(0)
	_reading("Placeholder: lance").pressed.emit()
	assert_null(attack.chosen[0], "no Branch is taken")
	_show("Fireball")
	(page.get_node("%Lower") as Button).pressed.emit()
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq([fireball.skill_level, player.points], [2, 1], "nor does the Skill level change")
	assert_true((page.get_node("%Lock") as Label).is_visible_in_tree(), "and it says why")


func test_a_path_three_forks_deep_shows_its_forks_and_says_what_a_choice_let_go_of() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	fireball.skill_level = 4
	_open_page(0)
	_show("Fireball")
	_reading("Placeholder: the ball pierces").pressed.emit()
	_reading("Placeholder: lance of fire").pressed.emit()
	_reading("Placeholder: volley").pressed.emit()
	assert_eq(_branches(), [
		"Placeholder: wide swings",
		"Placeholder: the ball pierces",
		"Placeholder: where a ball ends, Melee Skills swing all round for 3 s",
		"Placeholder: lance of fire",
		"Placeholder: ends with a bang",
		"Placeholder: volley",
		"Placeholder: meteor",
	] as Array[String], "the Fork that follows The ball pierces, between the two on the line")
	_reading("Placeholder: wide swings").pressed.emit()
	assert_eq(_said("Report"), "Cleared Placeholder: lance of fire")
	assert_eq(_branches().slice(3, 5), ["Placeholder: scorching swings", "Placeholder: fire blade"] as Array[String], \
			"the Fork that follows Wide swings in its place")


func test_socketing_or_unsocketing_clears_what_the_last_change_said() -> void:
	player.points = 1
	player.supports.append(PIERCE)
	_open_page(0)
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	_reading("Placeholder: wide swings").pressed.emit()
	(page.get_node("%Lower") as Button).pressed.emit()
	assert_eq(_said("Report"), "Cleared Placeholder: wide swings")
	_reading("Socket 1: empty").pressed.emit()
	_reading("Projectiles pierce an Enemy").pressed.emit()
	assert_eq(_said("Report"), "", "socketing clears it")
	(page.get_node("%Raise") as Button).pressed.emit()
	(page.get_node("%Raise") as Button).pressed.emit() # refused: says why
	assert_ne(_said("Report"), "")
	_reading("Socket 1: Projectiles pierce an Enemy").pressed.emit()
	_reading("Projectiles pierce an Enemy: in Socket 1").pressed.emit()
	assert_eq(_said("Report"), "", "and so does unsocketing")


func test_a_refused_raise_says_why() -> void:
	var attack: Skill = player.get_node("Skills/Attack")
	player.points = 3
	while player.raise_skill_level(attack): # to 3, where its last Fork opens
		pass
	_open_page(0)
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(_said("Report"), "Attack is at its highest Skill level, 3")
	player.points = 0
	_show("Fireball")
	(page.get_node("%Raise") as Button).pressed.emit()
	assert_eq(_said("Report"), "No points left: each Character level gives one, or grant some with `points <n>`")


# The settled questions: one line for the lock (Q52), the taken mark (Q48), the Skill level and
# points (Q51).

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
	var attack: Skill = player.get_node("Skills/Attack")
	attack.skill_level = attack.highest_skill_level()
	_show("Attack") # Skill level 3 of 3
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


func test_the_stat_line_reads_the_skills_own_numbers() -> void:
	_open_page(0)
	_show("Fireball")
	assert_eq(_said("Stats"), "4 s Cooldown · 20 Damage", "whole without \".0\"")


func test_the_taken_branch_carries_the_white_edge_and_tick() -> void:
	_open_page(0)
	_reading("Placeholder: lance").pressed.emit()
	var taken := _reading("Placeholder: lance")
	assert_true((taken.get_node("Sticker") as Sticker).edged, "a white Cut edge (Q48)")
	assert_true((taken.get_node("Tick") as Control).visible, "and the tick")
	var other := _reading("Placeholder: counts as a Spell")
	assert_false((other.get_node("Sticker") as Sticker).edged or (other.get_node("Tick") as Control).visible)


func test_every_support_and_branch_shows_its_icon() -> void:
	player.supports.append_array(Player.PROOF_MODIFIERS.values())
	_open_page(0)
	_show("Fireball")
	_reading("Socket 1: empty").pressed.emit()
	for button in _buttons():
		if button.get_parent() != page.get_node("%Tree") or not button.title.begins_with("Socket "):
			assert_not_null((button.get_node("Icon") as TextureRect).texture, "%s has its icon" % button.tooltip_text)


func test_on_a_controller_it_shows_select_and_back() -> void:
	var hints := page.get_node("%Hints") as ControllerHints
	_open_page(0)
	assert_false(hints.visible, "not by touch")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_true(hints.visible)
	assert_eq(hints.hints, {"A": "Select", "B": "Back"} as Dictionary[String, String])


func test_the_read_out_line_runs_to_the_hints_or_by_touch_to_the_margin() -> void:
	_open_page(0)
	await get_tree().process_frame
	var readout := page.get_node("%Readout") as Control
	var content := page.get_node("%Content") as Control
	assert_eq(readout.get_global_rect().end.x, content.get_global_rect().end.x, "to the right margin by touch")
	menu.show_device(InputDevice.Device.CONTROLLER)
	await get_tree().process_frame
	var hints := (page.get_node("%Hints") as Control).get_global_rect()
	assert_almost_eq(readout.get_global_rect().end.x, hints.position.x - SkillPage.READOUT_GAP, 1.0, "to the hints")


func test_every_line_button_tile_and_stepper_is_at_least_72_across() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append_array([PIERCE, SPELL_RANGE])
	player.socket_support(fireball, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	_reading("Socket 2: empty").pressed.emit()
	await get_tree().process_frame
	for button: Button in page.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.is_queued_for_deletion() and button.name != "Scrim":
			assert_gte(minf(button.size.x, button.size.y), 72.0, "%s is a touch target" % button.tooltip_text)


func test_the_picker_clears_the_disc_the_stepper_the_stat_line_and_the_branches_on_screen() -> void:
	player.supports.append_array(Player.PROOF_MODIFIERS.values())
	for skill: Skill in [player.get_node("Skills/Teleport"), player.get_node("Skills/Fireball"), player.get_node("Skills/Attack")]:
		_open_page(1)
		page.show_skill(skill)
		for socket in skill.sockets:
			_reading("Socket %d: empty" % (socket + 1)).pressed.emit()
			await get_tree().process_frame
			var picker := (page.get_node("%Picker") as Control).get_global_rect()
			assert_true((page.get_node("%Content") as Control).get_global_rect().encloses(picker), "inside the safe area")
			var kept := {"its Socket": _reading("Socket %d: empty" % (socket + 1))}
			for name: String in ["Disc", "Lower", "Level", "Raise", "Stats"]:
				kept[name] = page.get_node("%Content/" + name)
			for name: String in kept:
				assert_false(picker.intersects((kept[name] as Control).get_global_rect()), "%s: clear of %s" % [skill.title, name])
			# A Branch stands PICKER_CLEAR clear, not just apart: a rect that only just misses still looks like a hit.
			var wider := picker.grow_individual(SkillPage.PICKER_CLEAR, 0.0, SkillPage.PICKER_CLEAR, 0.0)
			for reading in _branches():
				assert_false(wider.intersects(_reading(reading).get_global_rect()), "%s: %s keeps its distance" % [skill.title, reading])
			page.back()


func test_the_picker_caption_reads_every_title_in_full_and_never_moves() -> void:
	player.can_customise = false # so a refusal can be said under the longest title
	_open_page(0)
	var title := page.get_node("%PickerTitle") as Label
	var state := page.get_node("%PickerState") as Label
	for count: int in [9, 8]: # five columns, then four, where titles wrap most
		player.supports.assign(Player.PROOF_MODIFIERS.values().slice(0, count))
		_show("Fireball")
		_reading("Socket 1: empty").pressed.emit()
		await get_tree().process_frame
		var grid := (page.get_node("%Grid") as Control).get_global_rect()
		var lines := 1
		for tile: SkillPageButton in page.get_node("%Grid").get_children():
			tile.grab_focus()
			tile.pressed.emit() # refused inside a Dungeon: the caption says the lock under the title
			await get_tree().process_frame
			assert_eq(title.text, tile.title)
			assert_eq(state.text, Player.LOCKED)
			lines = maxi(lines, title.get_line_count())
			for label: Label in [title, state]:
				var bottom := label.get_global_rect().position.y + label.get_line_count() * label.get_line_height()
				assert_lte(bottom, grid.position.y, "%s: read in full above the tiles" % tile.title)
			assert_eq((page.get_node("%Grid") as Control).get_global_rect(), grid, "the tiles don't move")
		assert_gt(lines, 1, "%d Supports: the longest title wraps rather than being cut off" % count)
		page.back()


func test_a_sunk_tiles_socket_pill_stays_inside_the_picker_drawn_over_its_neighbours() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	player.supports.append_array(Player.PROOF_MODIFIERS.values())
	player.socket_support(fireball, 0, PIERCE)
	_open_page(0)
	_show("Fireball")
	_reading("Socket 2: empty").pressed.emit()
	await get_tree().process_frame
	var sunk := _reading("Projectiles pierce an Enemy: in Socket 1")
	var pill := sunk.get_node("Pill") as Control
	var picker := (page.get_node("%Picker") as Control).get_global_rect()
	for tile: SkillPageButton in page.get_node("%Grid").get_children():
		tile.grab_focus()
		await get_tree().process_frame
		assert_true(picker.encloses(pill.get_global_rect()), "inside the picker")
		if tile != sunk: # a focus ring is drawn by its tile, so the pill must draw above every other tile
			assert_gt(pill.z_index + sunk.z_index, tile.z_index, "over %s's focus ring" % tile.title)


func test_the_stat_line_and_the_read_out_line_never_touch() -> void:
	var stats := page.get_node("%Stats") as Label
	var readout := page.get_node("%Readout") as Control
	for skill: Skill in [player.get_node("Skills/Teleport"), player.get_node("Skills/Fireball"), player.get_node("Skills/Attack")]:
		skill.skill_level = skill.highest_skill_level() # its longest numbers
		_open_page(1)
		page.show_skill(skill)
		for device: InputDevice.Device in [InputDevice.Device.TOUCH, InputDevice.Device.CONTROLLER]:
			menu.show_device(device)
			await get_tree().process_frame
			assert_lte(stats.get_minimum_size().x, stats.size.x, "%s: the stat line fits its place" % skill.title)
			assert_false(stats.get_global_rect().grow(8.0).intersects(readout.get_global_rect()), "%s: 8 apart at least" % skill.title)