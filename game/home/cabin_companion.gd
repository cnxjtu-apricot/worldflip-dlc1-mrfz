extends Node3D
## The Blender take supplies facial animation. Daily activities, their transitions
## and a single, player-initiated greeting have independent clocks.
const Rig := preload("res://home/watchkeeper_rig.gd")
const Journal := preload("res://home/field_journal.gd")
const Portrait := preload("res://home/companion_paint.gd")
const MODEL := preload("res://home/art/amiya.glb")
const PAINT := preload("res://home/watchkeeper.gdshader")
const CLIP := &"AtTheWindow"
const PERIOD := 8.0

enum Activity { WRITE, WINDOW, READ }
const Trip := preload("res://home/window_excursion.gd")
const RESPONSE := 2.22
const WRITE_RESPONSE := 3.32
var trip := Trip.new()
var figure: Node3D
var furniture: Node3D
var rig := Rig.new()
var body := preload("res://home/companion_skeleton.gd").new()
var journal := Journal.new()
var activity := Activity.WRITE
var duration := 0.
var elapsed := 0.
var transitioning := false
var reacting := false
var height := 0.
var resting := 0.
var closed := 0.
var read_view := 0.
var stretch := 0.
var _next := Activity.READ
var _clock := 0.
var _change := 0.
var _span := 0.
var _reaction := 0.
var _queued := false
var _turn_at := INF
var _blink_at := 2.3
var _glance_at := 1.8
var _gaze := -.23
var _to_gaze := .18
var _visited := 0
var _rng := RandomNumberGenerator.new()
var _player: AnimationPlayer

func _ready() -> void:
	figure = MODEL.instantiate()
	furniture = figure.find_child("Furniture",true,false)
	add_child(figure)
	_player = figure.find_children("*","AnimationPlayer",true,false).front() as AnimationPlayer
	var pigment := ShaderMaterial.new()
	pigment.shader = PAINT
	var outline := ShaderMaterial.new()
	outline.shader = PAINT
	outline.set_shader_parameter("inverted_rim",true)
	for part: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		# The writing study has its own desk and ground plane. The diary
		# stays on the actual worktop at y=.804, with its own stool below.
		if part.name.begins_with("Field diary") or part.name.begins_with("Desk ") or part.name.begins_with("Ground "):
			part.hide()
			continue
		part.material_override = outline if part.name == "JawInk" else pigment
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Portrait.apply(figure)
	rig.bind(figure,pigment)
	body.bind(rig,pigment)
	for panel in body.panels:
		if panel.name=="Jacket":panel.material_override=panel.material_override.duplicate()
		panel.material_override.set_shader_parameter("has_fabric",true)
	add_child(journal)
	journal.setup()
	_player.play(CLIP)
	_player.pause()
	_start_activity(Activity.WRITE)
	_sample()

func set_in_view(in_frame: bool, _looking_up: bool) -> void:
	if in_frame == visible: return
	visible = in_frame
	set_process(in_frame)
	if not in_frame:
		_queued = false
		reacting = false

# Inspection only. Keep the original Blender take available for regression
# measurements without using it as the live idle animation.
func seek_cycle(seconds: float) -> void:
	body.use_skin(false)
	rig.reset()
	rig.legs.excursion(0.,0.,0.,0.)
	height = 0.
	trip.sample(0.,false)
	figure.transform = Transform3D.IDENTITY
	furniture.transform = Transform3D.IDENTITY
	read_view = 0.
	resting = 0.
	stretch = 0.
	_player.seek(fposmod(seconds, PERIOD),true)

# Keep just the desk session in memory when a full-screen menu takes over.
# No game save changes, and a greeting can never resume on a later visit.
func bookmark() -> Dictionary:
	return {"journal":journal.bookmark(),"activity":activity,"elapsed":elapsed,
		"duration":duration,"next":_next,"visited":_visited,"clock":_clock,
		"transition":transitioning,"change":_change,"span":_span,"turn_at":_turn_at,
		"blink":_blink_at,"glance":_glance_at,"gaze":_gaze,"target":_to_gaze}

func restore(note: Dictionary) -> void:
	if note.is_empty(): return
	journal.restore(note.journal)
	activity = note.activity
	elapsed = note.elapsed
	duration = note.duration
	_next = note.next
	_visited = note.visited
	_clock = note.clock
	transitioning = note.transition
	_change = note.change
	_span = note.span
	_turn_at = note.turn_at
	_blink_at = note.get("blink",_blink_at)
	_glance_at = note.get("glance",_glance_at)
	_gaze = note.get("gaze",_gaze)
	_to_gaze = note.get("target",_to_gaze)
	_sample()

func _start_activity(task: Activity) -> void:
	activity = task
	transitioning = false
	elapsed = 0.
	duration = _rng.randf_range(20.,40.)
	_visited += 1
	_turn_at = INF
	if task == Activity.WRITE: journal.begin_writing(duration)
	if task == Activity.READ: _turn_at = duration*_rng.randf_range(.38,.63)
	if _queued:
		_queued = false
		respond()

func _begin_change() -> void:
	transitioning = true
	_change = 0.
	match activity:
		Activity.WRITE:
			_next = Activity.READ if _visited == 1 or _rng.randf() < .65 else Activity.WINDOW
		Activity.READ:
			_next = Activity.WINDOW if _visited == 2 or journal.seconds_left()<=.001 or _rng.randf()<.72 else Activity.WRITE
		Activity.WINDOW:
			_next = Activity.WRITE if _visited == 3 or _rng.randf()<.68 else Activity.READ
	_span = transition_seconds(activity,_next)

static func transition_seconds(before: Activity, after: Activity) -> float:
	if before == Activity.WINDOW: return Trip.TIME+4.25
	if after == Activity.WINDOW: return 6.65+Trip.TIME
	return 2.62 if before==Activity.WRITE else 4.26

func hit(lens: Camera3D, point: Vector2) -> bool:
	if not visible: return false
	var ray := to_local(lens.project_ray_origin(point))
	var end := ray+global_basis.inverse()*lens.project_ray_normal(point)*4.
	var skull := global_transform.affine_inverse()*rig.head.global_transform
	if _touch(ray,end,skull*Vector3(0,.047,.018),skull*Vector3(0,.123,.015),.108):
		return true
	for ear in rig.ears:
		var base := to_local(ear.global_position)
		if _touch(ray,end,base,base+ear.global_basis.y*.132,.025): return true
	for anchor in rig.anchors:
		if _touch(ray,end,trip.body*anchor[0],trip.body*anchor[1],anchor[2]): return true
	return false

func _touch(a: Vector3,b: Vector3,c: Vector3,d: Vector3,radius: float) -> bool:
	var pair := Geometry3D.get_closest_points_between_segments(a,b,c,d)
	return pair[0].distance_squared_to(pair[1]) <= radius*radius

func respond() -> void:
	if not visible or reacting: return
	# Finish a physical page turn rather than dropping it halfway through.
	if transitioning or (elapsed >= _turn_at and elapsed < _turn_at+1.95):
		_queued = true
		return
	reacting = true
	_reaction = 0.

# Each row gives the end of a fixation in seconds. The last beat returns
# to the left margin. Derive the pose from page time, even after a seek.
const READING_BEATS := [
	[.36,.92,1.19,1.68,2.22],
	[.44,.78,1.28,1.62,2.03,2.74],
	[.56,.98,1.39,1.83],
	[.31,.75,1.32,1.79,2.11,2.54],
	[.47,.82,1.22,1.95,2.38],
]

func _reading_line(at: float) -> Vector2:
	var turned := at > _turn_at+.92
	var t := maxf(0.,at-_turn_at-1.95) if turned else at
	var row := _visited+(2 if turned else 0)
	var beats: Array = READING_BEATS[row % READING_BEATS.size()]
	while t >= beats[-1]:
		t -= beats[-1]
		row += 1
		beats = READING_BEATS[row % READING_BEATS.size()]
	var end: float = beats[-1]
	var span := .51+.045*(beats.size()-4)
	var focus := -.292
	for i in beats.size()-1:
		var step := 1./(beats.size()-1)
		var u := step*(i+1)
		var next := -.292+span*(u+.041*sin(TAU*u))
		focus = lerpf(focus,next,smoothstep(beats[i]-.075,beats[i],t))
	# Time to the next return, used to steer the existing blink clock.
	return Vector2(lerpf(focus,-.292,smoothstep(end-.125,end,t)),end-t)

func _next_blink(delay: float) -> float:
	if activity != Activity.READ or reacting or transitioning: return delay
	var turn := _turn_at+.23-elapsed
	if absf(turn-delay)<.68: return turn
	if delay+elapsed > _turn_at and delay+elapsed < _turn_at+1.95: return delay
	var until_return := _reading_line(elapsed+delay).y
	return delay+until_return-.145 if until_return<.62 else delay

func _process(delta: float) -> void:
	_clock += delta
	if _clock > _blink_at+.24: _blink_at = _clock+_next_blink(_rng.randf_range(2.1,5.2))
	if _clock >= _glance_at:
		_glance_at = _clock+_rng.randf_range(.85,2.8)
		_to_gaze = _rng.randf_range(-.42,.42)
	_gaze = lerpf(_gaze,_to_gaze,1.-exp(-16.*delta))
	if reacting:
		_reaction += delta
		if _reaction >= (WRITE_RESPONSE if activity == Activity.WRITE else RESPONSE):
			reacting = false
	elif transitioning:
		_change += delta
		if _change >= _span: _start_activity(_next)
	else:
		if activity == Activity.WRITE: journal.advance_writing(minf(duration-elapsed,delta))
		elapsed += delta
		if elapsed >= duration:
			_begin_change()
		elif _queued and elapsed >= _turn_at+1.95:
			_queued = false
			respond()
	_sample()

func _ease(start: float, finish: float) -> float:
	return smoothstep(start,finish,_change)

func _sample() -> void:
	var at_window := activity == Activity.WINDOW
	var excursion := Trip.TIME if at_window else 0.
	height = 0.
	resting = 1. if activity == Activity.READ else 0.
	closed = 1. if at_window else 0.
	stretch = 0.
	var parked := 0. if activity == Activity.WRITE else 1.
	var grasp := 0.
	var rise := 0.
	var page := 0.
	rig.brace_time = -10.
	if not (transitioning and not at_window and _next==Activity.WINDOW):
		rig.unwind.sample(-10.)
	if transitioning:
		if at_window:
			excursion = Trip.TIME-_change
			var t := _change-Trip.TIME
			rig.brace_time = (1.39-t)*1.25/1.27
			height = 1.-smoothstep(-.11,1.39,t)
			rise = sin(PI*height)
			grasp = smoothstep(1.39,1.96,t)*(1.-smoothstep(2.95,3.38,t))
			closed = 1.-smoothstep(1.96,2.95,t)
			if _next == Activity.WRITE: parked *= 1.-smoothstep(3.13,4.25,t)
			else: resting = smoothstep(3.13,4.25,t)
			if closed >= .999: journal.set_reading(_next == Activity.READ)
		elif _next == Activity.WINDOW:
			rig.brace_time = _change-2.69
			parked = maxf(parked,_ease(.0,1.03))
			resting *= 1.-_ease(.0,1.03)
			grasp = _ease(.82,1.28)*(1.-_ease(2.18,2.76))
			closed = _ease(1.24,2.24)
			height = _ease(2.69,3.94)
			rise = sin(PI*height)
			stretch = rig.unwind.sample(rig.brace_time)
			# Overlap the last arm sweep with the turn. Rejoin the actual
			# shelf clock at the instant of contact, without changing duration.
			var progress := _change-6.65
			excursion = progress+.40*(1.-smoothstep(-.40,3.21,progress))
		elif activity == Activity.WRITE:
			# Remain on the same spread. She parks the pen and slides the
			# supporting forearm into place while looking at her last line.
			parked = _ease(.0,1.03)
			resting = _ease(1.02,2.62)
		else:
			page = clampf(_change/1.95,0.,1.)
			journal.turn_page(clampf((page-.15)/.68,0.,1.),true)
			resting = 1.-_ease(1.95,3.17)
			parked = 1.-_ease(3.14,4.26)
	elif activity == Activity.READ:
		page = clampf((elapsed-_turn_at)/1.95,0.,1.)
		journal.turn_page(clampf((page-.15)/.68,0.,1.))
	trip.sample(excursion,at_window and transitioning)
	if excursion > 0. and (not at_window or not transitioning or excursion>=.11): height = 1.-trip.sit
	# A stationary desk also has excursion == 0. Keep the anticipation
	# cue exclusively on the trip that is actually about to start.
	if not transitioning or (not at_window and _next!=Activity.WINDOW):
		trip.actor.set_phase(-1.,0.,false,0.)
	figure.transform = trip.body
	furniture.transform = trip.body.affine_inverse()
	read_view = resting
	var attention := 0.
	var smile := 0.
	var pen_lift := 0.
	var greeting := reacting and activity == Activity.WRITE
	if greeting:
		pen_lift = smoothstep(0.,.24,_reaction)*(1.-smoothstep(WRITE_RESPONSE-.48,WRITE_RESPONSE,_reaction))
	elif reacting:
		attention = smoothstep(.0,.32,_reaction)*(1.-smoothstep(1.72,RESPONSE,_reaction))
		smile = smoothstep(.21,.72,_reaction)*(1.-smoothstep(1.44,2.04,_reaction))
	journal.set_cover(closed)
	journal.set_pen_down(parked == 0. and pen_lift < .04)
	var breath := sin(_clock*1.62+.39*sin(.71*_clock))
	var sway := sin(.87*_clock)+.23*sin(2.3*_clock)+.24*sin(.32*_clock)
	var blink := smoothstep(0.,.074,_clock-_blink_at)*(1.-smoothstep(.096,.222,_clock-_blink_at))
	# Keep looking out of the window while sitting. Reversing the desk
	# glance here made her turn through the writing pose in a few frames.
	# Let the neck turn over the whole weight transfer. Hip height is
	# already eased, and using it as the clip clock rushed the middle.
	var glance := 1. if trip.distance > 0. else smoothstep(-.30,1.60,rig.brace_time)
	blink = maxf(blink,rig.unwind.shut)
	var gaze := _gaze
	if activity == Activity.WRITE:
		gaze = lerpf(clampf(journal.nib_offset().x*8.,-.38,.38)+_gaze*.22,_gaze,parked)
	if activity == Activity.READ:
		gaze = lerpf(_gaze,_reading_line(elapsed).x,resting*smoothstep(0.,.21,elapsed))
		# Follow the turning corner a fraction ahead of the fingertips.
		var follow := smoothstep(.0,.14,page)*(1.-smoothstep(.74,.99,page))
		gaze = lerpf(gaze,lerpf(-.43,.28,smoothstep(.18,.64,page)),follow)
	var glance_pen := smoothstep(.005,.32,parked)*(1.-smoothstep(.69,.994,parked))
	rig.watching_nib = smoothstep(.04,.54,parked)*(1.-smoothstep(.79,1.,parked))
	gaze = lerpf(gaze,-.59,glance_pen)
	var glance_weight := maxf(trip.walk,trip.actor.anticipation)*(1.-trip.support)
	gaze = lerpf(gaze,trip.actor.glance,glance_weight)
	if greeting:
		rig.writing_greeting(_player,_reaction/WRITE_RESPONSE,blink,gaze)
	else:
		_player.seek(glance*53./30.,true)
		rig.expression(blink,gaze,attention,smile,trip.support,trip.seat.glance)
	# The eyes pick up the book before the arm reaches the desk. Never
	# replace the player's greeting or the page-following cues.
	if not reacting and transitioning:
		var find_book:=smoothstep(-.40,.29,rig.brace_time)*(1.-smoothstep(1.44,2.05,rig.brace_time))
		if not at_window:find_book*=1.-smoothstep(.34,1.26,rig.brace_time)
		for item in rig.facial:
			if item[2]=="GazeDown":
				var eye_part:MeshInstance3D=item[0]
				eye_part.set_blend_shape_value(item[1],lerpf(eye_part.get_blend_shape_value(item[1]),.74,find_book))
	var spine := rig.pose_body(height,stretch,resting,trip,breath,sway,rise,page)
	rig.legs.standing=height*(1.-trip.walk)
	rig.legs.excursion(trip.walk,trip.stride,trip.sit,_clock)
	rig.unwind.plant(rig.legs)
	rig.arms(spine,journal,height,stretch,resting,trip,parked,closed,grasp,page,pen_lift)
	body.pose(rig,_clock)
	var stride_weight:=maxf(rig.freedom[0],rig.freedom[1])
	var lift:=smoothstep(.04,1.,stretch)
	preload("res://home/shoulder.gd").adjust(body.panels[1],lift if height>.0 else -.1)
	preload("res://home/shoulder.gd").travel(body.panels[1],rig.swing_axes,lift,stride_weight>0.,stride_weight)
	body.drape.frame=trip.body
	body.drape.beat=PI*trip.actor.phase
	body.drape.gait_weight=trip.walk
	body.drape.sample(body.skel,_clock,resting,trip.sit,trip.support,height,trip.drive,trip.turn_rate)
	journal.set_read_contact(smoothstep(.79,1.,resting) * (1.-smoothstep(.0,.12,page)*(1.-smoothstep(.88,1.,page))))
