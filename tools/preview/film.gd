extends SceneTree
## Shows the pictures in a folder one per frame, for tools/film_previews.sh to film with --write-movie.

var _pictures: PackedStringArray = []
var _folder := ""
var _shown := 0
var _view := TextureRect.new()


func _initialize() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(_folder):
		if file.ends_with(".png"):
			_pictures.append(file)
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_view)


func _process(_delta: float) -> bool:
	if _shown == _pictures.size():
		return true
	_view.texture = ImageTexture.create_from_image(Image.load_from_file(_folder.path_join(_pictures[_shown])))
	_shown += 1
	return false
