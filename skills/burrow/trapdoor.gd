class_name Trapdoor
extends DugEarth
## The hole Burrow dug in at, with its Node for it: it stays open a while, and the first Enemy on it drops
## in to the waist and is stuck there for a moment (see Character.slow()), or until something knocks it out.
## Then it closes. It lies in the world beside its Character, so it outlives them; a Level change frees it.

## The group every Trapdoor is in, so that two never hold the same Enemy.
const GROUP := &"trapdoors"
## How near its middle an Enemy falls in, in world units.
const REACH := 0.6
## How far from its middle the one stuck in it is out of it: a little farther, so a nudge frees nobody.
const OUT := 0.8
## How deep the one stuck in it stands, in world units.
const WAIST := 0.4
## How long it takes them to slide in, in seconds.
const SLIDE := 0.12

## How long it stays open and how long it holds the one who falls in, in seconds, and the layers of whom it
## catches. Set before it enters the tree.
var open_for := 0.0
var holds_for := 0.0
var mask := 0

var _caught: Character # who is stuck in it: null, or freed meanwhile


func _ready() -> void:
	super()
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	if _caught == null: # still open
		open_for -= delta
		_catch()
	else:
		holds_for -= delta
	var over := open_for <= 0.0 if _caught == null else holds_for <= 0.0
	if over or (_caught and not _is_in_it(_caught)):
		_let_go()
		set_physics_process(false)
		sink()


func _exit_tree() -> void:
	_let_go()


## Whether `someone` is alive and still on it: a Knockback can push them off.
func _is_in_it(someone: Character) -> bool:
	var off := someone.global_position - global_position
	return not someone.health.is_dead() and Vector2(off.x, off.z).length() <= OUT


## Catches the nearest one on it that no other Trapdoor holds, if there is one.
func _catch() -> void:
	var free: Array[Character] = []
	var positions: Array[Vector3] = []
	for hurtbox in Hurtbox.around(get_world_3d(), global_position, REACH, mask):
		var someone: Character = hurtbox.get_parent()
		if not _is_held(someone):
			free.append(someone)
			positions.append(hurtbox.global_position)
	var nearest := Hurtbox.nearest_to(global_position, positions, REACH)
	if nearest < 0:
		return
	_caught = free[nearest]
	_caught.slow(self, 1.0)
	_caught.standee.pose(-WAIST, 0.0)
	var middle := Vector3(global_position.x, _caught.global_position.y, global_position.z)
	create_tween().tween_property(_caught, ^"global_position", middle, SLIDE)


func _is_held(someone: Character) -> bool:
	for trapdoor: Trapdoor in get_tree().get_nodes_in_group(GROUP):
		if trapdoor._caught == someone:
			return true
	return false


func _let_go() -> void:
	if is_instance_valid(_caught):
		_caught.slow(self, 0.0)
		_caught.standee.end_pose()
	_caught = null
