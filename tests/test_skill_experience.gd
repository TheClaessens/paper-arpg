extends GutTest
## Skill Experience (.scratch/skill-tree-nodes/spec.md, rules 10 to 13): each kill of the player's
## gives the same Skill Experience to every slotted Skill, once for a Skill in several slots, none
## to a Skill in no slot. Enough raises the Skill level by one, up to the highest, and each Skill
## level gained gives one point for that Skill alone. Skill levels are never given back, and
## inside a Dungeon Skill Experience is still earned while the points wait.

const Fixture := preload("res://tests/fixture.gd")

var player: Player
var attack: Skill
var fireball: Skill
var unslotted: Skill


func before_each() -> void:
	player = Fixture.player(self)
	player.drops.chance = 0.0
	attack = player.get_node("Skills/Attack")
	fireball = player.get_node("Skills/Fireball")
	unslotted = Fixture.stand_in(player, "Unslotted")
	for slot in SkillBar.SLOTS:
		player.skill_bar.set_skill(slot, null)
	player.skill_bar.set_skill(0, attack)
	player.skill_bar.set_skill(1, fireball)
	player.skill_bar.set_skill(2, fireball) # in two slots: it earns once


## A kill by the player's Hit, of a zombie at `x`.
func _kill(x: float) -> void:
	var zombie := Fixture.zombie_at(self, Vector3(x, 0.0, 0.0), true)
	var numbers: Dictionary[StringName, float] = {
		Skill.DAMAGE: 1000.0, Skill.KNOCKBACK: 0.0, Skill.STAGGER: 0.0, Skill.BURST_RADIUS: 2.0,
	}
	Hit.new(Snapshot.new([], numbers, [], []), player, false, Faction.hostile_mask(Faction.Id.PLAYER)).land({zombie.hurtbox: Vector3.RIGHT})


func test_a_kill_gives_every_slotted_skill_the_same_once_and_others_none() -> void:
	_kill(2.0)
	assert_eq([attack.skill_experience, fireball.skill_experience, unslotted.skill_experience], [1, 1, 0])


func test_whichever_skill_made_the_kill_the_slotted_ones_earn() -> void:
	player.skill_bar.set_skill(0, null) # the Attack leaves its slot
	_kill(2.0)
	assert_eq([attack.skill_experience, fireball.skill_experience], [0, 1])


func test_enough_skill_experience_raises_the_skill_level_and_gives_one_point() -> void:
	var earning := player.skill_experience
	assert_eq(earning.needed(fireball), 5, "Skill level 1 needs 5")
	earning.earn(fireball, 4)
	assert_eq([fireball.skill_level, fireball.points], [1, 0])
	earning.earn(fireball, 1)
	assert_eq([fireball.skill_level, fireball.skill_experience, fireball.points], [2, 0, 1])
	assert_eq(earning.needed(fireball), 10, "Skill level 2 needs 10")
	earning.earn(fireball, 27) # 10 and 15, with 2 past them
	assert_eq([fireball.skill_level, fireball.skill_experience, fireball.points], [4, 2, 3])
	assert_eq(attack.points, 0, "the points are Fireball's alone")


func test_the_highest_skill_level_earns_no_more() -> void:
	var earning := player.skill_experience
	earning.highest_skill_level = 3
	earning.earn(fireball, 1000)
	assert_eq([fireball.skill_level, fireball.skill_experience, fireball.points], [3, 0, 2])
	earning.earn(fireball, 5)
	assert_eq([fireball.skill_level, fireball.skill_experience, fireball.points], [3, 0, 2])


func test_the_placeholders_are_set_as_the_spec_says() -> void:
	var earning := player.skill_experience
	assert_eq([earning.per_kill, earning.per_skill_level, earning.highest_skill_level], [1, 5, 20])


func test_taking_back_returns_points_and_never_a_skill_level() -> void:
	player.skill_experience.earn(fireball, 5)
	var longer_reach := Fixture.node_titled(fireball, "Longer reach")
	assert_eq(player.build.invest(fireball, longer_reach).refusal, "")
	assert_eq(player.build.take_back(fireball, longer_reach).refusal, "")
	assert_eq([fireball.skill_level, fireball.points], [2, 1])


func test_inside_a_dungeon_skill_experience_is_earned_and_the_points_wait() -> void:
	player.build.can_customise = false
	for kill in 5:
		_kill(2.0 + kill)
	assert_eq([fireball.skill_level, fireball.points], [2, 1])
	assert_eq(player.build.invest(fireball, fireball.tree_nodes()[0]).refusal, Build.LOCKED)
	player.build.can_customise = true
	assert_eq(player.build.invest(fireball, fireball.tree_nodes()[0]).refusal, "", "spent once outside")
