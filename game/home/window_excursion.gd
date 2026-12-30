extends RefCounted
## The writing stool is the origin. Follow the free aisle around the back
## corner of the worktop, turn at the window and sit on the high stool.
const OFFSET := Vector3(.915,.126,.835)
const YAW := .85
const TIME := 6.35
var seat := preload("res://home/seat_motion.gd").new()
var body := Transform3D.IDENTITY
var path_center := Vector3.ZERO
var route := Curve3D.new()
var actor := preload("res://home/passage.gd").new()
var walk := 0.
var stride := 0.
var sit := 0.
var support := 0.
var distance := 0.
var step_arm := 0.
var bank := 0.
var drive := 0.
var turn_rate := 0.
var shoulder_roll := 0.
var look_lead := 0.

# Two feet moving through eight half-steps. Each landing is in the cabin
# frame, independent of frame rate and of the previous animation sample.
const WALK_END := 3.34
const STEPS := 8
const PROFILE_SAMPLES := 180
var feet: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D.IDENTITY]

class Passage:
	var land: Array[Transform3D] = []
	var times := PackedFloat32Array()
	var balance := PackedVector3Array()

var _out: Passage
var _back: Passage
var swivel := 0.

func _init() -> void:
	route.bake_interval = .009
	route.add_point(Vector3.ZERO, Vector3.ZERO, Vector3(.17,0,-.047))
	route.add_point(Vector3(.57,0,-.016),Vector3(-.16,0,-.025),Vector3(.183,0,.029))
	route.add_point(Vector3(.91,0,.314),Vector3(-.023,0,-.17),Vector3(.027,0,.172))
	route.add_point(Vector3(.966,0,.853),Vector3(0,0,-.19))

	_out = _plan(false)
	_back = _plan(true)
	sample(0.,false)

# Horizontal travel is an integral of velocity with short cosine ramps.
# Rotation and travel have separate clocks so the leading foot can turn
# as the shoulders unwind, before a heel moves down the aisle.
func _progress(t: float) -> float:
	var u := clampf((t-.155)/3.03,0.,1.)
	var r := .207
	var span := 1.-r
	if u<r: return .5*(u-r/PI*sin(PI*u/r))/span
	if u>1.-r: return 1.-.5*(1.-u-r/PI*sin(PI*(1.-u)/r))/span
	return (u-.5*r)/span

func _centre(t: float, returning: bool) -> Transform3D:
	var path := route.sample_baked(route.get_baked_length()*_progress(t),true)
	# Ease the velocity *through* the change of support. The return pivot
	# takes the long branch of the angle, so interpolate unwrapped radians.
	var yaw := _heading(t,returning)
	return Transform3D(Basis(Vector3.UP,yaw),path)

static func _heading(t: float, back: bool) -> float:
	if back:
		return -1.535*smoothstep(.016,.962,t)-1.573*smoothstep(.815,2.208,t) \
			+(YAW-TAU+3.108)*smoothstep(1.995,WALK_END,t)
	return 1.733*smoothstep(0.,.942,t)-1.76*smoothstep(.831,2.32,t) \
			+(YAW+.027)*smoothstep(2.26,WALK_END,t)


# The first and last placements coincide with the upright boots. In
# between, each foot aims along the path at the middle of its support.
static func _plant(frame: Transform3D, left: bool, moving: bool) -> Transform3D:
	var side := 1. if left else -1.
	var base := Basis(Vector3.UP,.135)
	var ankle := base*Vector3(.069 if left else -.063,.100,.005-.013*side)
	ankle.z -= .034
	if moving:
		ankle += base*Vector3(-.017*side,0.,.011)
	return frame*Transform3D(base,ankle)

func _footprints(returning: bool, times: PackedFloat32Array) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var start := _centre(WALK_END if returning else 0.,returning)
	result.append(_plant(start,true,false))
	result.append(_plant(start,false,false))
	for i in STEPS:
		var middle := i < STEPS-2
		var t := lerpf(times[i+1],times[i+2],.533) if middle else WALK_END
		var frame := _centre(WALK_END-t if returning else t,returning)
		result.append(_plant(frame,i%2==0,middle))
	# Give the planted heel room during the two short pivot steps.
	for pair in [[1,2],[STEPS,STEPS-1]]:
		var spread := result[pair[1]].origin-result[pair[0]].origin
		if spread.length()<.162:
			result[pair[1]].origin += spread.normalized()*(.162-spread.length())
	if returning:
		# Plant the inside boot toward the aisle first. Its toe must
		# already be clear when the other foot passes the window stool.
		result[2] = Transform3D(Basis(Vector3.UP,2.536),Vector3(.829,.100,.764))
		# Shorten the last long step, placing the heel behind the near
		# foot. The previous radial separation pushed the ankle farther
		# from the hip just when the leg was taking the weight.
		var lead := result[STEPS-1]
		lead.origin = result[STEPS].origin+Vector3(-.055,0.,-.152)
		result[STEPS-1] = lead
	return result

# Longer steps and changes in direction take more time than a small
# adjustment next to either stool. The total journey stays unchanged.
func _plan(returning: bool) -> Passage:
	var plan := Passage.new()
	for i in STEPS+1: plan.times.append(WALK_END*i/STEPS)
	var guess := _footprints(returning,plan.times)
	for i in STEPS:
		var span := guess[i].origin.distance_to(guess[i+2].origin)
		var turn := guess[i].basis.z.angle_to(guess[i+2].basis.z)
		plan.times[i+1] = plan.times[i]+.246+.256*span+.055*turn
	for i in STEPS: plan.times[i] *= WALK_END/plan.times[STEPS]
	plan.times[STEPS] = WALK_END
	plan.land = _footprints(returning,plan.times)
	var samples := PackedVector3Array()
	for i in PROFILE_SAMPLES+1:
		var t := WALK_END*i/PROFILE_SAMPLES
		body = _centre(WALK_END-t if returning else t,returning)
		var beat := _phase(plan,t)
		_step(beat,plan.land)
		samples.append(_load(beat))
	# Integrate over a short neighbourhood in seconds, not an arbitrary
	# number of rendered frames. Keep the compression after heel strike.
	for i in samples.size():
		var total := Vector3.ZERO
		var weight := 0.
		for j in range(-9,10):
			var w := exp(-.064*j*j)
			total += samples[clampi(i+j,0,PROFILE_SAMPLES)]*w
			weight += w
		plan.balance.append(total/weight)

	return plan

# Continuous cadence across unequal steps. Match the phase at each
# heel strike and share the angular velocity across the support switch.
static func _phase(plan: Passage, t: float) -> float:
	var a := plan.times
	var i := clampi(a.bsearch(t,true)-1,0,STEPS-1)
	var duration := a[i+1]-a[i]
	var u := clampf((t-a[i])/duration,0.,1.)
	var start := 1. if i==0 else 2.*duration/(a[i+1]-a[i-1])
	var finish := 1. if i==STEPS-1 else 2.*duration/(a[i+2]-a[i])
	return i+u+u*(1.-u)*lerpf(start-1.,1.-finish,u)

func sample_stride(beat: float) -> void:
	var plan := _back if beat<0. else _out
	var phase := clampf(absf(beat)/PI,0.,STEPS)
	var i := mini(floori(phase),STEPS-1)
	var lo := plan.times[i]
	var hi := plan.times[i+1]
	for j in 17:
		var mid := .5*(lo+hi)
		if _phase(plan,mid)<phase: lo=mid
		else: hi=mid
	var t := .5*(lo+hi)
	sample(WALK_END-t if beat<0. else t,beat<0.)


# Find the loading leg in local space. The hips descend after contact,
# then ride up over the supporting foot. The moving foot is never used
# as a ground anchor. Long reaches still need a little extra compression.
func _load(beat: float) -> Vector3:
	var local := body.affine_inverse()
	var right := local*feet[0].origin
	var left := local*feet[1].origin
	var extent := 0.
	for i in 2:
		var p := left if i==1 else right
		var side := 1. if i==1 else -1.
		var hip := Vector3(.0694*side,.907,-.034-.0094*side)
		extent = maxf(extent,hip.distance_to(p)-.804)
	var load := .5+.5*cos(TAU*(beat-.123))
	var lateral := -.0145*sin(PI*(beat+.037))
	var drop := -.002+.0101*load+.91*maxf(0.,extent-.006*load)
	return Vector3(lateral,-minf(.032,drop),clampf((right.z-left.z-.026)*2.7,-1.,1.))

# The toe and the back edge are measured on the boot mesh. While loaded
# the pivot is stationary in cabin space, even on the stool-side turn.
static func _rock(foot: Transform3D, pitch: float) -> Transform3D:
	var pivot := Vector3(0.,-.0985,.168 if pitch>0. else -.058)
	var anchor := foot*pivot
	foot.basis *= Basis(Vector3.RIGHT,pitch)
	foot.origin = anchor-foot.basis*pivot
	return foot

static func _length(land: Array[Transform3D], i: int) -> float:
	return smoothstep(.014,.607,land[i].origin.distance_to(land[i+2].origin))

static func _heel(land: Array[Transform3D], i: int) -> float:
	if i<0 or i==STEPS-1: return 0.
	return -.035-.126*_length(land,i)

static func _toe(land: Array[Transform3D], i: int) -> float:
	if i==0 or i>=STEPS: return 0.
	return .042+.191*_length(land,i)

func _step(phase: float, land: Array[Transform3D]) -> void:
	var i := mini(floori(phase),STEPS-1)
	var moving := 1-i%2
	var u := phase-i
	var reach := _length(land,i)
	var push := _toe(land,i)
	var strike := _heel(land,i)
	var heel_in := _heel(land,i-1)*(1.-smoothstep(0.,.238,u))
	var toe_out := _toe(land,i+1)*smoothstep(.665,1.107,u)
	feet[1-moving] = _rock(land[i+1],heel_in+toe_out)
	# The rear toe finishes pushing *after* the new heel has touched.
	# Evaluate the same rolling contact on either side of the step boundary.
	if u<=.107:
		feet[moving] = _rock(land[i],push*smoothstep(.665,1.107,1.+u))
		return
	var v := (u-.107)/.893
	var a := _rock(land[i],push)
	var b := _rock(land[i+2],strike)
	# Zero endpoint velocity and acceleration at support exchange.
	var slide := v*v*v*(10.+v*(-15.+6.*v))
	var move := land[i].interpolate_with(land[i+2],slide)
	move.origin = a.origin.lerp(b.origin,slide)
	var crest := push+.015+.111*reach
	var pitch := lerpf(push,crest,smoothstep(0.,.243,v))
	pitch = lerpf(pitch,strike,smoothstep(.217,.908,v))
	# Slightly early heel lift, relaxed knee on the pass, toe up on contact.
	var arc := 16.*v*v*(1.-v)*(1.-v)
	move.origin.y += arc*(.006+.013*reach)*(1.66-1.24*v)
	var side := 1. if moving==1 else -1.
	var gap := body.basis.x.dot(move.origin-land[i+1].origin)*side
	var room := .149-gap
	# Do not tug a planted toe sideways as its partner starts to pass.
	var bow := arc
	move.origin += body.basis.x*side*(.004+.5*(room+sqrt(room*room+.00026)))*bow
	move.basis *= Basis(Vector3.RIGHT,pitch)
	# Keep the inside boot clear on the narrow turn. The toe can
	# cross the other shoe even if the ankle centres are well apart.
	var planted:=feet[1-moving]
	var pair:=Geometry3D.get_closest_points_between_segments(
		move*Vector3(0.,-.063,-.022),move*Vector3(0.,-.063,.124),
		planted*Vector3(0.,-.063,-.022),planted*Vector3(0.,-.063,.124))
	var away:Vector3=(pair[0]-pair[1]).slide(Vector3.UP)
	var room_left:=.111-away.length()
	var gain:=.5*(room_left+sqrt(room_left*room_left+.000064))
	move.origin+=away.normalized()*gain*smoothstep(.0,.18,arc)
	var low:=.0015+.0985*move.basis.y.y+maxf(-.168*move.basis.z.y,.058*move.basis.z.y)
	var deficit:=low-move.origin.y
	move.origin.y+=.5*(deficit+sqrt(deficit*deficit+.000003*arc))
	feet[moving] = move


func sample(time: float, returning: bool) -> void:
	var t := clampf(time,0.,TIME)
	distance = _progress(t)
	seat.sample(t,returning)
	swivel = seat.distance
	sit = seat.sit
	# Park the bracing palm on the window pad while the other hand
	# leaves the drawer, reaches behind her, and hauls the stool in.
	var reach_time := t
	if t<3.35:
		reach_time += .249*(1.-smoothstep(2.57,3.35,t))
	elif t>3.74:
		var after := t-3.74
		reach_time = 3.74+_release(after)
	support = smoothstep(2.83,4.90,reach_time)
	# The first returning pivot is the tightest. Let the inside boot
	# clear the cushion before speeding up on the straight. Keep all
	# hand and furniture contacts on the original clock.
	if returning:
		t += .078*smoothstep(.37,1.93,t)*(1.-smoothstep(1.93,WALK_END,t))
		distance = _progress(t)
	body = _centre(t,returning)
	body.origin = body.origin.lerp(OFFSET,sit)
	path_center = body.origin
	var clock := clampf(WALK_END-t if returning else t,0.,WALK_END)
	var plan := _back if returning else _out
	var phase := _phase(plan,clock)
	stride = (-PI if returning else PI)*phase
	walk = smoothstep(.0,.29,t)*(1.-smoothstep(3.03,WALK_END,t))
	step_arm = 0.
	bank = 0.
	drive = 0.
	turn_rate = 0.
	shoulder_roll = 0.
	look_lead = 0.
	# Crossings drive the clip; at either end let the gaze anticipate
	# the turn while the boot and the supporting hand are still planted.
	var before := WALK_END-time if returning else time
	var phase_centre := (_phase(plan,clampf(clock-.051,0.,WALK_END))+_phase(plan,clampf(clock+.051,0.,WALK_END)))*.5
	actor.set_phase(before,lerpf(phase,phase_centre,.82),returning,walk)
	_step(phase,plan.land)
	if walk <= 0.: return
	var sample_at := clock*PROFILE_SAMPLES/WALK_END
	var i := mini(floori(sample_at),PROFILE_SAMPLES-1)
	var curve := plan.balance
	var shift := curve[i].cubic_interpolate(curve[i+1],curve[maxi(0,i-1)],
		curve[mini(i+2,PROFILE_SAMPLES)],sample_at-i)*walk
	var beat := actor.phase
	var heading := _heading(t,returning)
	var dt := -.237 if returning else .237
	var ahead := _heading(t+dt,returning)-heading
	var behind := heading-_heading(t-dt,returning)
	var speed := clampf((_progress(t+dt)-_progress(t-dt))*(1.21/dt),0.,1.)
	drive = walk*speed
	turn_rate = walk*clampf((.58*ahead+.42*behind)/.59,-1.,1.)
	# Shoulder starts into the turn; weight over the inner foot, head more
	# stable. Anticipation and catch-up occur on opposite sides of the bend.
	look_lead = clampf(ahead,-.39,.39)*walk
	var catch_up := clampf(behind,-.40,.40)*walk
	bank = -turn_rate*(.021+.041*speed)+.034*(catch_up-look_lead)
	actor.aim.y += .41*look_lead-.18*catch_up
	actor.glance = clampf(actor.glance+.44*look_lead,-.59,.59)
	var swing := cos(PI*(beat-.114))
	var carry := walk*(.12+.88*speed)
	step_arm = (.56*swing+.13*shift.z)*carry
	shoulder_roll = -1.10*shift.x
	actor.chest.x = .72*actor.chest.x-.053*carry*cos(PI*(beat-.068))+.11*look_lead
	actor.hips.x = .74*actor.hips.x+.022*carry*cos(PI*beat)
	actor.hips.z = .81*actor.hips.z+.32*shift.x
	body.origin += body.basis.x*(shift.x+actor.lean.y)+Vector3.UP*(shift.y+.44*actor.lean.x)
	body.basis *= Basis(Vector3.UP,.014*shift.z)


# Continuous value and velocity through the release and the stool pull.
static func _release(t: float) -> float:
	var u := clampf(t/.23,0.,1.)
	var slow := .225*(u+u*u*(1.-u))+.024*smoothstep(.145,.93,t)
	var v := clampf((t-.89)/1.18,0.,1.)
	var slide := .385*pow(v,3.064935)
	var finish := maxf(0.,t-2.07)
	return slow+slide+finish
