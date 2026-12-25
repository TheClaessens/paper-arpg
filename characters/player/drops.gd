class_name Drops
extends Node
## Which Drops (see GLOSSARY.md) the player's kills and the chests they open leave: it rolls a Drop table
## (DropTable) into Stamps and pieces of Gear, and lays them on the ground. Two things bend the luck toward
## the player: a dry spell of ordinary kills ends with a Drop, and Gear they don't have yet is likelier.
## The rules and their reasons are in .scratch/gear-and-loot/spec.md.

const DropScene := preload("res://props/drop.tscn")
## What an Enemy without a table of its own leaves.
const ORDINARY := preload("res://loot/tables/ordinary.tres")
## After this many ordinary kills in a row without a Drop, the next one leaves one.
const DRY_SPELL := 12
## How much likelier a piece the player doesn't have is than one that opens a Socket.
const NEW_PIECE_WEIGHT := 3.0
## How likely a new piece of Gear has a Socket.
const SOCKET_CHANCE := 1.0 / 3.0
## How far from the spot several Drops spread, in world units.
const SPREAD := 0.8
## How high the ray that looks for a wall between the spot and a Drop runs.
const _WALL_RAY_HEIGHT := 0.5

## Multiplies the chance of every roll: 0 for no Drops at all.
@export var luck := 1.0

## Where its rolls come from: a generator randomized as it is made, as Game.seeds is. A test seeds
## it to pin what drops.
var rolls := RandomNumberGenerator.new()
## The Player, which hands itself over when ready.
var player: Player

var _dry := 0 # ordinary kills since the last Drop


## Rolls for `killed` and leaves its Drops where it stands, in its Level. Once per Enemy. Added at the
## end of the physics step: the killing Hit may land while the physics engine is reporting, when an Area
## can't enter the tree.
func leave(killed: Character) -> void:
	var enemy := killed as Enemy
	if enemy:
		if enemy.has_dropped:
			return
		enemy.has_dropped = true
	var table: DropTable = enemy.drops if enemy and enemy.drops else ORDINARY
	lay(roll(table, level_of(killed)), killed.get_parent(), killed.global_position)


## Lays `items` around `at`, a spot in the world, under `parent`, at the end of this step.
func lay(items: Array[Resource], parent: Node, at: Vector3) -> void:
	if not items.is_empty():
		_put.call_deferred(items, weakref(parent), at)


## How hard the Level `node` is in counts for the grade of its Stamps: its `drop_level`, or 1.
static func level_of(node: Node) -> int:
	while node:
		if &"drop_level" in node:
			return node.get(&"drop_level") as int
		node = node.get_parent()
	return 1


## What `table` leaves in a Level of drop level `level`, now.
func roll(table: DropTable, level: int) -> Array[Resource]:
	var found: Array[Resource] = []
	if luck <= 0.0:
		return found
	level += table.grade_bonus
	for item in table.always:
		# A piece they already have, as after a death took them back: a Stamp instead.
		found.append(roll_stamp(level + 2) if item is GearPiece and player.satchel.owns(item as GearPiece) else item)
	for piece in table.pieces:
		found.append(roll_piece(found, table.opens_sockets, level, table.dungeon_pieces))
	for once in table.rolls:
		var due := table.ends_dry_spells and _dry >= DRY_SPELL
		if due or rolls.randf() < table.chance * luck:
			found.append(roll_piece(found, false, level) if rolls.randf() < table.gear_share else roll_stamp(level))
	if not found.is_empty():
		_dry = 0
	elif table.ends_dry_spells:
		_dry += 1
	return found


## Whether a copy of `piece` found now has a Socket: a piece that always has one, another copy of one the
## player owns, and any piece while they own none with a Socket. Otherwise it is luck.
func has_socket(piece: GearPiece) -> bool:
	var satchel := player.satchel
	return piece.sockets > 0 or satchel.owns(piece) or not satchel.has_sockets() or rolls.randf() < SOCKET_CHANCE


## A piece of Gear that isn't in `besides`: likelier one the player doesn't have, unless `opens_sockets`
## asks for one that opens a Socket, a worn one with a power first. In a `dungeon` one found only there and
## not yet owned comes first. With every piece found and open, a
## Stamp a grade better.
func roll_piece(besides: Array[Resource], opens_sockets: bool, level: int, dungeon := false) -> Resource:
	var satchel := player.satchel
	var pool: Array[GearPiece] = []
	for piece in player.appearance.body.pieces:
		if not (piece.is_natural() or piece.is_special or piece.power_line.is_empty() or piece in besides or (piece.is_dungeon_only and not dungeon)) and (not satchel.owns(piece) or satchel.can_open_socket(piece)):
			pool.append(piece)
	if opens_sockets:
		var owned := pool.filter(func(piece: GearPiece) -> bool: return satchel.owns(piece) and not piece.power.is_empty())
		var worn := owned.filter(func(piece: GearPiece) -> bool: return satchel.is_worn(piece))
		if not owned.is_empty():
			pool.assign(owned if worn.is_empty() else worn)
	if dungeon and pool.any(func(piece: GearPiece) -> bool: return piece.is_dungeon_only and not satchel.owns(piece)):
		pool = pool.filter(func(piece: GearPiece) -> bool: return piece.is_dungeon_only and not satchel.owns(piece))
	if pool.is_empty():
		var stamp := roll_stamp(level)
		return stamp.next() if stamp.next() else stamp
	var weights := PackedFloat32Array()
	for piece in pool:
		weights.append(1.0 if satchel.owns(piece) else NEW_PIECE_WEIGHT)
	return pool[rolls.rand_weighted(weights)]


## A Stamp of any kind, its grade by `level`: the second from level 3 on and the third from 8, likelier
## the higher.
func roll_stamp(level: int) -> Stamp:
	var third := clampf((level - 7) * 0.04, 0.0, 0.35)
	var second := clampf((level - 2) * 0.07, 0.0, 0.5)
	var at := rolls.randf()
	var grade := 3 if at < third else 2 if at < third + second else 1
	return Stamp.named(Stamp.KINDS[rolls.randi_range(0, Stamp.KINDS.size() - 1)], grade)


# Puts a Drop of each of `items` around `at` under `parent`, unless its Level was freed first: then nothing
# is made, so nothing is left out of the tree.
func _put(items: Array[Resource], parent: WeakRef, at: Vector3) -> void:
	var level := parent.get_ref() as Node
	if level == null or not level.is_inside_tree():
		return
	var turn := rolls.randf() * TAU
	for index in items.size():
		var drop: Drop = DropScene.instantiate()
		drop.item = items[index]
		drop.has_socket = drop.item is GearPiece and has_socket(drop.item as GearPiece)
		var spot := at
		if items.size() > 1:
			spot = _clear_spot(at, Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * index / items.size()) * SPREAD)
		drop.position = (level as Node3D).to_local(spot) if level is Node3D else spot # before it enters: a player standing there takes it at once
		level.add_child(drop)


# `at` moved by `offset`, or `at` itself when a wall stands in between.
func _clear_spot(at: Vector3, offset: Vector3) -> Vector3:
	var from := at + Vector3.UP * _WALL_RAY_HEIGHT
	var ray := PhysicsRayQueryParameters3D.create(from, from + offset * 1.5, 1) # the `world` layer
	return at + offset if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else at
