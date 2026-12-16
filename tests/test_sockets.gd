extends GutTest
## Sockets and Supports (see GLOSSARY.md): a Skill's Sockets hold Supports from the player's
## collection. A Support fits by the Skill's own tags, a Skill holds one copy of it, and once
## socketed it changes only its own Skill, as one more entry beside the Character's Modifiers. Each
## Skill here gets two Sockets of its own (see Fixture.socket()), with their points in, so the
## Supports are tried apart from any tree.

const Fixture := preload("res://tests/fixture.gd")
const PIERCE := preload("res://skills/modifiers/pierce.tres")
const SPELL_COOLDOWN := preload("res://skills/modifiers/spell_cooldown.tres")
const SPELL_RANGE := preload("res://skills/modifiers/placeholder_spell_range.tres")
const BURST_AT_END := preload("res://skills/modifiers/placeholder_burst_at_end.tres")
const BURST_ON_KILL := preload("res://skills/modifiers/placeholder_burst_on_kill.tres")

var player: Player
var attack: Skill
var fireball: Skill
var spell: Skill # a Spell that is not a Projectile, with a 0.5 s Cooldown and a 4.8 Range
## Each Skill's two test Sockets, in order.
var sockets: Dictionary[Skill, Array] = {}


func before_each() -> void:
	player = Fixture.player(self)
	attack = player.get_node("Skills/Attack")
	fireball = player.get_node("Skills/Fireball")
	spell = Fixture.stand_in(player, "Stand-in spell", [SkillTag.SPELL])
	spell.cooldown = 0.5
	spell.range = 4.8
	for skill: Skill in [attack, fireball, spell]:
		sockets[skill] = [Fixture.socket(skill), Fixture.socket(skill)]


## `skill`'s test Socket `index`, from 0.
func _at(skill: Skill, index: int) -> TreeNode:
	return sockets[skill][index]


func after_each() -> void:
	Fixture.free_thrown(self)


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
	assert_eq(player.build.socket_support(fireball, _at(fireball, 0), SPELL_COOLDOWN).refusal, "")
	assert_eq(_number(fireball, Skill.COOLDOWN), 2.0, "Fireball's Cooldown is halved")
	assert_eq(_number(spell, Skill.COOLDOWN), 0.5, "the stand-in spell's isn't: it holds no copy")


func test_a_support_that_doesnt_fit_is_refused_with_the_tag_it_lacks() -> void:
	assert_eq(attack.fits(PIERCE), [&"Projectile"] as Array[StringName])
	assert_eq(attack.fits(SPELL_COOLDOWN), [&"Spell"] as Array[StringName])
	assert_eq(fireball.fits(PIERCE), [] as Array[StringName], "it fits Fireball")
	player.build.collection.append(PIERCE)
	assert_eq(player.build.socket_support(attack, _at(attack, 0), PIERCE).refusal, "Projectiles pierce an Enemy doesn't fit Attack: not Projectile")
	assert_eq(attack.socketed, {} as Dictionary[TreeNode, Modifier], "nothing went in")
	assert_eq(player.build.collection, [PIERCE] as Array[Modifier], "the copy stays in the collection")


func test_the_burst_supports_fit_where_their_filters_say() -> void:
	assert_eq(fireball.fits(BURST_AT_END), [] as Array[StringName])
	assert_eq(attack.fits(BURST_AT_END), [&"Projectile"] as Array[StringName])
	assert_eq(spell.fits(BURST_AT_END), [&"Projectile"] as Array[StringName])
	assert_eq(attack.fits(BURST_ON_KILL), [] as Array[StringName])
	assert_eq(fireball.fits(BURST_ON_KILL), [] as Array[StringName])
	assert_eq(spell.fits(BURST_ON_KILL), [&"Damaging"] as Array[StringName], "the stand-in spell lacks it")


func test_two_copies_sit_on_two_skills() -> void:
	player.build.collection.append_array([SPELL_RANGE, SPELL_RANGE])
	assert_eq(player.build.socket_support(spell, _at(spell, 0), SPELL_RANGE).refusal, "")
	assert_almost_eq(_number(spell, Skill.RANGE), 9.6, 0.001, "the stand-in spell reaches twice as far")
	assert_eq(_number(fireball, Skill.RANGE), 10.0, "the ball flies its usual distance")
	assert_eq(player.build.socket_support(fireball, _at(fireball, 0), SPELL_RANGE).refusal, "")
	assert_eq(_number(fireball, Skill.RANGE), 20.0, "with its own copy, the ball flies twice as far")
	assert_eq(player.build.collection, [] as Array[Modifier], "both copies are socketed")


func test_a_support_moves_to_the_skills_other_socket() -> void:
	player.build.collection.append_array([PIERCE, SPELL_COOLDOWN])
	player.build.socket_support(fireball, _at(fireball, 0), PIERCE)
	assert_eq(player.build.socket_support(fireball, _at(fireball, 1), PIERCE).refusal, "", "chosen for the other Socket")
	assert_eq(fireball.socketed, {_at(fireball, 1): PIERCE} as Dictionary[TreeNode, Modifier], "it moved, and Socket 1 is empty")
	assert_eq(player.build.collection, [SPELL_COOLDOWN] as Array[Modifier], "the collection is unchanged")
	assert_eq(fireball.snapshot(player.modifiers).tags.count(&"Pierce"), 1, "Pierce once")


func test_socketing_moves_a_copy_and_unsocketing_returns_it() -> void:
	player.build.collection.append_array([SPELL_COOLDOWN, SPELL_RANGE])
	player.build.socket_support(fireball, _at(fireball, 0), SPELL_COOLDOWN)
	assert_eq(player.build.collection, [SPELL_RANGE] as Array[Modifier], "the collection shrinks by one")
	player.build.socket_support(fireball, _at(fireball, 0), SPELL_RANGE)
	assert_eq(fireball.socketed[_at(fireball, 0)], SPELL_RANGE, "replaced")
	assert_eq(player.build.collection, [SPELL_COOLDOWN] as Array[Modifier], "the old one is back")
	assert_eq(player.build.unsocket_support(fireball, _at(fireball, 0)).refusal, "")
	assert_false(_at(fireball, 0) in fireball.socketed)
	assert_eq(player.build.collection, [SPELL_COOLDOWN, SPELL_RANGE] as Array[Modifier], "and grows by one")


func test_adding_a_support_puts_one_more_copy_in_the_collection() -> void:
	player.build.add_support(PIERCE)
	player.build.add_support(PIERCE)
	assert_eq(player.build.collection, [PIERCE, PIERCE] as Array[Modifier], "one copy each time")


func test_a_socket_takes_a_support_only_with_its_point_in() -> void:
	var any := Modifier.new() # no filter: it fits every Skill
	var skill: Skill = autofree(Skill.new())
	var socket := TreeNode.new()
	socket.is_socket = true
	socket.connections = [Connection.new()]
	var plain := TreeNode.new()
	plain.connections = [Connection.new()]
	skill.tree = SkillTree.new([socket, plain])
	skill.points = 2
	assert_eq(skill.socket(socket, any), any, "refused: the Support is left over")
	skill.invest(plain)
	assert_eq(skill.socket(plain, any), any, "refused: not a Socket")
	skill.invest(socket)
	assert_eq(skill.socket(socket, any), null, "taken, and nothing came out")
	assert_eq(skill.socketed, {socket: any} as Dictionary[TreeNode, Modifier])
	assert_eq(skill.unsocket(socket), any)
	assert_eq(skill.rank(socket), 1, "emptied, it keeps its point")


func test_a_support_and_the_same_character_modifier_both_count() -> void:
	player.build.collection.append(SPELL_COOLDOWN)
	player.build.socket_support(fireball, _at(fireball, 0), SPELL_COOLDOWN)
	player.modifiers.append(SPELL_COOLDOWN)
	assert_eq(_number(fireball, Skill.COOLDOWN), 0.0, "4 × (1 − 0.5 − 0.5)")
	fireball.try_activate(Vector3.RIGHT, player.modifiers)
	assert_eq(fireball.cooldown_left, Skill.SHORTEST_COOLDOWN, "the shortest Cooldown runs")
	assert_eq(_number(spell, Skill.COOLDOWN), 0.25, "the stand-in spell has only the Character's")


func test_a_supports_tag_change_meets_character_modifiers_in_one_tag_pass() -> void:
	player.modifiers.append(_modifier([&"Pierce"], Skill.RANGE, 2.0))
	assert_eq(_number(fireball, Skill.RANGE), 10.0, "no Pierce yet")
	player.build.collection.append(PIERCE)
	player.build.socket_support(fireball, _at(fireball, 0), PIERCE)
	assert_eq(_number(fireball, Skill.RANGE), 12.0, "pierce adds Pierce, and the Character's Modifier applies")


func test_fit_ignores_character_modifiers() -> void:
	player.modifiers.append(_modifier([], &"", 0.0, &"Projectile"))
	assert_has(attack.snapshot(player.modifiers).tags, &"Projectile", "the Attack is a Projectile in play")
	assert_eq(attack.fits(PIERCE), [&"Projectile"] as Array[StringName], "but pierce still doesn't fit it")


func test_aiming_sees_socketed_supports() -> void:
	player.build.collection.append(SPELL_RANGE)
	player.build.socket_support(fireball, _at(fireball, 0), SPELL_RANGE)
	assert_eq(fireball.number(Skill.RANGE, player.modifiers), 20.0)
