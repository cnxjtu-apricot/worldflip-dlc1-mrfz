extends RefCounted
## Paired cuts from 全身值班/legs.py. Standing adds one cross section between
## stations 13 and 14. Both cuts have 20 pleats and two 70-ring stockings.
const CUT := preload("res://home/watchkeeper_lap.res")
const SKIRT := 20*7*24+1
const LEG := 70*40
const THIGH := 1
const SHIN := 2
const ANKLE := 3
const HEM := 4
const JOINTS := 4

static var _fitted: ArrayMesh
const Trip := preload("res://home/window_excursion.gd")
var gait: Trip
var waist: Node3D
var garment: MeshInstance3D
var knees: Array[Node3D] = []
var boots: Array[Node3D] = []
var _at_rest: Array[Vector3] = []
var poses: Array[Transform3D] = []
var _last := -1.
var _moving := false
var _preview: Trip

# Keep the hand-painted mesh and Rise shape. Attach skin weights once per
# process, before Godot uploads the mesh, so every rig uses the same cut.
static func _fit() -> ArrayMesh:
	var arrays := CUT.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert(vertices.size() == SKIRT + 2*LEG)
	var joints := PackedInt32Array()
	var weights := PackedFloat32Array()
	joints.resize(vertices.size()*4)
	weights.resize(vertices.size()*4)
	var standing := CUT.surface_get_blend_shape_arrays(0)
	var free: PackedVector3Array = standing[0][Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var j := i*4
		if i < SKIRT:
			# Keep the waistband fixed. The centre front blends the pull
			# of both knees, retaining the volume of the hanging pleats.
			var left := smoothstep(-.054,.054,free[i].x)
			var fall := smoothstep(.008,.238,-free[i].y)
			joints[j+1] = HEM
			joints[j+2] = HEM+JOINTS
			weights[j] = 1.-fall
			weights[j+1] = fall*(1.-left)
			weights[j+2] = fall*left
		else:
			var b := 0 if i < SKIRT+LEG else JOINTS
			var station := floorf(float((i-SKIRT)%LEG)/40.)/3.
			var shin := smoothstep(8.,13.,station)
			var ankle := smoothstep(18.,21.6,station)
			joints[j] = THIGH+b
			joints[j+1] = SHIN+b
			joints[j+2] = ANKLE+b
			weights[j] = 1.-shin
			weights[j+1] = shin-ankle
			weights[j+2] = ankle
	arrays[Mesh.ARRAY_BONES] = joints
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var fitted := ArrayMesh.new()
	fitted.add_blend_shape(&"Rise")
	fitted.blend_shape_mode = CUT.blend_shape_mode
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,standing)
	return fitted

func bind(figure: Node3D) -> void:
	waist = figure.find_child("Wardrobe*",true,false)
	garment = waist.find_child("Box pleats*",true,false)
	if _fitted == null: _fitted = _fit()
	poses.resize(9)
	poses.fill(Transform3D.IDENTITY)
	garment.mesh = _fitted
	garment.extra_cull_margin = .26
	for knee: Node3D in waist.find_children("Knee *","Node3D",false,false):
		# The fitted tights are already part of the cut. Keep the detailed
		# lace-up boots on their original ankle nodes.
		knee.find_child("Cocoa tights*",false,false).hide()
		var foot := knee.find_child("Ankle *",false,false) as Node3D
		knees.append(knee)
		boots.append(foot)
		_at_rest.append(foot.position)
	pose(0.)

func pose(up: float) -> void:
	if _moving:
		poses.fill(Transform3D.IDENTITY)
		for i in boots.size():
			boots[i].transform = Transform3D(Basis.IDENTITY,_at_rest[i])
		_moving = false
	if up == _last: return
	_last = up
	garment.set_blend_shape_value(0,up)
	waist.position = Vector3(0,.736+.271*up,-.034*up)
	waist.rotation.y = .135*up
	for i in knees.size():
		var side := signf(knees[i].position.x)
		knees[i].position = Vector3(.063*side,-.197-.271*up,.356*(1.-up))
		_at_rest[i].z = lerpf(-.037-.024*side,.005-.013*side,up)
		boots[i].position = _at_rest[i]

# Solve a forward-bending knee against the planted ankle. A soft limit
# near full extension avoids a pop at the start and end of each step.
var standing:=0.
func _bend(hip: Vector3, knee: Vector3, ankle: Vector3, heel: Vector3, side: float, forward: Vector3) -> Vector3:
	var a := hip.distance_squared_to(knee)
	var b := ankle.distance_squared_to(knee)
	var span := heel-hip
	var axis := span.normalized()
	var along := (a-b+span.length_squared())/(2.*span.length())
	# As the toe opens into a turn, let the kneecap follow partway.
	# Ignore toe-off pitch, which should not affect the pole direction.
	var toe := forward.slide(Vector3.UP).normalized()
	var pole := Vector3(.06*side,0.,1.).lerp(toe,.43).slide(axis).normalized()
	var h := a-along*along
	var cushion:=lerpf(.000006,.000000072,standing)
	var depth := sqrt(.5*(h+sqrt(h*h+cushion)))
	return hip+axis*along+pole*depth

func excursion(walk_weight: float, stride: float, perch: float, clock: float) -> void:
	var step := clampf(walk_weight,0.,1.)*smoothstep(.8,1.,_last)
	var sit := clampf(perch,0.,1.)*(1.-smoothstep(.03,.56,_last))
	arc_down.fill(0.)
	arc_front.fill(0.)
	if step <= 0. and _last > .00001 and _last < .99999:
		_plant(clock)
		return
	if step <= 0. and sit <= 0.:return
	_moving = true
	var trip := gait
	if step>0. and trip==null:
		# Standalone skin checks pass the signed phase without a companion.
		if _preview==null: _preview=Trip.new()
		_preview.sample_stride(stride)
		trip = _preview
	for i in knees.size():
		var knee := knees[i].position
		var side := signf(knee.x)
		var joint := 0 if side < 0. else JOINTS
		var ankle := knee+_at_rest[i]
		var heel := ankle
		var bend := knee
		var sole := Basis.IDENTITY
		if step > 0.:
			var boot := trip.feet[0 if side<0. else 1]
			var foot := (trip.body*waist.transform).affine_inverse()*boot
			heel = foot.origin
			sole = foot.basis
			var hip := Vector3(.070*side,-.100,0.)
			bend = knee.lerp(_bend(hip,knee,ankle,heel,side,sole.z),smoothstep(.0,.73,step))
			var thigh := Basis(Quaternion((knee-hip).normalized(),(bend-hip).normalized()))
			poses[THIGH+joint] = Transform3D(thigh,hip-thigh*hip)
			var hem := Basis.IDENTITY.slerp(thigh,.82)
			poses[HEM+joint] = Transform3D(hem,hip-hem*hip)
		else:
			# At the ledge the knees stay on the cushion. Weight travels
			# through the lower legs; the toes trail each change of direction.
			var cycle := clock*2.62+.28*sin(.86*clock)+.19*sin(.43*clock)
			var beat := cycle+(.14 if side>0. else PI-.14)
			var swing := (.134+.035*sin(.62*clock+.38*side))*sin(beat)
			var angle := sit*(-.116+swing)*(1.-smoothstep(.0,.018,_last))
			heel = knee+Basis(Vector3.RIGHT,angle)*(ankle-knee)
			sole = Basis(Vector3.RIGHT,sit*(.114+.074*sin(beat-.40)+.021*side))
		var shin := Basis(Quaternion((ankle-knee).normalized(),(heel-bend).normalized()))
		poses[SHIN+joint] = Transform3D(shin,bend-shin*knee)
		poses[ANKLE+joint] = Transform3D(sole,heel-sole*ankle)
		boots[i].transform = Transform3D(sole,heel-knee)

# Sit and Rise supply different standing and seated cuts. Between them the
# stocking needs a curved trajectory of the kneecap. Match the endpoints
# of the two cuts, but keep the femur and shin rigid during load transfer.
var arc_down := [0.,0.]
var arc_front := [0.,0.]

func _plant(clock:float) -> void:
	var u := _last
	_moving = true
	for i in knees.size():
		var knee := knees[i].position
		var side := signf(knee.x)
		var index := 0 if side < 0. else 1
		var slot := JOINTS*index
		var hip := Vector3(.070*side,-.100,0.)
		var ankle := knee+_at_rest[i]
		# Bring the feet under the knees at slightly different times.
		# The foot doing the stepping clears the floor, then plants.
		var t := smoothstep(.035+.032*side,.78+.087*side,u)
		var window := gait!=null and gait.distance>.88
		var lift := sin(PI*t)
		var shoe := Vector3(ankle.x+.012*side*lift,ankle.y+.021*lift,ankle.z+(.314+.011*side)*(u-t))
		if window:
			shoe.y-=.101*lift*(1.-u)
			shoe.z+=.069*sin(PI*u)*smoothstep(.12,.42,u)
			var cycle := clock*2.62+.28*sin(.86*clock)+.19*sin(.43*clock)
			var beat := cycle+(.14 if side>0. else PI-.14)
			var swing := (.134+.035*sin(.62*clock+.38*side))*sin(beat)
			var angle := (1.-smoothstep(.0,.19,u))*(-.116+swing)
			shoe += Basis(Vector3.RIGHT,angle)*_at_rest[i]-_at_rest[i]
		var axis := shoe-hip
		var length := axis.length()
		var upper := lerpf(.36903,.36807,u)
		var lower := _at_rest[i].length()
		var along := (upper*upper-lower*lower+length*length)/(2.*length)
		var depth := sqrt(maxf(.000001,upper*upper-along*along))
		var pole := Vector3(-.022*side,0.,1.).slide(axis.normalized()).normalized()
		var bend := hip+axis.normalized()*along+pole*depth
		var weight := smoothstep(0.,.052,u)*(1.-smoothstep(.945,1.,u))
		if window:weight*=smoothstep(.65,.934,u)
		bend=knee.lerp(bend,weight)
		var thigh := Basis(Quaternion((knee-hip).normalized(),(bend-hip).normalized()))
		var shin := Basis(Quaternion(_at_rest[i].normalized(),(shoe-bend).normalized()))
		var sole := Basis(Vector3.RIGHT,.099*lift*(.70-t))
		if window:
			var rhythm := clock*2.62+.28*sin(.86*clock)+.19*sin(.43*clock)+(.14 if side>0. else PI-.14)
			sole *= Basis(Vector3.RIGHT,(1.-smoothstep(.0,.19,u))*(.114+.074*sin(rhythm-.40)+.021*side))
		var extension := (knee-hip).normalized()*((bend-hip).length()-(knee-hip).length())
		arc_down[index] = -extension.y/.10
		arc_front[index] = extension.z/.10
		poses[THIGH+slot] = Transform3D(thigh,hip-thigh*hip)
		poses[SHIN+slot] = Transform3D(shin,bend-shin*knee)
		poses[ANKLE+slot] = Transform3D(sole,shoe-sole*ankle)
		var follow := Basis.IDENTITY.slerp(thigh,.44)
		poses[HEM+slot] = Transform3D(follow,hip-follow*hip)
		boots[i].transform = Transform3D(sole,shoe-knee)

