extends SceneTree
## Folds the scenery of a Level: makes the painted models placed in a pieces scene into two meshes per
## room, so the Level draws a room full of them in two goes. Run it after moving, adding or removing one.
##
##   godot --path . --script res://tools/fold_scenery.gd -- res://scenes/first_act/garden_gate_pieces.tscn
##
## Each child of the pieces scene's root is a room, holding models made by tools/paint_scenery.py. Room
## `Camp` of `garden_gate_pieces.tscn` becomes `garden_gate_scenery/camp_solid.res`, the models, and
## `camp_fringe.res`, the cards behind them. The Level shows both, and has its own collision boxes: move
## those by hand, then re-bake its navmesh (tools/bake_navmesh.gd, with `flat`).
## A room's pieces come from one folder, standin_art/<level>, whose paintings are one sheet.
## A model is painted for one direction. Turn a copy, tip it or stretch it a little and it looks different
## from the others; turn it more than some 20 degrees and an unpainted side shows.
## The Level panel's Finish does the same in the editor.
## Needs a window, never --headless: a headless run reads no meshes.
## Keep project class names out of this file: a --script entry point compiles before autoloads exist.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].ends_with("_pieces.tscn"):
		printerr("Usage: --script res://tools/fold_scenery.gd -- <..._pieces.tscn>")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		printerr("fold_scenery needs a window: run it without --headless.")
		quit(1)
		return
	var pieces := (load(args[0]) as PackedScene).instantiate() as Node3D
	root.add_child(pieces)
	await process_frame # until then nothing is in the tree
	# Loaded only now, when the autoloads exist (see above).
	var folded: bool = load("res://addons/level_editor/scenery_fold.gd").call(&"fold", pieces, args[0])
	quit(0 if folded else 1)
