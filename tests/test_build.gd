extends GutTest
## The Build's answers to its four changes: each refusal's sentence, the order of the reasons (the
## Dungeon lock first), and what a change that was done took out. Here the Build stands on its own,
## out of the tree and without a player, with a stand-in Skill, Bolt, with no tags of its own and a
## tree of five Nodes: Arc (highest Rank 2, its first point adds the Spell tag) from the Skill; a
## Socket after 1 point in Arc, and Beam after that Socket; Coil after 2 points in Arc; and a second
## Socket straight from the Skill.

var build: Build
var bolt: Skill
var arc: TreeNode
var socket: TreeNode
var beam: TreeNode
var coil: TreeNode
var near_socket: TreeNode
## A Support only a Spell takes, and one any Skill takes.
var spell_support: Modifier
var plain_support: Modifier


func before_each() -> void:
	build = autofree(Build.new())
	var adds_spell := TagChange.new()
	adds_spell.tag = SkillTag.SPELL
	var spell_point := Modifier.new()
	spell_point.tag_changes = [adds_spell] as Array[TagChange]
	arc = _node("Arc", null, 1)
	arc.highest_rank = 2
	arc.modifiers = [spell_point] as Array[Modifier] # the second point adds nothing
	socket = _node("Socket", arc, 1)
	socket.is_socket = true
	beam = _node("Beam", socket, 1)
	coil = _node("Coil", arc, 2)
	near_socket = _node("Near socket", null, 1)
	near_socket.is_socket = true
	bolt = autofree(Skill.new())
	bolt.title = "Bolt"
	bolt.tree = SkillTree.new([arc, socket, beam, coil, near_socket])
	spell_support = Modifier.new()
	spell_support.title = "Spell support"
	spell_support.filter = [SkillTag.SPELL] as Array[StringName]
	plain_support = Modifier.new()
	plain_support.title = "Plain support"


## A Node titled `title` with one Connection in, from `from` (null: the Skill) needing `points`.
static func _node(title: String, from: TreeNode, points: int) -> TreeNode:
	var node := TreeNode.new()
	node.title = title
	var connection := Connection.new()
	connection.from = from
	connection.points = points
	node.connections = [connection] as Array[Connection]
	return node


## The points left, Bolt's Ranks and Sockets, and the Collection: to check a refused change changed nothing.
func _state() -> Array:
	return [build.points, bolt.ranks.duplicate(), bolt.socketed.duplicate(), build.collection.duplicate()]


## Grants a point for each of `nodes` and invests one in each, in order, asserting each is done.
func _invest(nodes: Array[TreeNode]) -> void:
	build.points += nodes.size()
	for node in nodes:
		assert_eq(build.invest(bolt, node).refusal, "", node.title)


# The Dungeon lock, before every other reason.

func test_inside_a_dungeon_every_change_says_the_lock_first_and_changes_nothing() -> void:
	_invest([arc, arc, near_socket])
	build.collection.append(plain_support)
	build.socket_support(bolt, near_socket, plain_support)
	build.can_customise = false
	var before := _state()
	# Each of these also has a reason of its own, which the lock comes before.
	assert_eq(build.invest(bolt, arc).refusal, Build.LOCKED, "investing, at its highest Rank")
	assert_eq(build.invest(bolt, beam).refusal, Build.LOCKED, "a Node not open")
	assert_eq(build.take_back(bolt, coil).refusal, Build.LOCKED, "taking back from a Node with none")
	assert_eq(build.take_back(bolt, arc).refusal, Build.LOCKED, "taking back")
	assert_eq(build.socket_support(bolt, socket, spell_support).refusal, Build.LOCKED, "a Socket without its point")
	assert_eq(build.unsocket_support(bolt, near_socket).refusal, Build.LOCKED, "emptying a Socket")
	assert_eq(_state(), before, "nothing changed")


# Investing.

func test_investing_at_the_highest_rank_says_so_before_anything_else() -> void:
	_invest([arc, arc])
	assert_eq(build.invest(bolt, arc).refusal, "Arc is at its highest Rank, 2", "without a point left too")


func test_a_node_not_open_names_the_connection_before_no_points() -> void:
	_invest([arc])
	var before := _state()
	assert_eq(build.invest(bolt, coil).refusal, "Needs 2 points in Arc")
	assert_eq(build.invest(bolt, beam).refusal, "Needs 1 point in Socket")
	assert_eq(_state(), before, "nothing changed")


func test_a_node_with_several_ways_in_names_each() -> void:
	coil.connections.append(_node("", near_socket, 2).connections[0])
	assert_eq(build.invest(bolt, coil).refusal, "Needs 2 points in Arc or Near socket")
	coil.connections[1].points = 1
	assert_eq(build.invest(bolt, coil).refusal, "Needs 2 points in Arc or 1 point in Near socket")


func test_investing_without_a_point_says_so_and_changes_nothing() -> void:
	var before := _state()
	assert_eq(build.invest(bolt, arc).refusal, "No points left: each Character level gives one")
	assert_eq(_state(), before)


func test_investing_spends_a_point_and_takes_nothing_out() -> void:
	build.points = 2
	var answer := build.invest(bolt, arc)
	assert_eq([answer.refusal, answer.cleared, answer.out], ["", [] as Array[TreeNode], [] as Array[Modifier]])
	assert_eq([build.points, bolt.rank(arc)], [1, 1])


# Taking back.

func test_taking_back_from_a_node_with_no_points_says_so() -> void:
	assert_eq(build.take_back(bolt, arc).refusal, "Arc holds no points")


func test_taking_back_says_what_it_cleared_and_what_went_back() -> void:
	_invest([arc, arc, coil, socket, beam, near_socket])
	build.collection.append_array([spell_support, plain_support])
	build.socket_support(bolt, socket, plain_support)
	build.socket_support(bolt, near_socket, spell_support)
	var answer := build.take_back(bolt, arc) # Arc 1: Coil is cut off
	assert_eq(answer.cleared, [coil] as Array[TreeNode])
	assert_eq(answer.out, [] as Array[Modifier], "Arc's first point, and so the Spell tag, stay")
	assert_eq(Build.took_out(answer), "Cleared Coil")
	answer = build.take_back(bolt, arc) # Arc 0: the Socket and Beam past it are cut off, and Spell goes
	assert_eq(answer.cleared, [socket, beam] as Array[TreeNode], "all the way down")
	assert_eq(answer.out, [plain_support, spell_support] as Array[Modifier], "a Socket's that lost its point, and one that no longer fits")
	assert_eq(Build.took_out(answer), "Cleared Socket, Beam. Back in the collection: Plain support, Spell support")
	assert_eq([build.points, bolt.rank(near_socket)], [6 - 1, 1], "every point back but the near Socket's, which keeps its own")
	assert_eq(build.collection, [plain_support, spell_support] as Array[Modifier])


func test_a_point_taken_back_from_one_skill_can_go_into_another() -> void:
	var other: Skill = autofree(Skill.new())
	var spark := _node("Spark", null, 1)
	other.tree = SkillTree.new([spark])
	_invest([arc])
	assert_eq(build.points, 0)
	assert_ne(build.invest(other, spark).refusal, "", "the one point sits in Bolt")
	build.take_back(bolt, arc)
	assert_eq(build.invest(other, spark).refusal, "")
	assert_eq([build.points, bolt.points_held(), other.points_held()], [0, 0, 1])


# Socketing.

func test_a_socket_without_its_point_says_so_before_a_support_that_doesnt_fit() -> void:
	build.collection.append(spell_support)
	assert_eq(build.socket_support(bolt, near_socket, spell_support).refusal, "Invest in Near socket first")


func test_a_support_that_doesnt_fit_says_the_tags_it_lacks_before_no_copy() -> void:
	_invest([near_socket])
	assert_eq(build.socket_support(bolt, near_socket, spell_support).refusal, "Spell support doesn't fit Bolt: not Spell")


func test_a_support_with_no_copy_says_so_and_changes_nothing() -> void:
	_invest([near_socket])
	var before := _state()
	assert_eq(build.socket_support(bolt, near_socket, plain_support).refusal, "No copy of Plain support in the Collection")
	assert_eq(_state(), before)


func test_a_node_that_is_not_a_socket_says_where_the_sockets_are() -> void:
	assert_eq(build.socket_support(bolt, arc, plain_support).refusal, "Bolt's Sockets are Nodes 2, 5")


func test_socketing_says_what_the_socket_held_and_leaves_its_point_and_the_path_past_it() -> void:
	_invest([arc, socket, beam])
	build.collection.append_array([plain_support, spell_support])
	assert_eq(build.socket_support(bolt, socket, plain_support).out, [] as Array[Modifier], "it was empty")
	assert_eq(build.socket_support(bolt, socket, spell_support).out, [plain_support] as Array[Modifier], "swapped")
	assert_eq(build.unsocket_support(bolt, socket).out, [spell_support] as Array[Modifier], "removed")
	assert_eq(build.unsocket_support(bolt, socket).out, [] as Array[Modifier], "an empty Socket gives nothing")
	assert_eq([bolt.rank(socket), bolt.rank(beam)], [1, 1], "the Socket's point and Beam past it stay")
	assert_eq(build.collection, [plain_support, spell_support] as Array[Modifier])
