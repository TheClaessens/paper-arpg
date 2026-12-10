extends GutTest
## The Build's answers to its five changes: each refusal's sentence, the order of the reasons (the
## Dungeon lock first), and what a change that was done took out. Here the Build stands on its own,
## out of the tree and without a player, with a stand-in Skill: Bolt, two Sockets, no tags of its
## own, and three Forks: the first opens at 2 and its Spell Branch adds the Spell tag, the second
## follows that Branch and opens at 3, the third is on the line and opens at 3.

var build: Build
var bolt: Skill
var spell_branch: Branch
var plain_branch: Branch
var after_spell: Branch
var on_line: Branch
## A Support only a Spell takes, and one any Skill takes.
var spell_support: Modifier
var plain_support: Modifier


func before_each() -> void:
	build = autofree(Build.new())
	spell_branch = _branch("Spell branch")
	spell_branch.modifier = Modifier.new()
	var adds_spell := TagChange.new()
	adds_spell.tag = SkillTag.SPELL
	spell_branch.modifier.tag_changes = [adds_spell] as Array[TagChange]
	plain_branch = _branch("Plain branch")
	after_spell = _branch("After spell")
	on_line = _branch("On the line")
	bolt = autofree(Skill.new())
	bolt.title = "Bolt"
	bolt.sockets = 2
	bolt.forks = [
		_fork(2, [spell_branch, plain_branch], null),
		_fork(3, [after_spell, _branch("Other after spell")], spell_branch),
		_fork(3, [on_line, _branch("Other on the line")], null),
	] as Array[Fork]
	spell_support = Modifier.new()
	spell_support.title = "Spell support"
	spell_support.filter = [SkillTag.SPELL] as Array[StringName]
	plain_support = Modifier.new()
	plain_support.title = "Plain support"


static func _branch(title: String) -> Branch:
	var branch := Branch.new()
	branch.title = title
	return branch


static func _fork(skill_level: int, branches: Array[Branch], after: Branch) -> Fork:
	var fork := Fork.new()
	fork.skill_level = skill_level
	fork.branches = branches
	fork.after = after
	return fork


## Bolt as it stands, and the Build's points and Collection: to check a refused change changed nothing.
func _state() -> Array:
	return [bolt.skill_level, bolt.chosen.duplicate(), bolt.socketed.duplicate(), build.points, build.collection.duplicate()]


# The Dungeon lock, before every other reason.

func test_inside_a_dungeon_every_change_says_the_lock_first_and_changes_nothing() -> void:
	bolt.skill_level = 3
	build.points = 1
	build.collection.append(plain_support)
	build.socket_support(bolt, 0, plain_support)
	build.can_customise = false
	var before := _state()
	# Each of these also has a reason of its own, which the lock comes before.
	assert_eq(build.raise_skill_level(bolt).refusal, Build.LOCKED, "raising, at its highest Skill level")
	assert_eq(build.choose_branch(bolt, 1, after_spell).refusal, Build.LOCKED, "a Fork that follows")
	assert_eq(build.socket_support(bolt, 1, spell_support).refusal, Build.LOCKED, "a Support that doesn't fit")
	assert_eq(build.unsocket_support(bolt, 0).refusal, Build.LOCKED, "emptying a Socket")
	assert_eq(build.choose_branch(bolt, 0, spell_branch).refusal, Build.LOCKED, "an open Fork")
	assert_eq(_state(), before, "nothing changed")
	bolt.skill_level = 1
	before = _state()
	assert_eq(build.lower_skill_level(bolt).refusal, Build.LOCKED, "lowering, at Skill level 1")
	assert_eq(build.raise_skill_level(bolt).refusal, Build.LOCKED, "raising, with a point")
	assert_eq(build.choose_branch(bolt, 0, spell_branch).refusal, Build.LOCKED, "a Fork not open yet")
	assert_eq(build.socket_support(bolt, 1, plain_support).refusal, Build.LOCKED, "a Support with no copy")
	build.points = 0
	before[3] = 0
	assert_eq(build.raise_skill_level(bolt).refusal, Build.LOCKED, "raising, without a point")
	assert_eq(_state(), before, "nothing changed")


# Raising.

func test_raising_at_the_highest_skill_level_says_so_before_no_points() -> void:
	bolt.skill_level = 3
	var before := _state()
	assert_eq(build.raise_skill_level(bolt).refusal, "Bolt is at its highest Skill level, 3")
	build.points = 1
	assert_eq(build.raise_skill_level(bolt).refusal, "Bolt is at its highest Skill level, 3", "with a point too")
	before[3] = 1
	assert_eq(_state(), before, "nothing changed")


func test_raising_without_a_point_says_so_and_changes_nothing() -> void:
	var before := _state()
	assert_eq(build.raise_skill_level(bolt).refusal, "No points left: each Character level gives one")
	assert_eq(_state(), before)


func test_raising_spends_a_point_and_takes_nothing_out() -> void:
	build.points = 1
	var answer := build.raise_skill_level(bolt)
	assert_eq(answer.refusal, "")
	assert_eq([bolt.skill_level, build.points], [2, 0])
	assert_eq([answer.let_go, answer.out], [[] as Array[Branch], [] as Array[Modifier]])


# Lowering.

func test_lowering_at_skill_level_1_says_so_and_changes_nothing() -> void:
	var before := _state()
	assert_eq(build.lower_skill_level(bolt).refusal, "Bolt is at Skill level 1, the lowest")
	assert_eq(_state(), before)


func test_lowering_says_what_it_took_out() -> void:
	bolt.skill_level = 2
	build.choose_branch(bolt, 0, spell_branch)
	build.collection.append(spell_support)
	build.socket_support(bolt, 0, spell_support)
	var answer := build.lower_skill_level(bolt)
	assert_eq(answer.refusal, "")
	assert_eq(answer.let_go, [spell_branch] as Array[Branch], "the Branch of the Fork it closed")
	assert_eq(answer.out, [spell_support] as Array[Modifier], "the Support that stopped fitting")
	assert_eq(build.collection, [spell_support] as Array[Modifier], "back in the Collection")
	assert_eq([bolt.skill_level, build.points], [1, 1], "the point back")


# Choosing a Branch.

func test_a_fork_that_follows_a_branch_not_chosen_says_so_before_it_isnt_open() -> void:
	var before := _state()
	assert_eq(build.choose_branch(bolt, 1, after_spell).refusal, "This Fork follows Spell branch: choose Spell branch first", "not open either, at 1")
	bolt.skill_level = 3
	before[0] = 3
	assert_eq(build.choose_branch(bolt, 1, after_spell).refusal, "This Fork follows Spell branch: choose Spell branch first", "open by its Skill level")
	assert_eq(_state(), before, "nothing changed")


func test_a_fork_not_open_yet_says_when_it_opens() -> void:
	var before := _state()
	assert_eq(build.choose_branch(bolt, 0, spell_branch).refusal, "This Fork opens at Skill level 2")
	assert_eq(build.choose_branch(bolt, 2, null).refusal, "This Fork opens at Skill level 3", "emptying it too")
	assert_eq(_state(), before, "nothing changed")


func test_choosing_a_branch_says_what_it_let_go_of_and_what_went_back() -> void:
	bolt.skill_level = 3
	build.choose_branch(bolt, 0, spell_branch)
	build.choose_branch(bolt, 1, after_spell)
	build.collection.append(spell_support)
	build.socket_support(bolt, 1, spell_support)
	var answer := build.choose_branch(bolt, 0, plain_branch)
	assert_eq(answer.refusal, "")
	assert_eq(answer.let_go, [after_spell] as Array[Branch], "the Branch of the Fork no longer offered")
	assert_eq(answer.out, [spell_support] as Array[Modifier], "the Support that stopped fitting")
	assert_eq(build.collection, [spell_support] as Array[Modifier], "back in the Collection")
	assert_eq(bolt.chosen, [plain_branch, null, null] as Array[Branch])


func test_choosing_what_is_already_chosen_is_done_and_takes_nothing_out() -> void:
	bolt.skill_level = 3
	build.choose_branch(bolt, 2, on_line)
	for branch: Branch in [on_line, null, null]: # the same Branch, none, none again
		var answer := build.choose_branch(bolt, 2, branch)
		assert_eq([answer.refusal, answer.let_go, answer.out], ["", [] as Array[Branch], [] as Array[Modifier]])
	assert_eq(bolt.chosen, [null, null, null] as Array[Branch])


# Socketing.

func test_a_support_that_doesnt_fit_says_the_tags_it_lacks_before_no_copy() -> void:
	var before := _state()
	assert_eq(build.socket_support(bolt, 0, spell_support).refusal, "Spell support doesn't fit Bolt: not Spell", "with no copy either")
	build.collection.append(spell_support)
	assert_eq(build.socket_support(bolt, 0, spell_support).refusal, "Spell support doesn't fit Bolt: not Spell", "with a copy")
	before[4] = [spell_support] as Array[Modifier]
	assert_eq(_state(), before, "nothing changed")


func test_a_support_with_no_copy_says_so_and_changes_nothing() -> void:
	var before := _state()
	assert_eq(build.socket_support(bolt, 0, plain_support).refusal, "No copy of Plain support in the Collection")
	assert_eq(_state(), before)


func test_socketing_says_what_the_socket_held() -> void:
	build.collection.append_array([plain_support, spell_support])
	bolt.skill_level = 2
	build.choose_branch(bolt, 0, spell_branch)
	var answer := build.socket_support(bolt, 0, plain_support)
	assert_eq([answer.refusal, answer.out], ["", [] as Array[Modifier]], "into an empty Socket: nothing out")
	answer = build.socket_support(bolt, 0, spell_support)
	assert_eq([answer.refusal, answer.out], ["", [plain_support] as Array[Modifier]], "over another: that one out")
	assert_eq(build.collection, [plain_support] as Array[Modifier], "back in the Collection")
	answer = build.socket_support(bolt, 1, spell_support)
	assert_eq([answer.refusal, answer.out], ["", [] as Array[Modifier]], "moved from its other Socket, without a copy left")
	assert_eq(bolt.socketed, [null, spell_support] as Array[Modifier])
	assert_eq(answer.let_go, [] as Array[Branch])


func test_emptying_a_socket_says_what_it_held_and_an_empty_one_nothing() -> void:
	build.collection.append(plain_support)
	build.socket_support(bolt, 0, plain_support)
	var answer := build.unsocket_support(bolt, 0)
	assert_eq([answer.refusal, answer.out], ["", [plain_support] as Array[Modifier]])
	assert_eq(build.collection, [plain_support] as Array[Modifier], "back in the Collection")
	answer = build.unsocket_support(bolt, 0)
	assert_eq([answer.refusal, answer.out], ["", [] as Array[Modifier]], "an empty Socket: done, nothing out")


# A Socket or Fork number the Skill doesn't have: a caller's mistake, refused all the same.

func test_a_socket_or_fork_the_skill_doesnt_have_says_how_many_it_has_and_changes_nothing() -> void:
	build.collection.append(plain_support)
	var before := _state()
	assert_eq(build.socket_support(bolt, 2, plain_support).refusal, "Bolt has 2 Sockets")
	assert_eq(build.choose_branch(bolt, 3, null).refusal, "Bolt has 3 Forks")
	assert_eq(_state(), before, "nothing changed")


# What the Skill page fades − and + by: a reason of their own, never the lock.

func test_why_not_raised_and_lowered_leave_the_lock_aside() -> void:
	build.can_customise = false
	assert_eq(build.why_not_lowered(bolt), "Bolt is at Skill level 1, the lowest")
	assert_eq(build.why_not_raised(bolt), "No points left: each Character level gives one")
	build.points = 1
	bolt.skill_level = 2
	assert_eq([build.why_not_raised(bolt), build.why_not_lowered(bolt)], ["", ""], "none of their own, though locked")
