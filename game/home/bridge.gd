extends RefCounted
## Remove the old internal part of the ink hull in rest space, once.
static func open_ink(arrays: Array) -> void:
	var p: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0,faces.size(),3):
		var centre := (p[faces[i]] + p[faces[i+1]] + p[faces[i+2]]) / 3.
		if centre.z < .092 and absf(centre.x) < .051 and centre.y < 1.407:
			continue
		keep.append(faces[i])
		keep.append(faces[i+1])
		keep.append(faces[i+2])
	arrays[Mesh.ARRAY_INDEX] = keep

## Diagnostic skin. The new profile replaces the cut-out of the face in bind
## space. The expression channel order and the armature stay exactly the same.
static func build(original: ArrayMesh) -> ArrayMesh:
	var stream := FileAccess.open("res://home/neck.study", FileAccess.READ)
	var n := stream.get_32()
	var count := stream.get_32()
	var keys := stream.get_32()
	assert(keys == original.get_blend_shape_count())
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = stream.get_buffer(n*12).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = stream.get_buffer(n*16).to_color_array()
	a[Mesh.ARRAY_BONES] = stream.get_buffer(n*16).to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = stream.get_buffer(n*16).to_float32_array()
	a[Mesh.ARRAY_INDEX] = stream.get_buffer(count*4).to_int32_array()
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes: Array[Array] = []
	for i in keys:
		var coord := []
		coord.resize(Mesh.ARRAY_MAX)
		coord[Mesh.ARRAY_VERTEX] = stream.get_buffer(n*12).to_vector3_array()
		m.add_blend_shape(original.get_blend_shape_name(i))
		shapes.append(coord)
	assert(stream.get_position() == stream.get_length())
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes)
	return m
