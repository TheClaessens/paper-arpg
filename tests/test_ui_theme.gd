extends GutTest
## Every piece of UI takes its look from the project Theme (ui/theme/paper.tres): a scene under
## ui/ picks a type variation and never overrides a colour, font, size or style itself.


func test_no_scene_under_ui_overrides_the_theme() -> void:
	for file in DirAccess.get_files_at("res://ui"):
		if file.ends_with(".tscn"):
			var text := FileAccess.get_file_as_string("res://ui/" + file)
			assert_false(text.contains("theme_override_"), "%s sets a theme_override_" % file)
