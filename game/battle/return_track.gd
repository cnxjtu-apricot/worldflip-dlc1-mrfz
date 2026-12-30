extends RefCounted
## A ribbon parameterised by distance along the sampled collision bank.
## Negative offsets are on the playing side of the lip, positive in the wall.
var spine := PackedVector2Array()
var outward := PackedVector2Array()
var distance := PackedFloat32Array([0.])
var length := 0.

func _init(path: PackedVector2Array, side: int) -> void:
	spine.append(path[0])
	for i in range(1,path.size()-1):
		var p := path[i]
		var a := p.lerp(path[i-1],.25)
		var b := p.lerp(path[i+1],.25)
		spine.append(a)
		spine.append(a.lerp(b,.50).lerp(p,.50))
		spine.append(b)
	spine.append(path[-1])
	for i in spine.size():
		var tangent := Vector2.ZERO
		if i>0:
			tangent += spine[i-1].direction_to(spine[i])
			length += spine[i-1].distance_to(spine[i])
			distance.append(length)
		if i+1<spine.size():
			tangent += spine[i].direction_to(spine[i+1])
		outward.append(tangent.normalized().orthogonal()*(-1.0 if side==0 else 1.0))

func socket(ratio: float, offset: float) -> Vector2:
	var wanted := length*clampf(ratio,0.,1.)
	var i := clampi(distance.bsearch(wanted),1,distance.size()-1)
	var t := inverse_lerp(distance[i-1],distance[i],wanted)
	return spine[i-1].lerp(spine[i],t)+outward[i-1].lerp(outward[i],t)*offset

func ribbon(inside: float, outside: float, tiles := 1) -> ArrayMesh:
	var points := PackedVector2Array()
	var coords := PackedVector2Array()
	for i in spine.size():
		var u := distance[i]*tiles/length
		points.append(spine[i]+outward[i]*inside)
		points.append(spine[i]+outward[i]*outside)
		coords.append(Vector2(u,0.))
		coords.append(Vector2(u,1.))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = coords
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,arrays)
	return mesh
