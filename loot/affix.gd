class_name Affix
extends Resource
## A prefix or a suffix (see GLOSSARY.md): a word in the name of a piece of Gear that says which Stat it
## raises. How much is rolled as the piece drops, between `least` and `most`. Each is a file of its own in
## loot/affixes/.

const FOLDER := "res://loot/affixes/"
## Every one, by its file's name: the prefixes, which help hitting, then the suffixes, which help surviving.
const PREFIXES: Array[StringName] = [&"sharp", &"keen", &"fierce", &"brisk"]
const SUFFIXES: Array[StringName] = [&"roots", &"bark", &"hare", &"dew"]

## The word it is saved under: its file's name.
@export var id: StringName
## What it adds to the name: "Sharp" before it, or "of Roots" after.
@export var word := ""
@export var stat := Stat.Id.DAMAGE
@export var least := 1
@export var most := 1


## The one saved under `wanted`, or null if there is none.
static func named(wanted: StringName) -> Affix:
	return load("%s%s.tres" % [FOLDER, wanted]) as Affix if wanted in PREFIXES or wanted in SUFFIXES else null


func is_prefix() -> bool:
	return id in PREFIXES
