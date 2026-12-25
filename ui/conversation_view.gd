class_name ConversationView
extends Control
## A Conversation on screen (see GLOSSARY.md): the paper ribbon along the bottom, the fox's Portrait
## over its left end and the Villager's over its right end, both standing above it, the name tab on
## its top edge beside whoever speaks (none for a Portrait without a name), and the Line between the
## Portraits in at most two rows, cut off with "…" past the second.
## The game scene starts it (start()). It pauses the game as the pause menu does, and runs while
## paused (process_mode ALWAYS). A Line types out at letters_per_second, laid out whole first, so no
## word jumps rows as it types. A press while it types shows it whole; a press on a whole Line shows
## the next, and on the last closes the Conversation: the game runs again. `ui_cancel` (Escape, B)
## closes it at any Line. A press is the main slot's binding, `ui_accept` or a touch landing anywhere;
## the controller's A is both of the first two and still one press. The mark at the ribbon's lower
## right bobs while the Line is whole.
## While it shows it takes, in _input before anything else sees them, every press, echo and release of
## those and of `pause`, and every touch and mouse button that lands, with its drag and lift: the pause
## menu can't open (Start does nothing), the Pause button gets no tap, no Skill slot takes a thumb,
## and the press that ends it never reaches the Controls (edge case 2). A touch or click that landed
## before it showed is left to whoever follows it. Losing the window's focus lets go of every touch
## and click it took, as a Skill slot's button lets go of its finger. It leaves the Console's keys
## alone, and a touch or click on the Console's button, and takes nothing while the Console is open.
## No Conversation starts while the Console is open: start() refuses (edge case 9). The Console pauses
## the game too and restores the pause it found as it closes, so one that ends while it is open (a
## Level change) lets the game run only once it has closed.
## Each Line sets both Portraits' Expressions. How the one not speaking looks is the `listener` console
## command's: as it is (none, the start), dimmed, sunk and shrunk, or the speaker popping up.
## It is laid out on the approved sketch's 16:9 stage, here the safe area (SafeArea.of()): places
## across are shares of its width, heights and the Portraits' sides shares of its height, so the
## Portraits don't balloon on a wide phone.

## A Conversation started: the game scene hides the HUD.
signal started
## The Conversation closed: the game scene shows the HUD again.
signal ended

## How the Portrait of the one not speaking looks (see the `listener` console command).
enum Listener { NONE, DIM, SINK, POP }

const LISTENERS: Dictionary[String, Listener] = {
	"none": Listener.NONE, "dim": Listener.DIM, "sink": Listener.SINK, "pop": Listener.POP,
}
## `dim`: how dark the one not speaking turns (a tint, not a colour; no greyscale, by decision).
const DIMMED := Color(0.6, 0.6, 0.6)
## `sink`: how far the one not speaking moves down, as a share of its height, and how small it gets.
const SINK_DROP := 0.1
const SINK_SCALE := 0.9
## `pop`: how far the speaker moves up, as a share of its height, how big it gets, how many degrees it
## tilts away from the centre, and how small the one not speaking gets.
const POP_LIFT := 0.04
const POP_SCALE := 1.06
const POP_TILT := 3.0
const POP_QUIET_SCALE := 0.95
## How long a Portrait takes to change its look for the next Line, in seconds.
const RESTYLE_TIME := 0.25
## Where a Portrait turns, shrinks and grows about: across its middle, near its bottom.
const PORTRAIT_PIVOT := Vector2(0.5, 0.9)
## The mark: how strong it is (a tint), how far down it bobs and how long one bob takes, in seconds.
const MARK_OPACITY := 0.7
const MARK_BOB := 3.5
const MARK_BOB_TIME := 1.0

## How fast a Line types out.
@export var letters_per_second := 40.0
## The Sound of a press on it.
@export var press_sound: AudioStream

@export_group("Ribbon")
## Its left and right edges, as shares of the stage's width from the stage's left edge.
@export var ribbon_left := 0.034
@export var ribbon_right := 0.968
## Its bottom edge above the stage's bottom, and its height, as shares of the stage's height.
@export var ribbon_bottom := 0.11
@export var ribbon_height := 0.305

@export_group("Portraits")
## The fox's Portrait, a square: its side as a share of the stage's height, its left edge as a share of
## the stage's width from the stage's left edge (below 0 is past it), and its bottom edge above the
## stage's bottom as a share of the stage's height.
@export var player_side := 0.587
@export var player_left := -0.01
@export var player_bottom := 0.115
## The Villager's Portrait, likewise, placed by its right edge (above 1 is past the stage's right edge).
@export var villager_side := 0.672
@export var villager_right := 1.01
@export var villager_bottom := 0.12

@export_group("Name tab")
## Its bottom edge above the stage's bottom, as a share of the stage's height: on the ribbon's top edge.
@export var name_bottom := 0.38
## How far it reaches in over the speaker's Portrait (beside the fox from its right edge, beside the
## Villager from its left edge), as a share of the stage's height, so it keeps by the head however wide
## the window is.
@export var player_name_overlap := 0.047
@export var villager_name_overlap := 0.139

@export_group("Line")
## The rect the Line is centred in: its left and right edges as shares of the stage's width from the
## stage's left edge, its bottom and top edges above the stage's bottom as shares of its height.
@export var line_left := 0.30
@export var line_right := 0.70
@export var line_bottom := 0.13
@export var line_top := 0.38

@export_group("Mark")
## Its right edge as a share of the stage's width from the stage's left edge, and its bottom edge
## above the stage's bottom as a share of the stage's height.
@export var mark_right := 0.70
@export var mark_bottom := 0.15

## How the Portrait of the one not speaking looks. As it is to start.
var listener := Listener.NONE

var _conversation: Conversation # the one showing, or null
var _portraits: Array[Portrait] = [] # the fox's and the Villager's, in that order
var _index := 0 # the Line showing
var _typed_since := 0.0 # real seconds: when the Line began typing
var _whole := false # the Line shows whole
var _rests: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO] # each Portrait's place as laid out, unstyled
var _mark_at := Vector2.ZERO # where the mark's lower right corner rests
var _restyling: Tween # the Portraits' change of look under way, or null
var _touches: Dictionary[int, bool] = {} # touches it took as they landed: their drags and lifts are its
var _clicks: Dictionary[MouseButton, bool] = {} # mouse buttons it took as they went down, likewise
var _run_once_console_closes := false # it ended under the open Console: unpause once that closes

@onready var _ribbon: TextureRect = $Ribbon
@onready var _faces: Array[TextureRect] = [$PlayerPortrait as TextureRect, $VillagerPortrait as TextureRect]
@onready var _name_tab: Control = $NameTab
@onready var _name: Label = %Name
@onready var _line: Label = $Line
@onready var _mark: Polygon2D = $Mark


# Registered while in the tree, as the Player's commands are.
func _enter_tree() -> void:
	Console.register(&"listener", _cmd_listener, &"Conversation", "none|dim|sink|pop",
			"How the listener's Portrait looks in a Conversation.")


func _ready() -> void:
	_mark.color = get_theme_color(&"ink", &"Sticker")
	_mark.modulate.a = MARK_OPACITY
	get_viewport().size_changed.connect(_layout)
	_layout()
	hide()


## Shows `conversation` from its first Line, with the fox's Portrait (`player_portrait`) on the left
## and the Villager's on the right, and pauses the game. Returns whether it started: not while the
## Console is open (edge case 9) or another Conversation shows, and not for one of no Lines.
func start(conversation: Conversation, player_portrait: Portrait, villager_portrait: Portrait) -> bool:
	if Console.is_open() or visible or conversation == null or conversation.lines.is_empty():
		return false
	_run_once_console_closes = false # this one pauses the game afresh
	_conversation = conversation
	# A missing Portrait shows no head and no name.
	_portraits = [player_portrait if player_portrait else Portrait.new(),
			villager_portrait if villager_portrait else Portrait.new()]
	get_tree().paused = true
	show()
	_show_line(0)
	started.emit()
	return true


## Closes the Conversation and lets the game run again: at once, or, while the Console is open, once
## it has closed and restored the pause it found (edge case 8). Nothing while none shows.
func close() -> void:
	if not visible:
		return
	hide()
	_conversation = null
	if Console.is_open():
		_run_once_console_closes = true
	else:
		get_tree().paused = false
	ended.emit()


# Lets go of the touches and mouse buttons it took: their releases may never come, and a release it
# kept waiting for would be taken from whoever is pressed next (the Attack would never hear it).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touches.clear()
		_clicks.clear()


func _process(_delta: float) -> void:
	if _run_once_console_closes and not Console.is_open():
		_run_once_console_closes = false
		get_tree().paused = false
	if not visible:
		return
	if not _whole:
		_type()
	# Down and back up once a bob, eased at both ends.
	_mark.position = _mark_at + Vector2.DOWN * MARK_BOB * (1.0 - cos(TAU * _now() / MARK_BOB_TIME)) / 2.0


func _input(event: InputEvent) -> void:
	if _follows(event):
		get_viewport().set_input_as_handled()
		return
	if not visible or Console.is_open() or not _takes(event):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"ui_cancel"): # Escape is also `pause`: cancel wins
		close()
	elif _presses(event):
		_press()


## Whether `event` is the drag or the lift of a touch it took, or the release of a mouse button it took:
## those are its own, even once the Conversation has closed, until the window loses focus.
func _follows(event: InputEvent) -> bool:
	var drag := event as InputEventScreenDrag
	if drag:
		return _touches.has(drag.index)
	var touch := event as InputEventScreenTouch
	if touch and not touch.pressed:
		return _touches.erase(touch.index)
	var click := event as InputEventMouseButton
	if click and not click.pressed:
		return _clicks.erase(click.button_index)
	return false


## Whether it takes `event`, so that nothing behind it sees it: a touch or mouse button going down
## (kept, so its drag and lift are taken too), and any press, echo or release of the main slot's
## binding, `ui_accept`, `ui_cancel` or `pause`. Not the Console's keys, nor a touch or click landing
## on the Console's button (DevConsole.covers()), so the Console still opens.
func _takes(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	if touch:
		# The lift of a touch from before is its follower's.
		if not touch.pressed or Console.covers(touch.position):
			return false
		_touches[touch.index] = true
		return true
	var click := event as InputEventMouseButton
	if click:
		if not click.pressed or Console.covers(click.position):
			return false
		_clicks[click.button_index] = true
		return true
	for action: StringName in [Controls.SLOT_ACTIONS[0], &"ui_accept", &"ui_cancel", &"pause"]:
		if event.is_action(action):
			return true
	return false


## Whether `event`, one it takes, presses: the main slot's binding (Controls.slot_for(), which leaves out
## the click Godot makes up from each touch, so one tap is one press), `ui_accept`, or a touch landing.
## A key held down repeating doesn't.
static func _presses(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return Controls.slot_for(event, true) == 0 or event.is_action_pressed(&"ui_accept")


## A press: the whole Line while it types, else the next Line, and after the last the end.
func _press() -> void:
	Sounds.play(press_sound)
	if not _whole:
		_show_whole()
	elif _index + 1 < _conversation.lines.size():
		_show_line(_index + 1)
	else:
		close()


## Shows Line `index`: both Portraits in its Expressions, the name tab beside its speaker, and its text
## typing out from the first letter (an empty Line is whole at once).
func _show_line(index: int) -> void:
	_index = index
	var line := _conversation.lines[index]
	_faces[0].texture = _portraits[0].texture_for(line.player_expression)
	_faces[1].texture = _portraits[1].texture_for(line.villager_expression)
	_name.text = _portraits[_speaker_index()].name
	_name_tab.visible = _name.text != "" # edge case 11
	_place_name_tab()
	_line.text = line.text
	_whole = false
	_mark.hide()
	_typed_since = _now()
	_type()
	_restyle(index > 0) # the first Line shows its looks at once


## Types the Line on: as many letters as letters_per_second has typed since it began. Over the laid-out
## Line (visible characters after shaping, set in the scene), so the rows never change as it types.
## It is whole once the last letter of its rows that show is typed: a Line cut after two rows doesn't
## type its hidden rows on (edge case 12).
func _type() -> void:
	var typed := floori((_now() - _typed_since) * letters_per_second)
	if typed >= _letters_that_show():
		_show_whole()
	else:
		_line.visible_characters = typed


## How many letters of the Line it takes to reach its last letter that shows, in its first two rows:
## the Label gives bounds only to the letters of the rows that show, whatever is typed so far. Letters
## that "…" covers at the end of the second row still count, as the Label gives them bounds too.
func _letters_that_show() -> int:
	for i in range(_line.get_total_character_count() - 1, -1, -1):
		if _line.get_character_bounds(i).size != Vector2.ZERO:
			return i + 1
	return 0


func _show_whole() -> void:
	_line.visible_characters = -1
	_whole = true
	_mark.show()


## 0 when the fox says the Line, 1 when the Villager does: the index into _portraits and _faces.
func _speaker_index() -> int:
	return 0 if _conversation.lines[_index].speaker == Line.Speaker.PLAYER else 1


## Gives each Portrait the look `listener` gives the speaker and the one not speaking: eased over
## RESTYLE_TIME when `animate`, else at once.
func _restyle(animate: bool) -> void:
	if _restyling:
		_restyling.kill()
	_restyling = null
	if animate:
		_restyling = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _faces.size():
		var speaking := i == _speaker_index()
		var lift := 0.0 # up, as a share of the Portrait's height
		var grow := 1.0
		var tilt := 0.0 # degrees, away from the centre
		var tint := Color.WHITE
		match listener:
			Listener.DIM:
				tint = Color.WHITE if speaking else DIMMED
			Listener.SINK:
				lift = 0.0 if speaking else -SINK_DROP
				grow = 1.0 if speaking else SINK_SCALE
			Listener.POP:
				lift = POP_LIFT if speaking else 0.0
				grow = POP_SCALE if speaking else POP_QUIET_SCALE
				tilt = POP_TILT if speaking else 0.0
		var face := _faces[i]
		var away := -1.0 if i == 0 else 1.0 # the fox on the left tilts left, the Villager right
		_set_look(face, &"position", _rests[i] + Vector2.UP * lift * face.size.y)
		_set_look(face, &"scale", Vector2.ONE * grow)
		_set_look(face, &"rotation_degrees", tilt * away)
		_set_look(face, &"modulate", tint)


func _set_look(face: TextureRect, property: StringName, value: Variant) -> void:
	if _restyling:
		_restyling.tween_property(face, NodePath(property), value, RESTYLE_TIME)
	else:
		face.set(property, value)


## Lays every piece out on the stage, by the exports. Again whenever the viewport's size changes.
func _layout() -> void:
	var stage := SafeArea.of(get_viewport())
	var width := stage.size.x
	var height := stage.size.y
	var left := stage.position.x
	var bottom := stage.end.y
	_ribbon.position = Vector2(left + ribbon_left * width, bottom - (ribbon_bottom + ribbon_height) * height)
	_ribbon.size = Vector2((ribbon_right - ribbon_left) * width, ribbon_height * height)
	var player := player_side * height
	var villager := villager_side * height
	_rests[0] = Vector2(left + player_left * width, bottom - player_bottom * height - player)
	_rests[1] = Vector2(left + villager_right * width - villager, bottom - villager_bottom * height - villager)
	for i in _faces.size():
		_faces[i].size = Vector2.ONE * (player if i == 0 else villager)
		_faces[i].pivot_offset = _faces[i].size * PORTRAIT_PIVOT
		_faces[i].position = _rests[i]
	_line.position = Vector2(left + line_left * width, bottom - line_top * height)
	_line.size = Vector2((line_right - line_left) * width, (line_top - line_bottom) * height)
	_mark_at = Vector2(left + mark_right * width, bottom - mark_bottom * height)
	_mark.position = _mark_at
	if _conversation:
		_place_name_tab()
		_restyle(false)


## Puts the name tab, fitted to its name, on the ribbon's top edge beside the speaker's Portrait, as laid
## out (its rest, unstyled).
func _place_name_tab() -> void:
	var stage := SafeArea.of(get_viewport())
	_name_tab.reset_size()
	var y := stage.end.y - name_bottom * stage.size.y - _name_tab.size.y
	var x := _rests[0].x + _faces[0].size.x - player_name_overlap * stage.size.y
	if _speaker_index() == 1:
		x = _rests[1].x + villager_name_overlap * stage.size.y - _name_tab.size.x
	_name_tab.position = Vector2(x, y)


## Real seconds: neither a pause nor a hitstop (Engine.time_scale 0) holds the typing or the mark.
static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _cmd_listener(args: PackedStringArray) -> String:
	if args.size() != 1 or args[0] not in LISTENERS:
		return "Usage: listener none|dim|sink|pop"
	listener = LISTENERS[args[0]]
	if _conversation:
		_restyle(true)
	return "listener %s" % args[0]
