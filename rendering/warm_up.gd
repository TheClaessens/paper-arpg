class_name WarmUp
extends SubViewport
## Has the graphics card make ready what loads ahead, so that nothing freezes the game as it first shows.
##
## The card needs a program of its own for each kind of material and mesh. Godot makes one on other threads as
## something with it comes into a world, but a thing that shows in that same frame then has to wait for it: up
## to seconds on a phone, the first time after an install. This view brings everything in the scenes that
## LoadAhead loaded into a small world of its own, behind its camera, so it is never seen and nothing waits.
## It reads those scenes without making their nodes, so no script of theirs runs.

## How long it may read each frame, in microseconds, so that reading doesn't show.
const BUDGET := 2000

## Shaders that a script puts on a mesh of its own, so no scene names them.
@export var also: Array[Shader] = []

static var _seen: Dictionary[String, bool] = {} # what was read or is in line, see _is_new()
static var _line: Array[Resource] = [] # to read, by this view or by the next screen's
static var _kept: Array[Resource] = [] # keeps the programs: Godot drops one with the last thing that uses it

var _shown: Array[Node] = [] # in the world for this frame


func _ready() -> void:
	for shader in also:
		if _is_new(shader):
			_line.append(shader)


func _process(_delta: float) -> void:
	for node in _shown:
		node.queue_free()
	_shown.clear()
	for resource in LoadAhead.loaded():
		_queue(resource)
	var began := Time.get_ticks_usec()
	while not _line.is_empty() and Time.get_ticks_usec() - began < BUDGET:
		_read(_line.pop_back() as Resource)
	if not _shown.is_empty():
		render_target_update_mode = SubViewport.UPDATE_ONCE


## Whether all that is loaded ahead was brought into the world.
func is_done() -> bool:
	return _line.is_empty() and _shown.is_empty()


func _queue(value: Variant) -> void:
	if value is Array:
		for item: Variant in value:
			_queue(item)
	elif value is PackedScene or (value is Resource and (value as Resource).get_script()):
		var resource: Resource = value
		if _is_new(resource):
			_line.append(resource)


## Whether `resource` wasn't here before, asked once. It goes by its file, as a Level's things are loaded anew
## each time the player comes back.
func _is_new(resource: Resource) -> bool:
	var key := resource.resource_path if resource.resource_path else str(resource.get_instance_id())
	if _seen.has(key):
		return false
	_seen[key] = true
	return true


func _read(resource: Resource) -> void:
	if resource is Shader:
		var material := ShaderMaterial.new()
		material.shader = resource
		_show_like(&"MeshInstance3D", {&"material_override": material})
		return
	if not resource is PackedScene:
		for property in resource.get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_queue(resource.get(property.name as String))
		return
	var state := (resource as PackedScene).get_state()
	for node in state.get_node_count():
		_queue(state.get_node_instance(node))
		var properties: Dictionary[StringName, Variant] = {}
		for i in state.get_node_property_count(node):
			var value: Variant = state.get_node_property_value(node, i)
			properties[state.get_node_property_name(node, i)] = value
			_queue(value)
		var type := state.get_node_type(node)
		if type == &"GridMap":
			_show_tiles(properties.get(&"mesh_library") as MeshLibrary)
		elif ClassDB.is_parent_class(type, &"GeometryInstance3D"):
			_show_like(type, properties)


## Brings a bare node of `type` into the world that looks like the scene's: it has its `properties`, not its
## script.
func _show_like(type: StringName, properties: Dictionary[StringName, Variant]) -> void:
	var node: GeometryInstance3D = ClassDB.instantiate(type)
	for property in properties:
		if property != &"script":
			node.set(property, properties[property])
	if node is MeshInstance3D and not (node as MeshInstance3D).mesh:
		(node as MeshInstance3D).mesh = QuadMesh.new() # its script gives it one, mostly a flat print
	_show(node)


## Brings each tile of a GridMap into the world. A GridMap draws its tiles as MultiMeshes.
func _show_tiles(tiles: MeshLibrary) -> void:
	if not tiles or not _is_new(tiles):
		return
	for tile in tiles.get_item_list():
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = tiles.get_item_mesh(tile)
		copies.instance_count = 1
		var node := MultiMeshInstance3D.new()
		node.multimesh = copies
		_show(node)


func _show(node: GeometryInstance3D) -> void:
	node.visible = true
	node.top_level = true
	node.transform = Transform3D(Basis(), Vector3(0.0, 0.0, 10000.0)) # behind the camera, and too far to cast a shadow it sees
	_keep(node.material_override)
	var mesh: Mesh = null
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	elif node is CPUParticles3D:
		mesh = (node as CPUParticles3D).mesh
	if mesh:
		for surface in mesh.get_surface_count():
			_keep(mesh.surface_get_material(surface))
	add_child(node)
	_shown.append(node)


## Keeps the program of `material`, but not its pictures.
func _keep(material: Material) -> void:
	if not material or not _is_new(material):
		return
	if material is ShaderMaterial:
		_kept.append((material as ShaderMaterial).shader)
	elif material is BaseMaterial3D:
		var bare := material.duplicate() as BaseMaterial3D
		for texture in BaseMaterial3D.TEXTURE_MAX:
			bare.set_texture(texture as BaseMaterial3D.TextureParam, null)
		_kept.append(bare)
	_keep(material.next_pass)
