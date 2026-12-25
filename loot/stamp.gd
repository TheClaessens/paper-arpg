class_name Stamp
extends Resource
## A Stamp (see GLOSSARY.md): a postage stamp the player finds and puts in a Socket of their Gear. While
## that piece is worn, its Modifier applies to every Skill, and what else it does to the fox. It changes how Skills
## behave; plain numbers are for Stats (Stat). Each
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
## The share of its speed the fox gains for Satchel.HASTE_SECONDS after each kill, and how likely a Skill is
## ready again at once, from 0 to 1.
@export var hastens := 0.0
@export_range(0.0, 1.0) var ready_chance := 0.0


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
