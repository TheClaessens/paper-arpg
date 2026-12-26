class_name LevelUp
extends Control
## The Level up (see GLOSSARY.md): the moment the player gains a Character level, shown over the game, which
## goes on. A paper rosette with the new Character level slams down at the top of the screen as paper scraps
## burst from the fox, a chip says how many points came with it, and the chip flies to the Points badge, which
## bounces. At a Checkpoint a second chip flies to the Learn button, which is there as it lands. Character
## levels gained together count as one.

## When the chip pops up, when it flies off to the Points badge, when it lands and when all is over, in
## seconds after the rosette appears.
const CHIP := 0.35
const FLIES := 1.7
const LANDS := 2.1
const ENDS := 2.4
## How long the rosette takes to come down and the chip to pop up, and how large each starts.
const SLAM := 0.22
const COMES_DOWN := 1.9
## How far the middle of the chip is above the end of the ribbon: over it, so it stays off the fox.
const CHIP_UP := 36.0
## Between the two chips at a Checkpoint.
const CHIP_GAP := 14.0
## The paper scraps: how many, how large, and how long they fly.
const SCRAPS := 14
const SCRAP_SIZE := 40.0
const SCRAP_SECONDS := 1.1
## How far a scrap flies in a second, and how fast it is pulled down, in units.
const SCRAP_SPEED := 300.0
const SCRAP_FALL := 420.0
## The kinds of scrap in the scraps picture, side by side.
const KINDS := 4
## The gold rays behind the rosette: how many, and how far they reach.
const RAYS := 12
const RAY_REACH := 190.0

@export var player: Player
@export var camera: Camera3D
@export var status_hud: StatusHud
@export var learn_button: LearnButton
@export var scraps: Texture2D

var _gained := 0 # Character levels gained since the chip last flew
var _waiting := 0 # and those gained while it flies, which show after
var _age := 0.0
var _from := Vector2.ZERO # where the scraps burst from
var _calm := false # the device asks for less motion: it only fades

@onready var _stage: Control = $Stage
@onready var _rosette: Control = %Rosette
@onready var _number: Label = %Number
@onready var _chip: Control = %Chip
@onready var _points: Label = %Points
@onready var _skill_chip: Control = %SkillChip
@onready var _skills: Label = %Skills


func _ready() -> void:
	player.character_level.gained.connect(_on_gained)


func _on_gained() -> void:
	_waiting += 1
	learn_button.held = true # until the chip lands on it


## Whether it shows, or will at the next frame.
func is_showing() -> bool:
	return _stage.visible or _waiting > 0


func _process(delta: float) -> void:
	if not visible: # a Conversation has the screen
		return
	if _stage.visible:
		_age += delta
		if _age >= ENDS:
			_stage.hide()
			learn_button.held = _waiting > 0
			queue_redraw()
			_gained = 0
	if _waiting > 0 and (not _stage.visible or _age < FLIES):
		_show_gained()
	if _stage.visible:
		_move()
		queue_redraw()


# Starts, or with more Character levels gained before the chip flew, counts them in and holds it longer.
func _show_gained() -> void:
	_gained += _waiting
	_waiting = 0
	_number.text = str(player.character_level.current)
	_points.text = "+%d skill point%s" % [_gained, "s" if _gained > 1 else ""]
	var skills := player.learning.came_with(_gained)
	_skills.text = "New skill" if skills == 1 else "%d new skills" % skills
	_skill_chip.visible = skills > 0
	for chip: Control in [_chip, _skill_chip]:
		chip.reset_size()
		chip.pivot_offset = chip.size / 2.0
	if _stage.visible:
		_age = minf(_age, CHIP)
		return
	_age = 0.0
	# accessibility_should_reduce_animation() says 1 for yes, 0 for no, -1 when it can't tell.
	_calm = DisplayServer.accessibility_should_reduce_animation() == 1
	_from = PixelatedView.on_window(camera, player.global_position + Vector3.UP * 0.6)
	_chip.visible = true # it hid where the last one landed, and a calm one doesn't fly
	_stage.show()


func _move() -> void:
	var inside := SafeArea.within_margin(self)
	_rosette.position = Vector2(inside.get_center().x - _rosette.size.x / 2.0, inside.position.y)
	var chip_at := Vector2(inside.get_center().x, _rosette.position.y + _rosette.size.y - CHIP_UP)
	var skill_chip_at := chip_at
	if _skill_chip.visible: # side by side
		chip_at.x -= (_skill_chip.size.x + CHIP_GAP) / 2.0
		skill_chip_at.x += (_chip.size.x + CHIP_GAP) / 2.0
	var gone := clampf((_age - FLIES) / (ENDS - FLIES), 0.0, 1.0)
	_rosette.modulate.a = clampf(_age / 0.08, 0.0, 1.0) * (1.0 - gone)
	_chip.modulate.a = clampf((_age - CHIP) / 0.08, 0.0, 1.0)
	_rosette.scale = Vector2.ONE
	_rosette.rotation = 0.0
	_chip.scale = Vector2.ONE
	_skill_chip.scale = Vector2.ONE
	if _calm:
		_chip.modulate.a *= 1.0 - gone
		_chip.position = chip_at - _chip.size / 2.0
		_skill_chip.modulate.a = _chip.modulate.a
		_skill_chip.position = skill_chip_at - _skill_chip.size / 2.0
		return
	var down := _settled(_age / SLAM)
	_rosette.scale = Vector2.ONE * lerpf(COMES_DOWN, 1.0, down) * (1.0 - 0.4 * gone)
	_rosette.rotation = lerpf(-0.35, 0.0, down) + sin(_age * 5.0) * 0.03
	var flown := ease(clampf((_age - FLIES) / (LANDS - FLIES), 0.0, 1.0), 2.0)
	_chip.scale = Vector2.ONE * _settled((_age - CHIP) / SLAM) * lerpf(1.0, 0.25, flown)
	_chip.position = chip_at.lerp(status_hud.points_at(), flown) - _chip.size / 2.0
	_skill_chip.modulate.a = _chip.modulate.a
	_skill_chip.scale = _chip.scale
	_skill_chip.position = skill_chip_at.lerp(learn_button.at(), flown) - _skill_chip.size / 2.0
	if flown >= 1.0 and _chip.visible:
		status_hud.bounce_points()
		learn_button.held = _waiting > 0
	_chip.visible = flown < 1.0
	_skill_chip.visible = _skill_chip.visible and _chip.visible


# From 0 to 1 as `done` does, past it a little on the way, as a stamp pressed down springs back.
func _settled(done: float) -> float:
	var left := 1.0 - clampf(done, 0.0, 1.0)
	return 1.0 - left * left * (1.0 - 2.7 * (1.0 - left))


func _draw() -> void:
	if not _stage.visible or _calm:
		return
	_draw_rays()
	var shown := _age / SCRAP_SECONDS
	if shown >= 1.0:
		return
	var cell := Vector2(scraps.get_width() / float(KINDS), scraps.get_height())
	for scrap in SCRAPS:
		var out := Vector2.from_angle(TAU * scrap / SCRAPS) * SCRAP_SPEED * (0.7 + 0.15 * (scrap % 3))
		var at := _from + out * _age + Vector2.DOWN * SCRAP_FALL * (_age * _age - 0.5 * _age)
		var side := SCRAP_SIZE * minf(1.0, 3.0 * (1.0 - shown))
		draw_set_transform(at, _age * (4.0 if scrap % 2 else -5.0) + scrap)
		draw_texture_rect_region(scraps, Rect2(-Vector2.ONE * side / 2.0, Vector2.ONE * side),
				Rect2(Vector2(cell.x * (scrap % KINDS), 0.0), cell))
	draw_set_transform(Vector2.ZERO)


# They shoot out as the rosette hits, turn slowly and go with it.
func _draw_rays() -> void:
	var middle := _rosette.position + _rosette.pivot_offset
	var reach := RAY_REACH * _settled((_age - SLAM * 0.5) / SLAM) * _rosette.modulate.a
	var gold := Color(get_theme_color(&"star", &"GradeStars"), 0.55 * _rosette.modulate.a)
	for ray in RAYS:
		var turn := TAU * ray / RAYS + _age * 0.5
		var half := TAU / RAYS / 4.0
		if reach > 1.0:
			draw_colored_polygon([middle, middle + Vector2.from_angle(turn - half) * reach,
					middle + Vector2.from_angle(turn + half) * reach], gold)
