extends RefCounted
## What test files set up alike: a player, a zombie, a wall, a Skill raised and its Branch chosen.
## Preload it: `const Fixture := preload("res://tests/fixture.gd")`.

const PlayerScene := preload("res://characters/player/player.tscn")
const ZombieScene := preload("res://characters/enemy/zombie.tscn")


## The player's Character, added to `test` and freed after the test. Its physics is switched off
## (there is no camera to read input against) after add_child: _ready would turn it back on.
static func player(test: GutTest) -> Player:
	var added: Player = test.add_child_autofree(PlayerScene.instantiate())
	added.set_physics_process(false)
	return added


## Frees every ball (Projectile) left in `test`. A ball lives beside its Character, not under it,
## so freeing the Character doesn't free it: free it, or it flies on into the next test.
static func free_thrown(test: GutTest) -> void:
	for ball in test.find_children("*", "Projectile", false, false):
		ball.free()


## A zombie added to `test` at `spot`, freed after the test. `standing` switches its physics off,
## after add_child as _ready would turn it back on, so it stays where it is put.
static func zombie_at(test: GutTest, spot: Vector3, standing := false) -> Enemy:
	var zombie: Enemy = test.add_child_autofree(ZombieScene.instantiate())
	zombie.global_position = spot
	if standing:
		zombie.set_physics_process(false)
	return zombie


## A box wall of `size` centred at `spot`, added to `test`, on the `world` layer as walls are.
static func wall_at(test: GutTest, spot: Vector3, size := Vector3.ONE) -> StaticBody3D:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	wall.add_child(shape)
	test.add_child_autofree(wall)
	wall.global_position = spot
	return wall


## Grants `player` one more point, raises `skill` one Skill level with it (asserted) and chooses
## Branch `index` of the Skill's first Fork.
static func choose(test: GutTest, player: Player, skill: Skill, index: int) -> void:
	player.build.points += 1
	test.assert_eq(player.build.raise_skill_level(skill).refusal, "")
	player.build.choose_branch(skill, 0, skill.forks[0].branches[index])


## The one of `player`'s Skills whose title is `title`, or null.
static func skill_titled(player: Player, title: String) -> Skill:
	for skill in player.skills:
		if skill.title == title:
			return skill
	return null


## Gives `skill` paths that never meet, in place of its own tree: after each Branch of its first
## Fork, a Fork of two placeholder Branches at each of the next two Skill levels, with the Branch
## icons of `player`'s Fireball.
static func apart(player: Player, skill: Skill) -> void:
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
