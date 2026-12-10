class_name Build
extends Node
## The player's Build (see GLOSSARY.md): the part that isn't a Skill's own, the collection of
## Supports, the points left and whether changes are allowed now, and the five changes to the
## player's Skills' Sockets, Branches and Skill levels. Each Skill keeps its own part and its own
## rules (Skill.socket(), Skill.choose()); the Build is the one thing that changes them for the
## player. It registers the Console commands over them.
## The Player hands it its Character (see character) when ready; it finds nothing by itself.

## What the Console says when a change to a Skill is refused inside a Dungeon.
const LOCKED := "Changes wait until you are outside a Dungeon"


## What lowering a Skill level took out (see lower_skill_level()).
class Lowered:
	## The Branches cleared from the Forks it closed, in Fork order.
	var branches: Array[Branch] = []
	## The Supports that stopped fitting and went back to the collection.
	var supports: Array[Modifier] = []


## The player's collection of Supports (see GLOSSARY.md): one entry per copy that sits in no
## Socket. A copy is here or in one Socket, never both, and never lost (see socket_support()).
var supports: Array[Modifier] = []
## The points it has left to buy Skill levels with: one per Character level gained (see
## Player._on_killed()), and any the `points` Console command grants.
var points := 0
## Whether the player's Skills' Sockets, Branches and Skill levels can change: false while the Level
## is a Dungeon, which the game scene says (see Game.change_level()).
var can_customise := true
## The player's Character, whose Skills it changes. Handed over by the Player in its _ready().
var character: Character


# Registered while in the tree, so a reloaded scene's new Build takes the command over.
func _enter_tree() -> void:
	Console.register(&"support", _cmd_support, "support <name>: add a copy of a proof Modifier to the player's collection of Supports (debug: Drops add them in play).")
	Console.register(&"socket", _cmd_socket, "socket <skill> <1-n> <name|empty>: put a Support from the collection in a Skill's Socket, or empty it.")
	Console.register(&"points", _cmd_points, "points <n>: grant points to buy Skill levels with (debug: Character levels grant them in play).")
	Console.register(&"raise", _cmd_raise, "raise <skill>: spend a point to raise a Skill's Skill level by one.")
	Console.register(&"lower", _cmd_lower, "lower <skill>: lower a Skill's Skill level by one, getting its point back.")
	Console.register(&"branch", _cmd_branch, "branch <skill> <fork> <n|none>: choose a Branch in a Skill's Fork, or empty it.")


## Puts one more copy of `support` in the collection: a Drop picked up, or the `support` command.
func add_support(support: Modifier) -> void:
	supports.append(support)


## Puts a copy of `support` in `skill`'s Socket `index`: from the collection, or moved from the
## Skill's other Socket, where it already sits (see Skill.socket()). Whatever the Socket held goes
## back to the collection. Whether it went in: not while can_customise is false, nor without a copy
## in the collection or on the Skill, nor when the Skill refuses it.
func socket_support(skill: Skill, index: int, support: Modifier) -> bool:
	var moving := support in skill.socketed
	if not can_customise or not (moving or support in supports):
		return false
	var left_over := skill.socket(index, support)
	if left_over == support:
		return false
	if not moving:
		supports.erase(support) # one copy
	if left_over:
		supports.append(left_over)
	return true


## The copies of Supports socketed on the player's Skills other than `skill`: each Skill that
## holds any, with its Supports in Socket order. Found by walking the Sockets; nothing is stored.
func socketed_elsewhere(skill: Skill) -> Dictionary[Skill, Array]:
	var found: Dictionary[Skill, Array] = {}
	for other in character.skills:
		if other == skill:
			continue
		for support in other.socketed:
			if support:
				if other not in found:
					found[other] = []
				found[other].append(support)
	return found


## Empties `skill`'s Socket `index`, putting what it held back in the collection. Whether it was
## allowed: not while can_customise is false.
func unsocket_support(skill: Skill, index: int) -> bool:
	if not can_customise:
		return false
	var out := skill.unsocket(index)
	if out:
		supports.append(out)
	return true


## Spends a point to raise `skill`'s Skill level by one, on any of the player's Skills, slotted or
## not. Whether it was raised: not while can_customise is false, nor without a point, nor at the
## Skill's highest Skill level (see Skill.highest_skill_level()), so no point buys a Skill level
## above every Fork (see why_not_raised()). One whose Fork follows a Branch left unchosen opens
## nothing on that path.
func raise_skill_level(skill: Skill) -> bool:
	if not can_customise or points < 1 or skill.skill_level >= skill.highest_skill_level():
		return false
	points -= 1
	skill.skill_level += 1
	return true


## Lowers `skill`'s Skill level by one and gives its point back. The Forks that open at the Skill
## level it leaves close: their Branches are cleared, with their Synergies, and Supports that stop
## fitting go back to the collection. What it took out, or null when refused: while can_customise
## is false, or at Skill level 1.
func lower_skill_level(skill: Skill) -> Lowered:
	if not can_customise or skill.skill_level <= 1:
		return null
	var lowered := Lowered.new()
	for fork in skill.forks.size():
		var branch := skill.chosen[fork]
		# Only a Fork that opens at the level it leaves can hold a Branch, as those above are closed.
		if branch and skill.forks[fork].skill_level >= skill.skill_level:
			lowered.branches.append(branch)
			lowered.supports.append_array(skill.choose(fork, null)) # while the Fork is still open
	skill.skill_level -= 1
	supports.append_array(lowered.supports)
	points += 1
	return lowered


## Chooses `branch` in `skill`'s Fork `fork`, or empties the Fork with null (see Skill.choose()),
## adding the Branches it let go of to `let_go`. Supports that stop fitting go back to the
## collection: they are what it returns. Refused, changing nothing and returning none, while
## can_customise is false or when the Skill refuses.
func choose_branch(skill: Skill, fork: int, branch: Branch, let_go: Array[Branch] = []) -> Array[Modifier]:
	if not can_customise:
		return []
	var out := skill.choose(fork, branch, let_go)
	supports.append_array(out)
	return out


func _cmd_support(args: PackedStringArray) -> String:
	if args.size() != 1 or args[0] not in Player.PROOF_MODIFIERS:
		return "Usage: support <%s>" % "|".join(Player.PROOF_MODIFIERS.keys())
	add_support(Player.PROOF_MODIFIERS[args[0]])
	return "support %s" % args[0]


func _cmd_socket(args: PackedStringArray) -> String:
	if args.size() != 3 or not args[1].is_valid_int() or not (args[2] in Player.PROOF_MODIFIERS or args[2] == "empty"):
		return "Usage: socket <skill> <1-n> <%s|empty>" % "|".join(Player.PROOF_MODIFIERS.keys())
	var skill := character.skill_named(args[0])
	if skill == null:
		return character.unknown_skill(args[0])
	var index := args[1].to_int() - 1
	if index not in range(skill.sockets):
		return "%s has %d Sockets" % [skill.title, skill.sockets]
	if not can_customise:
		return LOCKED
	if args[2] == "empty":
		unsocket_support(skill, index)
	else:
		var support := Player.PROOF_MODIFIERS[args[2]]
		var lacking := skill.fits(support)
		if not lacking.is_empty():
			return "%s doesn't fit %s: not %s" % [support.title, skill.title, ", ".join(lacking)]
		if not socket_support(skill, index, support):
			return "No %s in the collection: add one with `support %s`" % [args[2], args[2]]
	return "socket %s %d %s" % [skill.title, index + 1, args[2]]


func _cmd_points(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int() or args[0].to_int() < 1:
		return "Usage: points <n>"
	points += args[0].to_int()
	return "Points: %d" % points


func _cmd_raise(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: raise <skill>"
	var skill := character.skill_named(args[0])
	if skill == null:
		return character.unknown_skill(args[0])
	if not raise_skill_level(skill):
		return why_not_raised(skill)
	return "%s: Skill level %d. Points: %d" % [skill.title, skill.skill_level, points]


## Why raise_skill_level() refuses `skill` now, as the Console and the Skill page say it, or empty
## when it wouldn't.
func why_not_raised(skill: Skill) -> String:
	if not can_customise:
		return LOCKED
	if skill.skill_level >= skill.highest_skill_level():
		return "%s is at its highest Skill level, %d" % [skill.title, skill.skill_level]
	if points < 1:
		return "No points left: each Character level gives one, or grant some with `points <n>`"
	return ""


func _cmd_lower(args: PackedStringArray) -> String:
	if args.size() != 1:
		return "Usage: lower <skill>"
	var skill := character.skill_named(args[0])
	if skill == null:
		return character.unknown_skill(args[0])
	if not can_customise:
		return LOCKED
	var lowered := lower_skill_level(skill)
	if lowered == null:
		return "%s is at Skill level 1, the lowest" % skill.title
	return _and_took_out("%s: Skill level %d. Points: %d" % [skill.title, skill.skill_level, points], lowered.branches, lowered.supports)


func _cmd_branch(args: PackedStringArray) -> String:
	var usage := "Usage: branch <skill> <fork> <n|none>"
	if args.size() != 3 or not args[1].is_valid_int() or not (args[2].is_valid_int() or args[2] == "none"):
		return usage
	var skill := character.skill_named(args[0])
	if skill == null:
		return character.unknown_skill(args[0])
	var fork := args[1].to_int() - 1
	if fork not in range(skill.forks.size()):
		return "%s has %d Forks" % [skill.title, skill.forks.size()]
	var offered := skill.forks[fork].branches
	var branch: Branch = null
	if args[2] != "none":
		var index := args[2].to_int() - 1
		if index not in range(offered.size()):
			return "Fork %d of %s has %d Branches" % [fork + 1, skill.title, offered.size()]
		branch = offered[index]
	if not can_customise:
		return LOCKED
	if not skill.is_offered(fork):
		return "Fork %d of %s follows %s" % [fork + 1, skill.title, skill.forks[fork].after.title]
	if not skill.is_open(fork):
		return "Fork %d of %s opens at Skill level %d" % [fork + 1, skill.title, skill.forks[fork].skill_level]
	var let_go: Array[Branch] = []
	var out := choose_branch(skill, fork, branch, let_go)
	return _and_took_out("branch %s %d: %s" % [skill.title, fork + 1, branch.title if branch else "none"], let_go, out)


## What a change took out, as the Console and the Skill page say it: the Branches it cleared and
## the Supports that went back to the collection. Empty when it took nothing out.
static func took_out(branches: Array[Branch], out: Array[Modifier]) -> String:
	var parts: PackedStringArray = []
	if not branches.is_empty():
		parts.append("Cleared %s" % _titles(branches))
	if not out.is_empty():
		parts.append("Back in the collection: %s" % _titles(out))
	return ". ".join(parts)


## `said`, then what the change took out, if anything (see took_out()).
static func _and_took_out(said: String, branches: Array[Branch], out: Array[Modifier]) -> String:
	var report := took_out(branches, out)
	return said if report.is_empty() else "%s. %s" % [said, report]


## The titles of `items`, Branches or Modifiers, joined with commas.
static func _titles(items: Array) -> String:
	var titles: PackedStringArray = []
	for item: Resource in items:
		titles.append(str(item.get(&"title")))
	return ", ".join(titles)
