extends GutTest
## Sockets and Supports (see GLOSSARY.md): a Skill's Sockets hold Supports from the player's
## collection. A Support fits by the Skill's own tags, a Skill holds one copy of it, and once
## socketed it changes only its own Skill, as one more entry beside the Character's Modifiers.

const PlayerScene := preload("res://characters/player/player.tscn")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")
const SPELL_RANGE := preload("res://skills/modifiers/placeholder_spell_range.tres")
const BURST_AT_END := preload("res://skills/modifiers/placeholder_burst_at_end.tres")
const BURST_ON_KILL := preload("res://skills/modifiers/placeholder_burst_on_kill.tres")

var player: Player
var attack: Skill
var fireball: Skill
var teleport: Skill


func before_each() -> void:
	player = PlayerScene.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false) # no camera here to read input against; after add_child, or _ready turns it back on
	attack = player.get_node("Skills/Attack")
	fireball = player.get_node("Skills/Fireball")
	teleport = player.get_node("Skills/Teleport")


## The balls a Fireball threw live beside the player, not under it: free them.
func after_each() -> void:
	for ball in find_children("*", "Projectile", false, false):
		ball.free()


## `skill`'s number called `name` as it stands now, with the player's Modifiers.
func _number(skill: Skill, name: StringName) -> float:
	return skill.number(name, player.modifiers)


## A Modifier made for a test: no title, `filter`, one flat change to `number`, and `adds` a tag.
func _modifier(filter: Array[StringName], number: StringName, amount: float, adds := &"") -> Modifier:
	var modifier := Modifier.new()
	modifier.filter = filter
	if number:
		var change := NumberChange.new()
		change.number = number
		change.amount = amount
		modifier.number_changes = [change]
	if adds:
		var tag_change := TagChange.new()
		tag_change.tag = adds
		modifier.tag_changes = [tag_change]
	return modifier


func test_a_socketed_support_changes_only_its_own_skill() -> void:
	player.build.collection.append(SPELL_COOLDOWN)
	assert_eq(player.build.socket_support(fireball, 0, SPELL_COOLDOWN).refusal, "")
	assert_eq(_number(fireball, Skill.COOLDOWN), 2.0, "Fireball's Cooldown is halved")
	assert_eq(_number(teleport, Skill.COOLDOWN), 0.5, "Teleport's isn't: it holds no copy")


func test_a_support_that_doesnt_fit_is_refused_with_the_tag_it_lacks() -> void:
	assert_eq(attack.fits(PIERCE), [&"Projectile"] as Array[StringName])
	assert_eq(attack.fits(SPELL_COOLDOWN), [&"Spell"] as Array[StringName])
	assert_eq(fireball.fits(PIERCE), [] as Array[StringName], "it fits Fireball")
	player.build.collection.append(PIERCE)
	assert_eq(player.build.socket_support(attack, 0, PIERCE).refusal, "Projectiles pierce an Enemy doesn't fit Attack: not Projectile")
	assert_eq(attack.socketed, [null, null] as Array[Modifier], "nothing went in")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "the copy stays in the collection")


func test_the_burst_supports_fit_where_their_filters_say() -> void:
	assert_eq(fireball.fits(BURST_AT_END), [] as Array[StringName])
	assert_eq(attack.fits(BURST_AT_END), [&"Projectile"] as Array[StringName])
	assert_eq(teleport.fits(BURST_AT_END), [&"Projectile"] as Array[StringName])
	assert_eq(attack.fits(BURST_ON_KILL), [] as Array[StringName])
	assert_eq(fireball.fits(BURST_ON_KILL), [] as Array[StringName])
	assert_eq(teleport.fits(BURST_ON_KILL), [&"Damaging"] as Array[StringName], "Teleport lacks it")
	for branch in teleport.forks[0].branches:
		teleport.choose(0, branch)
		assert_eq(teleport.fits(BURST_ON_KILL), [&"Damaging"] as Array[StringName], "even with %s" % branch.title)


func test_two_copies_sit_on_two_skills() -> void:
	player.build.collection.append_array([SPELL_RANGE, SPELL_RANGE])
	assert_eq(player.build.socket_support(teleport, 0, SPELL_RANGE).refusal, "")
	assert_almost_eq(_number(teleport, Skill.RANGE), 9.6, 0.001, "Teleport jumps twice as far")
	assert_eq(_number(fireball, Skill.RANGE), 10.0, "the ball flies its usual distance")
	assert_eq(player.build.socket_support(fireball, 0, SPELL_RANGE).refusal, "")
	assert_eq(_number(fireball, Skill.RANGE), 20.0, "with its own copy, the ball flies twice as far")
	assert_eq(player.build.collection, [] as Array[Modifier], "both copies are socketed")


func test_a_support_moves_to_the_skills_other_socket() -> void:
	player.build.collection.append_array([PIERCE, SPELL_COOLDOWN])
	player.build.socket_support(fireball, 0, PIERCE)
	assert_eq(player.build.socket_support(fireball, 1, PIERCE).refusal, "", "chosen for the other Socket")
	assert_eq(fireball.socketed, [null, PIERCE] as Array[Modifier], "it moved, and Socket 1 is empty")
	assert_eq(player.build.collection, [SPELL_COOLDOWN] as Array[Modifier], "the collection is unchanged")
	assert_eq(fireball.snapshot(player.modifiers).tags.count(&"Pierce"), 1, "Pierce once")


func test_socketing_moves_a_copy_and_unsocketing_returns_it() -> void:
	player.build.collection.append_array([SPELL_COOLDOWN, SPELL_RANGE])
	player.build.socket_support(fireball, 0, SPELL_COOLDOWN)
	assert_eq(player.build.collection, [SPELL_RANGE] as Array[Modifier], "the collection shrinks by one")
	player.build.socket_support(fireball, 0, SPELL_RANGE)
	assert_eq(fireball.socketed[0], SPELL_RANGE, "replaced")
	assert_eq(player.build.collection, [SPELL_COOLDOWN] as Array[Modifier], "the old one is back")
	assert_eq(player.build.unsocket_support(fireball, 0).refusal, "")
	assert_eq(fireball.socketed[0], null)
	assert_eq(player.build.collection, [SPELL_COOLDOWN, SPELL_RANGE] as Array[Modifier], "and grows by one")


func test_adding_a_support_puts_one_more_copy_in_the_collection() -> void:
	player.build.add_support(PIERCE)
	player.build.add_support(PIERCE)
	assert_eq(player.build.collection, [PIERCE, PIERCE] as Array[Modifier], "one copy each time")


func test_sockets_are_data() -> void:
	var any := Modifier.new() # no filter: it fits every Skill
	var skill: Skill = autofree(Skill.new())
	assert_eq(skill.sockets, 0, "none unless set: an Enemy's Skill takes no Supports")
	assert_eq(skill.socket(0, any), any, "refused: the Support is left over")
	skill.sockets = 2
	assert_eq(skill.socket(2, any), any, "refused: there is no Socket 3")
	assert_eq(skill.socket(1, any), null, "Socket 2 takes it, and nothing came out")
	assert_eq(skill.socketed, [null, any] as Array[Modifier])
	for player_skill in player.skills:
		assert_eq(player_skill.sockets, 2, "%s has 2 Sockets" % player_skill.name)


func test_a_support_and_the_same_character_modifier_both_count() -> void:
	player.build.collection.append(SPELL_COOLDOWN)
	player.build.socket_support(fireball, 0, SPELL_COOLDOWN)
	player.modifiers.append(SPELL_COOLDOWN)
	assert_eq(_number(fireball, Skill.COOLDOWN), 0.0, "4 × (1 − 0.5 − 0.5)")
	fireball.try_activate(Vector3.RIGHT, player.modifiers)
	assert_eq(fireball.cooldown_left, Skill.SHORTEST_COOLDOWN, "the shortest Cooldown runs")
	assert_eq(_number(teleport, Skill.COOLDOWN), 0.25, "Teleport has only the Character's")


func test_a_supports_tag_change_meets_character_modifiers_in_one_tag_pass() -> void:
	player.modifiers.append(_modifier([&"Pierce"], Skill.RANGE, 2.0))
	assert_eq(_number(fireball, Skill.RANGE), 10.0, "no Pierce yet")
	player.build.collection.append(PIERCE)
	player.build.socket_support(fireball, 0, PIERCE)
	assert_eq(_number(fireball, Skill.RANGE), 12.0, "pierce adds Pierce, and the Character's Modifier applies")


func test_fit_ignores_character_modifiers() -> void:
	player.modifiers.append(_modifier([], &"", 0.0, &"Projectile"))
	assert_has(attack.snapshot(player.modifiers).tags, &"Projectile", "the Attack is a Projectile in play")
	assert_eq(attack.fits(PIERCE), [&"Projectile"] as Array[StringName], "but pierce still doesn't fit it")


func test_aiming_sees_socketed_supports() -> void:
	player.build.collection.append(SPELL_RANGE)
	player.build.socket_support(fireball, 0, SPELL_RANGE)
	assert_eq(fireball.number(Skill.RANGE, player.modifiers), 20.0)
