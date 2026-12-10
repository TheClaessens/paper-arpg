class_name Build
extends Node
## The player's Build (see GLOSSARY.md): the part that isn't a Skill's own, the Collection of
## Supports, the points left and whether changes are allowed now, and the five changes to the
## player's Skills' Sockets, Branches and Skill levels. Each Skill keeps its own part and its own
## rules (Skill.socket(), Skill.choose()); the Build is the one thing that changes them for the
## player. Each change answers the same way (see Answer), and each refusal is worded here once.
## It registers the Console commands over them.
## The Player hands itself to it (see player) when ready; it finds nothing by itself.

## Why a change to a Skill is refused inside a Dungeon, before every other reason.
const LOCKED := "Changes wait until you are outside a Dungeon"
## Why raising is refused without a point to spend. The Console names its `points` command after it.
const _NO_POINTS := "No points left: each Character level gives one"
## Why socketing is refused without a copy, with the Support's title. The Console names its
## `support` command after it.
const _NO_COPY := "No copy of %s in the Collection"


## How the Build answers each of its five changes: either refused, saying why, and changing
## nothing, or done, with what it took out, which may be nothing.
class Answer:
	## Why the change was refused, as one sentence, or empty when it was done.
	var refusal := ""
	## The Branches the change let go of, in Fork order.
	var let_go: Array[Branch] = []
	## The Supports the change took out of their Sockets, back in the Collection now.
	var out: Array[Modifier] = []

	func _init(why := "") -> void:
		refusal = why


## The player's Collection of Supports (see GLOSSARY.md): one entry per copy that sits in no
## Socket. A copy is here or in one Socket, never both, and never lost (see socket_support()).
var collection: Array[Modifier] = []
## The points it has left to buy Skill levels with: one per Character level gained (see
## Player._on_killed()), and any the `points` Console command grants.
var points := 0
## Whether the player's Skills' Sockets, Branches and Skill levels can change: false while the Level
## is a Dungeon, which the game scene says (see Game.change_level()).
var can_customise := true
## The Player, whose Skills it changes. It hands itself over in its _ready(). The five changes
## don't need it.
var player: Player


# Registered while in the tree, so a reloaded scene's new Build takes the command over.
func _enter_tree() -> void:
	Console.register(&"support", _cmd_support, "support <name>: add a copy of a proof Modifier to the player's collection of Supports (debug: Drops add them in play).")
	Console.register(&"socket", _cmd_socket, "socket <skill> <1-n> <name|empty>: put a Support from the collection in a Skill's Socket, or empty it.")
	Console.register(&"points", _cmd_points, "points <n>: grant points to buy Skill levels with (debug: Character levels grant them in play).")
	Console.register(&"raise", _cmd_raise, "raise <skill>: spend a point to raise a Skill's Skill level by one.")
	Console.register(&"lower", _cmd_lower, "lower <skill>: lower a Skill's Skill level by one, getting its point back.")
	Console.register(&"branch", _cmd_branch, "branch <skill> <fork> <n|none>: choose a Branch in a Skill's Fork, or empty it.")


## Puts one more copy of `support` in the Collection: a Drop picked up, or the `support` command.
func add_support(support: Modifier) -> void:
	collection.append(support)


## Puts a copy of `support` in `skill`'s Socket `index`: from the Collection, or moved from the
## Skill's other Socket, where it already sits (see Skill.socket()). Whatever the Socket held goes
## back to the Collection: that is what it took out. Refused while can_customise is false, then
## for a Support that doesn't fit the Skill (see Skill.fits()), then without a copy in the
## Collection or on the Skill.
func socket_support(skill: Skill, index: int, support: Modifier) -> Answer:
	if not can_customise:
		return Answer.new(LOCKED)
	if index not in range(skill.sockets): # a mistake only a caller makes: the Console checks first
		return Answer.new(_how_many_sockets(skill))
	var lacking := skill.fits(support)
	if not lacking.is_empty():
		return Answer.new("%s doesn't fit %s: not %s" % [support.title, skill.title, ", ".join(lacking)])
	var moving := support in skill.socketed
	if not (moving or support in collection):
		return Answer.new(_NO_COPY % support.title)
	var answer := Answer.new()
	var left_over := skill.socket(index, support)
	if not moving:
		collection.erase(support) # one copy
	if left_over:
		collection.append(left_over)
		answer.out.append(left_over)
	return answer


## The copies of Supports socketed on the player's Skills other than `skill`: each Skill that
## holds any, with its Supports in Socket order. Found by walking the Sockets; nothing is stored.
func socketed_elsewhere(skill: Skill) -> Dictionary[Skill, Array]:
	var found: Dictionary[Skill, Array] = {}
	for other in player.skills:
		if other == skill:
			continue
		for support in other.socketed:
			if support:
				if other not in found:
					found[other] = []
				found[other].append(support)
	return found


## Empties `skill`'s Socket `index`, putting what it held back in the Collection: what it took
## out, none for an empty Socket. Refused only while can_customise is false.
func unsocket_support(skill: Skill, index: int) -> Answer:
	if not can_customise:
		return Answer.new(LOCKED)
	var answer := Answer.new()
	var out := skill.unsocket(index)
	if out:
		collection.append(out)
		answer.out.append(out)
	return answer


## Spends a point to raise `skill`'s Skill level by one, on any of the player's Skills, slotted or
## not. Refused while can_customise is false, then for a reason of its own (see why_not_raised()),
## so no point buys a Skill level above every Fork. One whose Fork follows a Branch left unchosen
## opens nothing on that path. It takes nothing out.
func raise_skill_level(skill: Skill) -> Answer:
	var why := LOCKED if not can_customise else why_not_raised(skill)
	if not why.is_empty():
		return Answer.new(why)
	points -= 1
	skill.skill_level += 1
	return Answer.new()


## Why raise_skill_level() refuses `skill` for a reason of its own, the Dungeon lock left aside,
## or empty when it has none: at its highest Skill level (see Skill.highest_skill_level()), then
## without a point. The Skill page fades + by it.
func why_not_raised(skill: Skill) -> String:
	if skill.skill_level >= skill.highest_skill_level():
		return "%s is at its highest Skill level, %d" % [skill.title, skill.skill_level]
	if points < 1:
		return _NO_POINTS
	return ""


## Lowers `skill`'s Skill level by one and gives its point back. The Forks that open at the Skill
## level it leaves close: their Branches are cleared, with their Synergies, and Supports that stop
## fitting go back to the Collection; both are what it took out. Refused while can_customise is
## false, then for a reason of its own (see why_not_lowered()).
func lower_skill_level(skill: Skill) -> Answer:
	var why := LOCKED if not can_customise else why_not_lowered(skill)
	if not why.is_empty():
		return Answer.new(why)
	var answer := Answer.new()
	for fork in skill.forks.size():
		var branch := skill.chosen[fork]
		# Only a Fork that opens at the level it leaves can hold a Branch, as those above are closed.
		if branch and skill.forks[fork].skill_level >= skill.skill_level:
			answer.let_go.append(branch)
			answer.out.append_array(skill.choose(fork, null)) # while the Fork is still open
	skill.skill_level -= 1
	collection.append_array(answer.out)
	points += 1
	return answer


## Why lower_skill_level() refuses `skill` for a reason of its own, the Dungeon lock left aside,
## or empty when it has none: at Skill level 1. The Skill page fades − by it.
func why_not_lowered(skill: Skill) -> String:
	if skill.skill_level <= 1:
		return "%s is at Skill level 1, the lowest" % skill.title
	return ""


## Chooses `branch` in `skill`'s Fork `fork`, or empties the Fork with null (see Skill.choose()).
## What it took out: the Branches it let go of, and the Supports that stopped fitting, back in the
## Collection. Choosing what is already chosen takes nothing out. Refused while can_customise is
## false, then for a Fork that follows a Branch not chosen, then for a Fork not open yet.
func choose_branch(skill: Skill, fork: int, branch: Branch) -> Answer:
	if not can_customise:
		return Answer.new(LOCKED)
	# Mistakes only a caller makes: the Console checks first.
	if fork not in range(skill.forks.size()):
		return Answer.new(_how_many_forks(skill))
	if branch and branch not in skill.forks[fork].branches:
		return Answer.new(_how_many_branches(skill, fork))
	if not skill.is_offered(fork):
		var after := skill.forks[fork].after.title
		return Answer.new("This Fork follows %s: choose %s first" % [after, after])
	if not skill.is_open(fork):
		return Answer.new("This Fork opens at Skill level %d" % skill.forks[fork].skill_level)
	var answer := Answer.new()
	answer.out = skill.choose(fork, branch, answer.let_go)
	collection.append_array(answer.out)
	return answer


func _cmd_support(args: PackedStringArray) -> String:
	if args.size() != 1 or args[0] not in Player.PROOF_MODIFIERS:
		return "Usage: support <%s>" % "|".join(Player.PROOF_MODIFIERS.keys())
	add_support(Player.PROOF_MODIFIERS[args[0]])
	return "support %s" % args[0]


func _cmd_socket(args: PackedStringArray) -> String:
	if args.size() != 3 or not args[1].is_valid_int() or not (args[2] in Player.PROOF_MODIFIERS or args[2] == "empty"):
		return "Usage: socket <skill> <1-n> <%s|empty>" % "|".join(Player.PROOF_MODIFIERS.keys())
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var index := args[1].to_int() - 1
	if index not in range(skill.sockets):
		return _how_many_sockets(skill)
	var answer: Answer
	if args[2] == "empty":
		answer = unsocket_support(skill, index)
	else:
		var support := Player.PROOF_MODIFIERS[args[2]]
		answer = socket_support(skill, index, support)
		if answer.refusal == _NO_COPY % support.title:
			return "%s. Add one with `support %s`" % [answer.refusal, args[2]]
	if not answer.refusal.is_empty():
		return answer.refusal
	return "socket %s %d %s" % [skill.title, index + 1, args[2]]


func _cmd_points(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int() or args[0].to_int() < 1:
		return "Usage: points <n>"
	points += args[0].to_int()
	return "Points: %d" % points


func _cmd_raise(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: raise <skill>"
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var answer := raise_skill_level(skill)
	if answer.refusal == _NO_POINTS:
		return "%s. Grant some with `points <n>`" % answer.refusal
	if not answer.refusal.is_empty():
		return answer.refusal
	return "%s: Skill level %d. Points: %d" % [skill.title, skill.skill_level, points]


func _cmd_lower(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: lower <skill>"
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var answer := lower_skill_level(skill)
	if not answer.refusal.is_empty():
		return answer.refusal
	return _and_took_out("%s: Skill level %d. Points: %d" % [skill.title, skill.skill_level, points], answer)


func _cmd_branch(args: PackedStringArray) -> String:
	var usage := "Usage: branch <skill> <fork> <n|none>"
	if args.size() != 3 or not args[1].is_valid_int() or not (args[2].is_valid_int() or args[2] == "none"):
		return usage
	var skill := player.skill_named(args[0])
	if skill == null:
		return player.unknown_skill(args[0])
	var fork := args[1].to_int() - 1
	if fork not in range(skill.forks.size()):
		return _how_many_forks(skill)
	var offered := skill.forks[fork].branches
	var branch: Branch = null
	if args[2] != "none":
		var index := args[2].to_int() - 1
		if index not in range(offered.size()):
			return _how_many_branches(skill, fork)
		branch = offered[index]
	var answer := choose_branch(skill, fork, branch)
	if not answer.refusal.is_empty():
		return answer.refusal
	return _and_took_out("branch %s %d: %s" % [skill.title, fork + 1, branch.title if branch else "none"], answer)


## A Socket number `skill` doesn't have, as the Console and socket_support() refuse it.
static func _how_many_sockets(skill: Skill) -> String:
	return "%s has %d Sockets" % [skill.title, skill.sockets]


## A Fork number `skill` doesn't have, as the Console and choose_branch() refuse it.
static func _how_many_forks(skill: Skill) -> String:
	return "%s has %d Forks" % [skill.title, skill.forks.size()]


## A Branch `skill`'s Fork `fork` doesn't offer, as the Console and choose_branch() refuse it.
static func _how_many_branches(skill: Skill, fork: int) -> String:
	return "Fork %d of %s has %d Branches" % [fork + 1, skill.title, skill.forks[fork].branches.size()]


## What a change that was done took out, as the Console and the Skill page say it: the Branches it
## let go of and the Supports that went back to the Collection. Empty when it took nothing out.
static func took_out(answer: Answer) -> String:
	var parts: PackedStringArray = []
	if not answer.let_go.is_empty():
		parts.append("Cleared %s" % _titles(answer.let_go))
	if not answer.out.is_empty():
		parts.append("Back in the collection: %s" % _titles(answer.out))
	return ". ".join(parts)


## `said`, then what the change took out, if anything (see took_out()).
static func _and_took_out(said: String, answer: Answer) -> String:
	var report := took_out(answer)
	return said if report.is_empty() else "%s. %s" % [said, report]


## The titles of `items`, Branches or Modifiers, joined with commas.
static func _titles(items: Array) -> String:
	var titles: PackedStringArray = []
	for item: Resource in items:
		titles.append(str(item.get(&"title")))
	return ", ".join(titles)
