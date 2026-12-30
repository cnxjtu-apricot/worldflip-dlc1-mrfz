extends RefCounted
## Share one material per paint layer. All expression keys, ink geometry and
## moving highlights stay on the imported head, including the inverted JawInk.
const PORTRAIT := preload("res://home/companion_skin.gdshader")
enum Layer { FACE, SCLERA, IRIS, FRINGE, LIP, BLUSH, HAIR }

static func _layer(part: String) -> int:
	if part == "ExpressionShell":
		return Layer.FACE
	if part.begins_with("Sclera_"):
		return Layer.SCLERA
	if part.begins_with("Iris_"):
		return Layer.IRIS
	if part.begins_with("Fringe"):
		return Layer.FRINGE
	if part.begins_with("Crown sweep") or part.begins_with("Silk"):
		return Layer.HAIR
	if part.begins_with("Smile ink"):
		return Layer.LIP
	if part.begins_with("Cheek"):
		return Layer.BLUSH
	return -1

# The iris has no UVs. Store rest coordinates by vertex once, so gaze morphs
# carry the painted iris with them. The two exported index orders may differ.
static func _iris_coords(mesh: Mesh) -> ImageTexture:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var coords := Image.create(points.size(), 1, false, Image.FORMAT_RG8)
	for i in points.size():
		var p := points[i] / .00075
		var x := (absf(p.x) - 55.46) / 17.0
		var y := (55.4 - p.y) / 22.5
		# The lower iris moved up a little during the final cheek sculpt.
		y += .14 * smoothstep(.0, 1., y)
		coords.set_pixel(i, 0, Color(.5 + .49 * x, .5 + .49 * y, 0.))
	return ImageTexture.create_from_image(coords)

static func apply(figure: Node3D) -> void:
	var head := figure.find_child("Head", true, false)
	if not head:
		return
	var layers := {}
	for part: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		var layer := _layer(part.name)
		if layer < 0:
			continue
		if layer == Layer.IRIS or not layers.has(layer):
			var ink := ShaderMaterial.new()
			ink.shader = PORTRAIT
			ink.set_shader_parameter("layer", layer)
			if layer == Layer.IRIS:
				ink.set_shader_parameter("iris_coords", _iris_coords(part.mesh))
			layers[layer] = ink
		part.material_override = layers[layer]
