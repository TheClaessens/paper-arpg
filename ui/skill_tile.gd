class_name SkillTile
extends Button
## One visible row of the Skill drawer. Selection, focus and a place on the bar
## are independent: ivory paper, a focus outline and a green check respectively.

var skill: Skill # null on Empty
var selected := false

@onready var _stamp: Sticker = $Stamp
@onready var _picture: TextureRect = $Picture
@onready var _check: Control = $InSlot
@onready var _title: Label = $Words/Title
@onready var _points: Label = $Words/Points


func _ready() -> void:
	_check.draw.connect(_draw_check)
	PostPaper.title(_title, 25)
	PostPaper.title(_points, 19)
	_points.label_settings.font = get_theme_font(&"font", &"Button")


func show_skill(shown: Skill, chosen: bool, in_slot: bool) -> void:
	skill = shown
	selected = chosen
	_stamp.paint_skill(skill, "_light")
	_stamp.stripes = &"" if skill else &"empty"
	_picture.texture = skill.icon if skill else null
	_check.visible = in_slot and skill != null
	_title.text = skill.title if skill else "Empty"
	accessibility_name = _title.text
	var spent := skill.points_held() if skill else 0
	_points.visible = spent > 0
	_points.text = "%d invested" % spent
	_title.label_settings.font_color = _title.get_theme_color(&"post_ink" if selected else &"post_cream", &"Sticker")
	_points.label_settings.font_color = _points.get_theme_color(&"post_red" if selected else &"post_gold", &"Sticker")
	queue_redraw()


func _draw() -> void:
	var cream := get_theme_color(&"post_cream", &"Sticker")
	if selected:
		var paper := Rect2(Vector2.ZERO, size).grow(-3.0)
		if has_focus(true):
			draw_style_box(get_theme_stylebox(&"focus", &"Sticker"), paper.grow(-11.0))
			paper = paper.grow(-4.0)
		PostPaper.ticket(self, paper, cream, get_theme_color(&"post_gold", &"Sticker"), 3.0, 12.0)
		PostPaper.ticket(self, paper.grow(-6.0), cream, get_theme_color(&"post_red", &"Sticker"), 1.5, 8.0)
	else:
		var end := Vector2(size.x - 6, size.y + 3)
		draw_dashed_line(Vector2(6, end.y), end, Color(cream, 0.45), 1.5, 6.0)


func _draw_check() -> void:
	var center := _check.size / 2.0
	var cream := _check.get_theme_color(&"post_cream", &"Sticker")
	_check.draw_circle(center, 17.0, cream, true, -1.0, true)
	_check.draw_circle(center, 15.0, _check.get_theme_color(&"post_green", &"Sticker"), true, -1.0, true)
	_check.draw_polyline([Vector2(9, 17), Vector2(15, 23), Vector2(25, 10)], cream, 3.5, true)


## The Skill page also uses the invested count and the maximum together.
static func held(of: Skill) -> String:
	return "%d / %d points" % [of.points_held(), of.most_points()] if of.most_points() > 0 else ""


## `value` with at most two decimals and none trailing: "25", "0.5". The Skills screen and the Skill page
## write a Skill's numbers this way.
static func number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").trim_suffix(".")
