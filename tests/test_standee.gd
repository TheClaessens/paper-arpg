extends GutTest

# Assertions compare dynamic values (settings, shader parameters), which are Variant by design.
@warning_ignore_start("unsafe_call_argument")

const StandeeScene := preload("res://characters/standee/standee.tscn")
const Fixture := preload("res://tests/fixture.gd")

var standee: Standee
var frames: SpriteFrames


func before_each() -> void:
	frames = SpriteFrames.new() # starts with a 'default' animation; we add our own
	var texture := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	frames.add_animation(&"idle")
	frames.add_frame(&"idle", texture)
	frames.add_animation(&"walk")
	frames.set_animation_speed(&"walk", 10.0) # 0.1 s per frame
	for i in 4:
		frames.add_frame(&"walk", texture)
	standee = StandeeScene.instantiate()
	standee.frames = frames
	add_child_autofree(standee)
	standee.play(&"walk")


func after_each() -> void:
	Fixture.free_thrown(self)


func test_steps_frames_at_animation_fps() -> void:
	standee._process(0.25)
	assert_eq(standee._frame, 2)


func test_looping_animation_wraps() -> void:
	standee._process(0.45)
	assert_eq(standee._frame, 0)


func test_non_looping_animation_holds_last_frame() -> void:
	frames.set_animation_loop(&"walk", false)
	standee._process(1.0)
	assert_eq(standee._frame, 3)


func test_respects_per_frame_duration() -> void:
	frames.set_frame(&"walk", 0, frames.get_frame_texture(&"walk", 0), 3.0) # first frame lasts 0.3 s
	standee._process(0.25)
	assert_eq(standee._frame, 0)
	standee._process(0.1)
	assert_eq(standee._frame, 1)


func test_play_restarts_from_first_frame() -> void:
	standee._process(0.25)
	standee.play(&"idle")
	standee.play(&"walk")
	assert_eq(standee._frame, 0)


func test_face_without_camera_does_nothing() -> void:
	standee.face(Vector3.LEFT) # the test scene has no Camera3D
	assert_eq(standee._material.get_shader_parameter("flip"), null)


func test_the_texture_uniform_follows_an_animation_switch() -> void:
	var other := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	frames.add_animation(&"hit")
	frames.add_frame(&"hit", other)
	standee.play(&"hit")
	standee._process(0.0)
	assert_eq(standee._material.get_shader_parameter("tex"), other)


func test_a_zero_fps_print_varies_by_spawn_and_stays_the_same_when_moving() -> void:
	var first := StandeeScene.instantiate() as Standee
	first.frames = preload("res://characters/standee/frames/zombie.tres")
	add_child_autofree(first)
	var second := StandeeScene.instantiate() as Standee
	second.frames = first.frames
	second.position.x = 0.5
	add_child_autofree(second)
	var resting := second._shown_texture
	assert_ne(first._shown_texture, resting)
	second.play(&"walk")
	second.position.x = 0.0
	second._process(0.7)
	second.play(&"idle")
	assert_eq(second._shown_texture, resting)


func test_a_drag_turns_the_print_without_changing_facing_and_cancel_restores_the_walk() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.make_current()
	var player := Fixture.player(self)
	var fox: Standee = player.get_node("Standee")
	var fireball := player.skill_named("Fireball")
	fox.play(&"walk")
	player.show_aim(fireball, Vector3.LEFT, false)
	fox.face(player.facing)
	fox._process(0.0)
	assert_eq(player.facing, Vector3.RIGHT)
	assert_true(player._facing_arrow.visible, "the gold arrow still shows Facing")
	assert_true(player._aim_marker._line.is_visible_in_tree(), "the line shows the Aim")
	assert_eq(fox._material.get_shader_parameter("flip"), true)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"gather", 0))
	player.show_aim(fireball, Vector3.LEFT, true)
	fox.face(player.facing)
	fox._process(0.0)
	assert_eq(fox._material.get_shader_parameter("flip"), false)
	assert_true(player._facing_arrow.visible)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"walk", 0))


func test_tapping_fireball_skips_the_gather_and_shows_the_whole_release_print() -> void:
	var player := Fixture.player(self)
	var fox: Standee = player.get_node("Standee")
	player.skill_bar.press(1)
	fox._process(0.0)
	assert_ne(fox._shown_texture, fox.frames.get_frame_texture(&"gather", 0))
	player.skill_bar.advance()
	fox._process(0.0)
	var pose := fox.frames.get_frame_texture(&"release", 0)
	assert_eq(fox._shown_texture, pose)
	assert_eq(fox._material.get_shader_parameter("tex"), pose, "the Appearance's print, whole")
	assert_eq(fox._material.get_shader_parameter("region_px"), Vector4(0.0, 0.0, pose.get_width(), pose.get_height()))
	assert_eq(fox._material.get_shader_parameter("margin_px"), Vector2.ZERO)
	assert_eq(fox._sprite.material_override, fox._backing.material_override)
	fox._process(Standee.RELEASE_TIME)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"idle", 0))


## A pose cut from a sheet reads only its region, and a print with more pixels than Idle's fills the
## same piece of card: the Briar Post fox's sheet, whose Swing is half again Idle's size.
func test_an_atlas_pose_reads_its_region_and_a_larger_print_fills_the_same_card() -> void:
	standee.frames = preload("res://characters/standee/frames/adventurer.tres")
	standee.release(&"swing")
	standee._process(0.0)
	var pose := standee.frames.get_frame_texture(&"swing", 0) as AtlasTexture
	assert_eq(standee._shown_texture, pose)
	assert_eq(standee._material.get_shader_parameter("tex"), pose.atlas)
	var crop := pose.region
	assert_eq(standee._material.get_shader_parameter("region_px"), Vector4(crop.position.x, crop.position.y,
			crop.size.x, crop.size.y))
	assert_eq(standee._material.get_shader_parameter("margin_px"), pose.margin.position)
	assert_eq(standee._material.get_shader_parameter("print_scale"), Vector2(1.5, 1.5))


func test_the_attack_swings_the_satchel_and_a_hit_interrupts_it() -> void:
	var player := Fixture.player(self)
	var fox: Standee = player.get_node("Standee")
	player.skill_bar.press(0)
	player.skill_bar.advance()
	fox._process(0.0)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"swing", 0))
	assert_eq(fox._material.get_shader_parameter("print_scale"), Vector2.ONE, "every print of the fox is one size")
	fox.recoil(0.3)
	fox._process(0.01)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"hit", 0))
	fox._process(Standee.RECOIL_TIME)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"idle", 0))
	assert_eq(fox._material.get_shader_parameter("print_scale"), Vector2.ONE)


func test_releasing_again_restarts_the_pose_while_the_walk_continues() -> void:
	var player := Fixture.player(self)
	var fox: Standee = player.get_node("Standee")
	fox.release()
	fox._process(Standee.RELEASE_TIME * 0.75)
	fox.play(&"walk")
	fox.release()
	fox._process(Standee.RELEASE_TIME * 0.75)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"release", 0))
	fox._process(Standee.RELEASE_TIME * 0.5)
	assert_eq(fox._shown_texture, fox.frames.get_frame_texture(&"walk", 0))


func test_a_hit_rocks_the_whole_standee_and_holds_its_print_through_a_fall() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.make_current()
	var hare: Standee = Fixture.zombie_at(self, Vector3.ZERO, true).get_node("Standee")
	var resting := hare._shown_texture
	hare.flash(0.1)
	hare.recoil(0.3)
	hare._process(Standee.RECOIL_TIME / 2.0)
	assert_eq(hare._material.get_shader_parameter("flash"), true)
	assert_almost_eq(hare._card.rotation.z, 0.3, 0.001)
	assert_almost_eq(hare._card.scale, Vector3.ONE, Vector3.ONE * 0.001)
	var radius := (hare._foot.mesh as CylinderMesh).bottom_radius * hare.foot_scale
	assert_almost_eq(hare._card.position.y, radius * sin(0.3), 0.001, "the tilted rim stays on the ground")
	hare.sink()
	hare._process(Standee.RECOIL_TIME)
	assert_eq(hare._material.get_shader_parameter("flash"), false)
	assert_eq(hare._shown_texture, hare.frames.get_frame_texture(&"hit", 0))
	hare.stand_up()
	hare._process(0.0)
	assert_eq(hare._shown_texture, resting)
	assert_eq(hare._card.position.y, 0.0)
