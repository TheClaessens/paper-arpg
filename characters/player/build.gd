class_name Build
extends Node
## The player's Build (see GLOSSARY.md): the part that isn't a Skill's own, the Collection of Supports and
## whether changes are allowed now, and the four changes to the player's Skills' trees and Sockets. It
## keeps the points left too, one pool for every Skill (see points). Each Skill keeps its own part and its
## own rules (Skill.invest(), Skill.take_back(), Skill.socket()); the Build is the one thing that changes
## them for the player. Each change answers the same way (see Answer), and each refusal is worded here
## once. It registers the Console commands over them. The Player hands itself to it (see player) when
## ready; it finds nothing by itself.

## The points in a Skill's Nodes changed: invest() or take_back() was done.
signal points_changed
## The points left changed: one was given, invested or taken back.
signal points_left_changed

## Why a change to a Skill is refused inside a Dungeon, before every other reason.
const LOCKED := "Changes wait until you are outside a Dungeon"
## Why it is refused in a Level of an Act, away from its Postbox.
const NOT_AT_POSTBOX := "Changes wait until you are at a red postbox"
## Why investing is refused without a point to spend. The Console names its `grant` command after it.
const _NO_POINTS := "No points left: each Character level gives one"
## Why socketing is refused without a copy, with the Support's title. The Console names its
## `support` command after it.
const _NO_COPY := "No copy of %s in the Collection"


## How the Build answers each of its four changes: either refused, saying why, and changing
## nothing, or done, with what it took out, which may be nothing.
class Answer:
	## Why the change was refused, as one sentence, or empty when it was done.
	var refusal := ""
	## The Nodes the change cleared of all their points, in the order they were cleared.
	var cleared: Array[TreeNode] = []
	## The Supports the change took out of their Sockets, back in the Collection now.
	var out: Array[Modifier] = []

	func _init(why := "") -> void:
		refusal = why


## The player's Collection of Supports (see GLOSSARY.md): one entry per copy that sits in no
## Socket. A copy is here or in one Socket, never both, and never lost (see socket_support()).
var collection: Array[Modifier] = []
## The player's points left to invest, one pool for the Skill trees of all their Skills
## (.scratch/shared-points/spec.md): each Character level gained gives one (see Player), and each point
## taken back returns here.
var points := 0:
	set(value):
		points = value
		points_left_changed.emit()
## Whether the player's Skills' trees and Sockets can change: false in a Dungeon, and in a Level of an Act
## away from its Postbox, which the game scene says.
var can_customise := true
## Why not, while can_customise is false: LOCKED or NOT_AT_POSTBOX. The game scene says that too.
var why_locked := LOCKED
## The Player, whose Skills it changes. It hands itself over in its _ready(). The four changes
## don't need it.
var player: Player


# Registered while in the tree, so a reloaded scene's new Build takes the command over.
func _enter_tree() -> void:
	# Nodes are numbered as `tree` lists them. In play, Drops add Supports and Character levels give points.
	Console.register(&"support", _cmd_support, &"Build", "<modifier>", "Add a proof Modifier to the Collection.")
	Console.register(&"socket", _cmd_socket, &"Build", "<skill> <node> <modifier|empty>", "Fill or empty a Skill's Socket.")
	Console.register(&"tree", _cmd_tree, &"Build", "<skill>", "List a Skill's Nodes, numbered, with their Ranks.")
	Console.register(&"invest", _cmd_invest, &"Build", "<skill> <node>", "Put one point in a Skill's Node.")
	Console.register(&"takeback", _cmd_takeback, &"Build", "<skill> <node>", "Take one point back from a Skill's Node.")
	Console.register(&"grant", _cmd_grant, &"Build", "<n>", "Grant points for any Skill's tree.")


## Puts one more copy of `support` in the Collection: a Drop picked up, or the `support` command.
func add_support(support: Modifier) -> void:
	collection.append(support)


## Puts a copy of `support` in `skill`'s Socket `node`: from the Collection, or moved from the
## Skill's other Socket, where it already sits (see Skill.socket()). Whatever the Socket held goes
## back to the Collection: that is what it took out. The Socket's point, and every Node past it,
## stay as they are. Refused while can_customise is false, then for a Socket without its point, then
## for a Support that doesn't fit the Skill (see Skill.fits()), then without a copy in the
## Collection or on the Skill.
func socket_support(skill: Skill, node: TreeNode, support: Modifier) -> Answer:
	if not can_customise:
		return Answer.new(why_locked)
	if node not in skill.tree_nodes() or not node.is_socket: # a mistake only a caller makes: the Console checks first
		return Answer.new(_not_a_socket(skill, node))
	if skill.rank(node) < 1:
		return Answer.new("Invest in %s first" % node.title)
	var lacking := skill.fits(support)
	if not lacking.is_empty():
		return Answer.new("%s doesn't fit %s: not %s" % [support.title, skill.title, ", ".join(lacking)])
	var moving := support in skill.socketed.values()
	if not (moving or support in collection):
		return Answer.new(_NO_COPY % support.title)
	var answer := Answer.new()
	var left_over := skill.socket(node, support)
	if not moving:
		collection.erase(support) # one copy
	if left_over:
		collection.append(left_over)
		answer.out.append(left_over)
	return answer


## The copies of Supports socketed on the player's Skills other than `skill`: each Skill that
## holds any, with its Supports in tree order. Found by walking the Sockets; nothing is stored.
func socketed_elsewhere(skill: Skill) -> Dictionary[Skill, Array]:
	var found: Dictionary[Skill, Array] = {}
	for other in player.skills:
		if other == skill:
			continue
		for node in other.tree_nodes():
			if node in other.socketed:
				if other not in found:
					found[other] = []
				found[other].append(other.socketed[node])
	return found


## Empties `skill`'s Socket `node`, putting what it held back in the Collection: what it took out,
## none for an empty Socket. Its point stays. Refused only while can_customise is false.
func unsocket_support(skill: Skill, node: TreeNode) -> Answer:
	if not can_customise:
		return Answer.new(why_locked)
	var answer := Answer.new()
	var out := skill.unsocket(node)
	if out:
		collection.append(out)
		answer.out.append(out)
	return answer


## Puts one of the points left in `skill`'s Node `node` (see Skill.invest()), on any of the player's
## Skills, slotted or not. Refused while can_customise is false, then for a reason of its own (see
## why_not_invested()). It takes nothing out.
func invest(skill: Skill, node: TreeNode) -> Answer:
	var why := why_locked if not can_customise else why_not_invested(skill, node)
	if not why.is_empty():
		return Answer.new(why)
	skill.invest(node)
	points -= 1
	points_changed.emit()
	return Answer.new()


## Why invest() refuses `node` of `skill` for a reason of its own, the Dungeon lock left aside, or
## empty when it has none: a Node not in its tree, then at its highest Rank, then not open (naming
## its first Connection, none of which is met), then without a point.
func why_not_invested(skill: Skill, node: TreeNode) -> String:
	if node not in skill.tree_nodes(): # a mistake only a caller makes: the Console checks first
		return "%s has no Node %s" % [skill.title, node.title]
	if skill.rank(node) >= node.highest_rank:
		return "%s is at its highest Rank, %d" % [node.title, node.highest_rank]
	if not skill.is_open(node):
		return "Needs " + " or ".join(_ways_into(node))
	if points < 1:
		return _NO_POINTS
	return ""


## What would open `node`, one entry per Connection into it: any one is enough. The number of points is
## left out where it is the one before's: "1 point in Nimble paws", "Sharper carrots". None of them is met,
## so none comes from the Skill itself.
func _ways_into(node: TreeNode) -> PackedStringArray:
	var ways: PackedStringArray = []
	var before := 0
	for connection in node.connections:
		var points_in := "" if connection.points == before else "%d point%s in " % [connection.points, "" if connection.points == 1 else "s"]
		ways.append(points_in + connection.from.title)
		before = connection.points
	return ways


## Takes one point back from `skill`'s Node `node` (see Skill.take_back()). It returns to the points
## left, with those of each Node it cleared. What it took out: the
## Nodes no longer open, cleared of their points, and the Supports of Sockets that lost their point
## or that no longer fit, back in the Collection. Refused while can_customise is false, then for a
## Node that holds no points.
func take_back(skill: Skill, node: TreeNode) -> Answer:
	if not can_customise:
		return Answer.new(why_locked)
	if skill.rank(node) < 1:
		return Answer.new("%s holds no points" % node.title)
	var answer := Answer.new()
	var held := skill.points_held()
	answer.out = skill.take_back(node, answer.cleared)
	points += held - skill.points_held()
	collection.append_array(answer.out)
	points_changed.emit()
	return answer


func _cmd_support(args: PackedStringArray) -> String:
	if args.size() != 1 or args[0] not in Player.PROOF_MODIFIERS:
		return "Usage: support <%s>" % "|".join(Player.PROOF_MODIFIERS.keys())
	add_support(Player.PROOF_MODIFIERS[args[0]])
	return "support %s" % args[0]


func _cmd_socket(args: PackedStringArray) -> String:
	if args.size() != 3 or not (args[2] in Player.PROOF_MODIFIERS or args[2] == "empty"):
		return "Usage: socket <skill> <node> <%s|empty>" % "|".join(Player.PROOF_MODIFIERS.keys())
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var node := _node_at(skill, args[1])
	if node == null or not node.is_socket:
		return _not_a_socket(skill, node)
	var answer: Answer
	if args[2] == "empty":
		answer = unsocket_support(skill, node)
	else:
		var support := Player.PROOF_MODIFIERS[args[2]]
		answer = socket_support(skill, node, support)
		if answer.refusal == _NO_COPY % support.title:
			return "%s. Add one with `support %s`" % [answer.refusal, args[2]]
	if not answer.refusal.is_empty():
		return answer.refusal
	return _and_took_out("socket %s %s %s" % [skill.title, args[1], args[2]], answer)


func _cmd_tree(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: tree <skill>"
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var lines: Array[String] = ["%s: %d/%d. Points left: %d" % [skill.title, skill.points_held(), skill.most_points(), points]]
	var nodes := skill.tree_nodes()
	for index in nodes.size():
		var node := nodes[index]
		var line := "%d %s %d/%d%s" % [index + 1, node.title, skill.rank(node), node.highest_rank, "" if skill.is_open(node) else ", not open"]
		if node in skill.socketed:
			line += ", holds %s" % skill.socketed[node].title
		lines.append(line)
	return "\n".join(lines)


func _cmd_invest(args: PackedStringArray) -> String:
	if args.size() != 2:
		return "Usage: invest <skill> <node>"
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var node := _node_at(skill, args[1])
	if node == null:
		return _how_many_nodes(skill)
	var answer := invest(skill, node)
	if answer.refusal == _NO_POINTS:
		return "%s. Grant some with `grant <n>`" % answer.refusal
	if not answer.refusal.is_empty():
		return answer.refusal
	return "%s: %d/%d. Points left: %d" % [node.title, skill.rank(node), node.highest_rank, points]


func _cmd_takeback(args: PackedStringArray) -> String:
	if args.size() != 2:
		return "Usage: takeback <skill> <node>"
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var node := _node_at(skill, args[1])
	if node == null:
		return _how_many_nodes(skill)
	var answer := take_back(skill, node)
	if not answer.refusal.is_empty():
		return answer.refusal
	return _and_took_out("%s: %d/%d. Points left: %d" % [node.title, skill.rank(node), node.highest_rank, points], answer)


func _cmd_grant(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int() or args[0].to_int() < 1:
		return "Usage: grant <n>"
	points += args[0].to_int()
	return "Points left: %d" % points


## `skill`'s Node numbered `number` from 1, as `tree` lists them, or null for one it doesn't have.
static func _node_at(skill: Skill, number: String) -> TreeNode:
	var nodes := skill.tree_nodes()
	if not number.is_valid_int() or number.to_int() not in range(1, nodes.size() + 1):
		return null
	return nodes[number.to_int() - 1]


## A Node number `skill` doesn't have, as the Console refuses it.
static func _how_many_nodes(skill: Skill) -> String:
	return "%s has %d Nodes: list them with `tree %s`" % [skill.title, skill.tree_nodes().size(), String(skill.name).to_lower()]


## A Node of `skill` that is not a Socket, or null for none, as the Console and socket_support()
## refuse it.
static func _not_a_socket(skill: Skill, node: TreeNode) -> String:
	var numbers: PackedStringArray = []
	var nodes := skill.tree_nodes()
	for index in nodes.size():
		if nodes[index].is_socket:
			numbers.append(str(index + 1))
	return "%s's Sockets are Nodes %s" % [skill.title, ", ".join(numbers)] if not numbers.is_empty() else "%s has no Sockets" % skill.title


## What a change that was done took out, as the Console and the Skill page say it: the Nodes it
## cleared and the Supports that went back to the Collection. Empty when it took nothing out.
static func took_out(answer: Answer) -> String:
	var parts: PackedStringArray = []
	if not answer.cleared.is_empty():
		parts.append("Cleared %s" % _titles(answer.cleared))
	if not answer.out.is_empty():
		parts.append("Back in the collection: %s" % _titles(answer.out))
	return ". ".join(parts)


## `said`, then what the change took out, if anything (see took_out()).
static func _and_took_out(said: String, answer: Answer) -> String:
	var report := took_out(answer)
	return said if report.is_empty() else "%s. %s" % [said, report]


## The titles of `items`, Nodes or Modifiers, joined with commas.
static func _titles(items: Array) -> String:
	var titles: PackedStringArray = []
	for item: Resource in items:
		titles.append(str(item.get(&"title")))
	return ", ".join(titles)
