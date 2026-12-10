extends GutTest
## Icons: every Support (each Modifier file in skills/modifiers/) and every Branch of every Skill
## has an icon, no two Supports share one, and no two Branches of one Skill do, so the Skill
## page's wordless buttons can be told apart.

const LoadAll := preload("res://tools/load_all.gd")


func test_every_support_has_its_own_icon() -> void:
	var paths := LoadAll.find_files("res://skills/modifiers", ["tres"])
	assert_gt(paths.size(), 0, "found no Support file")
	var titles: Array[String] = []
	var icons: Array[Texture2D] = []
	for path in paths:
		var support := load(path) as Modifier
		titles.append(support.title)
		icons.append(support.icon)
	assert_eq(_icon_problems(titles, icons, "Support"), [] as Array[String])


## Drops are picked from Player.PROOF_MODIFIERS, so a Support file missing there never drops.
func test_the_supports_that_drop_are_the_files_in_skills_modifiers() -> void:
	var files := Array(LoadAll.find_files("res://skills/modifiers", ["tres"]))
	var listed := Player.PROOF_MODIFIERS.values().map(func(support: Modifier) -> String: return support.resource_path)
	var unlisted := files.filter(func(path: String) -> bool: return path not in listed)
	var not_in_folder := listed.filter(func(path: String) -> bool: return path not in files)
	assert_eq([unlisted, not_in_folder], [[], []],
		"[files missing from Player.PROOF_MODIFIERS, PROOF_MODIFIERS entries outside skills/modifiers/]")


func test_every_branch_has_an_icon_of_its_own_in_its_skill() -> void:
	var skills_found := 0
	for path in LoadAll.find_files("res://skills", ["tscn"]):
		var skill := (load(path) as PackedScene).instantiate() as Skill
		if skill == null:
			continue
		skills_found += 1
		var titles: Array[String] = []
		var icons: Array[Texture2D] = []
		for fork in skill.forks:
			for branch in fork.branches:
				titles.append(branch.title)
				icons.append(branch.icon)
		assert_eq(_icon_problems(titles, icons, "Branch"), [] as Array[String], path)
		skill.free()
	assert_gt(skills_found, 0, "found no Skill scene")


func test_a_missing_and_a_shared_icon_are_reported() -> void:
	var shared := PlaceholderTexture2D.new()
	var problems := _icon_problems(["bare", "one", "two"], [null, shared, shared], "Support")
	assert_eq(problems.size(), 2)


## Each problem with `icons`, one per title: one missing, or one shared with an earlier one.
func _icon_problems(titles: Array[String], icons: Array[Texture2D], what: String) -> Array[String]:
	var problems: Array[String] = []
	var seen: Dictionary[Texture2D, String] = {}
	for index in icons.size():
		if icons[index] == null:
			problems.append("%s '%s' has no icon" % [what, titles[index]])
		elif icons[index] in seen:
			problems.append("%s '%s' shares its icon with '%s'" % [what, titles[index], seen[icons[index]]])
		else:
			seen[icons[index]] = titles[index]
	return problems
