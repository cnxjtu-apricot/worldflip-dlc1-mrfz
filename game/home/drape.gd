extends RefCounted
## Secondary joints sit after the existing pose rig. Positions in metres.
## Integrate the motion of an unmodified point, then bend from a fixed
## attachment. The input to the next frame never includes this frame's lag.
const V := Mesh.ARRAY_VERTEX
const B := Mesh.ARRAY_BONES
const W := Mesh.ARRAY_WEIGHTS
const HEIGHTS := [1.479,1.418,1.354,1.277]
var frame:=Transform3D.IDENTITY
var beat:=0.
var gait_weight:=0.
var rush:=0.
var back:=PackedInt32Array()
var groups := {}
var locks := []
var ears := []
var corners := []
var badge := {}
var hips := -1
var sternum := -1
var throat := -1
var previous := -1.
var show_lag := true
var base_pose := {}
var displaced := {}
var lag := {}
static var fitted := {}

class Follower:
	var last: Vector3
	var x: Vector3
	var v: Vector3
	# Exact solution of a damped oscillator, linearly moving anchor during
	# this interval. Damp most velocity relative to air, some to the anchor.
	func solve(goal: Vector3, dt: float, hz: float, friction: float, cap: float) -> Vector3:
		if dt < 0. or last.distance_squared_to(goal) > .085:
			last = goal
			x = goal
			v = Vector3.ZERO
		if dt > .000001:
			var speed := (goal-last)/dt
			var k := TAU*hz
			var decay := friction*k
			var wave := k*sqrt(1.-friction*friction)
			var equilibrium := -.76*2.*decay/(k*k)*speed
			var a := x-last-equilibrium
			var b := (v-speed+decay*a)/wave
			var e := exp(-decay*dt)
			var co := cos(wave*dt)
			var si := sin(wave*dt)
			var p := e*(a*co+b*si)
			v = speed-decay*p+e*wave*(b*co-a*si)
			x = goal+equilibrium+p
			last = goal
		var d := x-goal
		return d / sqrt(1.+d.length_squared()/(cap*cap))

func _lag(key: int, point: Vector3, dt: float, hz: float, friction: float, cap: float) -> Vector3:
	if not lag.has(key): lag[key] = Follower.new()
	return lag[key].solve(point,dt,hz,friction,cap)

func bind(sk: Skeleton3D, joint: Callable) -> void:
	hips = sk.find_bone("Pelvis")
	sternum = sk.find_bone("Chest")
	throat = sk.find_bone("NeckUpper")
	for s: int in [-1,1]:
		var side := "L" if s<0 else "R"
		var parent := sk.find_bone("SideLock_"+side)
		var chain := PackedInt32Array([parent])
		var curve := PackedVector3Array([Vector3(.091*s,1.449,.085),Vector3(.089*s,1.388,.095),
			Vector3(.066*s,1.329,.133),Vector3(.035*s,1.272,.181)])
		for i in 3:
			var idx: int = joint.call("CheekBend_"+side+"_"+str(i+1),chain[-1],Transform3D(Basis.IDENTITY,curve[i]))
			chain.append(idx)
		groups[parent] = chain
		locks.append([chain,curve,sk.find_bone("Ribbon_"+str(s))])
	for s: int in [-1,1]:
		var side := "L" if s<0 else "R"
		var parent := sk.find_bone("Pinna_"+side)
		var h := sk.get_bone_global_rest(parent).origin
		var tip := h+Vector3(.088*s,.192,.016)
		var idx: int = joint.call("EarFlex_"+side,parent,Transform3D(Basis.IDENTITY,h.lerp(tip,.34)))
		groups[parent] = PackedInt32Array([parent,idx])
		ears.append([parent,idx,tip])
	# The badge retains its underlying torso blend, even at maximum flexion.
	# Three copies allow the same small *post-skin* rigid offset on each weight.
	for id in [sternum,sk.find_bone("Spine"),hips]:
		badge[id] = joint.call("Cord_"+sk.get_bone_name(id),id,sk.get_bone_global_rest(id))
	for s: int in [-1,1]:
		var side := "R" if s<0 else "L"
		var base := Vector3(.098*s,.912,-.068)
		var idx: int = joint.call("Vent_"+side,hips,Transform3D(Basis.IDENTITY,base))
		corners.append([idx,sk.find_bone("Hem_"+side),s])
	var skull:=sk.find_bone("Head")
	for side in [-1,1]:
		back.append(joint.call("NapeTuft"+str(side),skull,Transform3D(Basis.IDENTITY,Vector3(.046*side,1.472,-.012))))
	for node: MeshInstance3D in sk.get_children():
		var kind := String(node.name)
		if kind.begins_with("Crown sweep") or kind.begins_with("Inner cap") or (kind.begins_with("Silk") and node.mesh.surface_get_arrays(0)[B][0]==skull):
			if not fitted.has(kind): fitted[kind]=_nape(node.mesh)
			node.mesh=fitted[kind]
			continue
		if not (kind.begins_with("Silk_") or kind.begins_with("Pinna_") or kind=="Jacket" or kind=="Raincoat"): continue
		if not fitted.has(kind): fitted[kind] = _weight(node.mesh)
		node.mesh = fitted[kind]

func _weight(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var ids: PackedInt32Array = a[B]
	var wt: PackedFloat32Array = a[W]
	var p: PackedVector3Array = a[V]
	if groups.has(ids[0]):
		var parts: PackedInt32Array = groups[ids[0]]
		for i in p.size():
			var j := i*4
			var w := smoothstep(1.595,1.747,p[i].y)
			var k := 0
			if parts.size()==4:
				# Same abscissae and interpolation as the Blender locks.
				var y := p[i].y
				k = 0 if y>HEIGHTS[1] else (1 if y>HEIGHTS[2] else 2)
				w = clampf(inverse_lerp(HEIGHTS[k],HEIGHTS[k+1],y),0.,1.)
				w = lerpf(w,smoothstep(0.,1.,w),.45)
			ids[j] = parts[k]
			ids[j+1] = parts[k+1]
			wt[j] = 1.-w
			wt[j+1] = w
	elif mesh.has_meta("badge"):
		for i: int in mesh.get_meta("badge"):
			for j in range(i*4,i*4+4):
				if badge.has(ids[j]): ids[j] = badge[ids[j]]
		# The shell, trims and lining use the same spatial weights.
		for i in p.size():
			if p[i].y>=.912 or wt[4*i+2]<.999 or ids[4*i+2]!=hips: continue
			var side := smoothstep(-.083,.083,p[i].x)
			var w := 1.-smoothstep(.590,.912,p[i].y)
			var j := 4*i
			ids[j] = corners[0][0]
			ids[j+1] = corners[1][0]
			wt[j] = w*(1.-side)
			wt[j+1] = w*side
			wt[j+2] = 1.-w
			wt[j+3] = 0.
	else:
		return mesh
	a[B] = ids
	a[W] = wt
	var result := ArrayMesh.new()
	result.blend_shape_mode = mesh.blend_shape_mode
	for i in mesh.get_blend_shape_count(): result.add_blend_shape(mesh.get_blend_shape_name(i))
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,mesh.surface_get_blend_shape_arrays(0))
	return result

func _space(sk: Skeleton3D, id: int) -> Transform3D:
	return frame*sk.get_bone_global_pose(id)

func _turn(sk: Skeleton3D, id: int, target: Vector3, offset: Vector3) -> void:
	var frame := _space(sk,id)
	var arm := target-frame.origin
	var in_joint := frame.basis.inverse()
	var q := Quaternion((in_joint*arm).normalized(),(in_joint*(arm+offset)).normalized())
	sk.set_bone_pose_rotation(id,(sk.get_bone_pose_rotation(id)*q).normalized())

# Only disallow extra penetration. Do not lift an authored contact pose
# away from the collar, even when a sphere already contains the probe.
func _exclude(p: Vector3, shift: Vector3, center: Vector3, radius: float) -> Vector3:
	var r := p-center
	var projected := r+shift
	var d := minf(radius,r.length())
	if projected.length_squared()<d*d: return projected.normalized()*d-r
	return shift

# The comparison key interpolates nothing. Pausing on a turn and holding D
# switches just the secondary joints, retaining the same primary pose.
func display(sk: Skeleton3D, active: bool) -> void:
	show_lag = active
	var source := displaced if active else base_pose
	for id: int in source: sk.set_bone_pose(id,source[id])

func sample(sk: Skeleton3D, clock: float, rest: float, seated: float, support: float, up: float, speed := 0., turn := 0.) -> void:
	if base_pose.is_empty():
		for id in range(locks[0][0][1],sk.get_bone_count()):base_pose[id]=sk.get_bone_rest(id)
	for item in locks: base_pose[item[2]]=sk.get_bone_pose(item[2])
	for item in corners: base_pose[item[1]]=sk.get_bone_pose(item[1])
	var dt := clock-previous
	if previous<0. or dt<0. or dt>.112: dt = -1.
	previous = clock
	var rib := _space(sk,sternum)
	var neck := _space(sk,throat)
	var free := (1.-smoothstep(.08,.77,rest))*(1.-smoothstep(.25,.93,seated))
	var standing := smoothstep(.39,.99,up)*(1.-smoothstep(.05,.67,support))
	var hips_frame := _space(sk,hips)
	var wave:=sin(beat-.64)*gait_weight
	var bounce:=sin(2.*beat-1.08)*gait_weight
	var wind:=gait_weight*(1.+rush*.68)
	for index in back.size():
		var id:=back[index]
		sk.reset_bone_pose(id)
		var sign_x:=float(2*index-1)
		var end:=_space(sk,id)*Vector3(.025*sign_x,-.142,-.047)
		var airflow:=rib.basis*Vector3(.006*wave-.006*turn,0.,-.006*wind-.003*bounce+.002*wave*sign_x)
		_turn(sk,id,end,(_lag(id,end,dt,3.55,.59,.014)+airflow)*free)
	for item in locks:
		var ids: PackedInt32Array = item[0]
		var curve: PackedVector3Array = item[1]
		var root := _space(sk,ids[0])*sk.get_bone_global_rest(ids[0]).affine_inverse()
		var tip := root*curve[3]
		var sign_x:=signf(curve[0].x)
		var drag:=Vector3(.011*wave+.004*sign_x*bounce,-.002*bounce,.006*bounce+.005*sign_x*wave+.004*wind)
		var d:=(_lag(ids[0],tip,dt,3.7,.56,.029)+rib.basis*drag)*free
		var edge := rib*Vector3(0,.107,.028)
		d = _exclude(tip,d,edge,.115)
		d = _exclude(tip,d,neck.origin,.091)
		var front := rib.basis.z.normalized()
		var clearance := (tip-rib.origin).dot(front)
		d += front*maxf(0.,-d.dot(front)-maxf(.001,clearance-.128))
		for i in 3:
			var bone := ids[i+1]
			sk.reset_bone_pose(bone)
			var end := root*curve[i+1]
			var wanted: Vector3 = end+d*[.105,.414,1.][i]
			wanted = end+_exclude(end,wanted-end,neck.origin,.082)
			var actual := _space(sk,bone)*(curve[i+1]-curve[i])
			_turn(sk,bone,actual,wanted-actual)
		var wisp: int = item[2]
		var loose := _space(sk,wisp)*Vector3(0,-.17,.034)
		_turn(sk,wisp,loose,(_lag(wisp,loose,dt,3.27,.49,.019)+rib.basis*Vector3(.014*wave,.002*bounce,-.009*wind+.005*bounce))*free)
	for item in ears:
		var id: int = item[1]
		sk.reset_bone_pose(id)
		var tip := _space(sk,item[0])*sk.get_bone_global_rest(item[0]).affine_inverse()*Vector3(item[2])
		var lag_tip := _lag(id,tip,dt,5.6 if item[0]%2 else 5.24,.485,.017)
		_turn(sk,id,tip,lag_tip*lerpf(.18,1.,free))
	var hook := rib*Vector3(0.,.108,.069)
	var tab := rib*Vector3(.002,-.124,.117)
	var sway := rib.basis.inverse()*_lag(sternum,tab,dt,3.9,.61,.017)
	var shift := rib.basis*Vector3(sway.x,0,maxf(0.,sway.z))*(1.-smoothstep(.05,.7,rest))
	var r := Basis(Quaternion((tab-hook).normalized(),(tab-hook+shift).normalized()))
	var move := Transform3D(r,hook-r*hook)
	for parent: int in badge:
		var frame := _space(sk,parent)
		sk.set_bone_pose(badge[parent],frame.affine_inverse()*move*frame)
	for item in corners:
		var vent: int = item[0]
		var hem: int = item[1]
		var side: int = item[2]
		sk.reset_bone_pose(vent)
		var tail := _space(sk,vent)*Vector3(side*.034,-.312,-.065)
		# The hem follows the *moving* anchor. Keep the driver continuous
		# through the last step so the two folds can settle after the hips.
		var sweep:=cos(beat-.69)*gait_weight*side
		var shift_tail:=hips_frame.basis*Vector3(.018*turn+.012*wave+.004*bounce*side,.003*bounce,-.026*wind+.014*sweep-.008*bounce)
		var carried := tail+shift_tail
		var trail := _lag(vent,carried,dt,3.26-.88*speed,.65-.11*speed,.029+.013*speed)
		var train := hips_frame.basis.inverse()*(shift_tail+trail)
		train.z = minf(.004,train.z)
		train.x = lerpf(train.x*(.58+.34*speed),side*absf(train.z)*.48,.45-.20*speed)
		train.z = maxf(-.072,train.z)
		_turn(sk,vent,tail,hips_frame.basis*train*standing)
		# Both hem pivots keep their driven knee correction. One shared
		# travelling fold and a weaker side term move the pleats together.
		var edge := hips_frame*Vector3(side*.113,-.239,.071)
		var drag := hips_frame.basis.inverse()*_lag(hem,edge,dt,4.3,.589,.013)
		drag.z = maxf(-.004,drag.z*.63)
		drag.x = drag.x*.64+train.x*.22
		drag.z+=.007*sweep
		_turn(sk,hem,edge,hips_frame.basis*drag*standing)
	for id: int in base_pose: displaced[id]=sk.get_bone_pose(id)
	if not show_lag: display(sk,false)

func _nape(mesh:ArrayMesh) -> ArrayMesh:
	var arrays:=mesh.surface_get_arrays(0)
	var ids:PackedInt32Array=arrays[B]
	var weights:PackedFloat32Array=arrays[W]
	var pts:PackedVector3Array=arrays[V]
	for i in pts.size():
		var p:=pts[i]
		var factor:=1.-smoothstep(1.306,1.472,p.y)
		factor*=1.-smoothstep(.039,.090,p.z)
		if factor<=0.:continue
		var u:=smoothstep(-.055,.055,p.x)
		ids[4*i+1]=back[0]
		ids[4*i+2]=back[1]
		weights[4*i]=1.-factor
		weights[4*i+1]=factor*(1.-u)
		weights[4*i+2]=factor*u
	arrays[B]=ids
	arrays[W]=weights
	var result:=ArrayMesh.new()
	result.blend_shape_mode=mesh.blend_shape_mode
	for i in mesh.get_blend_shape_count():result.add_blend_shape(mesh.get_blend_shape_name(i))
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,mesh.surface_get_blend_shape_arrays(0))
	return result
