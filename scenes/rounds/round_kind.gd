class_name RoundKind
extends Resource
## One Enemy kind as Rounds use it: from which Depth it turns up, and how often.

## The Enemy kind's scene.
@export var enemy: PackedScene
## How often it is drawn, against the other kinds' weights.
@export_range(0.0, 10.0, 0.1, "or_greater") var weight := 1.0
## The first Depth it turns up at.
@export_range(1, 50, 1, "or_greater") var from_depth := 1
## Whether it can be the Registered Enemy that keeps an Exit, and so the Guardian.
@export var keeps_exits := true
