class_name GearPiece
extends Resource
## What the fox wears in one area of its Appearance (see GLOSSARY.md): a piece of Gear, or the natural
## paw or tail that Gear replaces. It brings its illustration and where it meets the fox in each pose;
## the fox's GearBody says where each area sits on each pose. A natural part has no `word` and no Join.
##
## Units follow the art guide (docs/art/references/fox-gear/README.md): pixels of the assembled
## print facing right, x right, y down, clockwise degrees. The illustration is moved so `pivot`
## lands on the area's anchor, then scaled, turned and offset by its place.

## The three areas of an Appearance. Saved as a number: only add at the end.
enum Area { HEADWEAR, CASTING_PAW, BACK }

@export var area := Area.HEADWEAR
## The word `gear` takes for it, such as `airmail`. Empty for a natural part: `none` restores that.
@export var word: StringName
## Its name and one line about it, as the Gear screen shows them.
@export var title := ""
@export_multiline var description := ""
## What it does while worn, as one line on the Gear screen, and the Modifiers that do it: they join every
## activation of the fox's Skills. Both empty for a piece with no power.
@export_multiline var power_line := ""
@export var power: Array[Modifier] = []
## Powers no Modifier can say. How many percent more Damage it grows to, 1 for each kill of a Round.
@export var grows_to := 0.0
## How much Damage its quills do to everyone around when the fox is hit.
@export var quills := 0.0
## Whether a carrot picked up flies at the nearest Enemy.
@export var throws_carrots := false
## How many Sockets every copy is found with. With 0 it is luck whether it has one (Drops.SOCKET_CHANCE).
## Another copy opens one more, up to Satchel.MOST_SOCKETS.
@export var sockets := 0
## Whether only a table that names it leaves it: the one piece an Act ends with.
@export var is_special := false
## Whether only a table with `dungeon_pieces` rolls it.
@export var is_dungeon_only := false
@export var texture: Texture2D
## The point of the illustration, in its own pixels, that lands on its place.
@export var pivot := Vector2.ZERO
## Where the pivot lands from the area's anchor (x, y) and the turn in degrees (z), in every pose.
@export var place := Vector3.ZERO
@export var scale := Vector2.ONE
## One place and scale per pose, in the GearBody's pose order, instead of the two above. Empty:
## the same in every pose, as Headwear is.
@export var pose_places: PackedVector3Array
@export var pose_scales: PackedVector2Array
## Back: the part drawn again in front of the body (the winding key), a polygon in illustration pixels.
@export var front: PackedVector2Array
## Casting paw: where the Fireball's pivot sits during the Gather, from the wrist.
@export var fireball_offset := Vector2.ZERO
## Where the Join's paper goes from the area's anchor (x, y), its turn in degrees (z) and its
## length (w), in every pose, or one per pose in `pose_joins`.
@export var join := Vector4.ZERO
@export var pose_joins: PackedVector4Array
## The paper at the Join, in the Join's frame. A natural part has none.
@export var join_paper: Array[JoinPaper] = []


## Whether it is the fox's own, a paw or a tail, and not Gear.
func is_natural() -> bool:
	return word == &""


## Where the illustration's pixels go in `pose` (-1: a Portrait), from the area's anchor.
func placement(pose: int) -> Transform2D:
	var at := pose_places[pose] if pose >= 0 and not pose_places.is_empty() else place
	var size := pose_scales[pose] if pose >= 0 and not pose_scales.is_empty() else scale
	return (Transform2D(deg_to_rad(at.z), Vector2(at.x, at.y)) * Transform2D.IDENTITY.scaled(size)
			).translated_local(-pivot)


## The Join in `pose` (-1: a Portrait): x, y, degrees and length from the area's anchor.
func join_in(pose: int) -> Vector4:
	return pose_joins[pose] if pose >= 0 and not pose_joins.is_empty() else join
