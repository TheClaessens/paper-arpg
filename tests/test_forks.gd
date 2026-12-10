extends GutTest
## Forks and Branches (see GLOSSARY.md): a Skill's Forks open at Skill levels, bought with points.
## The player chooses one Branch in an open Fork, or none. A Branch's own Modifier changes only its
## Skill; its Synergy applies to every Skill of the Character while its Skill is slotted. A Branch
## change, or a lowered Skill level, puts Supports that stop fitting back in the collection.

const PlayerScene := preload("res://characters/player/player.tscn")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_RANGE := preload("res://skills/modifiers/placeholder_spell_range.tres")

var player: Player
var attack: Skill
var fireball: Skill
var teleport: Skill
var lance: Branch
var counts_as_a_spell: Branch
var wide_swings: Branch
var the_ball_pierces: Branch


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	attack = player.get_node("Skills/Attack")
	fireball = player.get_node("Skills/Fireball")
	teleport = player.get_node("Skills/Teleport")
	lance = attack.forks[0].branches[0]
	counts_as_a_spell = attack.forks[0].branches[1]
	wide_swings = fireball.forks[0].branches[0]
	the_ball_pierces = fireball.forks[0].branches[1]


## `skill`'s number called `name` as it stands now, with the list the player's activations are made with.
func _number(skill: Skill, name: StringName) -> float:
	return skill.number(name, player.activation_modifiers())


## Raises Fireball's Skill level by one with a point granted for it: from 1, it opens its first Fork.
func _raise_fireball() -> void:
	player.build.points += 1
	assert_eq(player.build.raise_skill_level(fireball).refusal, "")


## A Skill made for a test, with no tags of its own, 2 Sockets and one Fork that opens at
## `skill_level`, whose one Branch adds `adds` (a second Branch is there for the content rule).
func _skill_with_a_fork(skill_level: int, adds: StringName) -> Skill:
	var modifier := Modifier.new()
	var tag_change := TagChange.new()
	tag_change.tag = adds
	modifier.tag_changes = [tag_change]
	var branch := Branch.new()
	branch.modifier = modifier
	var fork := Fork.new()
	fork.skill_level = skill_level
	fork.branches = [branch, Branch.new()]
	var skill: Skill = autofree(Skill.new())
	skill.sockets = 2
	skill.forks = [fork]
	return skill


func test_a_closed_fork_refuses_a_branch() -> void:
	assert_false(fireball.is_open(0), "Fireball's Fork opens at Skill level 2")
	player.build.choose_branch(fireball, 0, wide_swings)
	assert_null(fireball.chosen[0], "refused")
	_raise_fireball()
	player.build.choose_branch(fireball, 0, wide_swings)
	assert_eq(fireball.chosen[0], wide_swings, "accepted once a point is spent")


func test_raising_a_skill_level_spends_a_point() -> void:
	for slot in SkillBar.SLOTS:
		assert_ne(player.skill_bar.skill_in(slot), fireball, "Fireball starts in no Skill slot")
	assert_eq(player.build.raise_skill_level(fireball).refusal, "No points left: each Character level gives one", "no point to spend")
	assert_eq(fireball.skill_level, 1)
	player.build.points = 1
	assert_eq(player.build.raise_skill_level(fireball).refusal, "", "Fireball sits in no Skill slot, and can still be raised")
	assert_eq(fireball.skill_level, 2)
	assert_eq(player.build.points, 0)


func test_raising_stops_at_the_highest_fork() -> void:
	player.build.points = 5
	for _step in 3: # to 4, where its highest Fork opens
		_raise_fireball()
	assert_eq(player.build.raise_skill_level(fireball).refusal, "Fireball is at its highest Skill level, 4", "its highest Fork opens at 4")
	for skill: Skill in [attack, teleport]: # their last Fork, where paths meet, opens at 3
		player.build.points += 2
		assert_eq(player.build.raise_skill_level(skill).refusal, "")
		assert_eq(player.build.raise_skill_level(skill).refusal, "")
		assert_eq(player.build.raise_skill_level(skill).refusal, "%s is at its highest Skill level, 3" % skill.title, "%s's last Fork opens at 3" % skill.title)
	assert_eq([fireball.skill_level, attack.skill_level, teleport.skill_level], [4, 3, 3])
	assert_eq(player.build.points, 5, "no point spent on a Skill level that opens nothing")
	var skill := _skill_with_a_fork(3, SkillTag.SPELL)
	assert_eq(skill.highest_skill_level(), 3, "the highest moves with the data")
	assert_eq(player.build.raise_skill_level(skill).refusal, "")
	assert_eq(player.build.raise_skill_level(skill).refusal, "")
	assert_eq(player.build.raise_skill_level(skill).refusal, "%s is at its highest Skill level, 3" % skill.title)
	assert_eq(skill.skill_level, 3)


func test_lowering_a_skill_level_gives_its_point_back() -> void:
	_raise_fireball()
	assert_eq(player.build.points, 0)
	assert_eq(player.build.lower_skill_level(fireball).refusal, "")
	assert_eq(fireball.skill_level, 1)
	assert_eq(player.build.points, 1, "the point is back")
	assert_eq(player.build.lower_skill_level(fireball).refusal, "Fireball is at Skill level 1, the lowest", "refused at Skill level 1")
	assert_eq(fireball.skill_level, 1)
	assert_eq(player.build.points, 1)


func test_lowering_below_a_fork_clears_its_branch() -> void:
	_raise_fireball()
	player.build.choose_branch(fireball, 0, wide_swings)
	player.skill_bar.set_skill(2, fireball)
	assert_eq(_number(attack, Attack.SWEEP), 240.0)
	var lowered := player.build.lower_skill_level(fireball)
	assert_false(fireball.is_open(0), "the Fork is closed")
	assert_null(fireball.chosen[0], "and its Branch cleared")
	assert_eq(lowered.let_go, [wide_swings] as Array[Branch], "which it reports")
	assert_eq(_number(attack, Attack.SWEEP), 120.0, "the Synergy went with it")


func test_lowering_below_a_fork_returns_supports_that_stop_fitting() -> void:
	var skill := _skill_with_a_fork(2, SkillTag.SPELL)
	player.build.points = 1
	player.build.raise_skill_level(skill)
	player.build.choose_branch(skill, 0, skill.forks[0].branches[0])
	player.build.collection.append(SPELL_RANGE)
	assert_eq(player.build.socket_support(skill, 0, SPELL_RANGE).refusal, "", "it fits once the Branch adds Spell")
	var lowered := player.build.lower_skill_level(skill)
	assert_eq(skill.socketed, [null, null] as Array[Modifier], "it came out")
	assert_eq(player.build.collection, [SPELL_RANGE] as Array[Modifier], "back in the collection")
	assert_eq(lowered.out, [SPELL_RANGE] as Array[Modifier], "which it reports")


func test_a_branchs_own_modifier_changes_only_its_skill() -> void:
	player.build.choose_branch(attack, 0, lance)
	assert_almost_eq(_number(attack, Skill.RANGE), 4.0, 0.001, "a long thrust")
	assert_almost_eq(_number(attack, Attack.SWEEP), 30.0, 0.001, "a narrow one")
	assert_eq(_number(fireball, Skill.RANGE), 10.0)
	assert_eq(_number(teleport, Skill.RANGE), 4.8)


func test_choosing_another_branch_replaces_the_first() -> void:
	player.build.choose_branch(attack, 0, lance)
	player.build.choose_branch(attack, 0, counts_as_a_spell)
	assert_eq(attack.chosen[0], counts_as_a_spell)
	assert_eq(_number(attack, Skill.RANGE), 1.6, "no lance")
	assert_eq(_number(attack, Attack.SWEEP), 120.0)
	assert_has(attack.snapshot(player.activation_modifiers()).tags, SkillTag.SPELL)
	player.build.choose_branch(attack, 0, null)
	assert_null(attack.chosen[0], "the Fork is empty again")


func test_a_branch_opens_a_supports_fit() -> void:
	assert_eq(attack.fits(SPELL_RANGE), [SkillTag.SPELL] as Array[StringName])
	player.build.collection.append(SPELL_RANGE)
	assert_eq(player.build.socket_support(attack, 0, SPELL_RANGE).refusal, "Placeholder: Spells have 100% more range doesn't fit Attack: not Spell")
	player.build.choose_branch(attack, 0, counts_as_a_spell)
	assert_eq(attack.fits(SPELL_RANGE), [] as Array[StringName])
	assert_eq(player.build.socket_support(attack, 0, SPELL_RANGE).refusal, "")
	assert_almost_eq(_number(attack, Skill.RANGE), 3.2, 0.001, "the swing reaches twice as far")


func test_a_branch_change_returns_supports_that_stop_fitting() -> void:
	player.build.choose_branch(attack, 0, counts_as_a_spell)
	player.build.collection.append(SPELL_RANGE)
	player.build.socket_support(attack, 0, SPELL_RANGE)
	assert_eq(player.build.choose_branch(attack, 0, lance).out, [SPELL_RANGE] as Array[Modifier], "it reports the Support")
	assert_eq(attack.socketed, [null, null] as Array[Modifier], "the Socket is empty")
	assert_eq(player.build.collection, [SPELL_RANGE] as Array[Modifier], "the Support is back in the collection")
	assert_almost_eq(_number(attack, Skill.RANGE), 4.0, 0.001, "the swing is the lance")


func test_a_synergy_applies_while_its_skill_is_slotted() -> void:
	_raise_fireball()
	player.build.choose_branch(fireball, 0, wide_swings)
	player.skill_bar.set_skill(2, fireball)
	assert_eq(_number(attack, Attack.SWEEP), 240.0)
	player.skill_bar.set_skill(3, fireball)
	var why := attack.snapshot(player.activation_modifiers()).why
	assert_eq(why.count("Placeholder: wide swings: applied"), 1, "one why line from two slots")
	assert_eq(_number(attack, Attack.SWEEP), 240.0, "and it counts once")
	player.skill_bar.set_skill(2, null)
	player.skill_bar.set_skill(3, null)
	assert_eq(_number(attack, Attack.SWEEP), 120.0, "gone with the slots emptied")


func test_a_synergy_doesnt_apply_from_a_skill_off_the_bar() -> void:
	_raise_fireball()
	player.build.choose_branch(fireball, 0, wide_swings)
	assert_eq(_number(attack, Attack.SWEEP), 120.0)


func test_a_tag_from_a_branch_and_a_support_counts_once() -> void:
	_raise_fireball()
	player.build.choose_branch(fireball, 0, the_ball_pierces)
	player.build.collection.append(PIERCE)
	player.build.socket_support(fireball, 0, PIERCE)
	assert_eq(fireball.snapshot(player.activation_modifiers()).tags.count(SkillTag.PIERCE), 1)
