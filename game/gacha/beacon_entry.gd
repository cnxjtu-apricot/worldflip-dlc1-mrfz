extends Node2D
## The advance team's rover stops, unfolds its signal mast and links to the flipper.
signal finished
signal parked_again

enum DrivePhase { INACTIVE, ARRIVING, FOLDING, CRUISING, BRAKING, DEPLOYING }

const Rover := preload("res://home/field_rover.gd")
const Dock := preload("res://home/dock_activity.gd")
const PLAIN := preload("res://home/art/labyrinth_causeway.webp")
const SKY := preload("res://home/art/labyrinth_sky.webp")
const LANDSCAPE := preload("res://gacha/coastal_drive.gdshader")
const Native := preload("res://assets/promotion/native_effect_clip.gd")
const FX := preload("res://gacha/wf/summon_board_effects.gd")
const CENTER := Vector2(360,640)
const HULL_SCALE := 0.82
const TRAVEL_SPEED := 62.0
const BRAKE_TIME := 0.72
const ARRIVAL_SECONDS := 0.65
const ACCEL_SECONDS := 0.90
const ROAD_SPEED := 156.0
const IGNITION := 1.58
const BALL_START := 3.18
const FIRST_FRAME := 169.0
const FPS := 90.0
const DESCENT_SPAN := 0.19
const AMBER := Color("#ffb04c")
const WHITE_HOT := Color("#fff2c9")
# Wheel hubs and tyre edges measured on the original three-quarter rover art.
const WHEELS := [
	Transform2D(Vector2(32,-9), Vector2(0,43), Vector2(228,336)),
	Transform2D(Vector2(30,-8), Vector2(0,40), Vector2(435,281)),
	Transform2D(Vector2(28,-8), Vector2(0,38), Vector2(515,259)),
]

var rows: Array = []
var clips: Array = []
var elapsed := 0.0
var duration := 0.0
var sound_enabled := true
var cues: Array = []
var travelling := true
var done := false
var mileage := 0.0
var running_time := 0.0
var terrain: ShaderMaterial
var camera_at := CENTER
var zoom := 1.0
var roll := 0.0
var climb := 0.0
var speed := 1.0
var deployment := 0.0
var camped := false
var drive_phase := DrivePhase.INACTIVE
var deploying: bool:
	get: return drive_phase == DrivePhase.DEPLOYING
var arrival_left := 0.0
var approach_distance := 0.0
var mechanism: AudioStreamPlayer
var rim := PackedVector2Array()
var wheel_uv: Array[PackedVector2Array] = []
var hatch_approach := 0.0
var beacon_focus := 0.0
var receiver := Rover.Relay.new()


func park(opening := false, focused := false) -> void:
	camped = true
	drive_phase = DrivePhase.DEPLOYING if opening else DrivePhase.INACTIVE
	deployment = 0.0 if opening else 1.0
	speed = 0.0
	mileage = 0.0
	approach_distance = 0.0
	hatch_approach = 0.0
	beacon_focus = 1.0 if focused else 0.0
	_sync_mechanism()
	_update_camera()


func begin_arrival() -> void:
	if not travelling:
		return
	park()
	drive_phase = DrivePhase.ARRIVING
	arrival_left = ARRIVAL_SECONDS
	# Start one stopping distance from the original causeway framing.
	approach_distance = ROAD_SPEED * (ARRIVAL_SECONDS + BRAKE_TIME * 0.5)
	deployment = 0.0
	speed = 1.0
	set_process(true)
	_update_camera()
	queue_redraw()


func begin_drive() -> void:
	if not travelling or not camped or drive_phase != DrivePhase.INACTIVE:
		return
	aim_at_camp(0.0, 0.0)
	drive_phase = DrivePhase.FOLDING
	_sync_mechanism()
	set_process(true)


func stop_drive() -> void:
	match drive_phase:
		DrivePhase.FOLDING:
			# Reverse immediately from the current mechanical pose, even on the first frame.
			drive_phase = DrivePhase.DEPLOYING
			_sync_mechanism()
		DrivePhase.ARRIVING, DrivePhase.CRUISING:
			drive_phase = DrivePhase.BRAKING


func _sync_mechanism() -> void:
	if is_instance_valid(mechanism):
		mechanism.stop()
	if not is_inside_tree() or not sound_enabled or drive_phase not in [DrivePhase.FOLDING,DrivePhase.DEPLOYING]:
		return
	var offset := deployment if deploying else 1.0 - deployment
	if offset >= 1.0:
		return
	if not is_instance_valid(mechanism):
		mechanism = AudioStreamPlayer.new()
		mechanism.bus = &"Effects"
		mechanism.volume_db = -9.0
		add_child(mechanism)
	mechanism.stream = Dock.UNPACK_SOUND if deploying else Dock.PACK_SOUND
	mechanism.play(offset * Dock.DEPLOY_SECONDS)


func _advance_drive(delta: float) -> void:
	# Carry the unconsumed part of each step across phase boundaries. Wheels can
	# move only after the outriggers lock and must stop before deployment.
	while delta > 0.0:
		match drive_phase:
			DrivePhase.ARRIVING:
				var step := minf(arrival_left, delta)
				mileage += ROAD_SPEED * step
				delta -= step
				arrival_left -= step
				if arrival_left <= 0.0:
					stop_drive()
			DrivePhase.FOLDING:
				var remaining := deployment * Dock.DEPLOY_SECONDS
				deployment = maxf(0.0, remaining - delta) / Dock.DEPLOY_SECONDS
				delta -= remaining
				if deployment <= 0.0:
					drive_phase = DrivePhase.CRUISING
			DrivePhase.CRUISING:
				var step := minf((1.0 - speed) * ACCEL_SECONDS, delta)
				var previous := speed
				speed = minf(1.0, speed + step / ACCEL_SECONDS)
				mileage += ROAD_SPEED * ((previous + speed) * 0.5 * step + delta - step)
				return
			DrivePhase.BRAKING:
				var remaining := speed * BRAKE_TIME
				var previous := speed
				speed = maxf(0.0, remaining - delta) / BRAKE_TIME
				mileage += ROAD_SPEED * (previous + speed) * 0.5 * minf(remaining, delta)
				delta -= remaining
				if speed <= 0.0:
					drive_phase = DrivePhase.DEPLOYING
					_sync_mechanism()
			DrivePhase.DEPLOYING:
				deployment = move_toward(deployment, 1.0, delta / Dock.DEPLOY_SECONDS)
				if deployment >= 1.0:
					drive_phase = DrivePhase.INACTIVE
					_update_camera()
					parked_again.emit()
				return
			_:
				return


func aim_at_camp(hatch: float, beacon: float) -> void:
	hatch_approach = hatch
	beacon_focus = beacon
	_update_camera()
	queue_redraw()


func hatch_corners() -> PackedVector2Array:
	var camera := Transform2D(0, Vector2.ONE * zoom, 0.0, CENTER - camera_at * zoom)
	return (camera * _hull_transform()) * PackedVector2Array(Rover.APERTURE)


func _ready() -> void:
	add_child(receiver)
	visibility_changed.connect(_show_receiver)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for point in 32:
		rim.append(Vector2.from_angle(point * TAU / 32.0))
	for axle: Transform2D in WHEELS:
		var uv := PackedVector2Array()
		for vertex in rim:
			uv.append((axle * vertex) / Rover.BODY.get_size())
		wheel_uv.append(uv)
	terrain = ShaderMaterial.new()
	terrain.shader = LANDSCAPE
	terrain.set_shader_parameter("plain", PLAIN)
	terrain.set_shader_parameter("ceiling", SKY)
	var scenery := ColorRect.new()
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scenery.show_behind_parent = true
	scenery.size = CENTER * 2
	scenery.material = terrain
	add_child(scenery)
	_update_camera()
	_sync_mechanism()


func start(receipt_rows: Array) -> void:
	if not travelling or drive_phase != DrivePhase.INACTIVE or receipt_rows.size() not in [1,10]:
		return
	rows = receipt_rows.duplicate()
	travelling = false
	elapsed = 0.0
	var ten := rows.size() == 10
	for index in rows.size():
		var group := "entry_movie_ten_%d" % index if ten else "entry_movie_once"
		clips.append(Native.load_clip("native", group, "res://assets/beacon", true))
	duration = BALL_START + ((384.0 if ten else 310.0) - FIRST_FRAME) / FPS
	cues = [[0.70, "se_entry1"], [IGNITION, "se_entry2"],
		[BALL_START, "se_entry3_a_10" if ten else "se_entry3_a_1"]]
	if ten:
		cues.append([BALL_START + 0.44, "se_entry3_b_10"])
	cues.append([BALL_START + (1.14 if ten else 0.77), "se_entry3_c_10" if ten else "se_entry3_c_1"])


func _process(delta: float) -> void:
	if done:
		return
	running_time += delta
	if travelling:
		if drive_phase != DrivePhase.INACTIVE:
			_advance_drive(delta)
		elif not camped:
			mileage += TRAVEL_SPEED * delta
	else:
		var previous := elapsed
		elapsed += delta
		# Exact integrated braking distance is independent of rendered frame rate.
		var stop_a := clampf(1.0 - previous / BRAKE_TIME, 0, 1)
		var stop_b := clampf(1.0 - elapsed / BRAKE_TIME, 0, 1)
		if not camped:
			mileage += TRAVEL_SPEED * BRAKE_TIME * (stop_a * stop_a - stop_b * stop_b) * 0.5
			speed = stop_b
			deployment = smoothstep(0.38, 1.42, elapsed)
		if sound_enabled:
			for cue in cues:
				if previous <= cue[0] and elapsed > cue[0]:
					_sound(str(cue[1]))
	receiver.steer(delta,beacon_focus,elapsed)
	_update_camera()
	queue_redraw()
	if not travelling and elapsed >= duration:
		done = true
		set_process(false)
		finished.emit()


func _sound(cue: String) -> void:
	var player := AudioStreamPlayer.new()
	player.bus = &"Effects"
	player.stream = load("res://assets/beacon/native/audio/%s.mp3" % cue)
	player.volume_db = -8
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _hull_transform() -> Transform2D:
	if camped:
		var viewport_scale := 720.0 / float(PLAIN.get_width())
		var suspension := speed * (1.45 * sin(mileage / 14.0) + 0.8 * sin(mileage / 6.4))
		var origin := Dock.ORIGIN * viewport_scale + Vector2(0, suspension)
		return Transform2D(suspension * 0.0013, Vector2.ONE * Dock.VEHICLE_SCALE * viewport_scale, 0.0, origin)
	# Eight small suspension poses. Discrete pixel travel belongs to the hull alone.
	var steps := [0.0,0.8,1.7,1.0,0.0,-1.1,-1.6,-0.8]
	var frame := floori(mileage / 11.5) % steps.size()
	var bob: float = steps[frame] * speed
	var scale_factor := Vector2(HULL_SCALE, HULL_SCALE * (1.0 + bob * 0.0012))
	var pivot := Transform2D(bob * 0.00095, scale_factor, 0.0, CENTER + Vector2(0,bob))
	return pivot * Transform2D(0.0, -Rover.BODY.get_size() * 0.5)


# A viewport sampled by draw_texture_rect_region is marked visible one frame
# late. Start the reflector on the same frame as its mast, and park the GPU
# whenever the hatch, descent or a hidden counter takes over.
func _show_receiver() -> void:
	if not receiver.is_inside_tree(): return
	var expose := is_visible_in_tree() and deployment > .0 and climb < .78 and hatch_approach < .55
	receiver.render_target_update_mode = SubViewport.UPDATE_ALWAYS if expose else SubViewport.UPDATE_DISABLED

func _update_camera() -> void:
	var lens: Vector2 = _hull_transform() * Rover.lens(deployment)
	var focus := smoothstep(0.22, 1.46, elapsed)
	climb = smoothstep(IGNITION + 0.08, 2.87, elapsed)
	var hold_at := lens + Vector2(43,35) if camped else lens - Vector2(0,154)
	if camped:
		focus = beacon_focus if travelling else 1.0
	var apex := lens + Vector2(-108,-1640)
	camera_at = CENTER.lerp(hold_at, focus).lerp(apex, climb)
	zoom = lerpf(lerpf(1.0, 1.98, focus), 1.0, climb)
	if camped and speed > 0.0:
		var follow := smoothstep(0.0, 1.0, speed)
		camera_at = CENTER.lerp(Vector2(321,621), follow)
		zoom = lerpf(1.0,1.15,follow)
	if camped and travelling and hatch_approach > 0.0:
		var hatch: Vector2 = _hull_transform() * ((Rover.APERTURE[0] + Rover.APERTURE[2]) * 0.5)
		# Move the opening to screen centre without magnifying its initial offset.
		zoom = pow(26.0, hatch_approach)
		camera_at = hatch + (CENTER-hatch) * ((1.0-hatch_approach)/zoom)
	roll = -0.032 * sin(PI * climb)
	_show_receiver()
	if terrain != null:
		terrain.set_shader_parameter("camped", camped)
		terrain.set_shader_parameter("road_motion", smoothstep(0.0,1.0,speed) if camped else 0.0)
		terrain.set_shader_parameter("camera_at", camera_at)
		terrain.set_shader_parameter("magnification", zoom)
		terrain.set_shader_parameter("roll", roll)
		terrain.set_shader_parameter("climb", climb)
		terrain.set_shader_parameter("sky_descent", sky_descent())
		# All parallax rates come to a common period after 200 terrain widths.
		var travel := (mileage - approach_distance) / 720.0
		terrain.set_shader_parameter("travel", fposmod(travel, 200.0) if absf(travel) > 0.00001 else 0.0)


func sky_descent() -> float:
	var progress := clampf((elapsed - BALL_START) / maxf(0.01, duration - BALL_START), 0.0, 1.0)
	return DESCENT_SPAN * progress * (0.48 + 0.52 * progress)


func _draw() -> void:
	var camera := Transform2D(roll, Vector2.ONE * zoom, 0.0, CENTER) * Transform2D(0, -camera_at)
	var hull := _hull_transform()
	if climb < 0.78:
		draw_set_transform_matrix(camera * hull)
		_wake()
		Rover.draw_rover(self, deployment, running_time, camped,receiver)
		if camped and speed > 0.0:
			# Rotate each circular wheel in its own plane before foreshortening.
			var spin := Transform2D(-mileage / 32.0, Vector2.ZERO)
			var tint := PackedColorArray([Color(1,1,1,smoothstep(0.0,0.18,speed))])
			for i in WHEELS.size():
				draw_set_transform_matrix(camera * hull * WHEELS[i] * spin)
				draw_polygon(rim, tint, wheel_uv[i], Rover.BODY)
			draw_set_transform_matrix(camera * hull)
			_wheel_dust()
	if elapsed >= 0.56 and elapsed < BALL_START:
		draw_set_transform_matrix(camera)
		_transmit(hull*(Rover.support(deployment)+receiver.feed_offset()))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if elapsed >= BALL_START:
		FX.draw_descent_glints(self,sky_descent(),0.37*smoothstep(BALL_START,BALL_START+0.22,elapsed))
		_drop_batch()


func _wake() -> void:
	if speed <= 0.01:
		return
	for i in 9:
		var age := fposmod(mileage / 164.0 + 0.377 * i, 1.0)
		var contact := Vector2(222 + (i % 3) * 140, 357 - (i % 3) * 40)
		var center := contact + Vector2(75 * age, -18 * age + sin(i * 8) * age * 6)
		var size_px := Vector2(11 + age * 30, 5 + age * 10)
		_halo(center, size_px, Color("#d4af84"), sin(age * PI) * speed * 0.28)


func _wheel_dust() -> void:
	# The three contact patches sit on the diagonal wheelbase in truck space.
	for i in 18:
		var axle: Transform2D = WHEELS[i % WHEELS.size()]
		var contact := axle.origin + axle.y
		var age := fposmod(mileage / (90.0 + (i % 5) * 10.0) + i * 0.38197, 1.0)
		var pos := contact + Vector2(109 * age, -age * (24.0 + 14.0 * sin(i * 7.8)))
		var strength := sin(age * PI) * speed
		_halo(pos, Vector2(12 + 32 * age, 5 + 14 * age), Color("#d8b994"), strength * 0.23)
		var grit := pos - Vector2(0, 11 * sin(age * PI))
		draw_rect(Rect2(grit,Vector2(3,2)),Color(0.90,0.74,0.56,strength * 0.6))


func _transmit(lens: Vector2) -> void:
	var charge := smoothstep(0.56, IGNITION, elapsed)
	var afterglow := 1.0 - smoothstep(2.55, BALL_START, elapsed)
	_halo(lens, Vector2(10,8) + Vector2(69,49) * charge, AMBER, charge * afterglow)
	if elapsed < IGNITION:
		var gather := smoothstep(0.82, IGNITION, elapsed)
		for i in 7:
			var angle := float(i) * TAU / 7.0 + running_time * 0.85
			var outer := Vector2.from_angle(angle) * (48.0 - gather * 38.0)
			draw_line(lens + outer, lens + outer * 0.76, Color(WHITE_HOT, gather * 0.68), 1.4, true)
		return
	var rise := smoothstep(IGNITION, 2.67, elapsed)
	var tip := lens + Vector2(-108,-1745) * rise
	var intensity := smoothstep(IGNITION, IGNITION + 0.08, elapsed) * afterglow
	for i in 5:
		draw_line(lens, tip, Color(AMBER, intensity * (0.07 + i * 0.02)), 28.0 - i * 5.4, true)
	draw_line(lens, tip, Color(WHITE_HOT, intensity), 2.5, true)
	_halo(tip, Vector2(118,71), WHITE_HOT, intensity)
	_halo(tip, Vector2(25,58), AMBER, intensity)
	var glint := PackedVector2Array([tip - Vector2(44,0), tip - Vector2(3,2),
		tip - Vector2(0,13), tip + Vector2(3,-2), tip + Vector2(44,0),
		tip + Vector2(3,2), tip + Vector2(0,13), tip + Vector2(-3,2)])
	draw_colored_polygon(glint, Color(WHITE_HOT, intensity * 0.86))
	for i in 2:
		var delay := 2.55 + i * 0.15
		var wave := clampf((elapsed - delay) / 0.41, 0, 1)
		if wave > 0 and wave < 1:
			_halo(tip, Vector2(330,66) * sqrt(wave), Color("#adcfcf"), (1.0 - wave) * 0.72)


func _drop_batch() -> void:
	var ten := clips.size() == 10
	var frame := FIRST_FRAME + (elapsed - BALL_START) * FPS
	for index in clips.size():
		var band := int(rows[index].initial_rarity) - 3
		var offset := band * (384 if ten else 310)
		for pose in clips[index].sample(frame + offset):
			draw_set_transform_matrix(Transform2D.IDENTITY.scaled(Vector2.ONE * (2.0 / 3.0)) * pose.transform)
			draw_texture(pose.texture, Vector2.ZERO, Color(1,1,1,pose.alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _halo(at: Vector2, extent: Vector2, tint: Color, opacity: float) -> void:
	draw_texture_rect(FX.glow, Rect2(at - extent, extent * 2.0), false, Color(tint,opacity))
