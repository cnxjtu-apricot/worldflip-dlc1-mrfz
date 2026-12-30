extends RefCounted
## Coordinates below are in metres from the stool. Keep the diary on the desk
## while solving contact targets for the spine, arms, wrists and fingers.
const PEN_WRIST := Vector3(-.125,.831,.296)
const PAGE_WRIST := Vector3(.125,.831,.296)
const Support := preload("res://home/desk_support.gd")
const PenRelease := preload("res://home/pen_release.gd")
const HIP := Vector3(0,.704,0)
const SHOULDER := Vector3(.126,.989,-.002)
const ELBOW := Vector3(.21,.831,.084)

var chest: Node3D
var study: Node3D
var head: Node3D
var hand: Node3D
var pen: MeshInstance3D
var page_parts: Array[MeshInstance3D] = []
var legs := preload("res://home/watchkeeper_lap.gd").new()
var ears: Array[Node3D] = []
var locks: Array[Node3D] = []
const Sleeve := preload("res://home/watchkeeper_sleeve.gd")
var sleeves: Array[Sleeve] = []
var facial: Array = []
var _head_joints: Array[Node3D] = []
var _greeting_pose: Array[Transform3D] = []
var _greeting_face := PackedFloat32Array()
const Trip := preload("res://home/window_excursion.gd")
var _window_head: Transform3D
var brace_time := -10.
var _out := 0.
var watching_nib := 0.
var slip := 0.
var cuffs := [Transform3D.IDENTITY,Transform3D.IDENTITY]
var _step := 0.
var _arch := 0.
var unwind := preload("res://home/unwind.gd").new()
var _sit := 0.
const Palm := preload("res://home/watchkeeper_hand.gd")
var palms: Array[Palm] = []
var nib_shapes: Array = []
var _shift := 0.
var anchors := [] # seat-space capsules shared by rendering and hit testing

func bind(figure: Node3D, paint: ShaderMaterial) -> void:
	chest = figure.find_child("Posture",true,false)
	head = figure.find_child("Head",true,false)
	hand = figure.find_child("WritingHand",true,false)
	pen = figure.find_child("Fountain*",true,false)
	legs.bind(figure)
	study = head.get_parent_node_3d()
	for joint: Node3D in figure.find_children("*","Node3D",true,false):
		# Pinna.L.Fur and Pinna.L.Shell are static children of the pivot.
		# Applying an additive rotation to either mesh would accumulate per frame.
		if joint is MeshInstance3D: continue
		if joint.name.begins_with("Pinna"): ears.append(joint)
		if joint.name.begins_with("SideLock"): locks.append(joint)
		if joint == head or joint == head.get_parent() or head.is_ancestor_of(joint):
			_head_joints.append(joint)
	_greeting_pose.resize(_head_joints.size())
	for i in 2:
		var sleeve := Sleeve.new()
		sleeve.fit(i,paint,hand.get_parent())
		sleeves.append(sleeve)
		palms.append(Palm.new())
	for part: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		var label := String(part.name)
		if label.begins_with("Pen hand") or label.begins_with("Book hand"):
			palms[0 if label.begins_with("Pen hand") else 1].originals.append(part)
		elif label.begins_with("Coat L • Wrist"):
			page_parts.append(part)
		elif label.begins_with("Coat ") and not label.contains("Wrist"):
			sleeves[0 if label.begins_with("Coat R") else 1].original.append(part)
			part.hide()
		for i in part.get_blend_shape_count():
			var key := String(part.mesh.get_blend_shape_name(i)).replace(".","").replace("_","")
			if head.is_ancestor_of(part):
				facial.append([part,i,key])
			elif key.begins_with("Nib"):
				nib_shapes.append([part,i,0. if key=="NibZ" else .5])

	_greeting_face.resize(facial.size())
	for i in 2: palms[i].fit(i,paint,hand.get_parent())

func reset() -> void:
	for palm in palms: palm.enable(false)
	pen.transform = Transform3D.IDENTITY
	for part in page_parts: part.transform = Transform3D.IDENTITY
	hand.basis = Basis.IDENTITY
	chest.transform = Transform3D(Basis.IDENTITY,Vector3(0,.907,0))
	legs.pose(0.)
	for cloth in sleeves: cloth.enable(false)

# The look reaches its target before the chin does. A small closed-lip
# smile remains readable without scaling the eyes or changing the jawline.
func writing_greeting(player: AnimationPlayer, phase: float, blink: float, gaze: float) -> void:
	player.seek(0., true)
	expression(blink,gaze,0.,0.,0.)
	var t := clampf(phase,0.,1.)
	var look := smoothstep(.022,.143,t)*(1.-smoothstep(.746,.915,t))
	var lift := smoothstep(.053,.272,t)*(1.-smoothstep(.735,.994,t))
	var smile := smoothstep(.155,.443,t)*(1.-smoothstep(.588,.89,t))
	var softness := smoothstep(.196,.485,t)*(1.-smoothstep(.56,.755,t))
	var nod := smoothstep(.398,.54,t)*(1.-smoothstep(.54,.732,t))
	var shut := smoothstep(.422,.461,t)*(1.-smoothstep(.511,.568,t))
	var near := smoothstep(.052,.15,t)*(1.-smoothstep(.785,.974,t))
	var attentive := Basis.from_euler(Vector3(-.021+.032*nod,-.017-.023*smile,.018*smile))
	var rel := study.transform
	var target := rel.basis.inverse()*attentive
	head.basis = head.basis.slerp(target,lift)
	head.position = head.position.lerp(Vector3(-.003,.215,.037),lift)
	for item in facial:
		var part : MeshInstance3D = item[0]
		var key : String = item[2]
		var v := part.get_blend_shape_value(item[1])
		var side := 1. if key.ends_with("L") else -1.
		var amount := .571*smile
		var closed := maxf(blink,shut)+.022*softness*(1.-maxf(shut,blink))
		match key:
			"BlinkL","BlinkR": v = closed
			"Smile": v = lerpf(v,amount,near)
			"LiftL","LiftR": v *= 1.-closed
			"SmileBlinkL","SmileBlinkR": v = closed * amount * (.79+.21*closed)
			"JoyLids","Breath": v *= 1.-near
			"ReadL","ReadR": v = lerpf(v,.008+.022*softness,look)*(1.-closed)
			"CornerL": v = lerpf(v,.019*smile,near)
			"CornerR": v = lerpf(v,.006*smile,near)
			"GazeRight": v = lerpf(v,.034+.034*smile,look)
			"GazeLeft": v *= 1.-look
			"GazeDown": v = lerpf(v,.01*nod,look)
			"GazeUp": v = lerpf(v,.062+.037*nod,look)
			"GazeNear": v *= 1.-look
			"BrowL","BrowR": v=lerpf(v,.112-.067*smile+.02*side,look)
			_: continue
		part.set_blend_shape_value(item[1],v)

# Look up first, then soften the eyes and lift the corners of the mouth.
# The facial keys are independent of the neck, spine, pen and camera.
func expression(shut: float, gaze: float, attention: float, smile: float, outside: float, seat_glance := 0.) -> void:
	# Lead the head to the pull bar, then look through the window as
	# the elbow releases. The same marks work when stowing the leaf.
	var glance := smoothstep(.0,.092,outside)*(1.-smoothstep(.394,.58,outside))
	glance = maxf(glance,seat_glance)
	var eye := lerpf(lerpf(gaze,.52+.38*gaze,outside),-.18,glance)
	eye = lerpf(eye,-.80,seat_glance)
	eye = lerpf(eye,-.12-.74*outside,attention)
	for item in facial:
		var part: MeshInstance3D = item[0]
		var value := part.get_blend_shape_value(item[1])
		match item[2]:
			"BlinkL","BlinkR": value = maxf(value,shut)
			"ReadL","ReadR": value *= .73*(1.-shut)*(1.-attention)*(1.-outside)
			"GazeLeft": value = maxf(0.,-eye)
			"GazeRight": value = maxf(0.,eye)
			"GazeNear": value *= (1.-attention)*(1.-outside)
			"GazeUp": value = lerpf(lerpf(value,.32,outside)*(1.-glance),.31-.15*outside,attention)
			"GazeDown": value = lerpf(value*(1.-outside),.51,glance)*(1.-attention)
			"LiftL","LiftR": value = lerpf(value,.23,attention)
			"Smile": value = lerpf(.25*value,.51,smile)
			"CornerL": value = lerpf(.22*value,.018,smile)
			"CornerR": value = lerpf(.22*value,.013,smile)
			"JoyLids": value = 0.
			"SmileBlinkL","SmileBlinkR": value = maxf(value*.25,smile*shut*.51)
			_: continue
		part.set_blend_shape_value(item[1],value)

func pose_body(up: float, stretch: float, rest: float, trip: Trip, breath: float, sway: float, rising: float, page: float) -> Transform3D:
	# Shift weight between feet as she watches the passing islands.
	_out = trip.support
	_sit = trip.sit
	legs.gait = trip
	_step = trip.step_arm
	_shift = up*(1.-stretch)*(1.-trip.walk)*(.64*sway+.21*breath)
	# The chest goes over the hands before the hips start rising.
	var press := smoothstep(-.32,.12,brace_time)*(1.-smoothstep(.34,1.16,brace_time))
	_arch = unwind.arch
	var prep:=unwind.gather
	var last:=unwind.side_reach
	var outbreath:=unwind.soften
	var extension := .054*unwind.inhale+.401*_arch-.097*prep-.085*outbreath
	var pitch := .471*rest+.104*press+.043*rising-extension+.021*up
	var lean := Basis.from_euler(Vector3(pitch,.135*up+.052*rest+.152*_arch-.074*prep-.048*last,-.156*rest+.011*sway+.045*unwind.inhale+.136*last-.034*prep-.049*outbreath+.046*_shift))
	var shift := Vector3(.050*rest+.006*sway-.015*_shift,.271*up-.063*rest+.0035*breath,-.034*up-.034*rest)
	shift += Vector3(.006,-.006*(1.-up),.012)*press
	# A small reach of the free shoulder carries the fingers past the
	# binding. The cheek and weight-bearing forearm stay on their marks.
	var across := smoothstep(.18,.61,page)*(1.-smoothstep(.73,.982,page))
	lean = lean*Basis(Vector3.UP,.073*across)
	shift += Vector3(.009,0.,.010)*across
	var rib_motion := trip.actor.chest
	var ripple := trip.actor.lean
	var counter := trip.actor.aim.y*(1.-trip.support)
	var brace := smoothstep(.18,.72,brace_time)*(1.-smoothstep(.78,1.63,brace_time))
	var rest_hand := smoothstep(.51,.94,brace_time)*(1.-smoothstep(1.02,1.61,brace_time))
	lean *= Basis.from_euler(Vector3(.118*brace,-.078*rest_hand,-.046*rest_hand))
	shift += Vector3(.009*rest_hand,-.008*brace,.011*brace)
	lean *= Basis.from_euler(Vector3(.012*trip.walk+.041*trip.drive+rib_motion.y,rib_motion.x+.23*counter,rib_motion.z+.53*trip.shoulder_roll+trip.bank))
	shift += Vector3(.0035*counter,.005*trip.actor.hips.z,ripple.z)
	lean = lean.slerp(Basis.from_euler(Vector3(.158+.009*breath,.021*sway,.013*sway)),trip.sit)
	# Pivot over the planted far palm. Drop the near shoulder and
	# turn toward the seat before the thumb hooks under its pull.
	var haul := trip.seat.lean
	lean *= Basis.from_euler(Vector3(-.039,-.345,.27)*haul)
	shift += Vector3(-.060,-.038,-.020)*haul
	shift.x -= .016*watching_nib
	lean *= Basis.from_euler(Vector3(.016,-.077,.033)*watching_nib)
	var spine := unwind.thorax(Transform3D(lean,HIP+shift-lean*HIP),breath)
	chest.transform = spine*Transform3D(Basis.IDENTITY,Vector3(0,.907,0))
	legs.pose(up)
	# Never accumulate the residual twist when the standing pose is cached.
	var pelvic := trip.actor.hips
	legs.waist.basis = Basis.from_euler(Vector3(pelvic.y,.135*up+pelvic.x,pelvic.z))
	# Keep the original approved smile and jaw shape. A resting cheek turns
	# towards the sleeve, then the neck straightens before eye contact.
	head.rotation.x += .012*breath-.019*stretch-.029*_arch+.045*_shift
	head.rotation.z += .014*sway
	var dip := smoothstep(.11,.29,head.rotation.x)*(1.-rest)*(1.-_out)*(1.-up)
	head.position += Vector3(0.,.005,-.012)*dip+Vector3(0.,-.007,.004)*_arch
	head.rotation.y -= .134*watching_nib
	head.rotation.y += -.14*up+.035*sway-.115*stretch+.088*_shift+.62*trip.look_lead
	# Follow a target before the first step, then let the torso pass under
	# the head. Window support and the cheek-on-arm constraint own their ends.
	var motion := trip.actor
	var active := smoothstep(.18,.95,up)*(1.-smoothstep(.015,.67,_out))*(1.-rest)
	if active > 0.:
		var lead := motion.aim
		var direction := 1. if motion.back else -1.
		var lower_gaze := .122*rising+.045*smoothstep(2.22,3.23,motion.t)*motion.weight
		var look_at_desk := .19*motion.anticipation if not motion.back else 0.
		var carry := .111*prep+.041*unwind.inhale-.026*_arch+.051*outbreath
		var gaze_pose := Basis.from_euler(Vector3(
				.017+lower_gaze+lead.x+carry-.015*breath,
				-.058+lead.y+look_at_desk-.114*unwind.inhale-.064*last+.043*sway*(1.-motion.weight),
				-.013+.64*lead.z-.38*lean.get_euler().z+.037*last-.062*prep))
		head.basis=head.basis.slerp(gaze_pose,active)
		# Move the head with the neck around a point inside the shoulders,
		# not about the centre of the skull. Preserve the sculpted jawline.
		var lift := Basis.IDENTITY.slerp(head.basis,.48)
		var forward := .003+.004*rising-.005*stretch
		var start := Vector3(0,.158,.007+.008*motion.weight)
		var reach := Vector3(.002*direction*motion.weight,.055-.003*rising-.003*stretch,.004+.007*motion.weight+forward)
		var centre := start+lift*reach+Vector3(.006*lead.y,.0012*breath,0.)
		head.position=head.position.lerp(centre,active)
	# Return to the taller seated posture at the end of the aisle.
	var jaw_clearance:=smoothstep(.67,.94,trip.distance)*(1.-trip.sit)
	head.position.y+=.012*jaw_clearance
	if _out > 0.:
		var frame := chest.get_parent_node_3d().global_transform.affine_inverse()*head.get_parent_node_3d().global_transform
		# The spine already carries the entire descent onto the stool.
		# Set the pivot in collar space, then let the palms follow the jaw.
		var look := Basis.from_euler(Vector3(-.072+.018*breath,-.12+.035*sway,-.053+.015*sway))
		head.position = head.position.lerp(Vector3(.0,.216,.041),trip.sit)
		head.basis = head.basis.slerp(frame.basis.inverse()*look,smoothstep(.04,.94,_out))
		var nod := smoothstep(.014,.17,_out)*(1.-smoothstep(.414,.612,_out))
		# The neck extends forward over the stiff collar before she dips her chin.
		head.position += Vector3(0.,.005,.009)*nod
		head.basis *= Basis.from_euler(Vector3(.174,-.086,.024)*nod)
		# Lift the jaw clear of the upright collar before turning toward the tray.
		head.position.y+=.006*smoothstep(.0,.058,_out)*(1.-smoothstep(.55,.95,_out))
		var watch := Basis.from_euler(Vector3(.371,-.758,.106))
		head.basis = head.basis.slerp(frame.basis.inverse()*watch,trip.seat.glance)
		head.position += Vector3(0.,.009,.006)*trip.seat.glance
		_window_head = frame*head.transform
	if rest > 0.:
		# The cheek, rather than the chin, bears weight. Align the actual
		# cheek point of ExpressionShell to the compressed left sleeve.
		var body_frame := chest.get_parent_node_3d().global_transform
		var neck_frame := body_frame.affine_inverse()*head.get_parent_node_3d().global_transform
		var pose := neck_frame*head.transform
		var cheek := Vector3(.051,-.003,.064)
		var target := Basis.from_euler(Vector3(.276+.016*breath,-.183+.036*sway,-.98+.018*breath))
		var anchor := Vector3(.126+.002*sway,.8871-.00028*breath,.267)
		var target_root := anchor-target*cheek
		pose.basis = pose.basis.orthonormalized().slerp(target,rest)
		pose.origin = pose.origin.lerp(target_root,smoothstep(.46,1.,rest))
		head.transform = neck_frame.affine_inverse()*pose
	# Keep the gaze steadier than the weight-bearing shoulder. Follow the
	# footfall by a fraction of a step, with a different lag on each ear.
	var beat := absf(trip.stride)
	var trailing := sin(beat-.48)*trip.walk
	head.rotation.z -= .64*trip.shoulder_roll
	# Soften footfalls in the neck and hair on the short indoor steps.
	var pace := absf(_step)+absf(trip.shoulder_roll)*24.
	var follow_step := trip.walk*clampf(.16+pace,.16,.72)
	head.rotation.x += .005*follow_step*sin(2.*beat-.8)-.010*trip.walk
	for ear in ears:
		var side := signf(ear.position.x)
		ear.rotation.z += .012*trailing-.041*trip.look_lead+.125*motion.lag
		ear.rotation.x += .018*follow_step*sin(2.*beat-.96+.23*side)+.087*_arch-.090*unwind.release
		ear.rotation.z += .038*sway+.032*unwind.inhale*signf(ear.position.x)+.023*last
		ear.rotation.x += .032*breath+(.345 if ear.position.x>0. else .23)*rest
		ear.rotation.y -= (.624 if ear.position.x>0. else .17)*rest
		ear.rotation.z += (.549 if ear.position.x>0. else .022)*rest
	for lock in locks:
		var tucked := lock.position.x > 0.
		lock.rotation.x += (.61 if tucked else -.16)*rest+.031*sway
		lock.rotation.z += (.43 if tucked else .167)*rest+signf(lock.position.x)*.28*trip.sit
		lock.rotation.x += .29*trip.sit
		lock.rotation.z += .014*trailing-.048*trip.look_lead+.18*motion.lag
		lock.rotation.x += .020*follow_step*sin(2.*beat-1.15)+.291*_arch-.08*outbreath
	# Carry the cheek towards the book on the thorax. The contact pose
	# has already placed the skull correctly, so keep that world pose
	# while bringing the shoulders up to the fixed-length neck.
	var thorax:=chest.transform*study.transform
	var cranium:=thorax*head.transform
	var to_head:=cranium.origin-thorax*Vector3(0,.158,.018)
	var extra:=to_head.length()-.0598-.012*jaw_clearance
	var support_mix:=smoothstep(.003,.009,extra)
	if support_mix>0.:
		var carriage:=to_head.normalized()*extra*support_mix*.84
		spine.origin+=carriage
		chest.position+=carriage
		head.transform=(chest.transform*study.transform).affine_inverse()*cranium
	anchors.clear()
	anchors.append([spine*Vector3(0,.79,0),spine*Vector3(0,.97,.024),.157])
	return spine

func _sleeve(spine: Transform3D, index: int, shoulder: Vector3, guide: Vector3, palm: Transform3D, lift: float, resting: float) -> void:
	var side := -1. if index == 0 else 1.
	var end := PAGE_WRIST*Vector3(side,1,1)
	# Calculate the circle of reachable elbows for a given hand target.
	# Offset the socket slightly at full extension, keep a continuous pole
	# through shoulder-height reaches and never displace a planted hand.
	var socket:=shoulder
	var direction := palm.origin-shoulder
	var distance := maxf(.0001,direction.length())
	var axis := direction/distance
	var reach := maxf(0.,distance-.410)
	shoulder += axis*minf(.048,reach*.84)
	distance = (palm.origin-shoulder).length()
	var length_a := .209
	var length_b := .215
	var along := .5*distance+(length_a*length_a-length_b*length_b)/maxf(.002,2.*distance)
	var radius := sqrt(maxf(.00015,length_a*length_a-along*along))
	var center := shoulder+axis*along
	var pole := (guide-center).slide(axis)
	var base := Vector3(.115*side,-.133,-.068)
	var outside := Vector3(.148*side,-.041,-.042)
	var passage := legs.gait.walk*(1.-smoothstep(0.,.24,_out))
	var back := spine.basis*Vector3(.054*side,-.131,-.111)
	var preference := base.lerp(outside,_out).lerp(back,.91*passage)
	var bias := preference.slide(axis)
	var authored := pole.length()
	var weight := smoothstep(.045,.145,authored)
	# Condition the pole in front of the shelf. Avoid a singularity when
	# the forearm folds against the upper arm.
	var filtered := pole*weight+bias*(1.18-.94*weight)
	if filtered.length()<.002: filtered=Vector3(side,0.,-.2).slide(axis)
	var bend := filtered.normalized()
	var elbow := center+bend*radius
	var contact := smoothstep(.095,.18,elbow.z)*(1.-smoothstep(.12,.52,_out))
	var level := .837
	if elbow.y < level and contact>.0:
		var vertical := Vector3.UP.slide(axis)
		if vertical.length()>.025:
			var cap := clampf((level-center.y)/(radius*vertical.length()),-1.,1.)
			var cross := axis.cross(vertical).normalized()
			if cross.x*side<0.:cross = -cross
			var alternate := vertical.normalized()*cap+cross*sqrt(maxf(0.,1.-cap*cap))
			elbow = center+bend.lerp(alternate,contact).normalized()*radius
	# An elbow on the same IK circle can bring the wrist closer to neutral.
	# Respect contacts first. Prefer an outside pole and let a relaxed
	# hand yield the remaining angle when it is not holding anything.
	var skin_hand := palms[index]
	var aim := palm.basis*skin_hand._twist*Vector3(-.393545*side,.031109,.918779)
	var neutral := (-aim).slide(axis)
	var near := smoothstep(.14,.52,neutral.length())
	var wants := clampf((palm.origin-elbow).normalized().angle_to(aim),0.,PI)
	var align := smoothstep(.15,.88,wants)*near*(1.-resting)*.72
	var match_dir := neutral.normalized()
	align *= smoothstep(-.79,.13,bend.dot(match_dir))*(1.-.81*passage)
	var joint := center+bend.lerp(match_dir,align).normalized()*radius
	var floor_y := lerpf(.832,.948-.126*_sit,_out)
	var at_desk := (1.-smoothstep(.13,.63,_out))*smoothstep(.071,.16,elbow.z)
	var blocked := smoothstep(.0,.032,floor_y-joint.y)*at_desk
	elbow = center+(joint-center).lerp(elbow-center,blocked).normalized()*radius
	var support := resting*(.24 if index==1 else .10)
	elbow = elbow.lerp(guide, support)
	elbow.y=lerpf(elbow.y,guide.y,.91*resting)
	# Use the same elbow and socket as the field when not reaching.
	shoulder=shoulder.lerp(socket,freedom[index])
	elbow=elbow.lerp(guide,freedom[index])
	# During free flight the fingers trail the forearm instead of swinging
	# through an almost right angle before and after the grips.
	var fore := (palm.origin-elbow).normalized()
	var arc := aim.angle_to(fore)
	var busy := maxf(skin_hand.get_blend_shape_value(Palm.CURL),skin_hand.get_blend_shape_value(Palm.PRESS))
	var relax := skin_hand.get_blend_shape_value(0)+skin_hand.get_blend_shape_value(1)
	var free := smoothstep(.16,.95,relax)*(1.-busy)
	var lead := maxf(legs.gait.walk,smoothstep(.86,1.09,palm.origin.y))
	lead = maxf(lead,smoothstep(.02,.26,_out)*(1.-smoothstep(.76,.964,_out)))
	free *= lead*(1.-resting)*(1.-smoothstep(.0,.05,_out))
	var bend_limit := lerpf(.40,.27,legs.gait.walk)-.148*unwind.opening
	var ease := clampf((arc-bend_limit)/maxf(.01,arc),0.,1.)*free
	palm.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(aim,fore),ease))*palm.basis
	# The ribbed cuff sits on the forearm, independent of the palm bone.
	# Align the cuff along the last radius/ulna segment. Palm flexion
	# stays in the wrist; roll is passed down the sleeve sections.
	var sleeve := palm
	var tangent := palm.basis*Vector3(-side*.47125047,-.13034588,.87231471)
	var fraction := lerpf(.64,.90,smoothstep(.27,.78,arc))
	sleeve.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(tangent.normalized(),fore),fraction))*palm.basis
	# Use the wrist's actual roll instead of turning the sleeve with the
	# nib when grip and palm controls separate.
	if index==0:
		var trunk := palm.basis*skin_hand._twist*Basis(Vector3(Palm.ROLL).normalized(),-PI*.5*(1.-skin_hand.get_blend_shape_value(0)-skin_hand.get_blend_shape_value(1)))
		var roll_axis := (sleeve.basis*Vector3(.47125047,-.13034588,.87231471)).normalized()
		var ta := sleeve.basis.x.slide(roll_axis).normalized()
		var tb := trunk.x.slide(roll_axis).normalized()
		var turn := ta.signed_angle_to(tb,roll_axis)
		sleeve.basis = Basis(roll_axis,.62*turn*(1.-busy)*(1.-resting))*sleeve.basis
	# The hand can pronate inside the knitted cuff. Let the twill
	# rotate only part of the way with it to avoid winding a full turn.
	if unwind.opening>0.:
		var axis_sleeve:Vector3=sleeve.basis*Vector3(-side*.47125047,-.13034588,.87231471).normalized()
		sleeve.basis=Basis(axis_sleeve,side*1.81*unwind.opening)*sleeve.basis
	# The rolled cuff slides up the wrist on the support side,
	# keeping the pads on the ledge until the hand actually leaves.
	if index==1:
		sleeve.origin.y+=.0095*smoothstep(.635,.76,_out)*(1.-smoothstep(.835,.916,_out))
	cuffs[index]=sleeve

	sleeves[index].cloth.set_shader_parameter("ledge",_sit)
	sleeves[index].cloth.set_shader_parameter("at_window",smoothstep(.03,.23,_out))
	sleeves[index].dress(shoulder,elbow,sleeve,lift,resting if index==1 else 0.,spine)
	var wrist := Transform3D(sleeve.basis,sleeve.origin-sleeve.basis*end)
	if index==0: hand.transform = palm
	else:
		for part in page_parts: part.transform = wrist
	anchors.append([shoulder,elbow,.055])
	anchors.append([elbow,palm.origin,.055])
	anchors.append([palm.origin,palms[index].place(palm),.038])

func _reach(spine: Transform3D, index: int, grip: Transform3D, up: float, stretch: float, rest: float, sweep: float, travel: Transform3D) -> void:
	var side := -1. if index==0 else 1.
	var mirror := Vector3(side,1,1)
	var motion:=legs.gait.actor
	var scapula:=motion.arms[3*index]
	var push:=smoothstep(-.09,.19,brace_time)*(1.-smoothstep(.46,1.09,brace_time))
	var shrug:=smoothstep(.28,.86,stretch)
	scapula += Vector3(-.005*side*shrug,.010*shrug+.006*push+.007*side*unwind.side_reach-.009*unwind.soften,.011*push-.013*_arch+.021*unwind.gather)
	var ease_shoulder:=smoothstep(.03,.86,up)*(1.-.65*stretch)*(1.-_out)
	var start := spine*(SHOULDER*mirror+scapula+Vector3(.003*side,-.017,.001)*ease_shoulder)
	var elbow := ELBOW*mirror
	elbow.x += .55*(grip.origin.x-side*.125)
	elbow.z += .33*(grip.origin.z-.296)+sweep*.081
	elbow.y += .41*(grip.origin.y-.831)
	if index==1:
		elbow = elbow.lerp(Vector3(.251,.840,.247),rest)
	else:
		elbow = elbow.lerp(Vector3(-.195,.836,.19),rest)
		start += Vector3(.014,-.007,.002)*rest
	# Clear the book before tucking the hands next to the coat. During the
	# stretch the elbows lead outwards before the wrists reach above the ears.
	var stand_wrist := Vector3(.24*side-.006*_shift,.882+.002*side+.010*_shift*side,.068-side*(.021+.005*_shift))
	# The brass pull on the writing side projects past the pocket seam.
	if index == 0: stand_wrist.x -= .011
	# Shoulder, elbow and wrist pass their extreme at different times.
	# Work in the moving shoulder frame to preserve arm length in a turn.
	var swing := _step*side
	var hand_motion := motion.curve(3*index+5,.16)
	var arm_motion := motion.curve(3*index+4,.048)
	var free := motion.weight*(1.-_out)
	var trailing := cos(PI*(motion.phase-.188))*side
	var stride_size := smoothstep(.04,.97,legs.gait.drive)
	var ease_in := 1.-smoothstep(5.14,6.96,motion.phase)
	var arc_size := (.12+.88*stride_size)*(.21+.79*ease_in)
	var advance := (.77*hand_motion.z+.036*swing+.022*trailing)*arc_size
	var outboard := side*legs.gait.turn_rate
	var width := .104+.016*absf(advance*7.)+.016*maxf(0.,-outboard)
	var delta := Vector3(side*width+.34*hand_motion.x,-.391+.19*hand_motion.y,.038+advance)
	var radius := .405-.017*smoothstep(.044,.16,advance)+.002*trailing
	var target := start+spine.basis*(delta.normalized()*radius)
	# Soft clearance for the pocket, with room for an arm to cross in
	# front of the coat. Only the free swing uses this corridor.
	var edge := .232-(.020*smoothstep(.075,.177,target.z))
	var intrusion := edge-side*target.x
	target.x += side*.5*(intrusion+sqrt(intrusion*intrusion+.000064))
	stand_wrist = stand_wrist.lerp(target,free)
	var turn := (-.16*trailing*arc_size-.72*advance)*free
	var relaxed := Basis(Vector3.RIGHT,turn)*Basis(Vector3.UP,.56*side)*Basis(Vector3.RIGHT,1.42)*Basis(Vector3.UP,.55*side)

	var reach := sin(up*PI)
	grip.origin = grip.origin.lerp(stand_wrist,up)+Vector3(.014*side,.086,.016)*reach
	grip.basis = grip.basis.slerp(relaxed,up)
	elbow = elbow.lerp(Vector3(.185*side-.017*_shift,1.066+.014*_shift*side,.002-side*.023+.051*_step*side),up)+Vector3(.031*side,.005,-.018)*reach
	elbow=elbow.lerp(start+spine.basis*Vector3(.063*side,-.19,-.038+.024*swing)+arm_motion*.72,free)
	if unwind.t>.9 and unwind.t<4.19:
		var sweep_up := unwind.arms(side,start,grip,elbow)
		grip=sweep_up[0]
		elbow=sweep_up[1]
	if brace_time > -.5 and brace_time < 1.58:
		var brace := Support.apply(index,palms[index],grip,elbow,brace_time)
		grip = brace[0]
		elbow = brace[1]
		# Keep the supporting fingertips clear as they rotate off the edge.
		if index==1 and unwind.t>.9:
			var clear:=unwind.swell(.90,1.17,1.18,1.47,unwind.t)
			grip.origin.y+=.023*clear
			elbow.y+=.011*clear
	if _out > 0.:
		# Fingers follow the two sides of the jaw. The forearms pivot on
		# the sill, with the palms arriving just after the elbows.
		var spread := Basis(Vector3.BACK,.30*side)
		var p := _window_head*(spread*Vector3(.031*side,-.127,.088)+Vector3(.008*side,0,0))
		var direction := Vector3(.395*side,.867,-.252).normalized()
		var back := Vector3(.80*side,-.32,.51)
		var palm := _window_head.basis*spread*Basis.looking_at(direction,back,true)*Basis(Vector3.UP,.42*side)
		var reaching := smoothstep(.0,.50+.035*side,_out)
		var folding := smoothstep(.52+.006*side,.97,_out)
		var above_pad := .909-Trip.OFFSET.y*_sit
		var midway := Basis.from_euler(Vector3(-.09,.36*side,.04*side))
		grip.basis = grip.basis.slerp(midway,reaching).slerp(palm,folding)
		var shelf := Vector3(.124*side,above_pad+.046,.365)
		grip.origin = grip.origin.lerp(shelf,reaching)+Vector3(.009*side,.066,.008)*sin(PI*reaching)
		grip.origin = grip.origin.lerp(p,folding)+Vector3(.021*side,.008,.046)*sin(PI*folding)
		var pivot := smoothstep(.02,.76,_out)
		var slide := lerpf(.177,.238,smoothstep(.56,.95,_out))
		elbow = elbow.lerp(Vector3(.126*side,above_pad+.045,slide),pivot)
		elbow += Vector3(.021*side,.009,-.016)*sin(PI*pivot)
		const Pull := preload("res://home/window_pull.gd")
		if index == 0:
			var pull := Pull.lead(palms[index],grip,elbow,start,travel,_out)
			grip = pull[0]
			elbow = pull[1]
			if legs.gait.seat.grasp>0.:
				var tow := Pull.draw_stool(palms[index],grip,elbow,start,travel,legs.gait.seat)
				grip = tow[0]
				elbow = tow[1]
		else:
			# Keep the trailing hand above the leading edge of the leaf.
			grip.origin.z -= .045*smoothstep(.134,.429,_out)*(1.-smoothstep(.59,.778,_out))
			grip.origin.y += .109*smoothstep(.014,.161,_out)*(1.-smoothstep(.232,.595,_out))
			var pressure := Pull.brace(palms[index],grip,elbow,travel,_out)
			grip = pressure[0]
			elbow = pressure[1]
	# Once support transfers to the other hand, lift the palm
	# over the pad on its way to the cheek. Keep both ends planted.
	if index==1:
		var release_pad:=smoothstep(.828,.907,_out)*(1.-smoothstep(.907,.984,_out))
		grip.origin.y+=.009*release_pad
	# Match the free walk while the palm has no contact. Preserve
	# the reach and grip controls during the short stops at the furniture.
	var trip:=legs.gait
	var release_arm:=smoothstep(.22,1.,trip.walk)*(1.-smoothstep(.0,.22,_out))
	release_arm*=1.-smoothstep(.04,.53,trip.support)
	var energy:=trip.walk*(.26+.56*trip.drive)
	var arc_pose:=free_swing(index,spine,PI*(motion.phase+.065),energy,0.,0.,trip.turn_rate,motion.t,0.)
	start=start.lerp(arc_pose[0],release_arm)
	elbow=elbow.lerp(arc_pose[1],release_arm)
	grip=grip.interpolate_with(arc_pose[2],release_arm)
	var low:=1.-smoothstep(.77,.914,grip.origin.y)
	var beside:=1.-smoothstep(.072,.188,absf(grip.origin.z))
	var around:=low*beside*smoothstep(.02,.32,trip.walk)*(1.-smoothstep(0.,.03,_out))
	elbow.x+=side*.019*around
	grip.origin.x+=side*.022*around
	freedom[index]=release_arm
	# Keep the trailing fingertips clear of the desk on both turns. Test
	# the wrist in worktop space before solving the elbow and sleeve.
	if up > .84 and _out == 0.:
		var wrist := travel*grip.origin
		var corner := smoothstep(-.044,.139,wrist.z)*(1.-smoothstep(.416,.706,wrist.x))
		# Prepare the near hand before crossing the desk corner. Let it
		# lead the contact instead of falling and immediately rising again.
		if index==1 and motion.back:
			var arrive:=smoothstep(1.50,2.15,motion.t)*(1.-smoothstep(2.91,3.53,motion.t))*smoothstep(.84,1.,up)
			var prep:=smoothstep(2.27,3.31,motion.t)*arrive
			grip.origin.y+=arrive*.072
			grip.origin.z+=prep*.084
			grip.origin.x-=prep*.037
			grip.basis=grip.basis.slerp(Basis.from_euler(Vector3(.67,.24,-.04)),prep*.52)
			elbow.y+=arrive*.020
			wrist=travel*grip.origin
		# Ease out of the downswing before the pocket passes the corner.
		var lack := .936-wrist.y
		var margin := .5*(lack+sqrt(lack*lack+.00115*legs.gait.walk))
		var clearance := corner*smoothstep(.001,.391,absf(travel.basis.z.x))*smoothstep(.84,1.,up)*margin
		freedom[index]*=1.-smoothstep(.0,.068,clearance)
		grip.origin.y += clearance
		elbow.y += .43*clearance
	# Slide the shoulder socket forward and into the jacket when the
	# shoulder rises. The upper sleeve remains seated inside its armhole.
	var raised := smoothstep(-.180,.052,elbow.y-start.y)*(1.-rest*.66)
	start += spine.basis*Vector3(-side*.006,-.007,-.002)*raised
	var overhead := smoothstep(.034,.27,grip.origin.y-start.y)
	var forward := smoothstep(.26,.44,grip.origin.z-start.z)
	start += spine.basis*Vector3(.004*side*overhead,.034*overhead,.011*forward)
	_sleeve(spine,index,start,elbow,grip,raised,rest)

func arms(spine: Transform3D, book: Node3D, up: float, stretch: float, rest: float,
		trip: Trip, park: float, cover: float, handling: float, page: float, pen_lift: float) -> void:
	for item in nib_shapes:
		item[0].set_blend_shape_value(item[1],item[2])
	var nib: Vector3 = book.nib_offset()
	var lift := sin(park*PI)
	var right := Transform3D(Basis.IDENTITY,PEN_WRIST+nib)
	right.origin.y += .020*lift + .017*pen_lift
	right.basis = Basis.IDENTITY
	var motion := PenRelease.put_down(right,park)
	var phase := .5+sin(asin(clampf(2.*park-1.,-1.,1.))/3.)
	slip = 0.
	right = motion[0]
	var pen_pose: Transform3D = motion[1]
	var release: float = motion[2]
	var edge: Vector3 = book.cover_edge(.373)
	var left := Transform3D(Basis.IDENTITY,PAGE_WRIST)
	var grip_arc := smoothstep(0.,.6,cover)
	left.origin = left.origin.lerp(edge+Vector3(.038,.044,-.092)+Vector3(.056,.006,.031)*grip_arc,handling)
	left.origin.y += .068*sin(PI*handling)*grip_arc
	left.origin.y -= handling*(.0016+.0045*smoothstep(0.,.27,cover)+.005*exp(-pow((cover-.42)/.16,2.)))
	left.basis = Basis.from_euler(Vector3(.02,-.41*grip_arc,.13*sin(PI*cover))*handling)
	# The left forearm crosses the near edge, supporting the cheek above
	# the sleeve, with the free hand tracing the opposite page margin.
	left.origin = left.origin.lerp(Vector3(.036,.839,.255),rest)
	left.basis = left.basis.slerp(Basis(Vector3.UP,-1.061),rest)
	# Lift the fingertips over the page block before they reach the lower
	# strip of bare desk. The elbow and cheek stay planted at full rest.
	left.origin.y += .017*sin(PI*rest)
	left.origin.z -= .014*sin(PI*rest)
	right.origin = right.origin.lerp(Vector3(-.15,.835,.349),rest)
	right.basis = right.basis.slerp(Basis(Vector3.UP,.13),rest)
	var turn := smoothstep(.0,.15,page)*(1.-smoothstep(.78,.995,page))
	if turn > 0.:
		# Keep the elbow on the near side of the supporting arm. Once the
		# paper tips past vertical its own weight carries the far half down.
		var corner: Vector3 = book.page_edge(.483)
		var after := smoothstep(.50,.78,page)
		var corner_grip := corner+Vector3(-.079,.0315,-.105)
		corner_grip += Vector3(-.105,.054,.006)*after
		corner_grip.y += .0012*exp(-pow((page-.45)/.115,2.))
		right.origin = right.origin.lerp(corner_grip,turn)
		right.origin.y += .016*sin(turn*PI)
		right.basis = right.basis.slerp(Basis(Vector3.UP,.16*after),turn)
	var hand_up := 1. if trip.support>0. else up
	var open := .49*trip.support
	palms[0].shape(release,maxf(open,unwind.fingertips(-1.)),maxf(rest,turn))
	var settle := smoothstep(.81,1.,rest)
	palms[1].shape(maxf(settle,smoothstep(.01,.46,hand_up)),maxf(open,unwind.fingertips(1.)),1. if rest>0. else 0.)
	_reach(spine,0,right,hand_up,stretch,rest*(1.-turn),turn,trip.body)
	_reach(spine,1,left,hand_up,stretch,rest,handling,trip.body)
	pen.transform = hand.transform.affine_inverse()*trip.body.affine_inverse()*pen_pose if park>.0 else Transform3D.IDENTITY

var swing_axes:=[Vector3.DOWN,Vector3.DOWN]
var freedom:=[0.,0.]
func free_swing(i:int, spine:Transform3D, swing_phase:float, power:float, running:float, airborne:float, wind:float, clock:float, elevation:float)->Array:
	var side:=float(2*i-1)
	var beat:=cos(swing_phase-.13)*side*power
	var trail:=cos(swing_phase-.35)*side*power
	# Rest the arm socket below the inner clavicle. Let the blade glide
	# on the rib cage, with the hand trailing it during support exchange.
	var settle:=.017-.002*running-.007*airborne
	var breath:=.00085*sin(clock*1.71+.18*side)*(1.-power)
	var slide:=.00165*trail+breath
	var shoulder:=spine*Vector3(.129*side,.989-settle+slide,-.001+.011*beat)
	var hang:=-.072+.012*sin(clock*1.81+.71*side)*(1.-power)
	# Keep the upper arm close to the side. The hand trails the elbow
	# and flexes a little as it comes through the front of its arc.
	var upper:=hang-.161*running+beat*(.316+.197*running)
	var fore:=upper+.121+.694*running+.038*power+.069*trail
	var out:=.227+.018*absf(beat)+.05*maxf(0.,-wind*side)
	# Let the elbow pass the flaring side seam before the wrist
	# comes forwards. Fade with the stride rather than widening idle.
	var ease_out:=(.128+.013*running)*(1.-airborne)*(1.-smoothstep(.0,.079,elevation))
	out+=airborne*(.52+.16*side)+ease_out
	upper+=airborne*(.43*side-.15)
	fore+=airborne*(.33*side+.12)
	var aim:=Vector3(side*sin(out),-cos(upper)*cos(out),sin(upper)*cos(out))
	swing_axes[i]=aim
	var sweep:=.151-.216*running*maxf(trail,0.)+.024*running+.13*airborne
	sweep+=ease_out*lerpf(.30,.76,power)
	var next:=Vector3(side*sin(sweep),-cos(fore)*cos(sweep),sin(fore)*cos(sweep))
	# Rotate the arm in the scapular plane. Clavicle elevation and upward
	# rotation of the shoulder blade carry the socket as the arm goes up.
	var lead:=smoothstep(.0,.23,elevation)
	var blade:=smoothstep(.11,.94,elevation)
	var flex:=sin(PI*elevation)
	var reach_angle:=.238+2.60*elevation
	var turn:=.215+.055*flex
	var plane:=Vector3(cos(turn)*side,0.,sin(turn))
	var carrier:=Vector3(.129*side-.017*side*blade,.972+.057*blade,-.001+.009*flex+.008*blade)
	shoulder=shoulder.lerp(spine*carrier,lead)
	var left_axis:=plane*sin(reach_angle)-Vector3.UP*cos(reach_angle)
	var next_angle:=reach_angle-.070-.135*flex
	var lead_axis:=plane*sin(next_angle)-Vector3.UP*cos(next_angle)+Vector3.BACK*(.080+.221*flex)
	# Begin the arc at the current shoulder angle. Ease only the small
	# change of plane, not the whole travel already covered by the arm.
	var arc:=Basis((Vector3.DOWN.cross(plane)).normalized(),reach_angle-.238)
	aim=(arc*aim).slerp(left_axis,lead).normalized()
	next=(arc*next).slerp(lead_axis.normalized(),lead).normalized()
	var elbow:=shoulder+spine.basis*aim*.209
	var wrist:=elbow+spine.basis*next*.215
	var fingers:=Basis(Vector3.UP,.56*side)*Basis(Vector3.RIGHT,1.42)*Basis(Vector3.UP,.55*side)
	var palm:=palms[i]
	var rest:=fingers*palm._twist*Vector3(-.393545*side,.031109,.918779)
	var fore_dir:=(wrist-elbow).normalized()
	var soften:=Basis(Vector3.RIGHT,-.046-.05*trail)
	# Transport the palm around the lift arc; a single shortest-arc
	# rotation to a nearly overhead wrist can abruptly reverse the roll.
	var swing:=spine.basis*arc*spine.basis.inverse()
	var basis:=Basis(Quaternion((swing*rest).normalized(),fore_dir))*swing*fingers
	return [shoulder,elbow,Transform3D(soften*basis,wrist)]
