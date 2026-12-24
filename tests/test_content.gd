extends GutTest
## Content: every Skill in every scene, every Skill tree file and every Modifier file is well
## made: it names only Skill tags and numbers that exist, has a Cooldown above 0 and no empty
## effect, has what its script needs (rule 8), and TagPass.IMPLIED_TAGS is sound (see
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
				if skill.super_carrot: # checked as any Modifier file
					modifiers[skill.super_carrot.resource_path] = skill.super_carrot
				for problem in _skill_problems(skill, root is Player):
					var place := "" if skill == root else " › %s" % root.get_path_to(skill)
					problems.append("%s%s: %s" % [path, place, problem])
			root.free()
		elif resource is SkillTree:
			for problem in _tree_problems((resource as SkillTree).nodes):
				problems.append("%s: %s" % [path, problem])
			for modifier in _node_modifiers((resource as SkillTree).nodes): # checked as any Modifier file
				modifiers[modifier.resource_path] = modifier
		elif resource is Modifier:
			modifiers[path] = resource as Modifier
		elif resource is Stamp:
			for problem in _stamp_problems(resource as Stamp, path):
				problems.append("%s: %s" % [path, problem])
			if (resource as Stamp).modifier: # checked as any Modifier file
				modifiers[path] = (resource as Stamp).modifier
	for path in modifiers:
		for problem in _modifier_problems(modifiers[path], numbers):
			problems.append("%s: %s" % [path, problem])
	for problem in _implied_problems(TagPass.IMPLIED_TAGS):
		problems.append("TagPass.IMPLIED_TAGS: %s" % problem)
	assert_gt(skills_found, 0, "found no Skill in any scene")
	assert_gt(modifiers.size(), 0, "found no Modifier file")
	assert_true(problems.is_empty(), "; ".join(problems))


## What is wrong with `stamp`, the file at `path`.
static func _stamp_problems(stamp: Stamp, path: String) -> Array[String]:
	var problems: Array[String] = []
	if path != "%s%s.tres" % [Stamp.FOLDER, stamp.word()]:
		problems.append("its kind and grade aren't its file's name")
	if stamp.kind not in Stamp.KINDS:
		problems.append("its kind isn't one of Stamp.KINDS")
	if stamp.title.is_empty() or stamp.line.is_empty() or stamp.texture == null:
		problems.append("lacks a title, a line or a picture")
	if stamp.modifier == null and stamp.health <= 0.0 and stamp.heals_on_kill <= 0.0:
		problems.append("does nothing")
	return problems


func test_every_kind_of_stamp_has_every_grade() -> void:
	for kind in Stamp.KINDS:
		for grade in range(1, Stamp.HIGHEST_GRADE + 1):
			assert_not_null(Stamp.named(kind, grade), "%s %d" % [kind, grade])
		assert_null(Stamp.named(kind, Stamp.HIGHEST_GRADE).next())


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
	broken.tree = SkillTree.new() # written into its scene, not a file
	var problems := _skill_problems(broken)
	assert_eq(problems.size(), 4, str(problems))
	_assert_says(problems, "its Skill tree is not a file of its own")
	_assert_says(problems, "tag 'Projectiles' is not a Skill tag")
	_assert_says(problems, "tag 'Elemental' is implied by another tag")
	_assert_says(problems, "Cooldown is 0")
	var players := _skill_problems(broken, true)
	assert_eq(players.size(), 5, str(players))
	_assert_says(players, "has no Skill colour: the Theme's SkillColour has no ''")
	broken.free()
	var ballless: Throw = autofree(Throw.new())
	ballless.cooldown = 1.0
	_assert_says(_skill_problems(ballless), "throws a projectile but has no ball scene")
	var fine := Skill.new()
	fine.tags = [SkillTag.SPELL]
	fine.cooldown = 1.0
	assert_eq(_skill_problems(fine), [] as Array[String])
	fine.scene_file_path = "res://skills/fireball/fireball.tscn"
	fine.tree = load("res://skills/fireball/fireball_tree.tres") as SkillTree
	assert_eq(_skill_problems(fine), [] as Array[String], "a tree in a file of its own")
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
		_tag_change(TagChange.Kind.ADD, SkillTag.MELEE, SkillTag.FIRE),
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
		_trigger(Trigger.When.KILL, false, null),
		null,
	]
	bad_triggers.triggers[3].leaves = PackedScene.new()
	var for_a_while := Modifier.new()
	for_a_while.lasts = 1.0
	bad_triggers.triggers.append(_trigger(Trigger.When.POP_UP, true, for_a_while))
	var trigger_problems := _modifier_problems(bad_triggers, [])
	assert_eq(trigger_problems.size(), 6, str(trigger_problems))
	_assert_says(trigger_problems, "gives a Timed Modifier that lasts 0.0 s")
	_assert_says(trigger_problems, "has a Trigger that does nothing")
	_assert_says(trigger_problems, "bursts at an activation")
	_assert_says(trigger_problems, "leaves something, but not at its projectile's end")
	_assert_says(trigger_problems, "something else than bursting where Burrow pops up")
	_assert_says(trigger_problems, "has an empty Trigger")
	# A Spell filter halving Cooldown, adding Melee and replacing Fire with Movement.
	var fine := Modifier.new()
	fine.filter = [SkillTag.SPELL]
	var halve := _number_change(Skill.COOLDOWN)
	halve.kind = NumberChange.Kind.MORE
	halve.amount = -50.0
	fine.number_changes = [halve]
	fine.tag_changes = [
		_tag_change(TagChange.Kind.ADD, SkillTag.MELEE),
		_tag_change(TagChange.Kind.REPLACE, SkillTag.FIRE, SkillTag.MOVEMENT),
	]
	var lasting := Modifier.new()
	lasting.lasts = 2.0
	fine.triggers = [_trigger(Trigger.When.KILL, true, lasting), _trigger(Trigger.When.ACTIVATION, false, lasting)]
	assert_eq(_modifier_problems(fine, [Skill.COOLDOWN]), [] as Array[String])


func test_a_broken_tree_gives_a_problem_for_each_fault() -> void:
	var root := _node(null, 1)
	root.highest_rank = 2 # its second point adds nothing
	var lonely := _node(null, 1)
	lonely.connections = []
	var socket := _node(root, 3) # root never holds 3
	socket.is_socket = true
	socket.highest_rank = 2
	socket.modifiers = [] # a Socket's other fault, an effect, is checked on its own below
	var stranger := _node(_node(null, 1), 1) # from a Node outside the tree
	var loop_a := _node(null, 1)
	var loop_b := _node(loop_a, 1)
	loop_a.connections[0].from = loop_b # each opens the other, and nothing opens either
	var problems := _tree_problems([root, lonely, socket, stranger, loop_a, loop_b, null])
	assert_eq(problems.size(), 10, str(problems))
	_assert_says(problems, "Node 1's point 2 adds nothing")
	_assert_says(problems, "Node 2 has no Connection in")
	_assert_says(problems, "Node 2 can never be reached from the Skill")
	_assert_says(problems, "Node 4 can never be reached from the Skill")
	_assert_says(problems, "Node 3 is a Socket with a highest Rank of 2")
	_assert_says(problems, "Node 3's Connection needs 3 points in a Node whose highest Rank is 2")
	_assert_says(problems, "Node 4's Connection comes from a Node outside the tree")
	_assert_says(problems, "Node 5 can never be reached from the Skill")
	_assert_says(problems, "Node 6 can never be reached from the Skill")
	_assert_says(problems, "Node 7 is empty")
	var first := _node(null, 1)
	var fine_socket := _node(first, 1)
	fine_socket.is_socket = true
	fine_socket.modifiers = []
	var fine: Array[TreeNode] = [first, fine_socket, _node(fine_socket, 1)]
	assert_eq(_tree_problems(fine), [] as Array[String])
	fine_socket.synergies = [Modifier.new()]
	_assert_says(_tree_problems(fine), "Node 2 is a Socket with an effect of its own")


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


## Each problem with `skill` as its scene sets it (rules 1–3, 8), one line each; `of_player`: it is one
## of the player's Skills, so it needs a Skill colour. Its Aim mode is test_player.gd's.
func _skill_problems(skill: Skill, of_player := false) -> Array[String]:
	var problems: Array[String] = []
	if skill is Throw and (skill as Throw).ball == null:
		problems.append("throws a projectile but has no ball scene")
	var named := StringName(skill.scene_file_path.get_file().get_basename()) # as Skill.colour() reads it
	if of_player and not ThemeDB.get_project_theme().has_color(named, &"SkillColour"):
		problems.append("has no Skill colour: the Theme's SkillColour has no '%s'" % named)
	for tag in skill.tags:
		var tag_problem := _tag_problem(tag)
		if tag_problem:
			problems.append("tag '%s' %s" % [tag, tag_problem])
	if skill.cooldown <= 0.0:
		problems.append("Cooldown is %s, it needs one above 0" % skill.cooldown)
	if skill.tree and skill.tree.resource_path.get_extension() != "tres": # its file is checked on its own
		problems.append("its Skill tree is not a file of its own")
	return problems


## Each problem with the Nodes of a tree (.scratch/skill-tree-nodes/spec.md, rules 2 to 4 and 7): no Node
## is empty; each has a Connection in, from the Skill or a Node of the tree, asking no more points
## than that Node takes, and can be reached from the Skill; a Socket takes one point and adds
## nothing; any other Node's every point adds a Modifier, a Synergy or both; a Travel node's first point
## adds a Modifier, whose title the Skill page shows.
func _tree_problems(nodes: Array[TreeNode]) -> Array[String]:
	var problems: Array[String] = []
	for index in nodes.size():
		var node := nodes[index]
		var place := "Node %d" % (index + 1)
		if node == null:
			problems.append("%s is empty" % place)
			continue
		if node.connections.is_empty():
			problems.append("%s has no Connection in" % place)
		for connection in node.connections:
			if connection == null:
				problems.append("%s has an empty Connection" % place)
			elif connection.from and connection.from not in nodes:
				problems.append("%s's Connection comes from a Node outside the tree" % place)
			elif connection.from and connection.points > connection.from.highest_rank:
				problems.append("%s's Connection needs %d points in a Node whose highest Rank is %d" % [place, connection.points, connection.from.highest_rank])
		if node.is_travel and (node.is_socket or node.modifiers.is_empty() or node.modifiers[0] == null):
			problems.append("%s is a Travel node without a bonus of its own to show" % place)
		if node.is_socket:
			if node.highest_rank != 1:
				problems.append("%s is a Socket with a highest Rank of %d, it needs 1" % [place, node.highest_rank])
			if not (node.modifiers + node.synergies).filter(func(effect: Modifier) -> bool: return effect != null).is_empty():
				problems.append("%s is a Socket with an effect of its own" % place)
			continue
		for point in node.highest_rank:
			var own := node.modifiers[point] if point < node.modifiers.size() else null
			var synergy := node.synergies[point] if point < node.synergies.size() else null
			if own == null and synergy == null:
				problems.append("%s's point %d adds nothing" % [place, point + 1])
	var reached := SkillTree.new(nodes).led_to(null) # the Nodes a path of Connections reaches from the Skill
	for index in nodes.size():
		if nodes[index] and nodes[index] not in reached:
			problems.append("Node %d can never be reached from the Skill" % (index + 1))
	return problems


## Every Modifier and Synergy the points of `nodes` add.
func _node_modifiers(nodes: Array[TreeNode]) -> Array[Modifier]:
	var found: Array[Modifier] = []
	for node in nodes:
		for modifier in node.modifiers + node.synergies if node else []:
			if modifier:
				found.append(modifier)
	return found


## Each problem with `modifier`, where `numbers` holds every number some Skill has (rules 1, 4),
## and each Trigger that is empty, does nothing, bursts at an activation (which has no Hit),
## leaves something anywhere but at its projectile's end, does anything but burst where Burrow pops up, or
## gives a Timed Modifier that doesn't last above 0 s.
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
		elif not trigger.burst and trigger.give == null and trigger.leaves == null:
			problems.append("has a Trigger that does nothing")
		else:
			if trigger.burst and trigger.when == Trigger.When.ACTIVATION:
				problems.append("has a Trigger that bursts at an activation, which has no Hit to burst")
			if trigger.leaves and trigger.when != Trigger.When.END:
				problems.append("has a Trigger that leaves something, but not at its projectile's end")
			if trigger.when == Trigger.When.POP_UP and (not trigger.burst or trigger.give):
				problems.append("has a Trigger that does something else than bursting where Burrow pops up")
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


## A Node with one Connection in, from `from` (null: the Skill) needing `points`, and one point
## whose Modifier has no filter: well made.
func _node(from: TreeNode, points: int) -> TreeNode:
	var node := TreeNode.new()
	var connection := Connection.new()
	connection.from = from
	connection.points = points
	node.connections = [connection]
	node.modifiers = [Modifier.new()]
	return node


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
