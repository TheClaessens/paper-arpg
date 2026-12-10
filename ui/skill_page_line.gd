class_name SkillPageLine
extends RefCounted
## Where everything on the Skill page's line stands (see GLOSSARY.md, "Skill page"), for one Skill
## in the room the page gives it: the stretches of the line, its ticks, where each path ends, each
## Socket's spot, each Branch's spot and look, and the cost pills. It creates and reads no node:
## the Skill page asks it once per refresh, creates its buttons, tick numbers and cost pills where
## it says, and draws the stretches, ticks and ends.
## A tick for Skill level 1 (the first Fork's, when it opens there), the Sockets, then every Fork of
## the Skill, from the tick of the Skill level that opens it, fanning into its Branches. Forks on the
## line stand on it; the Forks that follow a Branch stack down their column, each path in its own
## lane, and paths that stay apart meet again before the next Fork on the line, or end apart.

## Where the line runs in the page's content, from the frame, but 38 higher, to leave the Socket
## picker room for a caption of two lines under its Socket; and the disc it runs from.
const LINE_Y := 278.0
const DISC_AT := Vector2(116.0, LINE_Y)
## Along the line: the tick for Skill level 1, the first Socket after it, the Sockets apart, and
## from the last Socket to where the first Fork starts.
const FIRST_TICK := 240.0
const FIRST_SOCKET := 124.0
const SOCKET_PITCH := 98.0
const AFTER_SOCKETS := 74.0
## The Forks' columns, one per Skill level from the first Fork's, share the line's room up to
## END_INSET short of the right edge, MAX_COLUMN apart at most. In a column, a Fork's Branches stand
## BRANCH_AT of the way along, and its knot, where its paths meet again, KNOT_GAP past them; paths
## that stayed apart meet JOIN_GAP before the next mark on the line.
const MAX_COLUMN := 240.0
const END_INSET := 8.0
const BRANCH_AT := 0.4
const KNOT_GAP := 20.0
const JOIN_GAP := 28.0
## A Fork's Branches apart down the page: full size on the chosen path, small on a path not taken.
const BRANCH_PITCH := 92.0
const SMALL_PITCH := 64.0
## The Forks that follow a Branch stand under the band that holds the title, the Points pill and a
## caption with no place beside its Branch, at least MIN_GAP apart.
const TREE_TOP := 76.0
const MIN_GAP := 4.0
## A cost pill stands COST_GAP from its tick, or from the tick's number, and short of its Branches.
const COST_GAP := 10.0
## A curve's points, and how far apart points() puts points along the line.
const CURVE_STEPS := 20
const STROKE_STEP := 8.0
## The ring at a path's end.
const END_RADIUS := 10.0

## How a stretch of the line is drawn: in the Skill's colour, open (Text faint), or closed (dashed).
enum Stroke { LIT, OPEN, CLOSED }

## One stretch of the line: its points, and how it is drawn.
class Stretch:
	var points: PackedVector2Array
	var stroke: Stroke

	func _init(along: PackedVector2Array, drawn: Stroke) -> void:
		points = along
		stroke = drawn


## A Skill level's tick: where it stands, its Skill level, and whether that Skill level is reached.
class Tick:
	var at: Vector2
	var skill_level: int
	var reached: bool

	func _init(spot: Vector2, level: int, is_reached: bool) -> void:
		at = spot
		skill_level = level
		reached = is_reached


## A Branch's button: its Fork, where its centre stands, its look, the Skill level its Fork opens
## at, and the Branch its Fork follows when the chosen path doesn't offer it, else null.
class BranchSpot:
	var fork: int
	var branch: Branch
	var at: Vector2
	var look: SkillPageButton.Look
	var opens: int
	var follows: Branch


## A cost pill, by the tick of the next Skill level to buy: ending at `before` at the furthest,
## short of its Fork's Branches, and under the tick's number rather than over the tick when
## `under_number`.
class Cost:
	var tick: Tick
	var before: float
	var under_number: bool


## Each stretch of the line, in the order drawn.
var stretches: Array[Stretch] = []
## Each tick: Skill level 1's first, unless a Fork opening there has its own, then each Fork's, in
## Fork order.
var ticks: Array[Tick] = []
## Where each path ends.
var ends: Array[Vector2] = []
## Where each Socket's centre stands, in Socket order.
var sockets: Array[Vector2] = []
## Each Branch's button, Fork after Fork.
var branches: Array[BranchSpot] = []
## Each cost pill, in Fork order.
var costs: Array[Cost] = []

var _skill: Skill
var _width: float # the content's
var _bottom: float # how far down the Forks that follow a Branch may stand


## Lays out `skill`'s line in content `width` wide, its Forks that follow a Branch above `bottom`.
func _init(skill: Skill, width: float, bottom: float) -> void:
	_skill = skill
	_width = width
	_bottom = bottom
	_build_line()


## Points along every stretch of the line, at most STROKE_STEP apart, straight stretches included.
func points() -> PackedVector2Array:
	var along := PackedVector2Array()
	for stretch in stretches:
		var line := stretch.points
		for index in line.size() - 1:
			var steps := maxi(1, ceili(line[index].distance_to(line[index + 1]) / STROKE_STEP))
			for step in steps:
				along.append(line[index].lerp(line[index + 1], step / float(steps)))
		along.append(line[line.size() - 1])
	return along


## Lays out the line from the disc: tick 1, the Sockets, then every Fork with its Branches.
func _build_line() -> void:
	var lowest := 0 if _skill.forks.is_empty() else _skill.forks[0].skill_level
	for fork in _skill.forks:
		lowest = mini(lowest, fork.skill_level)
	if lowest != 1: # Skill level 1's tick, unless a Fork opening there has its own
		ticks.append(Tick.new(Vector2(FIRST_TICK, LINE_Y), 1, true))
	var first := FIRST_TICK + FIRST_SOCKET
	for index in _skill.sockets:
		sockets.append(Vector2(first + index * SOCKET_PITCH, LINE_Y))
	var x := first + (_skill.sockets - 1) * SOCKET_PITCH + AFTER_SOCKETS
	stretches.append(Stretch.new(PackedVector2Array([DISC_AT, Vector2(x, LINE_Y)]), Stroke.LIT))
	if _skill.forks.is_empty():
		ends.append(Vector2(x, LINE_Y))
		return
	# The last column needs only as far as its knot and the end ring.
	var tail := SkillPageButton.BRANCH_SIZE / 2.0 + KNOT_GAP + END_RADIUS
	var columns := _skill.highest_skill_level() - lowest + BRANCH_AT
	var pitch := minf(MAX_COLUMN, (_width - END_INSET - tail - x) / columns)
	var marks := _marks(x, pitch, lowest)
	var knots: Dictionary[int, Vector2] = {} # each Fork whose paths meet again: where they do
	for fork in _skill.forks.size():
		if not _splits(fork):
			knots[fork] = marks[fork] + Vector2(pitch * BRANCH_AT + SkillPageButton.BRANCH_SIZE / 2.0 + KNOT_GAP, 0.0)
	var fed: Array[int] = [] # the Forks whose knot leads on
	for fork in _skill.forks.size():
		_build_fork(fork, marks, knots, pitch, fed)
	for fork in knots:
		if fork not in fed:
			ends.append(knots[fork])


## Lays out Fork `fork` at its mark: its tick, its cost pill at the next Skill level to buy, the
## stretch that leads to it, and its Branches, each from the mark and on to its knot when its paths
## meet again. A Fork the chosen path doesn't offer is small and dashed.
func _build_fork(fork: int, marks: Dictionary[int, Vector2], knots: Dictionary[int, Vector2], pitch: float, fed: Array[int]) -> void:
	var at := marks[fork]
	var opens := _skill.forks[fork].skill_level
	var offered := _skill.is_offered(fork)
	var open := _skill.is_open(fork)
	var tick := Tick.new(at, opens, open)
	ticks.append(tick)
	if opens == _skill.skill_level + 1 and (offered or not _offered_at(opens)):
		var cost := Cost.new()
		cost.tick = tick
		cost.before = at.x + pitch * BRANCH_AT - SkillPageButton.BRANCH_SIZE / 2.0 - COST_GAP
		cost.under_number = _skill.forks[fork].after == null # under its number, clear of the Sockets
		costs.append(cost)
	var line := Stroke.OPEN if open else Stroke.CLOSED
	var sources := _sources(fork, marks, knots, pitch)
	# Paths that stayed apart meet JOIN_GAP before the mark, and run on to it as one.
	var join := at - Vector2(JOIN_GAP, 0.0) if sources.size() > 1 else at
	var any_lit := false
	for source in sources:
		var from: int = source[0]
		var lit := open and from != -1 and _taken(from) != null and _leads_on(from, fork)
		any_lit = any_lit or lit
		var off_path := from != -1 and not _skill.is_offered(from) # a path not taken stays dashed
		stretches.append(Stretch.new(_curve(source[1] as Vector2, join), Stroke.LIT if lit else Stroke.CLOSED if off_path else line))
		if from != -1 and knots.has(from):
			fed.append(from)
	if join != at:
		stretches.append(Stretch.new(PackedVector2Array([join, at]), Stroke.LIT if any_lit else line))
	var fork_branches := _skill.forks[fork].branches
	var rows := _rows(fork, marks)
	var onward := _next(fork, marks)
	for index in fork_branches.size():
		var branch := fork_branches[index]
		var taken := open and _skill.chosen[fork] == branch
		var spot := Vector2(at.x + pitch * BRANCH_AT, rows[index])
		stretches.append(Stretch.new(_curve(at, spot), Stroke.LIT if taken else line))
		if knots.has(fork):
			var on := taken and onward != -1 and _skill.is_open(onward)
			stretches.append(Stretch.new(_curve(spot, knots[fork]), Stroke.LIT if on else line))
		var placed := BranchSpot.new()
		placed.fork = fork
		placed.branch = branch
		placed.at = spot
		placed.look = SkillPageButton.Look.TAKEN if taken else SkillPageButton.Look.UNTAKEN if open else SkillPageButton.Look.CLOSED
		placed.opens = opens
		placed.follows = null if offered else _skill.forks[fork].after
		branches.append(placed)


## Where each Fork's mark stands: one column per Skill level from `lowest`, `pitch` apart from `x`.
## A Fork on the line stands on it; the Forks that follow a Branch stack down their column, in the
## order of the first Fork's Branch they come from, sharing out the room between TREE_TOP and the
## bottom, so each path keeps its own lane.
func _marks(x: float, pitch: float, lowest: int) -> Dictionary[int, Vector2]:
	var marks: Dictionary[int, Vector2] = {}
	for level in range(lowest, _skill.highest_skill_level() + 1):
		var column := x + (level - lowest) * pitch
		var stacked: Array[int] = []
		for fork in _skill.forks.size():
			if _skill.forks[fork].skill_level != level:
				continue
			if _skill.forks[fork].after == null:
				marks[fork] = Vector2(column, LINE_Y)
			else:
				stacked.append(fork)
		stacked.sort_custom(func(a: int, b: int) -> bool: return _lane(a) < _lane(b) or (_lane(a) == _lane(b) and a < b))
		var tall := 0.0
		for fork in stacked:
			tall += _height(fork)
		var gap := maxf(MIN_GAP, (_bottom - TREE_TOP - tall) / maxf(stacked.size(), 1.0))
		tall += gap * (stacked.size() - 1)
		var y := clampf(LINE_Y - tall / 2.0, TREE_TOP, maxf(TREE_TOP, _bottom - tall))
		for fork in stacked:
			marks[fork] = Vector2(column, y + _height(fork) / 2.0)
			y += _height(fork) + gap
	return marks


## How tall Fork `fork`'s Branches stand, from the top of the first to the bottom of the last.
func _height(fork: int) -> float:
	var small := not _skill.is_offered(fork)
	return (_skill.forks[fork].branches.size() - 1) * (SMALL_PITCH if small else BRANCH_PITCH) \
			+ (SkillPageButton.SMALL_BRANCH if small else SkillPageButton.BRANCH_SIZE)


## Where Fork `fork`'s Branches stand down the page: around its mark, or, for a Fork whose Branches
## each lead to a Fork of their own, in line with those Forks, so each path runs straight on.
func _rows(fork: int, marks: Dictionary[int, Vector2]) -> Array[float]:
	var fork_branches := _skill.forks[fork].branches
	var pitch := BRANCH_PITCH if _skill.is_offered(fork) else SMALL_PITCH
	var rows: Array[float] = []
	for index in fork_branches.size():
		rows.append(marks[fork].y + (index - (fork_branches.size() - 1) / 2.0) * pitch)
	if not _splits(fork):
		return rows
	for index in fork_branches.size():
		for later in _skill.forks.size():
			if _skill.forks[later].after == fork_branches[index] and _sooner_in_lane(later) == -1:
				rows[index] = marks[later].y
	return rows


## Where the stretch into Fork `fork` comes from, each as [the Fork it comes from, and a point]: a
## Fork on the line from the knot of every Fork the Skill level before whose paths meet again (none
## for the first Fork: the line from the disc leads to it); a Fork that follows a Branch from the
## knot of the Fork before it in its lane, or else from that Branch's button, `pitch` being a column.
func _sources(fork: int, marks: Dictionary[int, Vector2], knots: Dictionary[int, Vector2], pitch: float) -> Array[Array]:
	var sources: Array[Array] = []
	var after := _skill.forks[fork].after
	var level := _skill.forks[fork].skill_level
	if after == null:
		for other in knots:
			if _skill.forks[other].skill_level == level - 1:
				sources.append([other, knots[other]])
		return sources
	var before := _sooner_in_lane(fork)
	if before != -1 and knots.has(before):
		return [[before, knots[before]]]
	var parent := _offering(after)
	var row := _rows(parent, marks)[_skill.forks[parent].branches.find(after)]
	return [[parent, Vector2(marks[parent].x + pitch * BRANCH_AT, row)]] # where _build_fork puts it


## The latest Fork in Fork `fork`'s lane at a lower Skill level, other than the one its lane starts
## from, or -1.
func _sooner_in_lane(fork: int) -> int:
	var found := -1
	for other in _skill.forks.size():
		var level := _skill.forks[other].skill_level
		if other != fork and _skill.forks[other].after != null and _lane(other) == _lane(fork) \
				and level < _skill.forks[fork].skill_level and (found == -1 or level > _skill.forks[found].skill_level):
			found = other
	return found


## Which lane Fork `fork` runs in: the place, among the first Fork's Branches, of the one its path
## starts from. A Fork on the line runs in none (-1).
func _lane(fork: int) -> int:
	var after := _skill.forks[fork].after
	if after == null:
		return -1
	var parent := _offering(after)
	return _skill.forks[parent].branches.find(after) if _skill.forks[parent].after == null else _lane(parent)


## The Fork that offers `branch`.
func _offering(branch: Branch) -> int:
	for fork in _skill.forks.size():
		if branch in _skill.forks[fork].branches:
			return fork
	return -1


## Whether a Fork follows one of Fork `fork`'s Branches: its paths go their own ways, with no knot.
func _splits(fork: int) -> bool:
	for other in _skill.forks:
		if other.after != null and other.after in _skill.forks[fork].branches and _offering(other.after) == fork:
			return true
	return false


## The Fork the path through Fork `fork` reaches next, or -1: the next in its lane, or the next on
## the line.
func _next(fork: int, marks: Dictionary[int, Vector2]) -> int:
	var found := -1
	for other in _skill.forks.size():
		var level := _skill.forks[other].skill_level
		if level <= _skill.forks[fork].skill_level or (found != -1 and level >= _skill.forks[found].skill_level):
			continue
		if _skill.forks[other].after == null or _sooner_in_lane(other) == fork \
				or _skill.forks[other].after in _skill.forks[fork].branches:
			found = other
	return found if marks.has(found) else -1


## Whether the path through Fork `from` leads on to Fork `fork`.
func _leads_on(from: int, fork: int) -> bool:
	var after := _skill.forks[fork].after
	return after == null or after == _taken(from) or _sooner_in_lane(fork) == from


## The Branch taken in Fork `fork`: chosen there while it is open, else null.
func _taken(fork: int) -> Branch:
	return _skill.chosen[fork] if _skill.is_open(fork) else null


## Whether a Fork that opens at `skill_level` is offered on the chosen path.
func _offered_at(skill_level: int) -> bool:
	for fork in _skill.forks.size():
		if _skill.forks[fork].skill_level == skill_level and _skill.is_offered(fork):
			return true
	return false


## Points along a curve from `from` to `to` that leaves and arrives level, as the frame's lines do.
static func _curve(from: Vector2, to: Vector2) -> PackedVector2Array:
	var reach := Vector2((to.x - from.x) / 2.0, 0.0)
	var points := PackedVector2Array()
	for step in CURVE_STEPS + 1:
		points.append(from.bezier_interpolate(from + reach, to - reach, to, step / float(CURVE_STEPS)))
	return points
