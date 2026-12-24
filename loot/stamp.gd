class_name Stamp
extends Resource
## A Stamp (see GLOSSARY.md): a postage stamp the player finds and puts in a Socket of their Gear. While
## that piece is worn, its Modifier applies to every Skill, and its Health and healing to the fox. Each
## grade of a kind is a file of its own in loot/stamps/, named `<kind>_<grade>.tres`.

## The highest grade there is.
const HIGHEST_GRADE := 3
const FOLDER := "res://loot/stamps/"
## Every kind of Stamp, in the order the Gear screen lists them.
const KINDS: Array[StringName] = [&"thorn", &"swallow", &"compass", &"needle", &"pumpkin", &"heart", &"clover"]

## Its kind, one of KINDS, and its grade, 1 to HIGHEST_GRADE.
@export var kind: StringName
@export var grade := 1
## Its name, and what it does in one short line, as the player reads them.
@export var title := ""
@export var line := ""
@export var texture: Texture2D
## What it changes on Skills, or null.
@export var modifier: Modifier
## How much it raises the fox's highest Health, and how much each kill heals.
@export var health := 0.0
@export var heals_on_kill := 0.0


## The Stamp of `of_kind` and `of_grade`, or null if there is none.
static func named(of_kind: StringName, of_grade: int) -> Stamp:
	if of_kind not in KINDS or of_grade < 1 or of_grade > HIGHEST_GRADE:
		return null
	return load("%s%s_%d.tres" % [FOLDER, of_kind, of_grade]) as Stamp


## The same kind one grade higher, or null for the highest.
func next() -> Stamp:
	return named(kind, grade + 1)


## The word it is saved under.
func word() -> String:
	return "%s_%d" % [kind, grade]
