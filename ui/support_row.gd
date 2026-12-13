class_name SupportRow
extends Button
## One row of the Socket picker (see GLOSSARY.md) in a Socket's panel on the Skill page: a Support's
## icon, its title, and its state, which says why it can't be chosen; or the Empty row, which takes
## the Support out and leaves the Socket its point (rule 17). What is in the Socket carries the green
## "IN SOCKET" pill; a row that can't be chosen is faded, and choosing it says why.

## How a row that can't be chosen is faded: a tint, not a colour.
const DIM := Color(1.0, 1.0, 1.0, 0.4)

## The Support it shows, or null for the Empty row.
var support: Modifier


func _ready() -> void:
	($Row/InSocket/Sticker as Sticker).face = &"green"
	($Row/InSocket/Margin/Text as Label).text = "IN SOCKET"


## Shows `shown` of `skill`, or the Empty row for null, `in_socket` or not, with `state`
## ("Not Projectile"), faded if `fits` is false.
func show_support(skill: Skill, shown: Modifier, in_socket: bool, state: String, fits: bool) -> void:
	support = shown
	var disc := $Row/Disc/Sticker as Sticker
	if shown:
		disc.paint_skill(skill)
	else: # an empty place, like an empty Skill slot's
		disc.face_type = &"Sticker"
		disc.face = &"empty_on_dark"
	disc.line = &"ink" if shown else &"empty_on_dark_line"
	disc.hatched = shown != null
	($Row/Disc/Icon as TextureRect).texture = shown.icon if shown else null
	($Row/Words/Title as Label).text = shown.title if shown else "Empty"
	($Row/Words/State as Label).text = state
	($Row/Words/State as Label).visible = state != ""
	($Row/InSocket as Control).visible = in_socket
	modulate = Color.WHITE if fits else DIM
	tooltip_text = shown.title if shown else "Empty"
