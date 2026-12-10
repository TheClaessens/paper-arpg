extends GutTest
## Where everything on the Skill page's line stands, asked of SkillPageLine with no menu: the path
## taken is lit as far as it reaches and never into a path not taken, and paths that stay apart
## meet before the next mark on the line, or end apart.

# Assertions compare Variant arrays.
@warning_ignore_start("unsafe_call_argument")

const PlayerScene := preload("res://characters/player/player.tscn")
## The room the Skill page gives the line at the game's size, 1152 × 648: its content's width, and
## how far down the Forks that follow a Branch may stand, the content's 600 less the read-out line's
## 52 and TREE_CLEAR.
const WIDTH := 1104.0
const BOTTOM := 600.0 - 52.0 - SkillPage.TREE_CLEAR

var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on


## The line of the player's Skill `skill`, as it stands, in the game's room.
func _line(skill: String) -> SkillPageLine:
	return SkillPageLine.new(player.get_node("Skills/" + skill) as Skill, WIDTH, BOTTOM)


## Where Fork `fork`'s mark stands on `line` of `skill`: the Forks' ticks come last, in Fork order.
func _tick(line: SkillPageLine, skill: String, fork: int) -> Vector2:
	var forks := (player.get_node("Skills/" + skill) as Skill).forks.size()
	return line.ticks[line.ticks.size() - forks + fork].at


## Where the Branch titled `title` stands on `line`.
func _spot(line: SkillPageLine, title: String) -> Vector2:
	for spot in line.branches:
		if spot.branch.title == title:
			return spot.at
	return Vector2.INF


func test_the_path_taken_is_lit_as_far_as_it_reaches_and_never_into_a_path_not_taken() -> void:
	var fireball: Skill = player.get_node("Skills/Fireball")
	fireball.skill_level = 3
	fireball.choose(0, fireball.forks[0].branches[0]) # Wide swings
	var line := _line("Fireball")
	assert_eq(_lit_ends(line).back(), _tick(line, "Fireball", 1), "lit to the mark of the open Fork that follows Wide swings")
	fireball.choose(1, fireball.forks[1].branches[0])
	line = _line("Fireball")
	assert_eq(_lit_ends(line).back(), _spot(line, "Placeholder: scorching swings"), "and into its taken Branch")
	fireball.skill_level = 4
	fireball.choose(4, fireball.forks[4].branches[1])
	line = _line("Fireball")
	assert_eq(_lit_ends(line).back(), _spot(line, "Placeholder: meteor"), "through the paths' meeting to Meteor")
	for end in _lit_ends(line):
		var near_dim := false
		for spot in line.branches:
			if spot.fork in [2, 3]: # the Forks that follow the Branches not taken, drawn small
				var across := Vector2.ONE * SkillPageButton.SMALL_BRANCH
				near_dim = near_dim or Rect2(spot.at - across / 2.0, across).has_point(end)
		assert_false(near_dim, "no lit stroke runs into a path not taken")


## Where each lit stretch of `line` ends, in the order drawn.
func _lit_ends(line: SkillPageLine) -> Array[Vector2]:
	var ends: Array[Vector2] = []
	for stretch in line.stretches:
		if stretch.stroke == SkillPageLine.Stroke.LIT:
			ends.append(stretch.points[stretch.points.size() - 1])
	return ends


func test_paths_that_stay_apart_meet_at_the_mark_on_the_line_and_paths_that_never_meet_end_apart() -> void:
	var line := _line("Fireball")
	assert_eq(line.ends.size(), 1, "Fireball's three paths meet before Skill level 4: one end")
	var join := _tick(line, "Fireball", 4) - Vector2(SkillPageLine.JOIN_GAP, 0.0)
	var meeting := 0
	for stretch in line.stretches:
		meeting += 1 if stretch.points[stretch.points.size() - 1] == join else 0
	assert_eq(meeting, 3, "each path runs into the one point before its mark")
	for skill: String in ["Shards", "Leap", "Raise"]:
		assert_eq(_line(skill).ends.size(), 2, "%s's two paths never meet: two ends" % skill)
	assert_eq(_line("Teleport").ends.size(), 1, "Teleport's three paths meet at its last Fork")
	var teleport: Skill = player.get_node("Skills/Teleport")
	_apart(teleport) # no Skill has three paths that never meet yet
	assert_eq(_line("Teleport").ends.size(), 3, "three paths, three ends")


## Gives `skill` paths that never meet, in place of its own: after each Branch of its first Fork, a
## Fork of two placeholder Branches at each of the next two Skill levels, with Fireball's Branch
## icons. As tests/test_skill_page.gd does.
func _apart(skill: Skill) -> void:
	var icons: Array[Texture2D] = []
	for fork in (player.get_node("Skills/Fireball") as Skill).forks:
		for branch in fork.branches:
			icons.append(branch.icon)
	var first := skill.forks[0]
	var forks: Array[Fork] = [first]
	for level: int in [first.skill_level + 1, first.skill_level + 2]:
		for after in first.branches:
			var fork := Fork.new()
			fork.skill_level = level
			fork.after = after
			for index in 2:
				var branch := Branch.new()
				branch.title = "%s, Skill level %d, %d" % [after.title, level, index + 1]
				branch.icon = icons[(forks.size() * 2 + index) % icons.size()]
				branch.modifier = after.modifier
				fork.branches.append(branch)
			forks.append(fork)
	skill.forks = forks
