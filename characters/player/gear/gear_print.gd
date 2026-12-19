class_name GearPrint
extends RefCounted
## Lays out one print of an Appearance as a tree of 2D nodes for a SubViewport to draw once: a pose
## of the Standee or a Portrait. It follows `draw` in the art guide's reference compositor
## (tools/art/fox_gear/preview.html) step for step, so the two can be read side by side. Every node
## sits in the print's frame: from the foot for a pose, from the top left for a Portrait. Where the
## compositor clips a piece to a mask, a Polygon2D draws the mask itself, textured with the piece.

## The shared paper, by JoinPaper.Kind, after the layered edge a TEAR adds when Exaggerated.
const FIBRES := preload("res://standin_art/fox_gear/paper/fibres.png")
const LAYERS := preload("res://standin_art/fox_gear/paper/layers.png")
const REPAIRS: Dictionary[JoinPaper.Kind, Texture2D] = {
	JoinPaper.Kind.TAPE: preload("res://standin_art/fox_gear/paper/tape.png"),
	JoinPaper.Kind.GLUE: preload("res://standin_art/fox_gear/paper/glue.png"),
	JoinPaper.Kind.STAPLE: preload("res://standin_art/fox_gear/paper/staple.png"),
}
const SHADOW := preload("res://characters/player/gear/paper_shadow.gdshader")
## The close shadow's colour, and how far it falls below its paper for each pixel of blur.
const SHADOW_COLOUR := Color("351503c9")
const SHADOW_DROP := 0.8
## A TEAR's height for each pixel of its own: fibres when Distinct, the layered edge and the broader
## fibres over it when Exaggerated, and their shadows' blur.
const TEAR_FIBRES := 1.05
const TEAR_LAYERS := 1.75
const TEAR_BROAD_FIBRES := 1.18
const TEAR_SHADOW := 3.0
const TEAR_LAYERS_SHADOW := 6.0


## Pose `index` of `body` wearing `headwear` (null: a bare head), `paw` and `back`, its Joins
## Exaggerated or Distinct. Scaled to the body's resolution, the foot at the bottom centre.
static func pose(body: GearBody, index: int, headwear: GearPiece, paw: GearPiece, back: GearPiece,
		exaggerated: bool) -> Node2D:
	var canvas := Node2D.new()
	canvas.transform = Transform2D(0.0, body.print_reach * body.resolution).scaled_local(
			Vector2.ONE * body.resolution)
	var art := body.poses[index]
	# The Back, behind the body and clear of its legs.
	var keep: Array[PackedVector2Array] = []
	if not art.back_mask.is_empty():
		keep.append(art.back_mask)
	_cut_out(canvas, back.texture, back.placement(index), keep)
	_sprite(canvas, art.texture, Transform2D.IDENTITY.scaled(Vector2.ONE * art.scale).translated_local(-art.foot))
	# Only its front part, the winding key, crosses the cape.
	if not back.front.is_empty():
		var front := back.placement(index) * back.front
		var key: Array[PackedVector2Array] = [front]
		if not art.back_mask.is_empty():
			key = Geometry2D.intersect_polygons(front, art.back_mask)
		_cut_out(canvas, back.texture, back.placement(index), key)
	_paper(canvas, back, index, Transform2D.IDENTITY, exaggerated)
	if headwear:
		var crown := Vector2(art.crown.x, art.crown.y)
		_headwear(canvas, headwear, index, Transform2D(deg_to_rad(art.crown.z), (crown - art.foot) * art.scale),
				exaggerated)
	var wrist := Transform2D(0.0, (Vector2(art.wrist.x, art.wrist.y) - art.foot) * art.scale)
	if art.wrist_reflected:
		wrist = wrist.scaled_local(Vector2(-1.0, 1.0))
	if art.fireball: # behind the paw, before the wrist turns
		_sprite(canvas, body.fireball, wrist.translated_local(paw.fireball_offset).scaled_local(
				Vector2.ONE * body.fireball_scale).translated_local(-body.fireball_pivot))
	wrist = wrist.rotated_local(deg_to_rad(art.wrist.z))
	_cut_out(canvas, paw.texture, wrist * paw.placement(index), [wrist * body.wrist_mask])
	_paper(canvas, paw, index, wrist, exaggerated)
	return canvas


## Where `area` shows on pose `index` of `body` wearing `piece` there (null: a bare head), in the
## print's pixels from the foot as pose() lays them out: the middle of the piece's illustration, or
## the crown of a bare head.
static func middle(body: GearBody, index: int, area: GearPiece.Area, piece: GearPiece) -> Vector2:
	var art := body.poses[index]
	var anchor := Transform2D.IDENTITY # the Back's: the foot
	if area == GearPiece.Area.HEADWEAR:
		anchor = Transform2D(deg_to_rad(art.crown.z), (Vector2(art.crown.x, art.crown.y) - art.foot) * art.scale)
	elif area == GearPiece.Area.CASTING_PAW:
		anchor = Transform2D(0.0, (Vector2(art.wrist.x, art.wrist.y) - art.foot) * art.scale)
		if art.wrist_reflected:
			anchor = anchor.scaled_local(Vector2(-1.0, 1.0))
		anchor = anchor.rotated_local(deg_to_rad(art.wrist.z))
	if piece == null:
		return anchor.origin
	return anchor * piece.placement(index) * (piece.texture.get_size() / 2.0)


## Expression `expression` of `body`'s Portrait wearing `headwear` (null: a bare head).
static func portrait(body: GearBody, expression: Portrait.ExpressionId, headwear: GearPiece,
		exaggerated: bool) -> Node2D:
	var canvas := Node2D.new()
	_sprite(canvas, body.portrait.texture_for(expression), Transform2D(0.0, body.head_offset))
	if headwear:
		var crown := body.head_offset + Vector2(body.portrait_crown.x, body.portrait_crown.y)
		_headwear(canvas, headwear, -1, Transform2D(deg_to_rad(body.portrait_crown.z), crown).scaled_local(
				Vector2.ONE * body.portrait_scale), exaggerated)
	return canvas


## Headwear on its crown: the torn edge under the brim, the hat, then what shows above the brim.
static func _headwear(canvas: Node2D, headwear: GearPiece, index: int, crown: Transform2D, exaggerated: bool) -> void:
	_paper(canvas, headwear, index, crown, exaggerated, true)
	_sprite(canvas, headwear.texture, crown * headwear.placement(index))
	_paper(canvas, headwear, index, crown, exaggerated)


## The paper at `piece`'s Join that goes `under` it or over it. A natural part has none.
static func _paper(canvas: Node2D, piece: GearPiece, index: int, anchor: Transform2D, exaggerated: bool,
		under := false) -> void:
	var join := piece.join_in(index)
	var frame := anchor * Transform2D(deg_to_rad(join.z), Vector2(join.x, join.y))
	for paper in piece.join_paper:
		if paper.under != under:
			continue
		var at := frame * Transform2D(deg_to_rad(paper.angle), paper.centre)
		var width := paper.share * join.w if paper.share > 0.0 else paper.size.x
		match paper.kind:
			JoinPaper.Kind.TEAR:
				if exaggerated:
					_detail(canvas, LAYERS, at, Vector2(width, paper.size.y * TEAR_LAYERS), 1.0, TEAR_LAYERS_SHADOW)
					_detail(canvas, FIBRES, at, Vector2(width, paper.size.y * TEAR_BROAD_FIBRES), 1.0, 0.0)
				else:
					_detail(canvas, FIBRES, at, Vector2(width, paper.size.y * TEAR_FIBRES), 1.0, TEAR_SHADOW)
			JoinPaper.Kind.FIBRES:
				var height := paper.exaggerated_height if exaggerated and paper.exaggerated_height > 0.0 else paper.size.y
				_detail(canvas, FIBRES, at, Vector2(width, height), paper.opacity, paper.shadow)
			_:
				if exaggerated:
					_detail(canvas, REPAIRS[paper.kind], at, Vector2(width, paper.size.y), paper.opacity, paper.shadow)


## Paper stretched over a `size` rectangle centred on `at`, over a close shadow `blur` pixels wide.
static func _detail(canvas: Node2D, texture: Texture2D, at: Transform2D, size: Vector2, opacity: float,
		blur: float) -> void:
	var place := at.scaled_local(size / texture.get_size()).translated_local(-texture.get_size() / 2.0)
	if blur > 0.0:
		var shadow := _sprite(canvas, texture, Transform2D(0.0, Vector2(0.0, blur * SHADOW_DROP)) * place)
		var material := ShaderMaterial.new()
		material.shader = SHADOW
		# The blur is in the print's pixels, whatever the paper's stretch or a Portrait's scale.
		var stretch := Vector2(place.x.length(), place.y.length()) * texture.get_size()
		material.set_shader_parameter(&"sigma", Vector2(blur, blur) / 2.0 / stretch)
		material.set_shader_parameter(&"shade", SHADOW_COLOUR)
		material.set_shader_parameter(&"opacity", opacity)
		shadow.material = material
	_sprite(canvas, texture, place).modulate.a = opacity


static func _sprite(parent: Node2D, texture: Texture2D, place: Transform2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.transform = place
	parent.add_child(sprite)
	return sprite


## `texture` placed by `place`, but only inside each polygon of `keep` (in the print's frame). None:
## all of it. Outside its own pixels, a texture reads as its transparent margin.
static func _cut_out(canvas: Node2D, texture: Texture2D, place: Transform2D,
		keep: Array[PackedVector2Array]) -> void:
	if keep.is_empty():
		_sprite(canvas, texture, place)
	for polygon in keep:
		var cut := Polygon2D.new()
		cut.texture = texture
		cut.polygon = polygon
		cut.uv = place.affine_inverse() * polygon
		canvas.add_child(cut)
