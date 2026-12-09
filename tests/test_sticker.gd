extends GutTest
## Every Sticker is painted by the pencil shader (ui/theme/pencil.gdshader), which its scene carries:
## a Theme can't hold a material, so a Sticker has to be an instance of ui/sticker.tscn.

const PENCIL := "res://ui/theme/pencil.gdshader"
const STICKER_SCENE := "res://ui/sticker.tscn"


func test_a_sticker_carries_the_pencil_shader() -> void:
	var sticker := (load(STICKER_SCENE) as PackedScene).instantiate() as Sticker
	add_child_autofree(sticker)
	var pencil := sticker.material as ShaderMaterial
	assert_not_null(pencil, "the Sticker scene sets a ShaderMaterial")
	if pencil == null:
		return
	assert_eq(pencil.shader.resource_path, PENCIL)
	assert_true(pencil.get_shader_parameter(&"noise") is NoiseTexture2D, "the wobble's noise is made at run time")


# Each Sticker hands the shader its own face and wobble, so no two may share one material.
func test_two_stickers_never_share_a_material() -> void:
	var scene := load(STICKER_SCENE) as PackedScene
	var one := scene.instantiate() as Sticker
	var two := scene.instantiate() as Sticker
	add_child_autofree(one)
	add_child_autofree(two)
	assert_ne(one.material, two.material)


func test_no_scene_attaches_the_sticker_script_without_its_scene() -> void:
	for path in _scenes("res://"):
		if path != STICKER_SCENE:
			var text := FileAccess.get_file_as_string(path)
			assert_false(text.contains("res://ui/sticker.gd"), "%s makes a Sticker without its pencil: instance %s" % [path, STICKER_SCENE])


func _scenes(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		if not sub.begins_with(".") and sub not in ["addons", "assets"]:
			found.append_array(_scenes(folder.path_join(sub)))
	return found
