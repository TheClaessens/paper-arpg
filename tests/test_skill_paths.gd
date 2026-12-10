extends GutTest
## Paths through a Skill's Forks (.scratch/skill-trees/spec.md): a Fork on the line is offered
## whatever was chosen before it; a Fork that follows a Branch is offered, and open, only while
## that Branch is chosen. Choosing another Branch, or none, lets go of the Branches of the Forks
## that follow it, all the way down, with their own Modifiers and Synergies. Fireball has the Forks
## every Skill will get.

const PlayerScene := preload("res://characters/player/player.tscn")

var player: Player
var fireball: Skill
var wide_swings: Branch
var the_ball_pierces: Branch
var lance_of_fire: Branch
var scorching_swings: Branch
var volley: Branch


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against
	fireball = player.get_node("Skills/Fireball")
	wide_swings = fireball.forks[0].branches[0]
	the_ball_pierces = fireball.forks[0].branches[1]
	scorching_swings = fireball.forks[1].branches[0]
	lance_of_fire = fireball.forks[2].branches[0]
	volley = fireball.forks[4].branches[0]


## Raises Fireball to `skill_level` with points granted for it.
func _raise_fireball_to(skill_level: int) -> void:
	player.build.points += skill_level - fireball.skill_level
	while fireball.skill_level < skill_level:
		assert_eq(player.build.raise_skill_level(fireball).refusal, "")


## A Skill three Forks deep, each following the first Branch of the one before, at Skill levels
## 1 to 3, and raised to 3.
func _three_deep() -> Skill:
	var skill: Skill = autofree(Skill.new())
	var forks: Array[Fork] = []
	for index in 3:
		var fork := Fork.new()
		fork.skill_level = index + 1
		fork.after = forks[index - 1].branches[0] if index > 0 else null
		fork.branches = [Branch.new(), Branch.new()]
		forks.append(fork)
	skill.forks = forks
	skill.skill_level = 3
	return skill


func test_fireballs_highest_skill_level_is_its_highest_forks() -> void:
	assert_eq(fireball.highest_skill_level(), 4)


func test_a_fork_that_follows_a_branch_opens_only_while_it_is_chosen() -> void:
	_raise_fireball_to(3)
	assert_false(fireball.is_open(2), "Skill level 3 is reached, but The ball pierces isn't chosen")
	player.build.choose_branch(fireball, 2, lance_of_fire)
	assert_null(fireball.chosen[2], "refused")
	player.build.choose_branch(fireball, 0, the_ball_pierces)
	assert_true(fireball.is_open(2))
	assert_false(fireball.is_open(1), "the Fork after Wide swings stays closed")
	player.build.choose_branch(fireball, 2, lance_of_fire)
	assert_eq(fireball.chosen[2], lance_of_fire, "accepted")


func test_a_fork_that_follows_a_branch_waits_for_its_skill_level_too() -> void:
	_raise_fireball_to(2)
	player.build.choose_branch(fireball, 0, the_ball_pierces)
	assert_true(fireball.is_offered(2))
	assert_false(fireball.is_open(2), "it opens at Skill level 3")


func test_choosing_another_branch_lets_go_of_what_followed_it() -> void:
	_raise_fireball_to(4)
	player.build.choose_branch(fireball, 0, the_ball_pierces)
	player.build.choose_branch(fireball, 2, lance_of_fire)
	player.build.choose_branch(fireball, 4, volley)
	var let_go := player.build.choose_branch(fireball, 0, wide_swings).let_go
	assert_eq(fireball.chosen, [wide_swings, null, null, null, volley] as Array[Branch], "a Fork on the line keeps its Branch")
	assert_eq(let_go, [lance_of_fire] as Array[Branch], "what it let go of, not what it replaced")


func test_letting_go_reaches_all_the_way_down() -> void:
	var skill := _three_deep()
	for fork in 3:
		skill.choose(fork, skill.forks[fork].branches[0])
	assert_eq(skill.chosen.count(null), 0, "three deep")
	skill.choose(0, null)
	assert_eq(skill.chosen, [null, null, null] as Array[Branch], "choosing none lets go too")
	for fork in 3:
		skill.choose(fork, skill.forks[fork].branches[0])
	skill.choose(1, skill.forks[1].branches[1])
	assert_eq(skill.chosen[0], skill.forks[0].branches[0], "above stays")
	assert_null(skill.chosen[2], "below goes")


func test_a_let_go_branch_no_longer_applies() -> void:
	_raise_fireball_to(3)
	player.skill_bar.set_skill(2, fireball)
	player.build.choose_branch(fireball, 0, wide_swings)
	player.build.choose_branch(fireball, 1, scorching_swings)
	assert_has(player.activation_modifiers(), scorching_swings.synergy, "its Synergy applies")
	player.build.choose_branch(fireball, 0, the_ball_pierces)
	assert_does_not_have(player.activation_modifiers(), scorching_swings.synergy, "let go, it doesn't")
	var range_alone := fireball.number(Skill.RANGE, [])
	player.build.choose_branch(fireball, 2, lance_of_fire)
	assert_eq(fireball.number(Skill.RANGE, []), range_alone * 2.0, "Lance of fire's own Modifier applies")
	player.build.choose_branch(fireball, 0, null)
	assert_eq(fireball.number(Skill.RANGE, []), range_alone, "let go, it doesn't")


func test_lowering_closes_a_fork_that_follows_a_branch() -> void:
	_raise_fireball_to(3)
	player.build.choose_branch(fireball, 0, the_ball_pierces)
	player.build.choose_branch(fireball, 2, lance_of_fire)
	var lowered := player.build.lower_skill_level(fireball)
	assert_eq(lowered.let_go, [lance_of_fire] as Array[Branch])
	assert_eq(fireball.chosen, [the_ball_pierces, null, null, null, null] as Array[Branch])


func test_the_console_reaches_every_fork() -> void:
	player.build.points = 3
	Console.execute("raise fireball")
	Console.execute("raise fireball")
	assert_eq(Console.execute("branch fireball 3 1"), "This Fork follows Placeholder: the ball pierces: choose Placeholder: the ball pierces first")
	Console.execute("branch fireball 1 2")
	assert_eq(Console.execute("branch fireball 3 1"), "branch Fireball 3: Placeholder: lance of fire")
	assert_eq(Console.execute("branch fireball 1 1"), "branch Fireball 1: Placeholder: wide swings. Cleared Placeholder: lance of fire")
	assert_eq(Console.execute("branch fireball 5 1"), "This Fork opens at Skill level 4")
