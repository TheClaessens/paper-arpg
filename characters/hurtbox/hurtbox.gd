class_name Hurtbox
extends Area3D
## A Character's Hurtbox (see GLOSSARY.md): the part of it that Skills hit. Skills find it on the
## layers hostile to the Faction of the Character that has them (see around()), and the Character
## puts it on its own Faction's layer. A Hurtbox doesn't look for anything; a Hit that lands on it is
## reported up to the Character through `hit_taken`. Its statics are how Skills and the player find
## Hurtboxes in the world: around() by reach, in_sight() by reach and sight, nearest() by distance.

## A Hit landed on it, pushing along `direction` (a unit vector on the ground). The Character
## reads what the Hit does to it from `hit`.
signal hit_taken(hit: Hit, direction: Vector3)

## The `world` physics layer: walls and props, what blocks walking and sight.
const WORLD := 1 << 0

## What may stop a Hit before it lands (see Guard), or null. Its Character sets it.
var guard: Guard

# ponytail: one physics query, capped at MOST_FOUND and in no order. Past that a Skill misses the
# rest and Auto-aim's nearest is the nearest of those found; around() warns. Ask in rings around
# the centre, or keep a list of Hurtboxes, if a pack ever gets that big.
## The most Hurtboxes around() finds at once.
const MOST_FOUND := 128
## How high above the ground a Character's body is looked for and looked from: around()'s sphere
## and in_sight()'s rays. Above a low prop such as a table (0.31 high), below a wall.
const BODY_HEIGHT := 0.5


## Takes `hit`, pushing along `direction`, and says whether it landed: off every layer (its Character has
## died) it misses, so a second Hit in the frame that killed the Character reports nothing. Each Hurtbox
## rolls for itself whether it is a critical one (see Hit.rolled()). Hit.land() calls it on each Hurtbox;
## if the Hit landed on an Enemy it then plays the impact. A Hit its Guard stops misses too.
func take_hit(hit: Hit, direction: Vector3) -> bool:
	if collision_layer == 0:
		return false
	if guards(direction):
		guard.block()
		return false
	hit_taken.emit(hit.rolled(), direction)
	return true


## Whether its Guard stops a Hit pushing along `direction`.
func guards(direction: Vector3) -> bool:
	return guard != null and guard.stops(direction)


## Whether it is on any of the layers in `mask`: off every layer it is on none.
func is_of_any(mask: int) -> bool:
	return collision_layer & mask != 0


## Whether it is on `faction`'s layer: its Character is of that Faction and can still be hit.
## Off every layer (its Character has died) it is of none.
func is_of(faction: Faction.Id) -> bool:
	return collision_layer & Faction.layer(faction) != 0


## The Hurtbox on the layers in `mask` nearest `spot` on the ground within `reach` of it, or
## null (see nearest_to()).
static func nearest(world: World3D, spot: Vector3, reach: float, mask: int) -> Hurtbox:
	var hurtboxes := around(world, spot, reach, mask)
	var positions: Array[Vector3] = []
	for hurtbox in hurtboxes:
		positions.append(hurtbox.global_position)
	var i := nearest_to(spot, positions, reach)
	return hurtboxes[i] if i >= 0 else null


## Which of `positions` is nearest `spot` on the ground and within `reach` of it, or -1.
static func nearest_to(spot: Vector3, positions: Array[Vector3], reach: float) -> int:
	var best := -1
	var best_distance := reach
	for i in positions.size():
		var distance := Vector2(positions[i].x - spot.x, positions[i].z - spot.z).length()
		if distance <= best_distance:
			best = i
			best_distance = distance
	return best


## Every Hurtbox around() finds within `reach` of `point` on the ground that is in sight of it
## (see GLOSSARY.md): one level ray each at BODY_HEIGHT, from `point` to the Hurtbox, and any wall or
## prop on WORLD it touches blocks. In no particular order, as around().
static func in_sight(world: World3D, point: Vector3, reach: float, mask: int) -> Array[Hurtbox]:
	var seen: Array[Hurtbox] = []
	for hurtbox in around(world, point, reach, mask):
		if sees(world, point, hurtbox.global_position):
			seen.append(hurtbox)
	return seen


## Whether `at` is in sight of `point`: no wall or prop on WORLD on the level ray between them.
static func sees(world: World3D, point: Vector3, at: Vector3) -> bool:
	var eye := point + Vector3.UP * BODY_HEIGHT
	var end := Vector3(at.x, eye.y, at.z)
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, end, WORLD)).is_empty()


## Every Hurtbox in `world` on the layers in `mask` with any part of it within `reach` of
## `centre`, up to MOST_FOUND of them, in no particular order: a warning says when that many were
## found, since any more were left out. The physics engine finds them: the sphere looks for areas
## only, on `mask` only.
static func around(world: World3D, centre: Vector3, reach: float, mask: int) -> Array[Hurtbox]:
	var sphere := SphereShape3D.new()
	sphere.radius = reach
	return _touching(world, sphere, Transform3D(Basis.IDENTITY, centre + Vector3.UP * BODY_HEIGHT), mask)


## As around(), but within `reach` of any point of the line on the ground from `from` to `to`.
static func along(world: World3D, from: Vector3, to: Vector3, reach: float, mask: int) -> Array[Hurtbox]:
	var way := to - from
	if way.length() < 0.001:
		return around(world, from, reach, mask)
	var capsule := CapsuleShape3D.new() # its length is along its y
	capsule.radius = reach
	capsule.height = way.length() + 2.0 * reach
	var lying := Basis(Quaternion(Vector3.UP, way.normalized()))
	return _touching(world, capsule, Transform3D(lying, (from + to) / 2.0 + Vector3.UP * BODY_HEIGHT), mask)


static func _touching(world: World3D, shape: Shape3D, placed: Transform3D, mask: int) -> Array[Hurtbox]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = placed
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var results := world.direct_space_state.intersect_shape(query, MOST_FOUND)
	if results.size() == MOST_FOUND:
		push_warning("One search for Hurtboxes found its most, %d Hurtboxes: any more were left out." % MOST_FOUND)
	var hurtboxes: Array[Hurtbox] = []
	for result in results:
		var hurtbox := result.collider as Hurtbox
		if hurtbox:
			hurtboxes.append(hurtbox)
	return hurtboxes
