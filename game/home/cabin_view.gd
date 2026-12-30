extends SubViewport

const Pen := preload("res://home/pen_release.gd")
const Room := preload("res://home/cabin_room.gd")
const Companion := preload("res://home/cabin_companion.gd")
const Objects := preload("res://home/desk_objects.gd")
const SEAT := Vector3(.105,0,Objects.BACK_EDGE-.285)
const EYE := SEAT + Vector3(-.085,1.405,1.61)
const AIM := SEAT + Vector3(0,1.09,.075)
const AT_DESK := Vector3(0,2.66,0)
const DESK_HEIGHT := .788
var lens := Camera3D.new()
var desk := Objects.new()
var companion := Companion.new()
var nook := preload("res://home/window_nook.gd").new()
var _inks: Array[ShaderMaterial] = []
const PAN_LIMIT := deg_to_rad(100.)
const MIN_ZOOM := .78
const MAX_ZOOM := 1.75
var pan_angle := 0.
var zoom_ratio := 1.
var _zoom_target := 1.

func zoom_by(ratio: float) -> void:
	_zoom_target = clampf(_zoom_target*ratio,MIN_ZOOM,MAX_ZOOM)

func advance_zoom(delta: float) -> void:
	zoom_ratio = lerpf(zoom_ratio,_zoom_target,1.-exp(-14.*delta))
	if is_equal_approx(zoom_ratio,_zoom_target): zoom_ratio = _zoom_target

func reset_zoom() -> void:
	_zoom_target = 1.
	zoom_ratio = 1.

func pan_by(pixels: float) -> void:
	# Drag the scene, as on a panorama. Preserve the chosen heading after release.
	pan_angle = clampf(pan_angle+pixels*deg_to_rad(.105),-PAN_LIMIT,PAN_LIMIT)

func reset_pan() -> void:
	pan_angle = 0.

func prepare(atlas: Texture2D) -> void:
	name = "Cabin3D"
	size = Vector2i(720,1280)
	own_world_3d = true
	gui_disable_input = true
	msaa_3d = Viewport.MSAA_4X
	var room := Room.new()
	room.name = "Interior"
	# The authored glance is to screen right. Put the corner window there,
	# preserving the character's writing hand and the menu's printed layout.
	room.scale.x = -1.0
	room.position.z = -Objects.WRITING_DEPTH
	add_child(room)
	add_child(nook)
	var ambient := Environment.new()
	ambient.background_mode = Environment.BG_COLOR
	ambient.background_color = Color("#413832")
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color("#f5f0ef")
	ambient.ambient_light_energy = .54
	lens.environment = ambient
	lens.name = "Eye"
	lens.near = .02
	lens.far = 14.0
	add_child(lens)
	lens.current = true
	light("Window",Vector3(1.7,2.3,1.6),Color("#fff1db"),.73)
	light("Bounce",Vector3(-.9,.32,1.0),Color("#d3e7ff"),.22)
	companion.name = "Watchkeeper"
	companion.position = SEAT
	companion.ready.connect(_bind_light.bind(room),CONNECT_ONE_SHOT)
	add_child(companion)
	desk.name = "WorkBench"
	add_child(desk)
	desk.setup(atlas, SEAT)
	frame_view(1.0,0.0)

# Shaders are per cabin. A preview or another viewport must never
# recolour the player's face or override the workbench materials.
func _bind_light(room: Room) -> void:
	for mesh: MeshInstance3D in companion.body.skel.get_children():
		var ink := mesh.material_override as ShaderMaterial
		if ink and (ink.shader == Companion.PAINT or ink.shader == Companion.Portrait.PORTRAIT) and not _inks.has(ink):
			_inks.append(ink)
	room.light_changed.connect(_window_light)
	_window_light(room.daylight)

func _window_light(weights: Vector4) -> void:
	nook.light_window(weights)
	for ink in _inks:
		ink.set_shader_parameter("daylight",weights)

func light(id: String, from: Vector3, color: Color, strength: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = id
	sun.light_color = color
	sun.light_energy = strength
	add_child(sun)
	sun.position = from
	sun.look_at(Vector3.ZERO)

func frame_view(crossing: float, glance: float) -> void:
	# Move through the door, then pitch down over the actual table. The same lens can look up at any time.
	# Align the approach with the rover aperture. The physical lintel crosses
	# the lens just as the exterior jamb clears it. Then dolly past the helm.
	var entering := 1.0-smoothstep(.23,.845,crossing)
	var aisle := smoothstep(.38,.70,crossing)*(1.-smoothstep(.70,.855,crossing))
	var look := maxf(1.0-smoothstep(.795,1.0,crossing),glance)
	var eye := EYE
	var up := companion.height
	var lean := companion.read_view
	var trip := companion.trip
	var follow := trip.distance
	var aim := AIM+Vector3(.081*lean,.196*up+.10*companion.stretch-.086*lean,.092*lean)
	eye += Vector3(.075*lean,.182*up-.072*lean,.009*up+.075*lean)
	# Pull back just ahead of the weight transfer. The palms and both
	# elbows should stay in view while the character pushes off the desk.
	var bracing := smoothstep(-.64,.17,companion.rig.brace_time)
	var room := (1.-follow)*maxf(up,bracing)
	eye += Vector3(0,-.095*up,.225)*room
	aim.y -= .052*up*room
	# Track travel along the aisle without inheriting pelvic weight shifts.
	# A planted camera lets the rise and fall of each step remain visible.
	aim += trip.path_center
	aim.y -= follow*.35+trip.sit*.06
	aim.x += follow*.16 - .255*trip.seat.glance
	eye = eye.lerp(Vector3(.43,1.21,1.34),follow)
	if entering > .0:
		# Stay within the two side rails. Keep the desk visible when the
		# driver's chair crosses the foreground of the shot.
		var distance := lerpf(5.096,.0,smoothstep(.38,.849,crossing))
		distance += .58*(1.-smoothstep(.10,.38,crossing))
		eye += Vector3(.203*entering+.176*aisle,-.24*entering+.315*aisle,distance)
		var wheel := smoothstep(.358,.487,crossing)*(1.-smoothstep(.508,.632,crossing))
		aim.x -= .16*aisle + 2.73*wheel
		aim.y -= .18*aisle + .82*wheel
	nook.place(trip.swivel,trip.support,companion.rig.legs.boots,SEAT+trip.body.origin)
	desk.top_finish.set_shader_parameter("diary_closed",companion.closed)
	desk.top_finish.set_shader_parameter("standing",up)
	desk.top_finish.set_shader_parameter("leaning",companion.resting)
	var fountain := companion.rig.pen.global_transform
	var nib := fountain*Pen.TIP
	desk.top_finish.set_shader_parameter("pen_nib",nib)
	desk.top_finish.set_shader_parameter("pen_cap",nib+fountain.basis*Pen.AXIS.normalized()*.139)
	var yaw := pan_angle*look
	var wide := smoothstep(0.,1.4,absf(yaw))
	# Pull back from nearby details when the user looks along the side walls.
	var room_eye := Vector3(.11,1.32,.23)
	var heading := (aim-eye).normalized().lerp(Vector3(0,-.065,-1.),wide)
	eye = eye.lerp(room_eye,wide)
	var zoom := lerpf(1.,zoom_ratio,glance)
	if zoom > 1.:
		# Keep the face framed as she stands up and walks. Fade the
		# correction away when the user turns to look along the walls.
		var focus := companion.rig.head.global_position+Vector3.UP*(.07+.145*follow)
		focus -= trip.body.origin-trip.path_center
		heading = heading.lerp((focus-eye).normalized(),(1.-1./zoom)*(1.-wide))
	aim = eye+heading
	lens.position = AT_DESK.lerp(eye,look)
	var view := Basis.looking_at(aim-eye)
	var overhead := Basis(Vector3.RIGHT,-PI*.5)
	lens.basis = Basis(Vector3.UP,yaw)*overhead.slerp(view,look)
	var desk_fov := rad_to_deg(2.0*atan(.836/(AT_DESK.y-DESK_HEIGHT)))
	var cabin_fov := 39.0+entering*26.0+aisle*15.+3.0*companion.stretch+2.7*lean+1.7*up+1.85*room+11.*follow+wide*(17.-11.*follow)
	var fov := lerpf(desk_fov,cabin_fov,look)
	# Change focal length without moving the camera through desk objects.
	lens.fov = fov if zoom == 1. else rad_to_deg(2.*atan(tan(deg_to_rad(fov)*.5)/zoom))
	companion.set_in_view(look > .008, glance > 0.)

func set_active(active: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
