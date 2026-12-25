class_name StatList
extends Control
## The Stats of the player's Character on the Gear screen, under its Standee: those that help hitting, then
## those that help surviving, beside each other or below where there is no room, each as it is now. While a
## Spare is selected, what wearing it would add or take shows beside it, green for better and red for worse.
## It draws itself.

const FONT_SIZE := 19
const ROW := 26.0
## Narrower than this, its two columns are one.
const TWO_COLUMNS_FROM := 440.0
## How much of the width the left column takes: its words are the longer ones.
const LEFT_SHARE := 0.54
## From the plate's edge to the words, and between the value and its change.
const INSET := 14.0
const GAP := 5.0

var _now: Array[float] = []
var _then: Array[float] = []


## Shows the Stats `satchel` gives now, and what they would be with `instead` worn; null: no change.
func show_stats(satchel: Satchel, instead: Gear) -> void:
	_now.clear()
	_then.clear()
	var on: Array[Gear] = []
	for area: GearPiece.Area in GearPiece.Area.values():
		var gear := instead if instead and instead.piece.area == area else satchel.worn(area)
		if gear:
			on.append(gear)
	for id: Stat.Id in Stat.Id.values():
		_now.append(satchel.stat(id))
		_then.append(satchel.stat_with(id, on))
	queue_redraw()


## What the change of Stat `id` reads, or "" for none.
func change_line(id: Stat.Id) -> String:
	var by := roundi(_then[id] - _now[id])
	return "%+d" % by if by != 0 else ""


## How high it is when `width` wide.
static func height_for(width: float) -> float:
	return ROW * (_rows(width) + 0.7)


static func _rows(width: float) -> int:
	return Stat.WORDS.size() if width < TWO_COLUMNS_FROM else Stat.WORDS.size() / 2


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(get_theme_color(&"ink", &"Sticker"), 0.86))
	if _now.is_empty():
		return
	var font := get_theme_font(&"font", &"HudHintWord")
	var rows := _rows(size.x)
	var middle := size.x * LEFT_SHARE if rows < Stat.WORDS.size() else size.x
	for id: Stat.Id in Stat.Id.values():
		var left := INSET + (middle if id >= rows else 0.0)
		var line := ROW * (id % rows + 1.0)
		draw_string(font, Vector2(left, line), Stat.WORDS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
				get_theme_color(&"text_muted", &"Sticker"))
		var change := change_line(id)
		var better := (_then[id] > _now[id]) != (id == Stat.Id.COOLDOWN)
		var right := (size.x if id >= rows else middle) - INSET
		if change:
			var wide := font.get_string_size(change, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
			draw_string(font, Vector2(right - wide, line), change, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
					get_theme_color(&"green_light" if better else &"red_light", &"Sticker"))
			right -= wide + GAP
		var value := Stat.value_line(id, _now[id])
		var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		draw_string(font, Vector2(right - width, line), value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, get_theme_color(&"text", &"Sticker"))
