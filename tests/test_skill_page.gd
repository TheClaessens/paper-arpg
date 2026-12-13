extends GutTest
## The Skill page, bare until its redesign (.scratch/skill-tree-nodes/, ticket 03): it opens from the
## Skill drawer's page button on the slot's Skill, shows its title, and Back leaves it.

const Fixture := preload("res://tests/fixture.gd")
const MenuScene := preload("res://ui/pause_menu.tscn")
const HudScene := preload("res://ui/skill_bar_hud.tscn")

var menu: PauseMenu
var hud: SkillBarHud
var player: Player
var page: SkillPage


func before_each() -> void:
	player = Fixture.player(self)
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


func _pad(button: JoyButton, pressed := true) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _press_pad(button: JoyButton) -> void:
	_pad(button)
	_pad(button, false)


func test_the_drawer_opens_the_page_on_the_slots_skill() -> void:
	_open_page(1) # holds Teleport
	assert_eq(_shown_skill(), "Teleport")


func test_y_opens_the_page_and_lb_and_rb_no_longer_step() -> void:
	_choose_slot(0) # holds the Attack
	_press_pad(JOY_BUTTON_Y)
	assert_eq(_shown_skill(), "Attack")
	_press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_press_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(_shown_skill(), "Attack", "one Skill per page: no Previous or Next (Q36)")


func test_its_own_back_leaves_the_page() -> void:
	_open_page(1)
	(page.get_node("%Back") as Button).pressed.emit()
	assert_eq(_shown_skill(), "")


func test_back_leaves_the_page_for_the_drawer_of_the_same_slot() -> void:
	_open_page(1)
	menu.back()
	assert_eq(_shown_skill(), "")
	assert_true((menu.get_node("%SkillBarView/%Page") as Button).is_visible_in_tree(), "back in the drawer")
	assert_eq((menu.get_node("%SkillBarView/%DrawerTitle") as Label).text, "Slot 2", "of the same slot")


func test_on_a_controller_it_shows_select_and_back() -> void:
	var hints := page.get_node("%Hints") as ControllerHints
	_open_page(0)
	assert_false(hints.visible, "not by touch")
	menu.show_device(InputDevice.Device.CONTROLLER)
	assert_true(hints.visible)
	assert_eq(hints.hints, {"A": "Select", "B": "Back"} as Dictionary[String, String])
