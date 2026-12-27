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
	_title.label_settings.font_color = PostPaper.INK if selected else PostPaper.MILK
	_points.label_settings.font_color = PostPaper.RED if selected else PostPaper.GOLD
	queue_redraw()


func _draw() -> void:
	if selected:
		var paper := Rect2(Vector2.ZERO, size).grow(-3.0)
		if has_focus(true):
			draw_style_box(get_theme_stylebox(&"focus", &"Sticker"), paper.grow(-11.0))
			paper = paper.grow(-4.0)
		PostPaper.ticket(self, paper, PostPaper.MILK, PostPaper.GOLD, 3.0, 12.0)
		PostPaper.ticket(self, paper.grow(-6.0), PostPaper.MILK, PostPaper.RED, 1.5, 8.0)
	else:
		var end := Vector2(size.x - 6, size.y + 3)
		draw_dashed_line(Vector2(6, end.y), end, Color(PostPaper.MILK, 0.45), 1.5, 6.0)


func _draw_check() -> void:
	var center := _check.size / 2.0
	_check.draw_circle(center, 17.0, PostPaper.MILK, true, -1.0, true)
	_check.draw_circle(center, 15.0, PostPaper.GREEN, true, -1.0, true)
	_check.draw_polyline([Vector2(9, 17), Vector2(15, 23), Vector2(25, 10)], PostPaper.MILK, 3.5, true)


## The Skill page also uses the invested count and the maximum together.
static func held(of: Skill) -> String:
	return "%d / %d points" % [of.points_held(), of.most_points()] if of.most_points() > 0 else ""
