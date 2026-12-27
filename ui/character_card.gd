class_name CharacterCard
extends Control
## The pause courtyard is a single printed pose. Its interchangeable parts are
## painted on demand from the same Appearance as the moving Standee.

const COURTYARD := preload("res://standin_art/post/menu/courtyard.png")
const ART_SIZE := Vector2(1672, 941)

var appearance: Appearance
var level: CharacterLevel


## Cover the wide screen, keeping all three subjects at the same scale. On
## tablets there is extra paving below the seats and leaves above them.
func picture() -> Rect2:
	var scale_factor := clampf(size.y / ART_SIZE.y, size.x / ART_SIZE.x, 1.12 * size.x / ART_SIZE.x)
	var extent := ART_SIZE * scale_factor
	return Rect2((size - extent) * 0.5, extent)


func _draw() -> void:
	var rect := picture()
	if rect.position.y > 0.0:
		# Extend only the canopy and the paving on tall tablets. The middle includes
		# all three subjects and uses the same uniform scale as the hit rectangles.
		var top := 172.0
		var bottom := 703.0
		var factor := rect.size.y / ART_SIZE.y
		var first := rect.position.y + top * factor
		var last := rect.position.y + bottom * factor
		_band(rect, 0, first, 0, top)
		_band(rect, first, last, top, bottom)
		_band(rect, last, size.y, bottom, ART_SIZE.y)
	else:
		draw_texture_rect(COURTYARD, rect, false)
	if appearance:
		draw_set_transform(rect.position, 0, Vector2.ONE * (rect.size.x / ART_SIZE.x))
		_piece(GearPiece.Area.BACK, Rect2(553, 414, 266, 201))
		_in_front_of_tail()
		_piece(GearPiece.Area.HEADWEAR, Rect2(743, 197, 157, 111))
		_piece(GearPiece.Area.CASTING_PAW, Rect2(816, 398, 73, 62))
		draw_set_transform(Vector2.ZERO)
	if level:
		var at := SafeArea.within_margin(self).position + Vector2(98, 36)
		PostPaper.progress(self, at, level.current, float(level.experience) / level.needed())


func _band(rect: Rect2, y: float, end: float, source: float, until: float) -> void:
	var target := Rect2(rect.position.x, y, rect.size.x, end - y)
	draw_texture_rect_region(COURTYARD, target, Rect2(0, source, ART_SIZE.x, until - source))


## Trace the scarf, bag and seat in the original print. Put this part back over the
## attachment so the cut end of every tail disappears behind the seated fox.
func _in_front_of_tail() -> void:
	var edge := PackedVector2Array([
		Vector2(635, 405), Vector2(640, 434), Vector2(645, 439), Vector2(670, 433),
		Vector2(660, 457), Vector2(660, 474), Vector2(667, 480), Vector2(702, 457),
		Vector2(724, 451), Vector2(742, 450), Vector2(725, 491), Vector2(726, 503),
		Vector2(735, 511), Vector2(751, 516), Vector2(749, 529), Vector2(773, 538),
		Vector2(773, 604), Vector2(730, 613), Vector2(722, 626), Vector2(830, 626), Vector2(830, 405),
	])
	var uv := PackedVector2Array()
	for point in edge:
		uv.append(point / ART_SIZE)
	draw_colored_polygon(edge, Color.WHITE, uv, COURTYARD)


## Fit an illustration in its attachment area. The tail joins at the right,
## the hat sits at the bottom, and the paw closes over the handle.
func _piece(area: GearPiece.Area, box: Rect2) -> void:
	var worn := appearance.worn(area)
	if not worn or (area == GearPiece.Area.CASTING_PAW and worn.is_natural()):
		return
	var tex := worn.texture
	var ratio := box.size / tex.get_size()
	var extent := tex.get_size() * minf(ratio.x, ratio.y)
	var origin := box.get_center() - extent * 0.5
	if area == GearPiece.Area.HEADWEAR:
		origin.y = box.end.y - extent.y
	elif area == GearPiece.Area.BACK:
		origin.x = box.end.x - extent.x
	var shade := Color(get_theme_color(&"post_brown", &"Sticker"), 0.26)
	draw_texture_rect(tex, Rect2(origin + Vector2(0, 4), extent), false, shade)
	draw_texture_rect(tex, Rect2(origin, extent), false)
