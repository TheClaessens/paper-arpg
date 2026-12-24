class_name RoundStairs
extends Node3D
## Stairs in the Depot that start a Round, with a sign beside them that says at which Depth and with which
## Seal.

## The player's Character walked into them. Emitted once.
signal entered

## The Depth they lead to, or 0 while closed.
var depth := 0

@onready var _exit: Area3D = $Exit
@onready var _sign: Node3D = $Sign
@onready var _number: Label3D = $Sign/Number
@onready var _seal: Label3D = $Sign/Seal
@onready var _ribbon: Sprite3D = $Ribbon


func _ready() -> void:
	close()
	_exit.body_entered.connect(func(_body: Node3D) -> void: entered.emit(), CONNECT_ONE_SHOT)


## Opens them to `to_depth`, whose Round carries `seal`.
func show_depth(to_depth: int, seal: Round.Seal) -> void:
	depth = to_depth
	_number.text = "Depth %d" % depth
	_seal.text = ("%s\n%s" % [Round.SEAL_NAMES[seal], Round.SEAL_LINES[seal]]).strip_edges()
	_exit.monitoring = true
	_ribbon.hide()
	_sign.show()


## Closes them with a ribbon.
func close() -> void:
	depth = 0
	_exit.monitoring = false
	_ribbon.show()
	_sign.hide()
