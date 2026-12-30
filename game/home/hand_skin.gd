extends RefCounted
## A hand keeps its five authored morphs. A second layer of articulation
## drives the phalanges of the same, skinned mesh after the morphs.
const DIGITS := ["Thumb","Index","Middle","Ring","Little"]
# Knuckles, joints and end pads from hand_poses.py, in millimetres across
# the palm, above it and forward. The A pose has Relax at 1. Use the open
# Reach pose to assign the weights, where the fingers do not overlap.
const RELAX := [
	[Vector3(-19,-1,28),Vector3(-35,-9,50),Vector3(-43,-23,70),Vector3(-42,-34,86)],
	[Vector3(-24,3,62),Vector3(-27,2,98),Vector3(-27,-9,117),Vector3(-25,-20,132)],
	[Vector3(-7,3,67),Vector3(-8,0,104),Vector3(-7,-15,123),Vector3(-6,-30,134)],
	[Vector3(10,2,67),Vector3(11,-4,101),Vector3(12,-21,115),Vector3(11,-37,121)],
	[Vector3(25,0,61),Vector3(29,-7,89),Vector3(29,-22,101),Vector3(27,-36,105)]]
const REACH := [
	[Vector3(-19,-1,28),Vector3(-38,-8,47),Vector3(-53,-15,64),Vector3(-65,-21,78)],
	[Vector3(-24,3,62),Vector3(-31,6,98),Vector3(-34,4,120),Vector3(-36,0,138)],
	[Vector3(-7,3,67),Vector3(-9,5,105),Vector3(-10,2,129),Vector3(-9,-4,146)],
	[Vector3(10,2,67),Vector3(14,3,102),Vector3(17,-3,123),Vector3(18,-12,138)],
	[Vector3(25,0,61),Vector3(33,-2,89),Vector3(38,-10,106),Vector3(41,-21,117)]]

class Fingers:
	var first: int
	var side: float
	var rest: Array[Quaternion] = []

var _hands: Dictionary[int,Fingers] = {}

func bind(rig: Skeleton3D, index: int, palm: MeshInstance3D, wrist_id: int, wrist_rest: Transform3D, bridge: int) -> ArrayMesh:
	var hand := Fingers.new()
	hand.first = rig.get_bone_count()
	hand.side = -1. if index == 0 else 1.
	_hands[palm.get_instance_id()] = hand
	var suffix := "_R" if index == 0 else "_L"
	var across := Vector3(.913,0,.408*hand.side).normalized()
	var frame := Basis(across*hand.side,Vector3.UP,across.cross(Vector3.UP))
	for finger in DIGITS.size():
		var parent := wrist_id
		var previous := Transform3D.IDENTITY
		for segment in 3:
			var id := rig.add_bone("%s%02d%s" % [DIGITS[finger],segment+1,suffix])
			var head: Vector3 = frame*RELAX[finger][segment]*.001
			var tail: Vector3 = frame*RELAX[finger][segment+1]*.001
			# +Y looks down the bone as in Blender. Local positive X
			# bends the joint towards the palm on both hands.
			var axis := (tail-head).normalized()
			var hinge := axis.cross(Vector3.DOWN).normalized()
			var bone := Transform3D(Basis(hinge,axis,hinge.cross(axis)),head)
			var local := previous.affine_inverse()*bone
			rig.set_bone_parent(id,parent)
			rig.set_bone_rest(id,local)
			rig.reset_bone_pose(id)
			hand.rest.push_back(local.basis.get_rotation_quaternion())
			previous = bone
			parent = id
	var source: ArrayMesh = palm.mesh
	var result := ArrayMesh.new()
	result.blend_shape_mode = source.blend_shape_mode
	for i in source.get_blend_shape_count():
		result.add_blend_shape(source.get_blend_shape_name(i))
	var surface := source.surface_get_arrays(0)
	var poses := source.surface_get_blend_shape_arrays(0)
	_weigh(surface,poses[1][Mesh.ARRAY_VERTEX],frame.transposed(),wrist_id,hand.first)
	var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
	var ids: PackedInt32Array = surface[Mesh.ARRAY_BONES]
	var points: PackedVector3Array = poses[1][Mesh.ARRAY_VERTEX]
	for i in points.size():
		var z := (frame.transposed()*points[i]).z
		if z>.025:continue
		var j := 4*i
		if weights[j+3]>.00001:continue
		var ratio := 1.-smoothstep(-.021,.025,z)
		ids[j+3] = bridge
		var base:=roundi(weights[j]*65535.)
		var span:=roundi(base*ratio)
		weights[j+3]=span/65535.
		weights[j]=(base-span)/65535.
	surface[Mesh.ARRAY_WEIGHTS]=weights
	surface[Mesh.ARRAY_BONES]=ids
	# Normalized blend shapes contain absolute points, including the wrist
	# translation. Keep colors, indices, rings and nails on this topology.
	surface[Mesh.ARRAY_VERTEX] = wrist_rest*(surface[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	for shape in poses:
		shape[Mesh.ARRAY_VERTEX] = wrist_rest*(shape[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface,poses)
	result.surface_set_material(0,source.surface_get_material(0))
	return result

static func _weigh(surface: Array, points: PackedVector3Array, frame: Basis, wrist: int, first: int) -> void:
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(points.size()*4)
	weights.resize(points.size()*4)
	for i in points.size():
		var at := i*4
		var p := frame*points[i]*1000.
		bones[at] = wrist
		weights[at] = 1.
		if p.z < 15.: continue
		# Choose one finger in the splayed pose. Neighboring pads can
		# then touch in Grip without borrowing another finger's weights.
		var nearest := 22.*22.
		var finger := -1
		var along := 0.
		for d in DIGITS.size():
			for j in 3:
				var a: Vector3 = REACH[d][j]
				var b: Vector3 = REACH[d][j+1]
				var axis := b-a
				var t := (p-a).dot(axis)/axis.length_squared()
				var dist := p.distance_squared_to(a+axis*clampf(t,0.,1.))
				if dist >= nearest: continue
				nearest = dist
				finger = d
				along = j+clampf(t,-.5 if j==0 else 0.,1.)
		if finger < 0: continue
		var strength := smoothstep(-.26,.38,along)*(1.-smoothstep(10.,22.,sqrt(nearest)))
		var middle := smoothstep(.74,1.30,along)
		var tip := smoothstep(1.66,2.31,along)
		for j in 3: bones[at+1+j] = first+3*finger+j
		# Godot stores each influence as UNORM16. Round cumulative
		# weights so the sum stays exactly one at pen and paper contacts.
		var active := roundi(strength*65535.)
		var both := roundi(strength*middle*65535.)
		var last := roundi(strength*tip*65535.)
		weights[at] = (65535-active)/65535.
		weights[at+1] = (active-both)/65535.
		weights[at+2] = (both-last)/65535.
		weights[at+3] = last/65535.
	surface[Mesh.ARRAY_BONES] = bones
	surface[Mesh.ARRAY_WEIGHTS] = weights

func pose(rig: Skeleton3D, palm: MeshInstance3D, clock: float, grip:=0.) -> void:
	var hand := _hands[palm.get_instance_id()]
	# The pen, journal, cheek and pressed desk contacts are authored
	# exactly. Add motion only to free fingers away from those contacts.
	var free := smoothstep(.16,.206,absf(palm.position.x))
	var loose := smoothstep(.80,.998,palm.get_blend_shape_value(0))*free
	var reach := smoothstep(.72,.998,palm.get_blend_shape_value(1))*free
	for finger in DIGITS.size():
		var phase := 1.74*clock+.43*hand.side-.57*finger
		var wave := sin(phase)+.38*sin(.67*phase+.83*finger)
		var curl := (.012+.005*finger)*loose*wave + .012*reach*sin(phase)
		var splay := hand.side*(finger-2)*.006*(loose+reach)*sin(phase*.83)
		for segment in 3:
			var j := 3*finger+segment
			var angle := curl*(1. if segment==1 else .61)
			# Bend from the knuckles, then the two smaller finger joints.
			var tighten:float=([.21,.36,.23] if finger==0 else [.88,.92,.53])[segment]
			angle+=tighten*grip*(1.06-.03*finger)
			if finger==0 and segment==0:splay-=hand.side*.193*grip
			var rotation := hand.rest[j]*Quaternion(Vector3.RIGHT,angle)
			if segment==0: rotation *= Quaternion(Vector3.BACK,splay)
			rig.set_bone_pose_rotation(hand.first+j,rotation)
