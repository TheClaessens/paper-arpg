class_name Standee
extends Node3D
## A character drawn as a paper cut-out (see GLOSSARY.md). Owns everything visual about a
## character: the card and its Cut edge, animation, facing, walk wobble and Blob shadow.
## The character tells it what to show with play() and face(), and what happened to it with
## flash(), squash(), lunge(), sink(), rise() and stand_up(), and marks it out with set_cut_edge()
## and tint(); a movement Skill pops it up with pop_up() and copies its card with cut_out().

## sink() has ended: the card is below the ground.
signal sunk

## Room around each frame for the Cut edge, in texture pixels.
const PADDING_PX := 8.0
## How long a squash takes, out and back.
const SQUASH_TIME := 0.18
## How long sink() takes.
const SINK_TIME := 0.45
## How far the card rocks side to side at the start of sink(), in degrees.
const SINK_WOBBLE := 3.0
## How far lunge() throws the card, in world units, and how long it takes, out and back.
const LUNGE_DISTANCE := 0.25
const LUNGE_TIME := 0.2

## Animations by name. Needs at least `idle`: the starting pose, which also sets the card size.
## Every frame must be the same size.
@export var frames: SpriteFrames
## World units per texture pixel: sets how tall the Standee stands.
@export var pixel_size := 0.008
## While this animation plays, the card rocks side to side like a cut-out being walked along.
@export var wobble_animation: StringName = &"walk"
@export_range(0.0, 20.0, 0.5, "suffix:°") var wobble_angle := 4.5
@export var wobble_speed := 14.0

## How far the card is moved off its spot, its Blob shadow staying on the ground: Leap's arc sets
## it while the Standee comes down onto the Landing spot (see LeapAnimation).
var card_offset := Vector3.ZERO

var _animation: StringName = &"idle"
var _frame := 0
var _frame_elapsed := 0.0
var _wobble_phase := 0.0
var _flash_left := 0.0
var _flashing := false # what the shader's `flash` holds
var _shown_texture: Texture2D # what the shader's `tex` holds
var _squash_amount := 0.0
var _squash_elapsed := SQUASH_TIME # done
var _sink := 0.0 # how far through sink(): 0 standing, 1 below the ground
var _card_height := 0.0
var _sink_tween: Tween # the sink or rise under way or done, until stand_up()
var _pop := 1.0 # how far through pop_up(): 0 flat on the floor, 1 standing
var _pop_tween: Tween # the pop-up under way

@onready var _card: Node3D = $Card
@onready var _sprite: MeshInstance3D = $Card/Sprite
@onready var _material: ShaderMaterial = _sprite.material_override
@onready var _blob_shadow: MeshInstance3D = $BlobShadow


func _ready() -> void:
	assert(frames != null, "Standee needs a SpriteFrames resource in `frames`.")
	assert(frames.has_animation(&"idle"), "Standee frames need an 'idle' animation.")
	var frame_size := frames.get_frame_texture(_animation, 0).get_size()
	var quad := QuadMesh.new()
	quad.size = (frame_size + Vector2.ONE * PADDING_PX * 2.0) * pixel_size
	quad.center_offset.y = quad.size.y / 2.0 - PADDING_PX * pixel_size # feet on the Standee's origin
	_sprite.mesh = quad
	_card_height = quad.size.y
	_material.set_shader_parameter("pad_px", PADDING_PX)
	_show_frame()


func play(animation: StringName) -> void:
	assert(frames.has_animation(animation), "Standee has no animation '%s'" % animation)
	if animation == _animation:
		return
	_animation = animation
	_frame = 0
	_frame_elapsed = 0.0
	_wobble_phase = 0.0
	_show_frame()


## Faces a direction in the world. Paper has two sides, so the card flips to whichever side
## the direction points on screen. Straight towards or away from the camera keeps the current side.
func face(direction: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var side := camera.global_basis.x.dot(direction)
	if absf(side) > 0.01:
		_material.set_shader_parameter("flip", side < 0.0)


## Turns the card white for `duration` seconds.
func flash(duration: float) -> void:
	_flash_left = duration


## Squashes the card and lets it spring back over SQUASH_TIME. At the peak it is `amount`
## wider and shorter (0.3 is 30%). A negative amount stretches it instead.
func squash(amount: float) -> void:
	_squash_amount = amount
	_squash_elapsed = 0.0


## Drops the card through the ground line over SINK_TIME, speeding up as it goes, rocking a
## little side to side, while the Blob shadow shrinks and fades. Emits `sunk` at the end. A tween
## on the game's time, so a hitstop holds it still and the Hit's flash and squash show first.
func sink() -> void:
	if _sink_tween: # a rise under way
		_sink_tween.kill()
	_sink_tween = create_tween().set_parallel()
	_sink_tween.tween_property(self, ^"_sink", 1.0, SINK_TIME)
	_sink_tween.tween_property(_blob_shadow, ^"scale", Vector3.ONE * 0.6, SINK_TIME)
	_sink_tween.tween_property(_blob_shadow, ^"transparency", 1.0, SINK_TIME)
	_sink_tween.finished.connect(sunk.emit)


## Draws its Cut edge in `colour` instead of white, to mark it out: an Ally's.
func set_cut_edge(colour: Color) -> void:
	_material.set_shader_parameter("cut_edge_color", colour)


## Tints its picture toward `colour`, by `colour`'s alpha: an Ally's pale, drained look.
func tint(colour: Color) -> void:
	_material.set_shader_parameter("fill", colour)


## Throws the card a little along `direction` (a unit vector on the ground) and back, as a strike.
func lunge(direction: Vector3) -> void:
	# Along the ground only: _process sets the card's height for sink().
	var lunge_tween := create_tween()
	lunge_tween.tween_property(_card, ^"position:x", direction.x * LUNGE_DISTANCE, LUNGE_TIME * 0.3).set_ease(Tween.EASE_OUT)
	lunge_tween.parallel().tween_property(_card, ^"position:z", direction.z * LUNGE_DISTANCE, LUNGE_TIME * 0.3).set_ease(Tween.EASE_OUT)
	lunge_tween.tween_property(_card, ^"position:x", 0.0, LUNGE_TIME * 0.7).set_ease(Tween.EASE_IN_OUT)
	lunge_tween.parallel().tween_property(_card, ^"position:z", 0.0, LUNGE_TIME * 0.7).set_ease(Tween.EASE_IN_OUT)


## The reverse of sink(): starts below the ground and rises to standing over SINK_TIME, slowing as
## it comes up, while the Blob shadow grows back. An Ally put down rises out of the floor.
func rise() -> void:
	_sink = 1.0
	_blob_shadow.scale = Vector3.ONE * 0.6
	_blob_shadow.transparency = 1.0
	if _sink_tween:
		_sink_tween.kill()
	_sink_tween = create_tween().set_parallel()
	_sink_tween.tween_property(self, ^"_sink", 0.0, SINK_TIME).set_ease(Tween.EASE_OUT)
	_sink_tween.tween_property(_blob_shadow, ^"scale", Vector3.ONE, SINK_TIME)
	_sink_tween.tween_property(_blob_shadow, ^"transparency", 0.0, SINK_TIME)


## Flips the card up from flat on the floor, hinged at its feet, to standing over `duration`
## seconds, rigid: no stretch or squash. A new pop-up starts over from flat.
func pop_up(duration: float) -> void:
	if _pop_tween:
		_pop_tween.kill()
	_pop = 0.0
	_pop_tween = create_tween()
	_pop_tween.tween_property(self, ^"_pop", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## A copy of the card as it shows now (its frame, side and size), its picture painted one flat
## `colour`, on its own and standing on its origin: Teleport's empty cut-out, left behind.
func cut_out(colour: Color) -> MeshInstance3D:
	var copy := MeshInstance3D.new()
	copy.mesh = _sprite.mesh
	var material := _material.duplicate() as ShaderMaterial
	material.set_shader_parameter("fill", colour)
	copy.material_override = material
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return copy


## Calls off sink(), even one under way, and stands the card back up at once, its Blob shadow
## whole. No `sunk` follows.
func stand_up() -> void:
	if _sink_tween:
		_sink_tween.kill()
		_sink_tween = null
	_sink = 0.0
	_blob_shadow.scale = Vector3.ONE
	_blob_shadow.transparency = 0.0


func _process(delta: float) -> void:
	_advance(delta)
	_show_frame()
	_wobble_phase = fmod(_wobble_phase + delta * wobble_speed, TAU)
	# The camera never rotates (ADR 0001), but following its yaw keeps the card square to the
	# screen however the character itself is turned.
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var wobble := 0.0
	if _animation == wobble_animation:
		wobble = deg_to_rad(wobble_angle) * sin(_wobble_phase)
	# Sinking: ease-in down past the card's own height (the floor hides what is below it),
	# rocking one and a half times, less as it goes, and ending upright.
	_card.position = card_offset + Vector3.DOWN * _card_height * ease(_sink, 2.0)
	wobble -= deg_to_rad(SINK_WOBBLE) * (1.0 - _sink / 2.0) * sin(_sink * 3.0 * PI)
	# Popping up: tipped back away from the camera, about the feet, by what is left of the pop-up.
	_card.global_rotation = Vector3(-PI / 2.0 * (1.0 - _pop), camera.global_rotation.y, wobble)
	_show_hit(delta)


## The flash and squash. The card's feet stay on the ground: it scales around its origin.
## Runs after the rotation is set, which resets the card's scale.
func _show_hit(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	var flashing := _flash_left > 0.0
	if flashing != _flashing:
		_flashing = flashing
		_material.set_shader_parameter("flash", flashing)
	_squash_elapsed = minf(SQUASH_TIME, _squash_elapsed + delta)
	var s := _squash_amount * sin(PI * _squash_elapsed / SQUASH_TIME)
	_card.scale = Vector3(1.0 + s, 1.0 - s, 1.0)


## Moves through the frames like AnimatedSprite3D does: a frame lasts its relative
## duration divided by the animation's FPS. Looping animations wrap; others hold the last frame.
func _advance(delta: float) -> void:
	var fps := frames.get_animation_speed(_animation)
	if fps <= 0.0:
		return
	var count := frames.get_frame_count(_animation)
	_frame_elapsed += delta
	while true:
		var frame_seconds := frames.get_frame_duration(_animation, _frame) / fps
		if _frame_elapsed < frame_seconds:
			return
		if _frame + 1 < count:
			_frame += 1
		elif frames.get_animation_loop(_animation):
			_frame = 0
		else:
			_frame_elapsed = 0.0
			return
		_frame_elapsed -= frame_seconds


func _show_frame() -> void:
	var texture := frames.get_frame_texture(_animation, _frame)
	if texture != _shown_texture:
		_shown_texture = texture
		_material.set_shader_parameter("tex", texture)
