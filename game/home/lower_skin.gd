extends RefCounted
## Translate the lap solver's waist-space motion into a hierarchical skin.
## The bind pose in every surface is upright and expressed in figure space.
const Lap := preload("res://home/watchkeeper_lap.gd")
const LABELS := ["Thigh","Shin","Ankle","Hem"]
const ROOTS := [0,Lap.THIGH,Lap.SHIN,0]
var _bones := PackedInt32Array()
var _bind: Array[Transform3D] = []
var _seat: Array[Vector3] = []
var _garment: MeshInstance3D

# Blender bones point down local +Y. Keep +X across the limb for flexion.
static func _axis(head: Vector3, tail: Vector3) -> Transform3D:
	var y := head.direction_to(tail)
	var x := Vector3.RIGHT.slide(y).normalized()
	return Transform3D(Basis(x,y,x.cross(y)),head)

func bind(rig: Skeleton3D, lap: Lap, hips_id: int) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	var origin := rig.get_bone_global_rest(hips_id).origin
	_bones = PackedInt32Array([hips_id])
	_bind = [Transform3D.IDENTITY]
	_seat = [Vector3.ZERO]
	for i in 2:
		var side := -1. if i==0 else 1.
		var suffix := "_R" if i==0 else "_L"
		# The GLB imports L before R; select by side, not child order.
		var foot := lap.boots[0 if lap.knees[0].position.x*side>0. else 1]
		var hip := Vector3(.070*side,-.100,0.)
		var knee := Vector3(.063*side,-.468,0.)
		var ankle := knee+Vector3(foot.position.x,foot.position.y,.005-.013*side)
		var hem := Vector3(.089*side,-.026,.038)
		var offset := i*Lap.JOINTS
		var joints := [_axis(hip,knee),_axis(knee,ankle),
			_axis(ankle,ankle+Vector3(0,-.06,.125)),_axis(hem,hem+Vector3(0,-.22,.043))]
		var bend := Vector3(0,.271,.356)
		_seat.append_array([Vector3.ZERO,bend,bend+Vector3(0,0,-.042-.011*side),Vector3.ZERO])
		for j in LABELS.size():
			var parent: int = ROOTS[j]+offset if ROOTS[j] else 0
			var id := rig.add_bone(LABELS[j]+suffix)
			rig.set_bone_parent(id,_bones[parent])
			rig.set_bone_rest(id,_bind[parent].affine_inverse()*joints[j])
			rig.reset_bone_pose(id)
			_bones.append(id)
			_bind.append(joints[j])
		var shoe := _boot(foot,origin+ankle,_bones[Lap.ANKLE+offset])
		result.append(_attach(rig,"Boot"+suffix,shoe,lap.garment.material_override))
	_garment = _attach(rig,"LowerGarment",_cut(lap.garment.mesh,origin),lap.garment.material_override)
	result.push_front(_garment)
	return result

static func _attach(rig: Skeleton3D, label: String, mesh: ArrayMesh, paint: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh
	item.material_override = paint
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.extra_cull_margin = .65
	rig.add_child(item)
	return item

# All leather, stitching, eyelets, lining and laces share one paint and
# one ankle. Merge their triangles without welding the colour boundaries.
static func _boot(foot: Node3D, ankle: Vector3, bone: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for part: MeshInstance3D in foot.find_children("*","MeshInstance3D",false,false):
		var a := part.mesh.surface_get_arrays(0)
		var straight:=Basis(Vector3.UP,.072 if ankle.x<0. else -.055)
		var shift:=Transform3D(straight,ankle)*part.transform
		var first := vertices.size()
		vertices.append_array(shift*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		colors.append_array(a[Mesh.ARRAY_COLOR])
		for normal in a[Mesh.ARRAY_NORMAL]: normals.append(shift.basis*normal)
		for index in a[Mesh.ARRAY_INDEX]: indices.append(first+index)
	var ids := PackedInt32Array()
	var weights := PackedFloat32Array()
	ids.resize(4*vertices.size())
	weights.resize(ids.size())
	for j in range(0,ids.size(),4):
		ids[j] = bone
		weights[j] = 1.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_BONES] = ids
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# A round cushion takes the weight across both thighs. Shape in seated
# waist space before the shin translation is removed. Only the last part
# of the descent applies this correction, never the writing stool.
const Seat := preload("res://home/seat_motion.gd")
const PAD_Y := Seat.HEIGHT - Lap.Trip.OFFSET.y - .736
static func _press(p: Vector3, pleat: bool) -> Vector3:
	var r := Vector2(p.x,p.z).length()
	if r>.270: return Vector3.ZERO
	var side := signf(p.x)
	var a := absf(p.x)
	var above := p.y-PAD_Y
	var delta := Vector3.ZERO
	if pleat:
		# The side pleats run over the rim. The facing tucks underneath
		# while the advancing lip hangs freely beyond the seat edge.
		var rim := smoothstep(.174,.210,r)*smoothstep(.074,.150,p.z)
		var lower := 1.-smoothstep(.036,.113,above)
		var lip := lower*smoothstep(.118,.154,a)
		delta.y = lower*(.00044-.91*above)*(1.-smoothstep(.003,.028,above))-.007*rim*lip
		delta.z = .010*lip*smoothstep(.046,.125,p.z)
		# Fan out from the bent hip, with a short diagonal compression
		# fold and a softer second fold rather than a uniform wave.
		var u := p.z-.134-.33*a-.010*side
		var tension := smoothstep(.106,.147,above)*(1.-smoothstep(.186,.223,above))
		delta.y += tension*(.005*exp(-pow(u/.018,2.))+.0028*exp(-pow((u-.044)/.016,2.)))
		var flank := smoothstep(.112,.152,a)*smoothstep(.036,.107,p.z)
		delta.x = side*flank*(.004*exp(-pow((above-.077-.22*p.z)/.026,2.))-.002*lip)
	else:
		# Stockings flatten into two soft contact patches. The cloth
		# resumes its round contour as it passes the front bevel.
		var contact := (1.-smoothstep(.158,.223,r))*(1.-smoothstep(.017,.055,above))
		delta.y = contact*(.00048-.966*above)
		delta.x = .0036*contact*clampf((p.x-.071*side)/.043,-1.,1.)
	return delta

func _cut(source: ArrayMesh, origin: Vector3) -> ArrayMesh:
	var arrays := source.surface_get_arrays(0)
	var sitting: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var rise := source.surface_get_blend_shape_arrays(0)
	var standing: PackedVector3Array = rise[0][Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	# A normalized morph is applied before skinning. Subtract the joint
	# travel first, or knee and ankle motion would be counted twice.
	var pressed := standing.duplicate()
	for i in standing.size():
		standing[i] += origin
		pressed[i] = standing[i]+_press(sitting[i],i<Lap.SKIRT)
		sitting[i] += origin
		for j in range(i*4,i*4+4):
			sitting[i] -= _seat[joints[j]]*weights[j]
			joints[j] = _bones[joints[j]]
	arrays[Mesh.ARRAY_VERTEX] = standing
	arrays[Mesh.ARRAY_BONES] = joints
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses: Array[Array] = []
	_key(mesh,poses,"Sit",sitting)
	for leg in 2:
		var suffix := "_R" if leg==0 else "_L"
		for joint in [Lap.SHIN,Lap.ANKLE]:
			var k: int = leg*Lap.JOINTS+joint
			var slide := _seat[k]-_seat[k-1]
			var flex := standing.duplicate()
			var fold := standing.duplicate()
			# During a seated swing only the two blended rings need a
			# correction. Resolve the relative X rotation into its sine
			# and cosine terms, with zero displacement at rigid stations.
			var first := Lap.SKIRT+leg*Lap.LEG
			for i in range(first,first+Lap.LEG):
				var j: int = i*4+joint-Lap.THIGH
				var w := weights[j]
				var mixed := w*weights[j-1]
				flex[i] -= mixed*Vector3.RIGHT.cross(slide)
				fold[i] -= mixed*(2.*w-1.)*slide
			_key(mesh,poses,"Flex"+LABELS[joint-1]+suffix,flex)
			_key(mesh,poses,"Fold"+LABELS[joint-1]+suffix,fold)
	# Restore the length lost when the two cuts are blended. The shin
	# transform already carries its share, so act on the thigh side only.
	for leg in 2:
		var suffix := "_R" if leg==0 else "_L"
		var down := standing.duplicate()
		var front := standing.duplicate()
		var first := Lap.SKIRT+leg*Lap.LEG
		for i in range(first,first+Lap.LEG):
			var j := 4*i
			var u := clampf((origin.y-.100-standing[i].y)/.368,0.,1.)
			var fit := u*weights[j]
			down[i] -= Vector3.UP*.100*fit
			front[i] += Vector3.BACK*.100*fit
		_key(mesh,poses,"KneeDown"+suffix,down)
		_key(mesh,poses,"KneeForward"+suffix,front)
	preload("res://home/pleats.gd").draft(mesh,poses,standing,false)
	_key(mesh,poses,"Cushion",pressed)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,poses)
	return mesh

static func _key(mesh: ArrayMesh, poses: Array[Array], label: String, points: PackedVector3Array) -> void:
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = points
	mesh.add_blend_shape(label)
	poses.append(shape)

func pose(rig: Skeleton3D, lap: Lap) -> void:
	var seated := 1.-lap.garment.get_blend_shape_value(0)
	_garment.set_blend_shape_value(0,seated)
	var load_on_pad := smoothstep(.82,.995,lap.gait.sit) if lap.gait!=null else 0.
	_garment.set_blend_shape_value(_garment.get_blend_shape_count()-1,load_on_pad)
	for i in 2:
		_garment.set_blend_shape_value(9+2*i,lap.arc_down[i])
		_garment.set_blend_shape_value(10+2*i,lap.arc_front[i])
		var parent := Transform3D.IDENTITY
		for j in LABELS.size():
			var k := i*Lap.JOINTS+j+1
			var joint := lap.poses[k]*_bind[k].translated(_seat[k]*seated)
			# The hem follows the hips independently of knee and boot.
			if j==Lap.HEM-1: parent = Transform3D.IDENTITY
			rig.set_bone_pose(_bones[k],parent.affine_inverse()*joint)
			parent = joint
			if j==Lap.SHIN-1 or j==Lap.ANKLE-1:
				var relative := lap.poses[k-1].basis.transposed()*lap.poses[k].basis
				# Inverse of a two-way rotation blend. The centre of the
				# transition band has 2*w*(1-w) close to .4.
				var turn := 1.-relative.y.y
				var strength := seated/(1.-.4*turn)
				var key := 1+4*i+2*(j-1)
				_garment.set_blend_shape_value(key,strength*relative.y.z)
				_garment.set_blend_shape_value(key+1,strength*turn)
