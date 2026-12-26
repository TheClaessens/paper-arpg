class_name SavedValue
extends Object
## Reads the values in the file of a Save (see SaveGame), which may be anything: each function gives an
## empty value for one of another type. A file of its own that names no other script, as the Satchel reads
## with it too: naming SaveGame there would have the Satchel load the game scene, and that the Satchel.


## `value` as a whole number, or 0. The file gives every number as a float; what SaveGame.keep() holds has
## whole numbers that aren't floats yet.
static func whole(value: Variant) -> int:
	if value is int:
		return value
	return int(value as float) if value is float else 0


## `value` as a Dictionary, or an empty one.
static func dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


## `value` as an Array, or an empty one.
static func array(value: Variant) -> Array:
	return value if value is Array else []
