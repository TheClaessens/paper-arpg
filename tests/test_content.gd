extends GutTest
## Content: every Skill in every scene and every Modifier file is well made: it names only Skill
## tags and numbers that exist, has a Cooldown above 0 and no empty effect, has what its script needs
## (a ball, a lasting cry, a Skill colour for the player's), and TagPass.IMPLIED_TAGS is sound (see
## .scratch/content-checks/spec.md). The walk is the check's: the same function, LoadAll.find_files,
## with its own extensions, so a new folder is covered the day it exists. The
## problem functions are checked on hand-made broken Skills, Modifiers and a table, so they can't
## quietly stop reporting.

const LoadAll := preload("res://tools/load_all.gd")


func test_every_skill_and_modifier_file_is_well_made() -> void:
	var problems: Array[String] = []
	var numbers: Array[StringName] = [] # every number some Skill in some scene has
	var modifiers: Dictionary[String, Modifier] = {} # by path
	var skills_found := 0
	for path in LoadAll.find_files("res://", ["tscn", "tres"]):
		var resource := load(path)
		if resource == null:
			problems.append("%s: doesn't load" % path)
		elif resource is PackedScene:
			var root := (resource as PackedScene).instantiate()
			if root == null:
				problems.append("%s: doesn't instantiate" % path)
				continue
			for skill in _skills_in(root):
				skills_found += 1
				for number: StringName in skill.numbers().keys():
					if number not in numbers:
						numbers.append(number)
				for problem in _skill_problems(skill, root is Player):
					var place := "" if skill == root else " › %s" % root.get_path_to(skill)
					problems.append("%s%s: %s" % [path, place, problem])
				for modifier in _branch_modifiers(skill): # checked as any Modifier file (rule 14)
					modifiers[modifier.resource_path] = modifier
			root.free()
		elif resource is Modifier:
			modifiers[path] = resource as Modifier
	for path in modifiers:
		for problem in _modifier_problems(modifiers[path], numbers):
			problems.append("%s: %s" % [path, problem])
	for problem in _implied_problems(TagPass.IMPLIED_TAGS):
		problems.append("TagPass.IMPLIED_TAGS: %s" % problem)
	assert_gt(skills_found, 0, "found no Skill in any scene")
	assert_gt(modifiers.size(), 0, "found no Modifier file")
	assert_true(problems.is_empty(), "; ".join(problems))


func test_a_skill_in_a_scene_is_found_below_the_root() -> void:
	var root := Node.new()
	var middle := Node.new()
	var skill := Skill.new()
	root.add_child(middle)
	middle.add_child(skill)
	assert_eq(_skills_in(root), [skill] as Array[Skill])
	root.free()


func test_a_broken_skill_gives_a_problem_for_each_fault() -> void:
	var broken := Skill.new()
	broken.tags = [&"Projectiles", SkillTag.ELEMENTAL]
	broken.cooldown = 0.0
	var problems := _skill_problems(broken)
	assert_eq(problems.size(), 3, str(problems))
	_assert_says(problems, "tag 'Projectiles' is not a Skill tag")
	_assert_says(problems, "tag 'Elemental' is implied by another tag")
	_assert_says(problems, "Cooldown is 0")
	var players := _skill_problems(broken, true)
	assert_eq(players.size(), 4, str(players))
	_assert_says(players, "has no Skill colour: the Theme's SkillColour has no ''")
	broken.free()
	var ballless: Throw = autofree(Throw.new())
	ballless.cooldown = 1.0
	assert_eq(_skill_problems(ballless), ["has no ball to throw"] as Array[String])
	var silent: WarCry = autofree(WarCry.new())
	silent.cooldown = 1.0
	assert_eq(_skill_problems(silent), ["gives nothing"] as Array[String])
	silent.gives = Modifier.new()
	assert_eq(_skill_problems(silent), ["gives a Timed Modifier that lasts 0.0 s, it needs above 0"] as Array[String])
	var fine := Skill.new()
	fine.tags = [SkillTag.SPELL]
	fine.cooldown = 1.0
	assert_eq(_skill_problems(fine), [] as Array[String])
	fine.scene_file_path = "res://skills/fireball/fireball.tscn"
	assert_eq(_skill_problems(fine, true), [] as Array[String])
	fine.free()


func test_a_broken_modifier_gives_a_problem_for_each_fault() -> void:
	var broken := Modifier.new()
	broken.filter = [&"Projectiles"]
	broken.number_changes = [_number_change(&"Cooldwon"), null]
	broken.tag_changes = [
		_tag_change(TagChange.Kind.ADD, &"Peirce"),
		_tag_change(TagChange.Kind.ADD, SkillTag.ELEMENTAL),
		_tag_change(TagChange.Kind.REPLACE, SkillTag.FIRE),
		_tag_change(TagChange.Kind.REPLACE, SkillTag.FIRE, SkillTag.ELEMENTAL),
		_tag_change(TagChange.Kind.ADD, SkillTag.PIERCE, SkillTag.FIRE),
		null,
	]
	var problems := _modifier_problems(broken, [Skill.COOLDOWN])
	assert_eq(problems.size(), 9, str(problems))
	_assert_says(problems, "filter tag 'Projectiles' is not a Skill tag")
	_assert_says(problems, "changes number 'Cooldwon', which no Skill has")
	_assert_says(problems, "has an empty effect")
	_assert_says(problems, "tag change on 'Peirce' is not a Skill tag")
	_assert_says(problems, "tag change on 'Elemental' is implied by another tag")
	_assert_says(problems, "replaces Fire with nothing")
	_assert_says(problems, "the into 'Elemental' is implied by another tag")
	_assert_says(problems, "has an into (Fire) without replacing")
	var bad_triggers := Modifier.new()
	bad_triggers.triggers = [
		_trigger(Trigger.When.KILL, false, Modifier.new()),
		_trigger(Trigger.When.END, false, null),
		_trigger(Trigger.When.ACTIVATION, true, null),
		null,
	]
	var trigger_problems := _modifier_problems(bad_triggers, [])
	assert_eq(trigger_problems.size(), 4, str(trigger_problems))
	_assert_says(trigger_problems, "gives a Timed Modifier that lasts 0.0 s")
	_assert_says(trigger_problems, "has a Trigger that does nothing")
	_assert_says(trigger_problems, "bursts at an activation")
	_assert_says(trigger_problems, "has an empty Trigger")
	# A Spell filter halving Cooldown, adding Melee and replacing Fire with Pierce.
	var fine := Modifier.new()
	fine.filter = [SkillTag.SPELL]
	var halve := _number_change(Skill.COOLDOWN)
	halve.kind = NumberChange.Kind.MORE
	halve.amount = -50.0
	fine.number_changes = [halve]
	fine.tag_changes = [
		_tag_change(TagChange.Kind.ADD, SkillTag.MELEE),
		_tag_change(TagChange.Kind.REPLACE, SkillTag.FIRE, SkillTag.PIERCE),
	]
	var lasting := Modifier.new()
	lasting.lasts = 2.0
	fine.triggers = [_trigger(Trigger.When.KILL, true, lasting), _trigger(Trigger.When.ACTIVATION, false, lasting)]
	assert_eq(_modifier_problems(fine, [Skill.COOLDOWN]), [] as Array[String])


func test_a_broken_fork_gives_a_problem_for_each_fault() -> void:
	var neither := Branch.new()
	var filtered := Branch.new()
	filtered.modifier = Modifier.new()
	filtered.modifier.filter = [SkillTag.SPELL]
	var fork := Fork.new()
	fork.skill_level = 0
	fork.branches = [neither, filtered]
	var lonely := Fork.new()
	lonely.branches = [_fine_branch()]
	var problems := _fork_problems(fork, 1)
	problems.append_array(_fork_problems(lonely, 2))
	assert_eq(problems.size(), 4, str(problems))
	_assert_says(problems, "Fork 1 opens at Skill level 0")
	_assert_says(problems, "Fork 1 › Branch 1 has neither an own Modifier nor a Synergy")
	_assert_says(problems, "Fork 1 › Branch 2's own Modifier has a filter")
	_assert_says(problems, "Fork 2 has 1 Branch")
	var fine := Fork.new()
	fine.branches = [_fine_branch(), _fine_branch()]
	assert_eq(_fork_problems(fine, 1), [] as Array[String])


func test_broken_paths_give_a_problem_for_each_fault() -> void:
	var line := _fork(2, null)
	var follows_first := _fork(3, line.branches[0]) # nothing follows line.branches[1] at 3
	var also_at_3 := _fork(3, null)
	also_at_3.branches[1] = line.branches[1] # offered twice; and two Forks at 3 after the first
	var too_low := _fork(2, follows_first.branches[0])
	var skill: Skill = autofree(Skill.new())
	skill.forks = [line, follows_first, also_at_3, too_low]
	var problems := _path_problems(skill)
	_assert_says(problems, "Fork 4 follows 'a', a Branch of no earlier Fork at a lower Skill level")
	_assert_says(problems, "Fork 3 offers 'b', which Fork 1 offers too")
	_assert_says(problems, "Skill level 3 offers 2 Forks after 'a'")
	var fine: Skill = autofree(Skill.new())
	var first := _fork(2, null)
	fine.forks = [first, _fork(3, first.branches[0]), _fork(3, first.branches[1]), _fork(4, null)]
	assert_eq(_path_problems(fine), [] as Array[String])
	skill.forks = [first, _fork(3, first.branches[0])]
	_assert_says(_path_problems(skill), "Skill level 3 offers 0 Forks after 'b'")


func test_an_implied_tag_that_implies_more_gives_a_problem() -> void:
	var table: Dictionary[StringName, Array] = {
		SkillTag.FIRE: [SkillTag.ELEMENTAL],
		SkillTag.ELEMENTAL: [SkillTag.SPELL],
	}
	var problems := _implied_problems(table)
	assert_eq(problems.size(), 1, str(problems))
	_assert_says(problems, "Elemental is implied by another tag and implies more")
	assert_eq(_implied_problems(TagPass.IMPLIED_TAGS), [] as Array[String])


func _assert_says(problems: Array[String], wording: String) -> void:
	var said := problems.any(func(line: String) -> bool: return line.contains(wording))
	assert_true(said, "no problem says '%s' in %s" % [wording, problems])


## Each problem with `skill` as its scene sets it (rules 1–3), one line each: also a ball Skill with
## no ball, a War cry that gives nothing that lasts, and, for one of the player's Skills
## (`of_player`), no Skill colour. Its Aim mode is test_player.gd's.
func _skill_problems(skill: Skill, of_player := false) -> Array[String]:
	var problems: Array[String] = []
	if skill is Throw and (skill as Throw).ball == null:
		problems.append("has no ball to throw")
	if skill is WarCry:
		var gives := (skill as WarCry).gives
		if gives == null:
			problems.append("gives nothing")
		elif gives.lasts <= 0.0:
			problems.append("gives a Timed Modifier that lasts %s s, it needs above 0" % gives.lasts)
	var named := StringName(skill.scene_file_path.get_file().get_basename()) # as Skill.colour() reads it
	if of_player and not ThemeDB.get_project_theme().has_color(named, &"SkillColour"):
		problems.append("has no Skill colour: the Theme's SkillColour has no '%s'" % named)
	for tag in skill.tags:
		var tag_problem := _tag_problem(tag)
		if tag_problem:
			problems.append("tag '%s' %s" % [tag, tag_problem])
	if skill.cooldown <= 0.0:
		problems.append("Cooldown is %s, it needs one above 0" % skill.cooldown)
	for index in skill.forks.size():
		problems.append_array(_fork_problems(skill.forks[index], index + 1))
	if null not in skill.forks: # an empty Fork has its own problem, and no paths to walk
		problems.append_array(_path_problems(skill))
	return problems


## Each problem with the paths through `skill`'s Forks (.scratch/skill-trees/spec.md, rule 4): a Fork
## follows a Branch of an earlier Fork that opens at a lower Skill level, no Branch is offered
## twice, and along every path each Skill level from the first Fork's to the highest offers exactly
## one Fork.
func _path_problems(skill: Skill) -> Array[String]:
	var problems: Array[String] = []
	var offered: Dictionary[Branch, int] = {} # each Branch, by the Fork that offers it first
	var lowest := skill.highest_skill_level()
	for index in skill.forks.size():
		var fork := skill.forks[index]
		lowest = mini(lowest, fork.skill_level)
		var after := fork.after
		if after and (after not in offered or skill.forks[offered[after]].skill_level >= fork.skill_level):
			problems.append("Fork %d follows '%s', a Branch of no earlier Fork at a lower Skill level" % [index + 1, after.title])
		for branch in fork.branches:
			if branch in offered:
				problems.append("Fork %d offers '%s', which Fork %d offers too" % [index + 1, branch.title, offered[branch] + 1])
			elif branch:
				offered[branch] = index
	if not skill.forks.is_empty():
		_walk(skill, [], lowest, problems)
	return problems


## Walks every path through `skill`'s Forks from Skill level `level`, having chosen `chosen`: adds to
## `problems`, once each, every Skill level that offers no Fork or more than one on some path.
func _walk(skill: Skill, chosen: Array[Branch], level: int, problems: Array[String]) -> void:
	if level > skill.highest_skill_level():
		return
	var at: Array[Fork] = []
	for fork in skill.forks:
		if fork.skill_level == level and (fork.after == null or fork.after in chosen):
			at.append(fork)
	if at.size() != 1:
		var path: Array[String] = []
		for branch in chosen:
			path.append("'%s'" % branch.title)
		var said := "Skill level %d offers %d Forks after %s" % [level, at.size(), ", ".join(path) if path else "nothing"]
		if said not in problems:
			problems.append(said)
	if at.is_empty():
		_walk(skill, chosen, level + 1, problems)
	for branch in at[0].branches if at else []: # past two Forks, the first one's paths go on
		var further: Array[Branch] = []
		further.assign(chosen) # a copy
		further.append(branch)
		_walk(skill, further, level + 1, problems)


## Each problem with `fork`, the Skill's Fork number `number` (spec rule 14): it opens at a Skill
## level of 1 or more and has two or more Branches, each made of an own Modifier with no filter, a
## Synergy, or both.
func _fork_problems(fork: Fork, number: int) -> Array[String]:
	if fork == null:
		return ["Fork %d is empty" % number]
	var problems: Array[String] = []
	if fork.skill_level < 1:
		problems.append("Fork %d opens at Skill level %d, it needs 1 or more" % [number, fork.skill_level])
	if fork.branches.size() < 2:
		problems.append("Fork %d has %d Branch, it needs two or more" % [number, fork.branches.size()])
	for index in fork.branches.size():
		var branch := fork.branches[index]
		var place := "Fork %d › Branch %d" % [number, index + 1]
		if branch == null:
			problems.append("%s is empty" % place)
		elif branch.modifier == null and branch.synergy == null:
			problems.append("%s has neither an own Modifier nor a Synergy" % place)
		elif branch.modifier and not branch.modifier.filter.is_empty():
			problems.append("%s's own Modifier has a filter: it always applies to its Skill" % place)
	return problems


## Every own Modifier and Synergy of `skill`'s Branches.
func _branch_modifiers(skill: Skill) -> Array[Modifier]:
	var found: Array[Modifier] = []
	for fork in skill.forks:
		for branch in fork.branches if fork else []:
			for modifier: Modifier in [branch.modifier, branch.synergy] if branch else []:
				if modifier:
					found.append(modifier)
	return found


## Each problem with `modifier`, where `numbers` holds every number some Skill has (rules 1, 4),
## and each Trigger that is empty, does nothing, bursts at an activation (which has no Hit) or gives
## a Timed Modifier that doesn't last above 0 s.
func _modifier_problems(modifier: Modifier, numbers: Array[StringName]) -> Array[String]:
	var problems: Array[String] = []
	for tag in modifier.filter:
		if tag not in SkillTag.ALL:
			problems.append("filter tag '%s' is not a Skill tag" % tag)
	for change in modifier.number_changes:
		if change == null:
			problems.append("has an empty effect")
		elif change.number not in numbers:
			problems.append("changes number '%s', which no Skill has" % change.number)
	for change in modifier.tag_changes:
		if change == null:
			problems.append("has an empty effect")
			continue
		var tag_problem := _tag_problem(change.tag)
		if tag_problem:
			problems.append("tag change on '%s' %s" % [change.tag, tag_problem])
		if change.kind == TagChange.Kind.REPLACE:
			var into_problem := _tag_problem(change.into)
			if change.into.is_empty():
				problems.append("replaces %s with nothing" % change.tag)
			elif into_problem:
				problems.append("replaces %s; the into '%s' %s" % [change.tag, change.into, into_problem])
		elif not change.into.is_empty():
			problems.append("has an into (%s) without replacing" % change.into)
	for trigger in modifier.triggers:
		if trigger == null:
			problems.append("has an empty Trigger")
		elif not trigger.burst and trigger.give == null:
			problems.append("has a Trigger that does nothing")
		else:
			if trigger.burst and trigger.when == Trigger.When.ACTIVATION:
				problems.append("has a Trigger that bursts at an activation, which has no Hit to burst")
			if trigger.give and trigger.give.lasts <= 0.0:
				problems.append("has a Trigger that gives a Timed Modifier that lasts %s s, it needs above 0" % trigger.give.lasts)
	return problems


## Each tag in `table` that is implied and implies more (rule 5).
func _implied_problems(table: Dictionary[StringName, Array]) -> Array[String]:
	var problems: Array[String] = []
	for tag: StringName in table:
		if _is_implied(tag, table):
			problems.append("%s is implied by another tag and implies more, which would be dropped" % tag)
	return problems


## Every node of `node`'s tree, `node` included, that is a Skill.
func _skills_in(node: Node) -> Array[Skill]:
	var found: Array[Skill] = []
	if node is Skill:
		found.append(node as Skill)
	for child in node.get_children():
		found.append_array(_skills_in(child))
	return found


## Whether any tag in `table` implies `tag`, as TagPass reads it.
func _is_implied(tag: StringName, table: Dictionary[StringName, Array] = TagPass.IMPLIED_TAGS) -> bool:
	for implied: Array in table.values():
		if tag in implied:
			return true
	return false


## What is wrong with `tag` as a tag a Skill lists or a tag change names, or empty: not declared,
## or implied.
func _tag_problem(tag: StringName) -> String:
	if tag not in SkillTag.ALL:
		return "is not a Skill tag"
	if _is_implied(tag):
		return "is implied by another tag"
	return ""


## A Fork for a paths test, opening at `skill_level` and following `after` (null: on the line), with
## two new Branches titled "a" and "b".
func _fork(skill_level: int, after: Branch) -> Fork:
	var fork := Fork.new()
	fork.skill_level = skill_level
	fork.after = after
	for title: String in ["a", "b"]:
		var branch := _fine_branch()
		branch.title = title
		fork.branches.append(branch)
	return fork


## A Branch made of a Synergy alone, which is well made.
func _fine_branch() -> Branch:
	var branch := Branch.new()
	branch.synergy = Modifier.new()
	return branch


func _trigger(when: Trigger.When, burst: bool, give: Modifier) -> Trigger:
	var trigger := Trigger.new()
	trigger.when = when
	trigger.burst = burst
	trigger.give = give
	return trigger


func _number_change(number: StringName) -> NumberChange:
	var change := NumberChange.new()
	change.number = number
	return change


func _tag_change(kind: TagChange.Kind, tag: StringName, into: StringName = &"") -> TagChange:
	var change := TagChange.new()
	change.kind = kind
	change.tag = tag
	change.into = into
	return change
