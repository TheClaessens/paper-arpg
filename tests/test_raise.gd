extends GutTest
## Raise: it puts an Ally down with its activation's Hit, dealt by the player's Character, no
## farther than its Range; a Support changes the Allies raised while it is socketed; one Ally at a
## time; and its two Branches, Slam down and Bursting kills.

const Floor := preload("res://tests/floor.gd")
const ZOMBIE := preload("res://characters/enemy/zombie.tscn")

var player: Player
var raise: Raise
var region: NavigationRegion3D


func before_each() -> void:
	region = await Floor.add(self, [Rect2(-12.0, -12.0, 24.0, 24.0)]) # a Landing spot is on floor
	player = add_child_autofree(preload("res://characters/player/player.tscn").instantiate())
	player.set_physics_process(false) # no camera here to read input against, as in test_player.gd
	raise = player.get_node(^"Skills/Raise")


func after_each() -> void:
	for ally in get_children():
		if ally is Ally:
			ally.free() # it lives beside the player, outside autofree
	await Floor.remove(self, region)


## Activates Raise at `aim`, even mid-Cooldown, and gives back the Ally it put down.
func _raise(aim: Vector3) -> Ally:
	raise.cooldown_left = 0.0
	assert_true(raise.try_activate(aim, player.activation_modifiers()))
	for node in get_children(): # it goes in beside the player, not last
		if node is Ally and node.is_physics_processing(): # the one before has stopped to sink
			return node
	return null


func _zombie(at: Vector3) -> Enemy:
	var zombie: Enemy = add_child_autofree(ZOMBIE.instantiate())
	zombie.global_position = at
	zombie.set_physics_process(false) # stands where it is put
	return zombie


func _damage_change(amount: float) -> Modifier:
	var change := NumberChange.new()
	change.number = Skill.DAMAGE
	change.amount = amount
	var modifier := Modifier.new()
	modifier.number_changes = [change]
	return modifier


func test_the_ally_lands_the_activations_hit_dealt_by_the_player() -> void:
	var ally := _raise(Vector3(3.0, 0.0, 0.0))
	assert_eq(ally.hit.dealer, player)
	assert_eq(ally.hit.snapshot.number(Skill.DAMAGE), raise.damage)
	assert_false(ally.hit.freezes, "an Ally's Hit doesn't freeze the world")
	assert_eq(ally.cooldown, raise.ally_cooldown)
	assert_eq(ally.ring_colour, ThemeDB.get_project_theme().get_color(&"raise", &"SkillColour"))


func test_it_puts_the_ally_down_no_farther_than_its_range() -> void:
	var ally := _raise(Vector3(raise.range + 4.0, 0.0, 0.0)) # a mouse aims past the Range
	assert_almost_eq(ally.global_position.x, raise.range, 0.01)


func test_a_support_changes_an_ally_raised_while_it_is_socketed_and_stays_when_taken_out() -> void:
	raise.socket(0, _damage_change(5.0))
	var ally := _raise(Vector3(3.0, 0.0, 0.0))
	raise.unsocket(0)
	assert_eq(ally.hit.snapshot.number(Skill.DAMAGE), raise.damage + 5.0, "the raised Ally keeps it")
	assert_eq(_raise(Vector3(3.0, 0.0, 0.0)).hit.snapshot.number(Skill.DAMAGE), raise.damage, "the next has none")


func test_one_ally_at_a_time_the_one_before_sinks() -> void:
	var first := _raise(Vector3(3.0, 0.0, 0.0))
	_raise(Vector3(0.0, 0.0, 3.0))
	await wait_for_signal(first.sunk, 2.0)
	await wait_physics_frames(1)
	assert_false(is_instance_valid(first))


func test_its_allys_kill_earns_experience() -> void:
	var zombie := _zombie(Vector3(3.8, 0.0, 0.0))
	zombie.health.damage(zombie.health.max_health - 1.0)
	_raise(Vector3(3.0, 0.0, 0.0))
	await wait_seconds(Standee.SINK_TIME + 0.1) # it strikes once it has risen
	assert_true(zombie.health.is_dead())
	assert_gt(player.character_level.experience, 0)


func test_slam_down_bursts_where_the_ally_rises_and_halves_the_cooldown() -> void:
	raise.skill_level = 2
	raise.choose(0, raise.forks[0].branches[0])
	var zombie := _zombie(Vector3(4.4, 0.0, 1.2)) # within the Burst radius, out of the Ally's reach
	var full := zombie.health.current
	await wait_physics_frames(2) # the zombie's Hurtbox is in the physics space
	_raise(Vector3(3.0, 0.0, 0.0))
	assert_eq(zombie.health.current, full - raise.damage, "the Burst lands the Hit at once")
	assert_eq(raise.cooldown_left, raise.cooldown / 2.0)


func test_without_slam_down_raising_hits_nothing() -> void:
	var zombie := _zombie(Vector3(4.4, 0.0, 1.2))
	var full := zombie.health.current
	await wait_physics_frames(2)
	_raise(Vector3(3.0, 0.0, 0.0))
	assert_eq(zombie.health.current, full)


func test_bursting_kills_an_enemy_the_ally_kills_bursts() -> void:
	raise.skill_level = 2
	raise.choose(0, raise.forks[0].branches[1])
	var dying := _zombie(Vector3(3.8, 0.0, 0.0))
	dying.health.damage(dying.health.max_health - 1.0)
	var beside := _zombie(Vector3(5.2, 0.0, 0.0)) # within the Burst radius of the kill
	var full := beside.health.current
	await wait_physics_frames(2) # the zombies' Hurtboxes are in the physics space
	_raise(Vector3(3.0, 0.0, 0.0))
	await wait_seconds(Standee.SINK_TIME + 0.1) # risen, one strike: its cooldown is far longer
	assert_true(dying.health.is_dead())
	assert_eq(beside.health.current, full - raise.damage, "the kill's Burst landed on it")
