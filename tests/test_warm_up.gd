extends GutTest
## What the graphics card gets ready before it shows. See .scratch/performance/spec.md, rule 9.

const WARM_UP := preload("res://rendering/warm_up.tscn")
const ACT := "res://scenes/first_act/first_act.tscn"
const GATE := "res://scenes/first_act/garden_gate.tscn"

var warm_up: WarmUp


func before_each() -> void:
	SaveGame.current = null
	WarmUp._seen.clear()
	WarmUp._kept.clear()
	WarmUp._line.clear()
	warm_up = WARM_UP.instantiate()
	add_child_autofree(warm_up)


func after_each() -> void:
	LoadAhead.want([])


func _warm(files: PackedStringArray) -> void:
	LoadAhead.want(files)
	await wait_until(LoadAhead.is_ready, 10.0)
	await wait_process_frames(2)
	await wait_until(warm_up.is_done, 10.0)


# A material that shows without having been here would freeze the phone for up to half a second.
func test_every_shader_of_a_new_game_was_here() -> void:
	await _warm([ACT, GATE])
	assert_true(warm_up.is_done())
	var act := (LoadAhead.take(ACT) as PackedScene).instantiate()
	add_child_autofree(act)
	await wait_process_frames(2)
	var missing: PackedStringArray = []
	for node: MeshInstance3D in act.find_children("*", "MeshInstance3D", true, false):
		var material := node.material_override as ShaderMaterial
		if material and not material.shader in WarmUp._kept and not node.get_parent() is WarmUp:
			missing.append("%s: %s" % [node.get_path(), material.shader.resource_path])
	assert_eq(missing, PackedStringArray())


func test_it_shows_the_looks_of_a_scene_and_runs_none_of_its_scripts() -> void:
	var with_script: Array[int] = [0]
	var shown: Array[int] = [0]
	warm_up.child_entered_tree.connect(func(node: Node) -> void:
		shown[0] += 1
		with_script[0] += 1 if node.get_script() else 0)
	await _warm([GATE])
	assert_gt(shown[0], 10)
	assert_eq(with_script[0], 0)


# Coming back to a Level reads nothing again, and nothing stays in its world.
func test_a_scene_is_read_once() -> void:
	await _warm([GATE])
	assert_eq(warm_up.get_child_count(), 2, "only its Camera and its Sun")
	var kept := WarmUp._kept.size()
	LoadAhead.want([])
	await _warm([GATE])
	assert_eq(WarmUp._kept.size(), kept)


# Setting out at once: the game's own view goes on where the title screen's stopped.
func test_what_one_view_did_not_get_to_the_next_does() -> void:
	warm_up.set_process(false) # it had no time
	LoadAhead.want([GATE])
	await wait_until(LoadAhead.is_ready, 10.0)
	warm_up._queue(LoadAhead.take(GATE))
	warm_up.free()
	assert_false(WarmUp._line.is_empty())
	warm_up = WARM_UP.instantiate()
	add_child_autofree(warm_up)
	await wait_until(warm_up.is_done, 10.0)
	assert_true(warm_up.is_done())
	assert_gt(WarmUp._kept.size(), 3)


# Water of another make than the stand-in's would be made ready in vain.
func test_the_ponds_stand_in_is_made_as_its_water() -> void:
	var pond: Pond = (load("res://props/pond.tscn") as PackedScene).instantiate()
	var water: MeshInstance3D = pond.get_node("Water")
	var stand_in := water.mesh as ArrayMesh
	pond.cells = [Vector2i.ZERO]
	add_child_autofree(pond)
	assert_eq((water.mesh as ArrayMesh).surface_get_format(0), stand_in.surface_get_format(0))
