class_name Trapdoor
extends DugEarth
## The hole Burrow dug in at, with its Node for it: it stays open a while, and the first Enemy on it drops
## in to the waist and is stuck there for a moment (see Character.slow()). Then it closes. It lies in the
## world beside its Character, so it outlives them; a Level change frees it.

## How near its middle an Enemy falls in, in world units.
const REACH := 0.6
## How deep the one stuck in it stands, in world units.
const WAIST := 0.4

## How long it stays open and how long it holds the one who falls in, in seconds, and the layers of whom it
## catches. Set before it enters the tree.
var open_for := 0.0
var holds_for := 0.0
var mask := 0

var _caught: Character # who is stuck in it: null, or freed meanwhile


func _physics_process(delta: float) -> void:
	if _caught == null: # still open
		open_for -= delta
		_catch(Hurtbox.nearest(get_world_3d(), global_position, REACH, mask))
	else:
		holds_for -= delta
	var over := open_for <= 0.0 if _caught == null else holds_for <= 0.0
	if over or (_caught and _caught.health.is_dead()):
		_let_go()
		set_physics_process(false)
		sink()


func _exit_tree() -> void:
	_let_go()


func _catch(hurtbox: Hurtbox) -> void:
	if hurtbox == null:
		return
	_caught = hurtbox.get_parent()
	_caught.slow(self, 1.0)
	_caught.standee.pose(-WAIST, 0.0)


func _let_go() -> void:
	if is_instance_valid(_caught):
		_caught.slow(self, 0.0)
		_caught.standee.end_pose()
	_caught = null
