class_name Drops
extends Node
## Which Drops (see GLOSSARY.md) and how much Gold the player's kills and the chests they open leave: it
## rolls a Drop table (DropTable), step by step, into Stamps and pieces of Gear, and lays them on the
## ground. Two things bend the luck toward the player: a dry spell of ordinary kills ends with a Drop, and
## a kind of Gear they don't have yet is likelier.
## The rules and their reasons are in .scratch/gear-and-loot/spec.md.

const DropScene := preload("res://props/drop.tscn")
const GoldScene := preload("res://props/gold.tscn")
## What an Enemy without a table of its own leaves.
const ORDINARY := preload("res://loot/tables/ordinary.tres")
## After this many ordinary kills in a row without a Drop, the next one leaves one.
const DRY_SPELL := 25
## How much likelier a kind of Gear the player doesn't have is than one they do.
const NEW_PIECE_WEIGHT := 3.0
## How likely a piece of Gear has a Socket, whatever its Rarity.
const SOCKET_CHANCE := 0.1
## The drop level at which rare and epic are as likely as a table says, how much each level above or below
## adds or takes, and the most it can multiply them by.
const LEVEL_AS_WRITTEN := 5
const PER_LEVEL := 0.08
const MOST_FOR_LEVEL := 3.0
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
	leave_from(table, level_of(killed), killed.get_parent(), killed.global_position)


## Rolls `table` at drop level `level` and lays what it leaves around `at`, a spot in the world, under
## `parent`, at the end of this step.
func leave_from(table: DropTable, level: int, parent: Node, at: Vector3) -> void:
	var items := roll(table, level)
	var gold := roll_gold(table)
	if gold > 0 or not items.is_empty():
		_put.call_deferred(items, gold, weakref(parent), at)


## How hard the Level `node` is in counts for how rare its Drops are: its `drop_level`, or 1.
static func level_of(node: Node) -> int:
	while node:
		if &"drop_level" in node:
			return node.get(&"drop_level") as int
		node = node.get_parent()
	return 1


## What `table` leaves in a Level of drop level `level`, now: Stamps and pieces of Gear.
func roll(table: DropTable, level: int) -> Array[Resource]:
	var found: Array[Resource] = []
	if luck <= 0.0:
		return found
	for item in table.always:
		var piece := item as GearPiece
		if piece == null:
			found.append(item)
		elif player.satchel.owns(piece) and not piece.is_special:
			found.append(roll_stamp(table, level)) # it was to teach, and its Enemy came back after a death
		else:
			found.append(_made(piece, table, level, table.always_with_socket))
	for once in table.rolls:
		var due := table.ends_dry_spells and _dry >= DRY_SPELL
		if due or rolls.randf() < table.chance * luck:
			var is_gear := rolls.randf() < table.gear_share
			found.append(roll_gear(table, level) if is_gear else roll_stamp(table, level))
	if not found.is_empty():
		_dry = 0
	elif table.ends_dry_spells:
		_dry += 1
	return found


## How much Gold `table` leaves now.
func roll_gold(table: DropTable) -> int:
	if luck <= 0.0 or rolls.randf() >= table.gold_chance:
		return 0
	return rolls.randi_range(table.gold_least, table.gold_most)


## A piece of Gear from `table`'s pool, likelier one the player doesn't have.
func roll_gear(table: DropTable, level: int) -> Gear:
	var pool := pool_of(table)
	var weights := PackedFloat32Array()
	for piece in pool:
		weights.append(1.0 if player.satchel.owns(piece) else NEW_PIECE_WEIGHT)
	return _made(pool[rolls.rand_weighted(weights)], table, level)


## A Stamp of any kind, its grade by its Rarity.
func roll_stamp(table: DropTable, level: int) -> Stamp:
	var kind := Stamp.KINDS[rolls.randi_range(0, Stamp.KINDS.size() - 1)]
	return Stamp.named(kind, mini(roll_rarity(table, level) + 1, Stamp.HIGHEST_GRADE))


## Its Rarity, by `table`'s chances and the drop level. What a table makes certain stays so.
func roll_rarity(table: DropTable, level: int) -> Rarity.Tier:
	var by := clampf(1.0 + (level - LEVEL_AS_WRITTEN) * PER_LEVEL, 0.0, MOST_FOR_LEVEL)
	var epic := table.epic * by if table.epic < 1.0 else 1.0
	var rare := table.rare * by if table.rare < 1.0 else 1.0
	var at := rolls.randf() - table.legendary * by
	if at < 0.0:
		return Rarity.Tier.LEGENDARY
	if at < epic:
		return Rarity.Tier.EPIC
	return Rarity.Tier.RARE if at < epic + rare else Rarity.Tier.COMMON


## The pieces `table` picks from: its own pool, or every piece but the special ones and the fox's own cap.
## Those found only in Dungeons are for a table that has them, and come first while the player lacks one.
func pool_of(table: DropTable) -> Array[GearPiece]:
	if not table.pool.is_empty():
		return table.pool
	var pool := player.appearance.body.pieces.filter(func(piece: GearPiece) -> bool:
		return not (piece.is_natural() or piece.is_special or piece.is_starting) \
				and (table.dungeon_pieces or not piece.is_dungeon_only))
	var missing := pool.filter(func(piece: GearPiece) -> bool:
		return piece.is_dungeon_only and not player.satchel.owns(piece))
	return pool if missing.is_empty() else missing


func _made(piece: GearPiece, table: DropTable, level: int, with_socket := false) -> Gear:
	var rarity := Rarity.Tier.LEGENDARY if piece.is_special else roll_rarity(table, level)
	var lucky := rolls.randf() < SOCKET_CHANCE
	return Gear.rolled(piece, rarity, 1 if with_socket or lucky else 0, rolls)


# Puts a Drop of each of `items` around `at` under `parent`, and `gold` on the spot itself, unless its Level
# was freed first: then nothing is made, so nothing is left out of the tree.
func _put(items: Array[Resource], gold: int, parent: WeakRef, at: Vector3) -> void:
	var level := parent.get_ref() as Node
	if level == null or not level.is_inside_tree():
		return
	if gold > 0:
		var coins: Gold = GoldScene.instantiate()
		coins.amount = gold
		coins.position = _inside(level, at)
		level.add_child(coins)
	var turn := rolls.randf() * TAU
	for index in items.size():
		var drop: Drop = DropScene.instantiate()
		drop.item = items[index]
		var spot := at
		if items.size() > 1 or gold > 0:
			spot = _clear_spot(at, Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * index / items.size()) * SPREAD)
		drop.position = _inside(level, spot)
		level.add_child(drop)


# `spot` in the world as a place inside `level`.
static func _inside(level: Node, spot: Vector3) -> Vector3:
	return (level as Node3D).to_local(spot) if level is Node3D else spot


# `at` moved by `offset`, or `at` itself when a wall stands in between.
func _clear_spot(at: Vector3, offset: Vector3) -> Vector3:
	var from := at + Vector3.UP * _WALL_RAY_HEIGHT
	var ray := PhysicsRayQueryParameters3D.create(from, from + offset * 1.5, 1) # the `world` layer
	return at + offset if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else at
