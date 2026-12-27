class_name MapKind
extends Resource
## One Enemy kind as maps use it: from which tier it turns up, and how often.

## The Enemy kind's scene.
@export var enemy: PackedScene
## How often it is drawn, against the other kinds' weights.
@export_range(0.0, 10.0, 0.1, "or_greater") var weight := 1.0
## The first tier it turns up at.
@export_range(1, 2) var tier := 1
## How many stand together where another kind has one: more for a kind that is only dangerous in numbers.
@export_range(1, 6) var together := 1
## The most there may be in one room, or 0 for any number.
@export_range(0, 6) var most_in_room := 0
## Whether it can be a Registered Enemy, and so keep an Exit.
@export var can_be_registered := true
