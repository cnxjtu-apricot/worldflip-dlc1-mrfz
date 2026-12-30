extends RefCounted
## Pattern-space corrections. Sewn pieces use the same displacement field,
## then the existing chest and sleeve weights carry it with the skeleton.
const LIFT := ["Lift_R","Lift_L"]
const REACH := ["Reach_R","Reach_L"]
const FOLD := ["Fold_R","Fold_L"]

static func _add(mesh: ArrayMesh, targets: Array[Array], name: String, points: PackedVector3Array) -> void:
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = points
	mesh.add_blend_shape(name)
	targets.append(shape)

static func cut(mesh: ArrayMesh, targets: Array[Array], points: PackedVector3Array,
		uv: PackedVector2Array, bones: PackedInt32Array, weights: PackedFloat32Array,
		skeleton: Skeleton3D) -> PackedVector2Array:
	var ink := PackedVector2Array()
	var rings: Array[Transform3D] = []
	if not uv.is_empty():
		ink.resize(points.size())
		for j in skeleton.get_bone_count():
			rings.append(skeleton.get_bone_global_rest(j))
	for side_index in 2:
		var side := -1. if side_index==0 else 1.
		var lift := points.duplicate()
		var reach := points.duplicate()
		var fold := points.duplicate() if not uv.is_empty() else PackedVector3Array()
		for i in points.size():
			var p := points[i]
			var x := p.x*side
			if x<.034 or p.y<.95: continue
			var station := 0. if uv.is_empty() else uv[i].y
			if station>.131:
				if station<.285:
					var f := 4*i
					var a := rings[bones[f]]
					var b := rings[bones[f+1]]
					var radial := (p-a.origin.lerp(b.origin,weights[f+1])).normalized()
					# The inside of the hinge gathers into two slant ridges.
					# The cloth over the outside of the elbow is pulled taut.
					var u := radial.dot(a.basis.x)
					var v := radial.dot(a.basis.y)
					var inside := smoothstep(-.67,.85,-.86*u+.51*v)
					var d := station-.210+.011*(.51*u+.86*v)
					var pleats := .0057*exp(-pow((absf(d)-.019)/.012,2.))-.008*exp(-pow(d/.013,2.))
					var outer := .0032*exp(-pow(d/.035,2.))
					var taper := smoothstep(.131,.157,station)*(1.-smoothstep(.251,.285,station))
					fold[i] += radial*lerpf(outer,pleats,inside)*taper
					ink[i] = Vector2(side*2.,taper*inside*pleats*33.)
				continue
			# Bias cuts run from underarm toward the zip. Keep the collar,
			# inner placket and waistband fixed. Fade into the upper sleeve.
			var cut_edge := smoothstep(.034,.134,x)*(1.-smoothstep(.039,.131,station))
			var yoke := smoothstep(.95,1.178,p.y)*(1.-smoothstep(1.246,1.306,p.y))
			var ridge := p.y-1.151-(x-.120)*.78
			var wave := .005*exp(-pow((ridge+.034)/.023,2.))-.0036*exp(-pow(ridge/.018,2.))
			var radial := Vector3(.50*side,0.,clampf(p.z/.059,-1.,1.))
			lift[i] += cut_edge*yoke*(Vector3(.0036*side,.013,-.001)+wave*radial)
			reach[i] += cut_edge*yoke*(Vector3(-.003*side,.003,.010)-.72*wave*radial)
			if not ink.is_empty():
				ink[i] = Vector2(side,cut_edge*yoke*wave*42.)
		_add(mesh,targets,LIFT[side_index],lift)
		_add(mesh,targets,REACH[side_index],reach)
		if not fold.is_empty(): _add(mesh,targets,FOLD[side_index],fold)
	if not uv.is_empty(): _raglan(mesh,targets,points)
	return ink

# Resolve each action against the moving chest. A straight arm can pull
# forward without putting folds into the crook of the elbow. Withdrawing
# the arm lets the folds relax in reverse, independent of seek or FPS.
static func pose(panels: Array[MeshInstance3D], rig: RefCounted, rib: Transform3D) -> void:
	var pressure := Vector4.ZERO
	for i in 2:
		var elbow: Vector3 = rig.anchors[1+3*i][1]
		var upper: Vector3 = (elbow-rig.anchors[1+3*i][0]).normalized()
		var fore: Vector3 = (rig.palms[i].position-elbow).normalized()
		var axis := rib.basis.inverse()*upper
		var lift := smoothstep(-.47,.88,axis.y)
		# On the exhale the loose yoke falls a fraction later than the
		# shoulders. Use the same release clock as the wrist, so the
		# short settling tail survives pausing or seeking into the shot.
		var phase: float = rig.brace_time-.035*i
		var settle := smoothstep(3.02,3.43,phase)*(1.-smoothstep(3.43,3.86,phase))
		lift += (1.-lift)*.15*settle
		var reach := smoothstep(.06,.88,axis.z)*(1.-lift)
		var fold := smoothstep(.43,1.93,upper.angle_to(fore))
		# Leave the forearm bearing the cheek at its measured contact.
		var pillow: float = rig.sleeves[i].cloth.get_shader_parameter("pillow")
		for panel in panels:
			panel.set_blend_shape_value(panel.find_blend_shape_by_name(LIFT[i]),lift)
			panel.set_blend_shape_value(panel.find_blend_shape_by_name(REACH[i]),reach)
		var shell := panels[1]
		_tension(shell,i,axis)
		fold *= 1.-pillow
		shell.set_blend_shape_value(shell.find_blend_shape_by_name(FOLD[i]),fold)
		pressure[i] = lift-.72*reach
		pressure[i+2] = fold
	rig.sleeves[1].cloth.set_shader_parameter("fabric_pressure",pressure)

# Sparse corrective sculpts in bind space, fitted across the seam and both
# neighbouring panels. Keep the original topology and four-weight skin.
static var _guide: Dictionary
static func _raglan(mesh: ArrayMesh, targets: Array[Array], points: PackedVector3Array) -> void:
	_guide = JSON.parse_string(FileAccess.get_file_as_string("res://home/yoke.table"))
	for side: String in ["R","L"]:
		for k in _guide.labels.size():
			var coords := points.duplicate()
			var j: int = 1+3*k
			for row: Array in _guide[side]:
				coords[int(row[0])] += Vector3(row[j],row[j+1],row[j+2])*.00001
			_add(mesh,targets,"Gusset"+str(_guide.labels[k])+"_"+side,coords)

static func _tension(shell: MeshInstance3D, index: int, axis: Vector3) -> void:
	var weights := PackedFloat32Array()
	var sum := 0.
	var pose := Vector2(axis.y,axis.z)
	for center: Array in _guide.centers:
		var w := exp(-9.2*pose.distance_squared_to(Vector2(center[0],center[1])))
		weights.append(w)
		sum += w
	var suffix := "_R" if index==0 else "_L"
	for k in weights.size():
		var key := "Gusset"+str(_guide.labels[k])+suffix
		shell.set_blend_shape_value(shell.find_blend_shape_by_name(key),weights[k]/sum)

