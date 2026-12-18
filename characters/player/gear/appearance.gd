class_name Appearance
extends Node
## The fox's Appearance (see GLOSSARY.md): its Headwear, casting paw and Back, and whether its Joins
## show Distinct or Exaggerated. One Appearance holds for the whole play session: it outlasts Level
## changes, defeat and a new player scene, and only relaunching the game restores the launch one.
## The `gear` console command is the only way to change it in this experiment.
##
## It prints the poses of the fox's Standee, its Portraits and the pause menu's crop, and every view
## shows the same textures: `frames`, `portrait` and `pause_crop`. A change prints them all again,
## once, in SubViewports, and a few frames later writes the new pixels into the same textures, all
## in one frame, so each view shows them without being told: no pose restarts, no Line advances,
## no menu closes.

## The textures hold the Appearance last chosen.
signal printed

const STRAIGHT_ALPHA := preload("res://characters/player/gear/straight_alpha.tres")
const AREAS: Dictionary[StringName, GearPiece.Area] = {
	&"hat": GearPiece.Area.HEADWEAR,
	&"paw": GearPiece.Area.CASTING_PAW,
	&"back": GearPiece.Area.BACK,
}

## The artwork the fox's Gear fits.
@export var body: GearBody
## The Appearance at launch and after `gear reset`: a piece's word for each area, `none` for the
## natural part or a bare head. Joins start Exaggerated, the treatment the developer chose.
@export var launch: Dictionary[GearPiece.Area, StringName] = {
	GearPiece.Area.HEADWEAR: &"postal",
	GearPiece.Area.CASTING_PAW: &"none",
	GearPiece.Area.BACK: &"none",
}

# The session's choices, kept by the script so a new player scene keeps them. An area left out
# wears its launch piece.
static var _chosen: Dictionary[GearPiece.Area, StringName] = {}
static var _exaggerated := true
# `gear random`'s own numbers, so gameplay's random sequence never moves.
static var _dice := _new_dice()

# The prints, kept by the script too: a new player scene shows the last one from its first frame,
# while it prints its own, instead of a blank fox.
static var _frames: SpriteFrames
static var _portrait: Portrait
static var _pause_crop: AtlasTexture
static var _textures: Array[ImageTexture] = [] # the poses in the body's order, then the six Expressions
var _printing := false # a print is under way
var _again := false # the Appearance changed during it


## The Standee's poses, one frame each, named after its animations.
var frames: SpriteFrames:
	get:
		_make_textures()
		return _frames

## The fox's Portrait, wearing its Headwear.
var portrait: Portrait:
	get:
		_make_textures()
		return _portrait

## The part of the Idle print the pause menu shows.
var pause_crop: AtlasTexture:
	get:
		_make_textures()
		return _pause_crop


func _enter_tree() -> void:
	Console.register(&"gear", _cmd_gear, _usage())
	# A print stops when the Appearance leaves the tree: back in it, print what it wears now.
	if is_node_ready():
		_print()


func _ready() -> void:
	_print()


## The piece worn in `area`, or null for a bare head.
func worn(area: GearPiece.Area) -> GearPiece:
	return body.piece(area, _word_for(area))


func is_exaggerated() -> bool:
	return _exaggerated


## Wears what `word` names in `area` (`none`: the natural part or a bare head). False if nothing
## fits that word there. Choosing what is worn changes nothing.
func wear(area: GearPiece.Area, word: StringName) -> bool:
	if word != &"none" and body.piece(area, word) == null:
		return false
	if _word_for(area) != word:
		_chosen[area] = word
		_print()
	return true


func set_exaggerated(exaggerated: bool) -> void:
	if exaggerated != _exaggerated:
		_exaggerated = exaggerated
		_print()


## Back to the launch Appearance, keeping the treatment for comparison.
func reset() -> void:
	var before := _words()
	_chosen.clear()
	if _words() != before:
		_print()


## Every Appearance this body can wear, as a word per area. Headwear first, bare head last.
func catalogue() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var hats: Array[StringName] = []
	for hat in body.pieces_for(GearPiece.Area.HEADWEAR):
		hats.append(hat.word)
	hats.append(&"none")
	for hat in hats:
		for back in body.pieces_for(GearPiece.Area.BACK):
			for paw in body.pieces_for(GearPiece.Area.CASTING_PAW):
				all.append({GearPiece.Area.HEADWEAR: hat, GearPiece.Area.CASTING_PAW: _word(paw),
						GearPiece.Area.BACK: _word(back)})
	return all


## Forgets the session's choices and treatment, as relaunching does. For tests.
static func forget_session() -> void:
	_chosen.clear()
	_exaggerated = true


func _words() -> Dictionary[GearPiece.Area, StringName]:
	var words: Dictionary[GearPiece.Area, StringName] = {}
	for area: GearPiece.Area in launch:
		words[area] = _word_for(area)
	return words


func _word_for(area: GearPiece.Area) -> StringName:
	return _chosen[area] if _chosen.has(area) else launch[area]


static func _word(piece: GearPiece) -> StringName:
	return piece.word if piece.word != &"" else &"none"


static func _new_dice() -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	return dice


## Blank textures of the right sizes, made once a session and then only drawn into.
func _make_textures() -> void:
	if _frames:
		return
	_frames = SpriteFrames.new()
	_frames.remove_animation(&"default")
	var pose_size := Vector2i((body.print_size() * body.resolution).round())
	for pose in body.poses:
		var texture := _blank(pose_size)
		_frames.add_animation(pose.animation)
		_frames.set_animation_speed(pose.animation, 0.0)
		_frames.set_animation_loop(pose.animation, false)
		_frames.add_frame(pose.animation, texture)
		_textures.append(texture)
	_portrait = Portrait.new()
	_portrait.name = body.portrait.name
	for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
		var texture := _blank(body.portrait_size)
		_portrait.set((Portrait.ExpressionId.find_key(expression) as String).to_lower(), texture)
		_textures.append(texture)
	_pause_crop = AtlasTexture.new()
	_pause_crop.atlas = _frames.get_frame_texture(&"idle", 0)
	_pause_crop.region = Rect2(body.pause_crop.position * body.resolution, body.pause_crop.size * body.resolution)


static func _blank(size: Vector2i) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(size.x, size.y, true, Image.FORMAT_RGBA8))


## Prints every texture again for the Appearance as it is, once the one under way, if any, is done:
## after quick changes the last one shows.
func _print() -> void:
	if not is_inside_tree():
		return
	if _printing:
		_again = true
		return
	_make_textures()
	_printing = true
	_again = true
	while _again and is_inside_tree():
		_again = false
		var headwear := worn(GearPiece.Area.HEADWEAR)
		var views: Array[SubViewport] = []
		for index in body.poses.size():
			views.append(_view(GearPrint.pose(body, index, headwear, worn(GearPiece.Area.CASTING_PAW),
					worn(GearPiece.Area.BACK), _exaggerated), _textures[index].get_size()))
		for expression: Portrait.ExpressionId in Portrait.ExpressionId.values():
			views.append(_view(GearPrint.portrait(body, expression, headwear, _exaggerated), body.portrait_size))
		await RenderingServer.frame_post_draw
		var images := await _read(views)
		for index in views.size():
			# A headless run draws nothing; out of the tree, the views may not have drawn.
			if images[index] and is_inside_tree():
				images[index].generate_mipmaps()
				_textures[index].update(images[index])
			views[index].queue_free()
	_printing = false
	printed.emit()


## A SubViewport that draws `drawing` once: drawn in a viewport of its own, whose colours come out
## premultiplied by their alpha, and copied as plain colours with alpha (straight_alpha.gdshader).
func _view(drawing: Node2D, size: Vector2i) -> SubViewport:
	var drawn := _viewport(size)
	# The art is drawn at a fifth of its size or less: read it from its mipmaps, as the Standee does.
	drawn.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	drawn.add_child(drawing)
	var view := _viewport(size)
	view.add_child(drawn) # drawn first
	var copy := Sprite2D.new()
	copy.centered = false
	copy.texture = drawn.get_texture()
	copy.material = STRAIGHT_ALPHA
	view.add_child(copy)
	add_child(view)
	return view


static func _viewport(size: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	return view


## The pixels each of `views` drew this frame, read back a few frames later without holding up a
## frame, as reading them at once would. Null for each in a run that draws nothing (headless).
func _read(views: Array[SubViewport]) -> Array[Image]:
	var images: Array[Image] = []
	images.resize(views.size())
	if DisplayServer.get_name() == "headless":
		return images
	var device := RenderingServer.get_rendering_device()
	if device == null: # the Compatibility renderer: read them now, holding up this frame
		for index in views.size():
			images[index] = views[index].get_texture().get_image()
			images[index].convert(Image.FORMAT_RGBA8)
		return images
	var waiting: Array[int] = [views.size()]
	for index in views.size():
		var size := views[index].size
		var texture := RenderingServer.texture_get_rd_texture(views[index].get_texture().get_rid())
		assert(device.texture_get_format(texture).format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM)
		device.texture_get_data_async(texture, 0, func(data: PackedByteArray) -> void:
			images[index] = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
			waiting[0] -= 1)
	while waiting[0] > 0: # waits without the tree, which the Appearance may leave meanwhile
		await RenderingServer.frame_post_draw
	return images


func _cmd_gear(args: PackedStringArray) -> String:
	if args.is_empty():
		return _report()
	if args.size() == 2 and AREAS.has(StringName(args[0])):
		return _report() if wear(AREAS[StringName(args[0])], StringName(args[1])) else _usage()
	if args.size() == 2 and args[0] == "style" and args[1] in ["distinct", "exaggerated", "toggle"]:
		set_exaggerated(not _exaggerated if args[1] == "toggle" else args[1] == "exaggerated")
		return _report()
	if args.size() == 1 and args[0] == "reset":
		reset()
		return _report()
	if args.size() == 1 and args[0] == "random":
		var pick := catalogue()[_dice.randi_range(0, catalogue().size() - 1)]
		for area: GearPiece.Area in pick:
			wear(area, pick[area] as StringName)
		return _report()
	return _usage()


func _report() -> String:
	var words := _words()
	return "gear: hat %s, paw %s, back %s, style %s" % [words[GearPiece.Area.HEADWEAR],
			words[GearPiece.Area.CASTING_PAW], words[GearPiece.Area.BACK],
			"exaggerated" if _exaggerated else "distinct"]


func _usage() -> String:
	var lines := PackedStringArray(["gear: report what the fox wears and how its Joins show."])
	for command: StringName in AREAS:
		var words := PackedStringArray()
		for piece in body.pieces_for(AREAS[command]):
			if piece.word != &"":
				words.append(piece.word)
		words.append("none")
		lines.append("gear %s %s" % [command, "|".join(words)])
	lines.append("gear style distinct|exaggerated|toggle")
	lines.append("gear reset: the launch Appearance, keeping the style")
	lines.append("gear random: any Appearance, keeping the style")
	return "\n".join(lines)
