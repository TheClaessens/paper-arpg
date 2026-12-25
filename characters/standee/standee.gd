class_name Standee
extends Node3D
## A Standee (see GLOSSARY.md). Its illustration, cardboard backing and foot turn and rock as a
## single rigid piece. The Character chooses the underlying animation with play() and can show a
## printed pose on top while aiming, activating a Skill or reeling from a Hit.

## sink() has ended: the card is below the ground.
signal sunk

## Room around each frame for the Cut edge, in texture pixels.
const PADDING_PX := 16.0
## How long the Standee rocks back on a Hit, and forward on a Skill activation.
const RECOIL_TIME := 0.18
const RELEASE_TIME := 0.23
## How many parts a wear map can tell apart.
const WEAR_STEPS := 5
## How long sink() takes.
const SINK_TIME := 0.45

## Animations by name. Needs at least `idle`: the starting pose, which also sets the card size.
## Every frame has the same aspect ratio including its margin. Feet are at the bottom centre.
## At zero FPS the frames are alternative prints. Each Standee keeps one, picked at spawn.
@export var frames: SpriteFrames
## World units per texture pixel: sets how tall the Standee stands.
@export var pixel_size := 0.008
## The paper on the foot. The disc, its slot and the contact shadow scale together.
@export var foot_colour := Color("244983")
@export var foot_scale := 1.0
## Which parts of the print come off as it wears, laid out as its sheet is: black stays, and of WEAR_STEPS
## even steps of grey the darkest comes off first. Or null.
@export var wear_map: Texture2D
## While this animation plays, the card rocks side to side like a cut-out being walked along.
@export var wobble_animation: StringName = &"walk"
@export_range(0.0, 20.0, 0.5, "suffix:°") var wobble_angle := 4.5
@export var wobble_speed := 14.0
## The Sound of a step, each time the wobble crosses its middle. Null for whoever walks silently.
@export var step_sound: AudioStream

## How many of the parts in `wear_map` have come off.
var wear := 0:
	set(value):
		wear = value
		_material.set_shader_parameter("wear", float(wear) / WEAR_STEPS)

var _animation: StringName = &"idle"
var _frame := 0
var _frame_elapsed := 0.0
var _wobble_phase := 0.0
var _flash_left := 0.0
var _flashing := false # what the shader's `flash` holds
var _shown_texture: Texture2D
var _aim := Vector3.ZERO
var _gathers := true # whether the drag shows the gathered pose, not only the turn (see gather())
var _facing := 1.0 # screen left (-1) or right (1)
var _release_left := 0.0
var _release_pose: StringName = &"release"
var _recoil_left := 0.0
var _recoil_angle := 0.0
var _variation := 0
var _sink := 0.0 # how far through sink(): 0 standing, 1 below the ground
var _card_height := 0.0
var _posed := false # a movement Skill holds the card (see pose())
var _pose_height := 0.0
var _pose_turn := 0.0
var _sink_tween: Tween # the sink under way or done, until stand_up()

@onready var _card: Node3D = $Card
@onready var _foot: MeshInstance3D = $Card/Foot
@onready var _sprite: MeshInstance3D = $Card/Sprite
@onready var _backing: MeshInstance3D = $Card/Backing
@onready var _material: ShaderMaterial = _sprite.material_override
@onready var _blob_shadow: MeshInstance3D = $BlobShadow
@onready var _impact: CPUParticles3D = $Impact


func _ready() -> void:
	assert(frames != null, "Standee needs a SpriteFrames resource in `frames`.")
	assert(frames.has_animation(&"idle"), "Standee frames need an 'idle' animation.")
	var frame_size := frames.get_frame_texture(_animation, 0).get_size()
	var quad := QuadMesh.new()
	quad.size = (frame_size + Vector2.ONE * PADDING_PX * 2.0) * pixel_size
	quad.center_offset.y = quad.size.y / 2.0 - PADDING_PX * pixel_size # feet level with the slot
	_sprite.mesh = quad
	_backing.mesh = quad
	_foot.set_instance_shader_parameter(&"dye", foot_colour)
	_foot.scale = Vector3(foot_scale, 1.0, foot_scale * 0.56)
	_blob_shadow.scale = Vector3(foot_scale, 1.0, foot_scale)
	_card_height = quad.size.y + _sprite.position.y
	_material.set_shader_parameter("pad_px", PADDING_PX)
	_material.set_shader_parameter("frame_px", frame_size)
	_material.set_shader_parameter("wear_map", wear_map) # null: all black
	# Members of a Pack hold their ears differently without using any of the Level's random numbers.
	_variation = roundi((global_position.x + global_position.z) * 2.0)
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
	var side := camera.global_basis.x.dot(direction if _aim.is_zero_approx() else _aim)
	if absf(side) > 0.01:
		_facing = signf(side)
		_material.set_shader_parameter("flip", side < 0.0)


## Turns the print toward `aim` during a drag, and shows the gathered pose if `with_pose`. A cancelled
## drag or a lift clears both with Vector3.ZERO.
func gather(aim: Vector3, with_pose := true) -> void:
	_aim = aim
	_gathers = with_pose


## The Skill already activated. A second activation restarts the pose immediately.
func release(pose: StringName = &"release") -> void:
	_release_pose = pose
	_release_left = RELEASE_TIME


## Where a point of the print it shows lies in the world: `at` in texture pixels from the foot, x
## toward the way it faces, y down.
func print_point(at: Vector2) -> Vector3:
	return _sprite.global_transform * (Vector3(at.x * _facing, -at.y, 0.0) * pixel_size)


## Turns the card white for `duration` seconds.
func flash(duration: float) -> void:
	_flash_left = duration
	_impact.restart()


## Rock back on the edge of the foot. Strength is the peak angle in radians.
func recoil(strength: float) -> void:
	_release_left = 0.0
	_recoil_angle = strength
	_recoil_left = RECOIL_TIME


## Holds the card `height` above the ground, below it for less than 0, turned `turn` radians about its
## middle, head first the way it faces, until end_pose(). For a movement Skill, which calls it as it
## goes; the ground hides what is below it. The Blob shadow hides meanwhile, or for a `rolling` one the
## foot, which would go round with it.
func pose(height: float, turn: float, rolling := false) -> void:
	_posed = true
	_pose_height = height
	_pose_turn = turn
	_blob_shadow.visible = rolling
	_foot.visible = not rolling


## How high something that pops up out of the ground stands, for pose(), once it is `done` of the way, from 0
## to 1: from `depth` under the ground to `top` over it halfway, then down onto the ground.
static func pop_height(done: float, depth: float, top: float) -> float:
	return lerpf(-depth, top, sin(done * PI)) if done < 0.5 else top * (1.0 - pow(done * 2.0 - 1.0, 2.0))


## Lets go of what pose() held: the card stands on the ground again.
func end_pose() -> void:
	_posed = false
	_pose_height = 0.0
	_pose_turn = 0.0
	_blob_shadow.show()
	_foot.show()


## Tips the piece over and sinks it through the floor while its Blob shadow shrinks and fades.
## Uses game time so hitstop holds it still and the Hit's flash shows first.
func sink() -> void:
	_aim = Vector3.ZERO
	_release_left = 0.0
	if _sink_tween:
		_sink_tween.kill()
	_sink_tween = create_tween().set_parallel()
	_sink_tween.tween_property(self, ^"_sink", 1.0, SINK_TIME)
	_sink_tween.tween_property(_blob_shadow, ^"scale", _blob_shadow.scale * 0.6, SINK_TIME)
	_sink_tween.tween_property(_blob_shadow, ^"transparency", 1.0, SINK_TIME)
	_sink_tween.finished.connect(sunk.emit)


## Calls off sink(), even one under way, and stands the card back up at once, its Blob shadow
## whole. No `sunk` follows.
func stand_up() -> void:
	if _sink_tween:
		_sink_tween.kill()
		_sink_tween = null
	_sink = 0.0
	_release_left = 0.0
	_aim = Vector3.ZERO
	_recoil_left = 0.0
	_flash_left = 0.0
	_blob_shadow.scale = Vector3(foot_scale, 1.0, foot_scale)
	_blob_shadow.transparency = 0.0


func _process(delta: float) -> void:
	_advance(delta)
	_flash_left = maxf(0.0, _flash_left - delta)
	_recoil_left = maxf(0.0, _recoil_left - delta)
	_release_left = maxf(0.0, _release_left - delta)
	var flashing := _flash_left > 0.0
	if flashing != _flashing:
		_flashing = flashing
		_material.set_shader_parameter("flash", flashing)
	_show_frame()
	_walk_on(delta)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var tip := _sink * _sink * PI / 2.0
	var wobble := _wobble() + _facing * tip * 0.6
	# Turning slightly exposes the cardboard.
	_card.global_rotation = Vector3(-tip, camera.global_rotation.y + _facing * 0.15, wobble)
	if _posed:
		_card.global_rotation = Vector3(0.0, camera.global_rotation.y + _facing * 0.15, -_facing * _pose_turn)
		var middle := Vector3.UP * _card_height / 2.0
		_card.position = middle - _card.basis * middle + Vector3.UP * _pose_height
		return
	_card.position = Vector3.ZERO
	# The rim is a circle in the foot's XZ plane. How far its two axes tilt down gives the lift
	# needed to keep the lowest point on the ground. Let the piece fall before sinking it.
	var rim := Vector2(_foot.global_basis.x.y, _foot.global_basis.z.y)
	var lift := (_foot.mesh as CylinderMesh).bottom_radius * rim.length()
	_card.position.y = lift - _card_height * pow(_sink, 5)


# The wobble goes on; where it crosses its middle, a foot comes down.
func _walk_on(delta: float) -> void:
	var next := _wobble_phase + delta * wobble_speed
	if _animation == wobble_animation and not _posed and _sink == 0.0 and floori(next / PI) > floori(_wobble_phase / PI):
		Sounds.play(step_sound)
	_wobble_phase = fmod(next, TAU)


func _wobble() -> float:
	if _recoil_left > 0.0:
		return _facing * _recoil_angle * sin(PI * _recoil_left / RECOIL_TIME)
	if _release_left > 0.0:
		return -_facing * 0.12 * sin(PI * _release_left / RELEASE_TIME)
	if _animation == wobble_animation:
		return deg_to_rad(wobble_angle) * sin(_wobble_phase)
	return 0.0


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


func _print() -> Texture2D:
	if (_recoil_left > 0.0 or _sink_tween) and frames.has_animation(&"hit"):
		return frames.get_frame_texture(&"hit", 0)
	if _release_left > 0.0 and frames.has_animation(_release_pose):
		return frames.get_frame_texture(_release_pose, 0)
	if _gathers and not _aim.is_zero_approx() and frames.has_animation(&"gather"):
		return frames.get_frame_texture(&"gather", 0)
	if frames.get_animation_speed(_animation) == 0.0:
		return frames.get_frame_texture(_animation, posmod(_variation, frames.get_frame_count(_animation)))
	return frames.get_frame_texture(_animation, _frame)


func _show_frame() -> void:
	var texture := _print()
	if texture == _shown_texture:
		return
	_shown_texture = texture
	# A sheet with more pixels per frame still fills exactly the same piece of card.
	var idle := frames.get_frame_texture(&"idle", 0)
	_material.set_shader_parameter("print_scale", texture.get_size() / idle.get_size())
	# Shader samplers read the whole sheet. Pass the atlas region and the print's position in its
	# frame separately, so a change of pose keeps both paws in the slot.
	var region := Rect2(Vector2.ZERO, texture.get_size())
	var margin := Vector2.ZERO
	if texture is AtlasTexture:
		var pose := texture as AtlasTexture
		region = pose.region
		margin = pose.margin.position
		texture = pose.atlas
	var bounds := Vector4(region.position.x, region.position.y, region.size.x, region.size.y)
	_material.set_shader_parameter("tex", texture)
	_material.set_shader_parameter("margin_px", margin)
	_material.set_shader_parameter("region_px", bounds)
