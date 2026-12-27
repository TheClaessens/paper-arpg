class_name Depot
extends Node3D
## The two counters at the Depot open the same menu on different pages.

signal visited(bench: bool)

const VIEW_HEIGHT := 7.5
const QUAY := [
	["Hookjaw’s got the ferry cable.", "I’ll pin the hook to a post in the net sheds."],
	["The lower steps are under water.", "I saw a gap in the waves. I can get through."],
	["The crab’s wrapped the cable round its claw.", "I’ll draw it away from the ferry."],
]
const TOWER := [
	["The chart went to the archive by mistake.", "I’ll get there before the Cutter does."],
	["The Binder’s taken the chart up Survey Walk.", "Then I’m heading up the steps."],
	["The chart’s caught between the rollers.", "I’ll stop the press."],
]
const MAPS := [
	["The chart fits the map device.", "I’ll check the ferry and the tower."],
	["One crossing left to mark.", "I’ll take the other route."],
	["The Floodgate’s open.", "I’ll take a look downstream."],
]

@onready var postmaster: Villager = $Postmaster


func _ready() -> void:
	_watch($Bench/Exit as Area3D, true)
	_watch($Routes/Exit as Area3D, false)


func _watch(counter: Area3D, bench: bool) -> void:
	counter.body_entered.connect(func(body: Node3D) -> void:
		# Physics can still report the arena Exit at the same coordinates on arrival.
		if counter.global_position.distance_to(body.global_position) < 1.6:
			visited.emit(bench))


func welcome(progress: SaveGame) -> void:
	($Bench/Sign/Label as Label3D).text = "Workbench"
	($Routes/Sign/Label as Label3D).text = "Map device" if progress.act == 4 else "Routes"
	var exchange: Array = QUAY[progress.step]
	if progress.act == 3:
		exchange = TOWER[progress.step]
	elif progress.act == 4:
		exchange = MAPS[mini(progress.clears.size(), 2)]
	var conversation := postmaster.conversation.duplicate_deep() as Conversation
	for index in conversation.lines.size():
		conversation.lines[index].text = exchange[index]
	postmaster.conversation = conversation
