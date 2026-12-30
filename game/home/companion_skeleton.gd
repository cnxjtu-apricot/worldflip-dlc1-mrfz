extends RefCounted
## Bind every visible garment and every expression to a single upright armature.
## The seated study is retained as motion capture data and a regression take.
const Rig := preload("res://home/watchkeeper_rig.gd")
const Torso := preload("res://home/torso_skin.gd")
const Yoke := preload("res://home/coat_yoke.gd")
const Portrait := preload("res://home/companion_paint.gd")
var skel := Skeleton3D.new()
var lower := preload("res://home/lower_skin.gd").new()
var fingers := preload("res://home/hand_skin.gd").new()
var original: Array[MeshInstance3D] = []
var panels: Array[MeshInstance3D] = []
var hips: int
var spine: int
var chest: int
var neck: int
var nape: int
var head: int
var hair := {}
var drape := preload("res://home/drape.gd").new()
var face_inks: Array[ShaderMaterial] = []
var morphs := []
var arms := []
static var _clothes: ArrayMesh
static var _coat: ArrayMesh
static var _fixed := {}

func _joint(label: String, parent: int, rest: Transform3D) -> int:
	var i := skel.get_bone_count()
	skel.add_bone(label)
	if parent >= 0:
		skel.set_bone_parent(i,parent)
		rest = skel.get_bone_global_rest(parent).affine_inverse()*rest
	skel.set_bone_rest(i,rest)
	skel.set_bone_pose(i,rest)
	return i

func _node(label: String, mesh: ArrayMesh, paint: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	m.material_override = paint
	skel.add_child(m)
	return m

# Bake a rigidly weighted piece into armature coordinates, retaining vertex
# order, painted colour and every absolute expression (including the iris).
func _rigid(part: MeshInstance3D, bone: int, frame: Transform3D) -> ArrayMesh:
	var key := str(bone,"/",part.name)
	if _fixed.has(key): return _fixed[key]
	var m := ArrayMesh.new()
	var a := part.mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ids := PackedInt32Array()
	var w := PackedFloat32Array()
	ids.resize(4*p.size())
	w.resize(ids.size())
	for i in p.size():
		ids[4*i] = bone
		w[4*i] = 1.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = preload("res://home/groom.gd").shape(part.name,_soft_profile(part.name,"",frame*p))
	arrays[Mesh.ARRAY_COLOR] = a[Mesh.ARRAY_COLOR]
	arrays[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	arrays[Mesh.ARRAY_BONES] = ids
	arrays[Mesh.ARRAY_WEIGHTS] = w
	var shapes: Array[Array] = []
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for shape in part.mesh.surface_get_blend_shape_arrays(0):
		var target := []
		target.resize(Mesh.ARRAY_MAX)
		m.add_blend_shape(part.mesh.get_blend_shape_name(shapes.size()))
		target[Mesh.ARRAY_VERTEX] = _soft_profile(part.name,part.mesh.get_blend_shape_name(shapes.size()),frame*PackedVector3Array(shape[Mesh.ARRAY_VERTEX]))
		shapes.append(target)
	if not shapes.is_empty(): _compose_lids(part,m,frame,arrays,shapes)
	if part.name == "JawInk": preload("res://home/bridge.gd").open_ink(arrays)
	if part.name == "ExpressionShell":
		m = preload("res://home/bridge.gd").build(m)
	else:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes)
	_fixed[key] = m
	return m

func _portrait(rig: Rig) -> void:
	var skull := skel.get_bone_global_rest(head)
	for child: Node3D in rig.head.get_children():
		if not child is MeshInstance3D:
			hair[child] = _joint(child.name,head,skull*child.transform)
	for part: MeshInstance3D in rig.head.find_children("*","MeshInstance3D",true,false):
		var joint: int = hair.get(part.get_parent(),head)
		var frame := skel.get_bone_global_rest(joint)*part.transform
		var ink := part.material_override as ShaderMaterial
		if ink.shader == Portrait.PORTRAIT and not face_inks.has(ink): face_inks.append(ink)
		var live := _node(part.name,_rigid(part,joint,frame),ink)
		if part.get_blend_shape_count(): morphs.append([part,live])

static func _section(f: PackedVector3Array, i: int) -> Transform3D:
	var x := f[i*3+1]
	var y := f[i*3+2]
	return Transform3D(Basis(x,y,x.cross(y)).orthonormalized(),f[i*3])

func _arm(rig: Rig, i: int, pigment: ShaderMaterial, yokes: Array) -> void:
	var side := -1. if i == 0 else 1.
	var suffix := "_R" if i == 0 else "_L"
	var start := Vector3(side*.126,1.260,-.002)
	var elbow := Vector3(side*.286,1.125,.011)
	var axis := Basis(Vector3.UP,side*1.44)*Basis(Vector3.RIGHT,.595)*Basis(Vector3.UP,side*.495)
	var end := Transform3D(axis,Vector3(side*.442,.984,.034))
	var collar := _joint("Clavicle"+suffix,chest,Transform3D(Basis.IDENTITY,Vector3(.042*side,1.248,0)))
	var arm := _joint("UpperArm"+suffix,collar,Transform3D(Basis.IDENTITY,start))
	var fore := _joint("Forearm"+suffix,arm,Transform3D(Basis.IDENTITY,elbow))
	var wrist := _joint("Wrist"+suffix,fore,end)
	var cuff := _joint("Cuff"+suffix,wrist,end)
	var sleeve := rig.sleeves[i]
	sleeve.dress(start,elbow,end,.12,0.,Transform3D(Basis.IDENTITY,Vector3(0,.271,0)))
	var sections: Array[Transform3D] = []
	var ids := PackedInt32Array()
	for step in sleeve.RINGS:
		var rest := _section(sleeve.frames,step)
		sections.append(rest)
		var parent := arm if step < 12 else (fore if step < 22 else cuff)
		ids.append(_joint("Twill%02d"%step+suffix,parent,rest))
	var cut := "Storm shell • left" if i == 0 else "Storm shell • right"
	var shell := rig.study.find_child(cut,true,false) as MeshInstance3D
	if not _coat:
		yokes.append(Yoke.stitch(side,shell,sleeve,sections,ids,chest,collar))
	var parent := rig.hand if i == 0 else rig.hand.get_parent_node_3d()
	var bind := end if i == 0 else end*Transform3D(Basis.IDENTITY,-Rig.PAGE_WRIST)
	for part: MeshInstance3D in parent.find_children("Coat * • Wrist*","MeshInstance3D",false,false):
		_node(part.name,_rigid(part,cuff,bind),pigment)
	var bridge := _joint("Radius"+suffix,fore,end)
	var palm := rig.palms[i]
	var live := _node("Hand"+suffix,fingers.bind(skel,i,palm,wrist,end,bridge),pigment)
	morphs.append([palm,live])
	arms.append([collar,arm,fore,wrist,cuff,ids,elbow-start,end.origin-elbow,bridge])

func bind(rig: Rig, pigment: ShaderMaterial) -> void:
	var mount := rig.chest.get_parent_node_3d()
	var furniture := mount.find_child("Furniture",false,false)
	for part: MeshInstance3D in mount.find_children("*","MeshInstance3D",true,false):
		if part != rig.pen and not furniture.is_ancestor_of(part):
			original.append(part)
			part.layers = 0
	skel.name = "AmiyaRig"
	mount.add_child(skel)
	var root := _joint("Root",-1,Transform3D.IDENTITY)
	hips = _joint("Pelvis",root,Transform3D(Basis.IDENTITY,Vector3(0,1.007,0)))
	spine = _joint("Spine",hips,Transform3D(Basis.IDENTITY,Vector3(0,1.098,0)))
	chest = _joint("Chest",spine,Transform3D(Basis.IDENTITY,Torso.ORIGIN))
	neck = _joint("Neck",chest,Transform3D(Basis.IDENTITY,Vector3(0,1.336,.018)))
	nape = _joint("NeckUpper",neck,Transform3D(Basis.IDENTITY,Vector3(0,1.3655,.026)))
	head = _joint("Head",nape,Transform3D(Basis.IDENTITY,Vector3(0,1.393,.036)))
	_portrait(rig)
	if not _clothes: _clothes = Torso.new().cut(rig.study,hips,spine,chest,neck)
	panels.append(_node("Jacket",_clothes,pigment))
	for s in [-1.,1.]:
		var tag:="_L" if s>0 else "_R"
		_joint("Deltoid"+tag,chest,Transform3D(Basis.IDENTITY,Vector3(.126*s,1.260,-.002)))
		_joint("Underarm"+tag,chest,Transform3D(Basis.IDENTITY,Vector3(.119*s,1.234,.010)))
	var yokes := []
	for i in 2: _arm(rig,i,pigment,yokes)
	if not _coat: _coat = Torso.new().cut(rig.study,hips,spine,chest,neck,yokes,skel)
	panels.append(_node("Raincoat",_coat,rig.sleeves[1].cloth))
	lower.bind(skel,rig.legs,hips)
	drape.bind(skel,_joint)
	preload("res://home/groom.gd").new().mount(skel,pigment)
	skel.reset_bone_poses()
	var skin := skel.create_skin_from_rest_transforms()
	for part: MeshInstance3D in skel.get_children():
		part.skin = skin
		part.skeleton = part.get_path_to(skel)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = .32

func use_skin(active: bool) -> void:
	if skel.visible == active: return
	skel.visible = active
	for part in original: part.layers = 0 if active else 1
	if not active:
		for ink in face_inks: ink.set_shader_parameter("in_head",Transform3D.IDENTITY)

func _goal(i: int, matrix: Transform3D) -> void:
	var parent := skel.get_bone_parent(i)
	skel.set_bone_pose(i,skel.get_bone_global_pose(parent).affine_inverse()*matrix)

func _bend(i: int, rig: Rig, rib: Transform3D, clock: float) -> void:
	var a: Array = arms[i]
	var start: Vector3 = rig.anchors[1+3*i][0]
	var elbow: Vector3 = rig.anchors[1+3*i][1]
	var palm := rig.palms[i]
	var side := -1. if i == 0 else 1.
	var lift := smoothstep(-.14,.10,elbow.y-start.y)
	var collar := rib*Transform3D(Basis(Vector3.BACK,side*lift*.118),Vector3(side*.042,.070,.0))
	var rest_socket := Vector3(.084*side,.012,-.002).normalized()
	var blade := (start-collar.origin).normalized()
	var swing := Quaternion(rib.basis*rest_socket,blade)
	collar.basis = Basis(Quaternion.IDENTITY.slerp(swing,.54))*collar.basis
	_goal(a[0],collar)
	var upper := Basis(Quaternion(rib.basis*Vector3(a[6]).normalized(),(elbow-start).normalized()))*rib.basis
	var lower_axis := Basis(Quaternion(upper*Vector3(a[7]).normalized(),(palm.position-elbow).normalized()))*upper
	_goal(a[1],Transform3D(upper,start))
	var suffix:="_R" if i==0 else "_L"
	var chest_frame:=rib.basis.orthonormalized()
	var half:=chest_frame.slerp(upper.orthonormalized(),.52)
	_goal(skel.find_bone("Deltoid"+suffix),Transform3D(half,start))
	# Separate bias-cut cloth follows only part of the humeral arc. Lift
	# the side panel first, without imposing a new hand or elbow target.
	var swing_up:=smoothstep(-.59,.91,(chest_frame.inverse()*(elbow-start).normalized()).y)
	var cloth_turn:=chest_frame.slerp(upper.orthonormalized(),.32)
	var crease:=rib*Vector3(side*(.121),.036+.064*swing_up,.007+.003*swing_up)
	_goal(skel.find_bone("Underarm"+suffix),Transform3D(cloth_turn,crease))
	_goal(a[2],Transform3D(lower_axis,elbow))
	_goal(a[3],palm.transform)
	# Share the rotation of the palm, but keep the most proximal part of
	# its geometry aligned with the forearm as the hand bends at the carpus.
	var distal := (palm.position-elbow).normalized()
	var through := palm.basis*Vector3(-side*.480923,-.134235,.866426).normalized()
	var radial := Basis(Quaternion(through,distal))*palm.basis
	_goal(a[8],Transform3D(radial,palm.position))
	_goal(a[4],rig.cuffs[i])
	for step in a[5].size():
		_goal(a[5][step],_section(rig.sleeves[i].frames,step))
	fingers.pose(skel,palm,clock,rig.unwind.knuckles(side))
	if i==0 and rig.slip>0.:
		var thumb:=skel.find_bone("Thumb01_R")
		var rot:=Quaternion(Vector3(-.050,-1.,-.062).normalized(),.262*rig.slip)
		skel.set_bone_pose_rotation(thumb,rot*skel.get_bone_pose_rotation(thumb))

func pose(rig: Rig, clock: float) -> void:
	use_skin(true)
	var hip := rig.legs.waist.transform
	var rib := rig.chest.transform*rig.study.transform
	var skull := rib*rig.head.transform
	_goal(hips,hip)
	var lumbar := hip*Transform3D(Basis.IDENTITY,Vector3(0,.091,0))
	var thoracic := rib*Transform3D(Basis.IDENTITY,Vector3(0,-.080,0))
	_goal(spine,lumbar.interpolate_with(thoracic,.53))
	_goal(chest,rib)
	# Two cervical bends between the manubrium and the base of the skull.
	# Drive the jaw and occiput around one centre. Preserve the end point
	# when cheek, cushion or bracing hands are in contact.
	var root := rib*Vector3(0,.158,.018)
	var span := skull.origin-root
	var swing := Basis(Quaternion((rib.basis*Vector3(0,.057,.018)).normalized(),span.normalized()))*rib.basis
	var cervical_base := rib.basis.orthonormalized().slerp(swing.orthonormalized(),.56).slerp(skull.basis.orthonormalized(),.27)
	var upper := swing.orthonormalized().slerp(skull.basis.orthonormalized(),.64)
	var proximal := Vector3(0,.0295,.008)
	var distal := Vector3(0,.0275,.010)
	var axis:=span.normalized()
	# Fix both lengths. The shared bend is perpendicular to the chord.
	# Solve from the head back to the shoulder girdle so contact cannot be
	# lost. The remaining base displacement is taken up by the collar.
	var guide:=(cervical_base*proximal.normalized()-upper*distal.normalized()).slide(axis)
	var bow:=(guide*.0108).limit_length(.006)
	var upper_link:=axis*sqrt(distal.length_squared()-bow.length_squared())-bow
	var lower_link:=axis*sqrt(proximal.length_squared()-bow.length_squared())+bow
	var mid:=skull.origin-upper_link
	var c7:=mid-lower_link
	cervical_base=Basis(Quaternion(cervical_base*proximal.normalized(),lower_link.normalized()))*cervical_base
	upper=Basis(Quaternion(upper*distal.normalized(),upper_link.normalized()))*upper
	var cervical := Transform3D(cervical_base,c7)
	var occipital := Transform3D(upper,mid)
	_goal(neck,cervical)
	_goal(nape,occipital)
	_goal(head,skull)
	for joint in hair: skel.set_bone_pose(hair[joint],joint.transform)
	for ink in face_inks: ink.set_shader_parameter("in_head",skull.affine_inverse())
	lower.pose(skel,rig.legs)
	preload("res://home/pleats.gd").pose([lower._garment,panels[0],panels[1]],rig.legs)
	var hang := smoothstep(.14,.94,rig.legs._last)
	var gather := preload("res://home/coat_hem.gd").pull(rig.legs.gait.seat)
	var away:=rig.legs.gait
	# Lift the rear facing past the parked seat at the start of the turn.
	var clear_pad:=smoothstep(.65,.937,away.distance)*(1.-smoothstep(.03,.65,away.sit))
	gather=maxf(gather,.55*clear_pad)
	for torso in panels:
		torso.set_blend_shape_value(torso.find_blend_shape_by_name("Gather"),gather)
		torso.set_blend_shape_value(0,1.-hang)
		torso.set_blend_shape_value(1,hang*maxf(-rig._step,0.))
		torso.set_blend_shape_value(2,hang*maxf(rig._step,0.))
	for i in 2: _bend(i,rig,rib,clock)
	preload("res://home/coat_fabric.gd").pose(panels,rig,rib)
	for pair in morphs:
		for j in pair[1].get_blend_shape_count():
			pair[1].set_blend_shape_value(j,pair[0].get_blend_shape_value(j))

# Perform the cut once in head bind space. Eyes, inset, liner and lid rims
# share a single field. Gaze targets retain the painted iris coordinates.
static func _soft_profile(kind: String, shape: String, pts: PackedVector3Array) -> PackedVector3Array:
	var outline := kind == "JawInk" or kind == "ExpressionShell"
	var eye := kind.begins_with("Iris")
	var lash := kind.begins_with("L •") or kind.begins_with("R •")
	var brow := kind.ends_with("brow")
	var mouth := kind.begins_with("Smile ink") or kind.begins_with("Mouth") or kind.begins_with("Bounce")
	if not (outline or eye or lash or mouth or kind.begins_with("Sclera")): return pts
	var smile_blink := shape.begins_with("SmileBlink")
	var blink := shape.begins_with("Blink")
	var key_left := shape.ends_with("L")
	for i in pts.size():
		var p := pts[i]*1000.
		if p.z<35. or p.y>1510.: continue
		var x := absf(p.x)
		var side := signf(p.x)
		var y := p.y
		var front := smoothstep(43.,89.,p.z)
		if outline or mouth:
			# Round the jaw without widening the neck or moving the nose.
			var cheek := smoothstep(1360.,1382.,y)*(1.-smoothstep(1395.,1418.,y))*smoothstep(21.,44.,x)
			p.x += side*2.2*cheek*front
			p.y += 2.05*(1.-smoothstep(1361.,1377.,y))*front
			var lip := (1.-smoothstep(17.,31.,x))*smoothstep(1374.,1383.,y)*(1.-smoothstep(1393.,1404.,y))*front
			p.x -= p.x*.171*lip
			p.y += lip*(1.48-1.74*smoothstep(0.,19.,x))
			if shape == "Smile": p.y += lip*1.24*smoothstep(1.,16.,x)
		if brow:
			p.y -= 3.7+.098*(x-42.)+1.55*(1.-pow((x-42.)/25.,2.))
		elif not mouth and kind != "JawInk":
			var field := smoothstep(7.,21.,x)*(1.-smoothstep(66.,83.,x))*front
			field *= smoothstep(1400.,1419.,y)*(1.-smoothstep(1456.,1475.,y))
			if eye or lash or kind.begins_with("Sclera"): field = 1.
			var d := x-42.
			p.x -= field*side*(.045*d+.50+1.95*smoothstep(62.,70.,x))
			p.y += field*(-.116*d-.78-.60*smoothstep(52.,65.,x))
			if kind.begins_with("Sclera"): p.z -= 1.36
			if eye:
				p.x += side*(.096*(x-41.7)-.59)
				p.z -= .16
				p.y += (y-1435.5)*.036+.11
			# The center of the lash line lifts in the smile. The ordinary
			# blink retains a flatter contour, and both lips of the rim meet.
			if (blink or smile_blink) and (p.x<0.)==key_left:
				var cap := maxf(0.,1.-pow((x-42.8)/22.,2.))
				p.y += field*cap*(6.38 if smile_blink else -.54)
		pts[i] = p*.001
	return pts

# SmileBlink is the residual of a smiling eye after the ordinary Blink
# and Smile contributions. Transform the complete pose, then solve back
# to the residual. A non-linear remap of the residual alone can tear a lid.
static func _compose_lids(part: MeshInstance3D, mesh: ArrayMesh, frame: Transform3D, neutral: Array, shapes: Array[Array]) -> void:
	var idx := {}
	for i in shapes.size(): idx[String(mesh.get_blend_shape_name(i)).replace(".","")] = i
	if not idx.has("SmileBlinkL") and not idx.has("SmileBlinkR"): return
	const V := Mesh.ARRAY_VERTEX
	var src := part.mesh.surface_get_blend_shape_arrays(0)
	var basis: PackedVector3Array = frame*PackedVector3Array(part.mesh.surface_get_arrays(0)[V])
	var smiling: PackedVector3Array = frame*PackedVector3Array(src[idx.Smile][V])
	var full := smiling.duplicate()
	var rest: PackedVector3Array = neutral[V]
	var lifted: PackedVector3Array = shapes[idx.Smile][V]
	for side: String in ["L","R"]:
		if not idx.has("SmileBlink"+side): continue
		var shut: int = idx["Blink"+side]
		var key: int = idx["SmileBlink"+side]
		var blink: PackedVector3Array = frame*PackedVector3Array(src[shut][V])
		var residual: PackedVector3Array = frame*PackedVector3Array(src[key][V])
		var posed := smiling.duplicate()
		for i in posed.size():
			posed[i] += (blink[i]-basis[i])+(residual[i]-basis[i])
			full[i] += posed[i]-smiling[i]
		var target := _soft_profile(part.name,"SmileBlink"+side,posed)
		var result: PackedVector3Array = shapes[key][V]
		var closed: PackedVector3Array = shapes[shut][V]
		for i in posed.size():
			if posed[i].y<1.400 or (posed[i].x<0.)!=(side=="L"): continue
			# Add the ordinary blink's slight central dip only once.
			var cap := maxf(0.,1.-pow((absf(posed[i].x*1000.)-42.8)/22.,2.))
			var w := smoothstep(.043,.089,posed[i].z)*smoothstep(1.400,1.419,posed[i].y)*(1.-smoothstep(1.456,1.475,posed[i].y))
			var desired := target[i]-Vector3.UP*.00054*cap*w
			result[i] = rest[i]+(desired-lifted[i])-(closed[i]-rest[i])
		shapes[key][V] = result
	if idx.has("JoyLids"):
		var key: int = idx.JoyLids
		var joy: PackedVector3Array = frame*PackedVector3Array(src[key][V])
		for i in joy.size(): joy[i] = full[i]+(joy[i]-basis[i])
		var result: PackedVector3Array = shapes[key][V]
		var end := _soft_profile(part.name,"",joy)
		var begin := _soft_profile(part.name,"",full)
		for i in joy.size():
			if full[i].y>1.4: result[i] = rest[i]+(end[i]-begin[i])
		shapes[key][V] = result

