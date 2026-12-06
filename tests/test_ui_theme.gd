extends GutTest
## Every piece of UI takes its look from the project Theme (ui/theme/paper.tres): a scene under
## ui/ picks a type variation and never overrides a colour, font, size or style itself.


func test_no_scene_under_ui_overrides_the_theme() -> void:
	for file in DirAccess.get_files_at("res://ui"):
		if file.ends_with(".tscn"):
			var text := FileAccess.get_file_as_string("res://ui/" + file)
			assert_false(text.contains("theme_override_"), "%s sets a theme_override_" % file)


# A StyleBoxFlat's shadow fades out over its whole size, so the focus outline's ink edge is a ring
# of its own: 2 past the white band, and running under it so no seam shows between them.
func test_the_focus_outline_has_a_solid_ink_edge_outside_its_white_band() -> void:
	var theme := ThemeDB.get_project_theme()
	var ink := theme.get_color(&"ink", &"Paper")
	for type: StringName in [&"Paper", &"SkillSlotChoose"]:
		var focus := theme.get_stylebox(&"focus", type) as StyleBoxLayers
		assert_not_null(focus, "%s's focus is drawn in layers" % type)
		if focus == null:
			continue
		var edge := focus.layers[0] as StyleBoxFlat
		var band := focus.layers[1] as StyleBoxFlat
		assert_eq(edge.border_color, ink, "%s: the edge is ink" % type)
		assert_eq(band.border_color, theme.get_color(&"cut_edge", &"Paper"), "%s: the band is white" % type)
		assert_eq(edge.expand_margin_left - band.expand_margin_left, 2.0, "%s: the edge is 2 outside the band" % type)
		assert_lt(edge.expand_margin_left - edge.border_width_left, band.expand_margin_left,
				"%s: the edge runs under the band" % type)
