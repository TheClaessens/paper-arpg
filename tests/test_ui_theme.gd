extends GutTest
## Every piece of UI takes its look from the project Theme (ui/theme/sticker.tres): a scene under
## ui/ picks a type variation and never overrides a colour, font, size or style itself.


func test_no_scene_under_ui_overrides_the_theme() -> void:
	for file in DirAccess.get_files_at("res://ui"):
		if file.ends_with(".tscn"):
			var text := FileAccess.get_file_as_string("res://ui/" + file)
			assert_false(text.contains("theme_override_"), "%s sets a theme_override_" % file)


# A variation the Theme lost falls back to a white Label without a word.
func test_every_type_variation_a_scene_asks_for_is_in_the_theme() -> void:
	var asks := RegEx.create_from_string("theme_type_variation = &\"(\\w+)\"")
	var theme := ThemeDB.get_project_theme()
	for file in DirAccess.get_files_at("res://ui"):
		if file.ends_with(".tscn"):
			for found in asks.search_all(FileAccess.get_file_as_string("res://ui/" + file)):
				var variation := found.get_string(1)
				assert_ne(theme.get_type_variation_base(variation), &"", "%s asks for %s" % [file, variation])


func test_every_post_colour_used_by_the_ui_is_in_the_theme() -> void:
	var asks := RegEx.create_from_string('&"(post_\\w+)"')
	var theme := ThemeDB.get_project_theme()
	for file in DirAccess.get_files_at("res://ui"):
		if file.ends_with(".gd"):
			for found in asks.search_all(FileAccess.get_file_as_string("res://ui/" + file)):
				var role := StringName(found.get_string(1))
				assert_true(theme.has_color(role, &"Sticker"), "%s asks for %s" % [file, role])


# Shared rule 7: outwards from the piece's Ink line (4 outside its rect), 4 Ink, 6 Focus yellow,
# 4 Ink. The outer Ink ring is drawn 14 wide under the yellow band, so no seam shows between them.
# On a menu button or a slot it hugs the base too.
func test_the_focus_outline_is_yellow_between_two_ink_lines() -> void:
	var theme := ThemeDB.get_project_theme()
	var ink := theme.get_color(&"ink", &"Sticker")
	var bases: Dictionary[StringName, float] = {&"Sticker": 0.0, &"SystemButton": 0.0, &"Button": 10.0, &"TrayCell": 0.0}
	for type: StringName in bases:
		var focus := theme.get_stylebox(&"focus", type) as StyleBoxLayers
		assert_not_null(focus, "%s's focus is drawn in layers" % type)
		if focus == null:
			continue
		var outer := focus.layers[0] as StyleBoxFlat
		var band := focus.layers[1] as StyleBoxFlat
		assert_eq(outer.border_color, ink, "%s: the lines are Ink" % type)
		assert_eq([outer.expand_margin_left, outer.border_width_left], [18.0, 14], "%s: Ink from 4 to 18 out" % type)
		assert_eq(band.border_color, theme.get_color(&"focus", &"Sticker"), "%s: the band is Focus yellow" % type)
		assert_eq([band.expand_margin_left, band.border_width_left], [14.0, 6], "%s: yellow from 8 to 14 out" % type)
		assert_eq(outer.expand_margin_bottom - outer.expand_margin_left, bases[type], "%s: down past the base" % type)


func test_the_fonts_are_bowlby_one_lilita_one_and_fredoka() -> void:
	var theme := ThemeDB.get_project_theme()
	assert_eq(theme.get_font(&"bowlby", &"Sticker").get_font_name(), "Bowlby One")
	assert_eq(theme.get_font(&"lilita", &"Sticker").get_font_name(), "Lilita One")
	assert_true(theme.default_font.get_font_name().begins_with("Fredoka"))


func test_screen_titles_carry_an_ink_outline_and_an_ivory_cut_edge() -> void:
	var theme := ThemeDB.get_project_theme()
	for path: String in ["res://ui/theme/screen_title.tres", "res://ui/theme/screen_title_56.tres"]:
		var title := load(path) as LabelSettings
		assert_eq(title.outline_color, theme.get_color(&"ink", &"Sticker"), path)
		assert_eq(title.stacked_outline_count, 1, path)
		assert_eq(title.get_stacked_outline_color(0), theme.get_color(&"cut_edge", &"Sticker"), path)


func test_a_button_badge_reads_its_button_from_the_input_map() -> void:
	assert_eq(ButtonBadge.button_name(&"pause"), "START")
	assert_eq(ButtonBadge.button_name(&"toggle_map"), "BACK")
	assert_eq(ButtonBadge.button_name(&"move_left"), "", "a stick has no button")


func test_controller_hints_build_one_hint_per_entry_in_order() -> void:
	var hints := (load("res://ui/controller_hints.tscn") as PackedScene).instantiate() as ControllerHints
	hints.hints = {"A": "Select", "B": "Resume"}
	add_child_autofree(hints)
	assert_eq(hints.get_child_count(), 2)
	var first := hints.get_child(0)
	assert_eq((first.get_child(0) as Control).theme_type_variation, &"ControllerHintA")
	assert_eq((first.get_child(0).get_child(0) as Label).text, "A")
	assert_eq((first.get_child(1) as Label).text, "Select")


func test_the_stars_of_a_stamps_grade_are_outlined_in_ink() -> void:
	var theme := ThemeDB.get_project_theme()
	assert_eq(theme.get_color(&"line", &"GradeStars"), theme.get_color(&"ink", &"Sticker"))
