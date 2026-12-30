extends Node2D
## DLC result adapter for game/scripts/gacha/summon_presentation.gd.
## WF peg contacts and promotion feed a continuous parcel delivery at the reception desk.
signal finished
const Native = preload("res://assets/promotion/native_effect_clip.gd")
const BoardPlayback = preload("res://gacha/wf/summon_board_playback.gd")
const BoardEffects = preload("res://gacha/wf/summon_board_effects.gd")
const BoardLayout = preload("res://gacha/wf/summon_board_layout.gd")
const Delivery = preload("res://gacha/parcel_delivery.gd")
const BASE = "res://assets/beacon/native"
const BOARD_SPEED = BoardPlayback.BOARD_SPEED
const BOARD_GRAVITY = 2450.0*BOARD_SPEED*BOARD_SPEED*BoardPlayback.VERTICAL_SCALE
const BOARD_DAMPING = 0.1*BOARD_SPEED
const CAMERA_BRAKE_TIME = 0.22
const BOARD_SCREEN_HEIGHT = 1280.0
const BOARD_ARRIVAL_DURATION := 0.26
const BOARD_PIN_SCALE := 3.0
const SCREEN_SHINE_LOOP_FRAMES := 61.0
const ENTRY_APPEAR_START := 46.0
const RAINBOW_FLASH_START := 20.0
const RAINBOW_FLASH_DURATION := 0.23
const REWARD_RAY_TEXTURES := ["amulet_get_i","amulet_get_b","amulet_get_k"]
const BALL_WALL_RADIUS = 39.05
const WALL_BOUNCE = 0.86
var result_rarity = 3
var initial_rarity = 3
var has_promotion = true
var bonus_miss := false
var landing_presented = false
var sound_enabled = true
var presentation_complete = false
var presentation_trace: Dictionary = {}
var presentation_hits: Array[String] = []
var presentation_elapsed = 0.0
var ball_level = 1
var stage = "entry"
var clips: Dictionary = {}
var textures: Dictionary = {}
var removed: Dictionary = {}
var shattered: Dictionary = {}
var impacts: Array = []
var cues_played: Array[String] = []
var board_playback = BoardPlayback.new()
var board_elapsed = 0.0
var board_duration = 0.0
var board_motion_duration = 0.0
var board_exit_start = Vector3.ZERO
var board_exit_screen_y := 0.0
var board_exit_duration = 0.0
var board_exit_velocity = Vector2.ZERO
var board_exit_camera_velocity = 0.0
var board_ball_radius = 0.0
var board_exit_presented = false
var rainbow_elapsed = -1.0
var rainbow_origin = Vector2.ZERO
var total_duration = 0.0
var trace_event = 0
var trace_hit = 0
var ball_position = Vector2.ZERO
var camera_y = 0.0
var initial_camera_y := 0.0
var flash = 0.0
var delivery: Node2D
var wallet := 0
var opening_sky_offset := 0.0
var operator: Dictionary
var ready_to_draw := false
func configure(row: Dictionary, card: Dictionary) -> void:
	operator = card
	initial_rarity = int(row.initial_rarity)
	result_rarity = int(row.final_rarity)
	has_promotion = row.has_promotion
	bonus_miss = row.bonus_miss
	ball_level = initial_rarity-2

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ready_to_draw = true
	delivery = Delivery.new()
	add_child(delivery)
	delivery.setup(result_rarity+1,wallet)
	delivery.hide()
	if not has_promotion and not bonus_miss:
		total_duration = Delivery.DURATION
		_sample_parcel(0.0)
		return
	var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/beacon/physics_traces.json"))
	var band: int = 3 if bonus_miss else result_rarity
	var candidates: Array = bank.traces.filter(func(trace): return int(trace.rarity) == band)
	var selector := maxi(0,int(operator.get("trace_index",0)))
	presentation_trace = BoardLayout.with_orderly_pin_rows(candidates[selector % candidates.size()])
	for group in ["amulet","amulet_get","pin_hit","starting_effect","gacha_screen_shine"]:
		clips[group] = Native.load_clip("native",group,"res://assets/beacon")
	_prepare_board_exit()
	total_duration = board_duration+Delivery.DURATION
	stage = "board"
	_sample_board(0)

func _prepare_board_exit() -> void:
	board_playback.prepare(presentation_trace,initial_rarity-2,result_rarity-2)
	initial_camera_y = BoardPlayback.trace_sample(presentation_trace, 0.0).z
	board_motion_duration = board_playback.trace_to_elapsed(board_playback.motion_end)
	board_exit_start = BoardPlayback.trace_sample(presentation_trace,board_playback.motion_end)
	var last_ball := Vector2(board_exit_start.x,board_exit_start.y)
	var last_focus := board_playback.focus_at(board_motion_duration)
	board_exit_screen_y = (_framed_projection(last_focus,board_exit_start.z,last_ball)*last_ball).y
	var span := minf(1.0/30.0,board_playback.motion_end)
	var previous := BoardPlayback.trace_sample(presentation_trace,board_playback.motion_end-span)
	var motion: Vector3 = (board_exit_start-previous)*BOARD_SPEED/maxf(0.0001,span)
	board_exit_velocity = Vector2(motion.x,motion.y)
	board_exit_camera_velocity = motion.z
	if board_playback.rainbow_time >= 0.0:
		rainbow_elapsed = board_motion_duration
		# The reward peg breaks. Carry the fall through it instead of following its recorded rebound.
		board_exit_velocity.y = absf(board_exit_velocity.y)
		rainbow_origin = Vector2(board_exit_start.x,board_exit_start.y)
		if not board_playback.focus_windows.is_empty() and is_equal_approx(float(board_playback.focus_windows[-1].hit_trace),board_playback.rainbow_time):
			rainbow_origin = board_playback.focus_windows[-1].target
	# Include every animated halo frame, not only the ball center.
	var ball_scale := 3.3 if rainbow_elapsed >= 0.0 else 3.9
	for number in [6,12,18,24,30,36,42,48,55]:
		var texture = _texture("ball_f%04d"%(number+(result_rarity-3)*55))
		var used = texture.get_image().get_used_rect()
		var center = texture.get_size()*0.5
		board_ball_radius = maxf(board_ball_radius,maxf(center.y-used.position.y,used.end.y-center.y)*ball_scale)
	var low = 0.0
	var high = 0.01
	while _exit_screen_y(high)-board_ball_radius <= BOARD_SCREEN_HEIGHT: high *= 2.0
	for i in 30:
		var middle = (low+high)*0.5
		if _exit_screen_y(middle)-board_ball_radius > BOARD_SCREEN_HEIGHT: high=middle
		else: low=middle
	# A trace may already end on the lower edge. Still give the camera time to center.
	board_exit_duration = maxf(high,CAMERA_BRAKE_TIME)
	board_duration = board_motion_duration+board_exit_duration

func _exit_state(seconds: float) -> Vector3:
	var travel = (1.0-exp(-BOARD_DAMPING*seconds))/BOARD_DAMPING
	var x = board_exit_start.x+board_exit_velocity.x*travel
	# The original side walls remain physical walls during the tail fall.
	while x < BALL_WALL_RADIUS or x > 720.0-BALL_WALL_RADIUS:
		if x < BALL_WALL_RADIUS: x=BALL_WALL_RADIUS+(BALL_WALL_RADIUS-x)*WALL_BOUNCE
		else: x=720.0-BALL_WALL_RADIUS-(x-(720.0-BALL_WALL_RADIUS))*WALL_BOUNCE
	var y = board_exit_start.y+board_exit_velocity.y*travel+BOARD_GRAVITY/BOARD_DAMPING*(seconds-travel)
	var camera = board_exit_start.z+board_exit_camera_velocity*CAMERA_BRAKE_TIME*(1.0-exp(-seconds/CAMERA_BRAKE_TIME))
	return Vector3(x,y,camera)

func _exit_screen_y(seconds: float) -> float:
	var state = _exit_state(seconds)
	return state.y-state.z

func board_ball_cleared() -> bool:
	return ball_position.y-camera_y-board_ball_radius > BOARD_SCREEN_HEIGHT

func _process(delta: float) -> void:
	if not presentation_complete: _process_result(delta)

func _process_result(delta: float) -> void:
	var previous: float = presentation_elapsed
	presentation_elapsed += maxf(0.0,delta)
	flash = maxf(0.0,flash-delta*3.8)
	if board_duration > 0.0 and not board_exit_presented:
		if previous <= 0.0:
			_sound("se_entry4")
		if rainbow_elapsed >= 0.0 and previous < rainbow_elapsed and presentation_elapsed >= board_duration:
			# Preserve one visible rainbow impact even after a stalled frame.
			presentation_elapsed = rainbow_elapsed+minf(0.09,board_exit_duration*0.5)
		_sample_board(minf(presentation_elapsed,board_duration))
		if presentation_elapsed < board_duration:
			queue_redraw()
			return
		board_exit_presented = board_ball_cleared()
	_sample_parcel(presentation_elapsed-board_duration)
	queue_redraw()
	if presentation_elapsed >= total_duration:
		presentation_complete = true
		set_process(false)
		finished.emit()


func _sample_parcel(age: float) -> void:
	stage = "parcel"
	ball_level = result_rarity-2
	if not delivery.visible:
		delivery.show()
		_sound("se_join_fall1")
	if not landing_presented and age >= Delivery.IMPACT:
		landing_presented = true
		_sound("se_join_fall2")
	var number: int = [6,12,18,24,30,36,42,48,55][int(presentation_elapsed*12.0)%9] + (ball_level-1)*55
	delivery.sample(age,board_duration>0,_texture("ball_f%04d"%number))


func _peg_position(peg: Array) -> Vector2:
	return BoardPlayback.board_point(float(peg[1]),float(peg[2]))

func _sample_board(elapsed: float) -> void:
	board_elapsed = maxf(0.0,elapsed)
	var at: float = board_playback.motion_end if board_elapsed >= board_motion_duration else board_playback.elapsed_to_trace(board_elapsed)
	var state := BoardPlayback.trace_sample(presentation_trace,at)
	if board_elapsed > board_motion_duration: state = _exit_state(board_elapsed-board_motion_duration)
	ball_position = Vector2(state.x,state.y)
	camera_y = state.z
	while trace_event < presentation_trace.events.size() and float(presentation_trace.events[trace_event][0]) <= at:
		var event: Array = presentation_trace.events[trace_event]
		# Bulk cleanup at the rainbow hit is replaced by the expanding shockwave.
		if rainbow_elapsed >= 0.0 and float(event[0]) >= board_playback.rainbow_time-0.000001: break
		var index = int(event[1])
		var object: Array = presentation_trace.objects[index]
		var point := _peg_position(object)
		removed[index] = true
		# End-of-trace cleanup is not a physical hit.
		var event_ball := BoardPlayback.trace_sample(presentation_trace,float(event[0]))
		if absf(point.x-event_ball.x)<130.0 and absf(point.y-event_ball.y)<130.0*BoardPlayback.VERTICAL_SCALE:
			impacts.append({"point":point,"at":board_playback.trace_to_elapsed(float(event[0])),"kind":str(object[0])})
			if object[0] == "white": _sound("se_pin_hit")
		trace_event += 1
	while trace_hit < presentation_trace.hits.size() and float(presentation_trace.hits[trace_hit][0]) <= at:
		var kind = str(presentation_trace.hits[trace_hit][1])
		presentation_hits.append(kind)
		_sound("se_amulet_hit2" if kind == "rainbow" else "se_amulet_hit1")
		# The trace was recorded from silver, but playback can start with gold.
		# Apply the contact to the displayed tier and respect the committed result.
		var promoted_level := mini(result_rarity-2,3 if kind=="rainbow" else ball_level+1)
		if promoted_level > ball_level:
			ball_level = promoted_level
			flash = 0.0 if ball_level == 3 else 0.6
			_sound("se_exactly_star_last" if ball_level == 3 else "se_exactly_star")
		trace_hit += 1
	if rainbow_elapsed >= 0.0 and board_elapsed >= rainbow_elapsed:
		var wave_age: float = board_elapsed-rainbow_elapsed
		for index in presentation_trace.objects.size():
			if removed.has(index): continue
			var distance: float = rainbow_origin.distance_to(_peg_position(presentation_trace.objects[index]))
			var break_at := minf(BoardEffects.break_age(distance),board_exit_duration*0.8)
			if wave_age < break_at: continue
			removed[index] = true
			shattered[index] = break_at

func _texture(file: String) -> Texture2D:
	if not textures.has(file):
		var dir := "res://assets/promotion" if file.begins_with("ball_f") else BASE
		textures[file] = load(dir.path_join(file+".png"))
	return textures[file]

func _part(file: String, center: Vector2, scale_value: float, tint: Color = Color.WHITE) -> void:
	var texture = _texture(file)
	var size = texture.get_size()*scale_value
	draw_texture_rect(texture,Rect2(center-size/2.0,size),false,tint)

func _clip(name: String, frame: float, transform: Transform2D, tint: Color = Color.WHITE) -> void:
	for pose in clips[name].sample(frame):
		draw_set_transform_matrix(transform*pose.transform)
		draw_texture(pose.texture,Vector2.ZERO,Color(tint,tint.a*float(pose.alpha)))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw() -> void:
	if not ready_to_draw:
		return
	if stage == "board":
		_draw_board()
	elif delivery.ambient < 1.0:
		if board_duration > 0.0:
			_draw_board(false)
		else:
			_draw_board_background(parcel_sky_offset())
			BoardEffects.draw_descent_glints(self,opening_sky_offset+parcel_sky_offset(),0.37*(1.0-delivery.ambient))


func _draw_reward_rays(point: Vector2, zoom: float, rainbow: bool, clock: float) -> void:
	var colors := [Color(0.38,1.0,0.89),Color(1.0,0.95,0.57),Color(1.0,0.34,0.79)]
	var ray_count := 7 if rainbow else 6
	for ray in ray_count:
		var cycle := float(ray)/float(ray_count)
		var beat := pow(0.5+0.5*sin(clock*5.4+cycle*TAU*2.0),1.35)
		var direction := cycle*TAU+clock*(0.84 if rainbow else -0.71)
		var width := lerpf(73.0,140.0,beat)*zoom
		var length := lerpf(182.0,320.0,beat)*zoom
		var tint: Color = colors[ray%3] if rainbow else Color(1.0,lerpf(0.78,0.98,beat),0.27)
		var texture := _texture(REWARD_RAY_TEXTURES[ray%3] if rainbow else "amulet_get_b")
		draw_set_transform(point,direction-PI*0.5)
		draw_texture_rect(BoardEffects.reward_halo,Rect2(-width*0.5,-length*0.23,width,length*1.23),false,Color(tint,0.57+0.36*beat))
		# Keep the atlas accents inside the softer beam and turn their wide ends toward the core.
		draw_set_transform(point,direction+PI*0.5)
		draw_texture_rect(texture,Rect2(-width*0.22,-length*0.78,width*0.44,length*0.73),false,Color(1,1,1,0.15+0.22*beat))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_board_reward_light(peg: Array, projection: Transform2D, zoom: float, index: int) -> void:
	var point := projection*_peg_position(peg)
	if not Rect2(Vector2.ZERO,BoardEffects.BOARD_SIZE).grow(450.0).has_point(point): return
	var rainbow: bool = peg[0] == "rainbow"
	var clock: float = board_elapsed+float(index)*0.17
	BoardEffects.draw_reward_aura(self,point,rainbow,clock,zoom)
	_draw_reward_rays(point,zoom,rainbow,clock)
	BoardEffects.draw_reward_core(self,point,rainbow,clock,zoom)

func _draw_board_peg(peg: Array, projection: Transform2D, zoom: float) -> void:
	var point := projection*_peg_position(peg)
	if point.y < -160 or point.y > 1440 or point.x < -160 or point.x > 880: return
	if peg[0] == "white":
		_part("pin_f0011",point,BOARD_PIN_SCALE*zoom)
	else:
		var offset := 136 if peg[0] == "rainbow" else 0
		_clip("amulet",fmod(board_elapsed*60.0,136.0)+offset,Transform2D(0,Vector2.ONE*4.0*zoom,0,point))

func parcel_sky_offset() -> float:
	var progress := clampf((presentation_elapsed - board_duration) / Delivery.IMPACT, 0.0, 1.0)
	var room := 0.46 - 0.025 - opening_sky_offset - board_sky_offset()
	return clampf(room,0.0,0.11) * progress * (0.38 + 0.62 * progress)

func board_sky_offset() -> float:
	var progress := clampf(board_elapsed / maxf(board_duration, 0.01), 0.0, 1.0)
	var descent := clampf((camera_y - initial_camera_y) / 5100.0, -0.045, 0.115)
	return progress * 0.065 + descent

func _draw_board_background(descent: float) -> void:
	var sky: Texture2D = _texture_from_sky()
	var crop := Rect2(0.24, clampf(0.025 + opening_sky_offset + descent, 0.0, 0.46), 0.53, 0.54)
	draw_texture_rect_region(sky,Rect2(0,0,720,1280),Rect2(crop.position * sky.get_size(), crop.size * sky.get_size()))

func _texture_from_sky() -> Texture2D:
	if not textures.has("storm"):
		textures.storm = preload("res://home/art/labyrinth_sky.webp")
	return textures.storm

func _framed_projection(focus: Dictionary, camera_height: float, ball: Vector2) -> Transform2D:
	var strength: float = focus.get("strength",0.0)
	var camera := Vector2(0,camera_height)
	var center: Vector2 = focus.get("target",camera+Vector2(360,640))-camera
	var zoom := 1.0+strength*0.18
	var pan := (Vector2(360,620)-center).limit_length(138.0)*strength
	var shake := Vector2(sin(board_elapsed*85.0)*flash*9.0,0)
	var projection := Transform2D(0,Vector2.ONE*zoom,0,pan+shake+(1.0-zoom)*center-camera*zoom)
	# Deep traces can reach the bottom before their last hit. Ease the camera
	# into following the ball so there is always room to fall into the desk shot.
	var depth := maxf(0.0,(projection*ball).y-500.0)
	projection.origin.y += 80.0*(1.0-exp(-depth/80.0))-depth
	return projection

func board_projection(focus: Dictionary) -> Transform2D:
	var projection := _framed_projection(focus,camera_y,ball_position)
	if board_elapsed > board_motion_duration:
		var progress := clampf((board_elapsed-board_motion_duration)/board_exit_duration,0.0,1.0)
		var screen: Vector2 = projection*ball_position
		projection.origin.x += (Delivery.MATCH_POINT.x-screen.x)*smoothstep(0.0,1.0,progress)
		# Both Y endpoints are fixed. Blending from the moving ball made it reverse.
		projection.origin.y += lerpf(board_exit_screen_y,Delivery.MATCH_POINT.y,progress)-screen.y
	return projection

func _draw_board(with_orb: bool = true) -> void:
	var descent := 0.0 if with_orb else parcel_sky_offset()
	_draw_board_background(board_sky_offset() + descent)
	if ball_level >= 2:
		# The authored gold and rainbow edge-light loops start at zero-based frames 11 and 72.
		var shine_frame := 11.0+float(ball_level-2)*SCREEN_SHINE_LOOP_FRAMES+fposmod(board_elapsed*60.0,SCREEN_SHINE_LOOP_FRAMES)
		_clip("gacha_screen_shine",shine_frame,Transform2D.IDENTITY.scaled(Vector2.ONE*(2.0/3.0)),Color(1,1,1,0.88))
	BoardEffects.draw_updraft(self,board_elapsed+descent*12.0)
	var focus: Dictionary = board_playback.focus_at(board_elapsed)
	var strength: float = focus.get("strength",0.0)
	var featured: int = focus.get("object_index",-1)
	var projection := board_projection(focus)
	var zoom := projection.x.x
	for i in presentation_trace.objects.size():
		var peg: Array = presentation_trace.objects[i]
		if peg[0] != "white" and i != featured and not removed.has(i):
			_draw_board_reward_light(peg,projection,zoom,i)
	var drawn_pins: Dictionary = {}
	for i in presentation_trace.objects.size():
		if removed.has(i) or i == featured: continue
		var peg: Array = presentation_trace.objects[i]
		if peg[0] == "white":
			var point := _peg_position(peg)
			if drawn_pins.has(point): continue
			drawn_pins[point] = true
		_draw_board_peg(peg,projection,zoom)
	if strength > 0.0:
		BoardEffects.draw_focus(self,projection*Vector2(focus.target),strength)
		if featured >= 0 and not removed.has(featured):
			var peg: Array = presentation_trace.objects[featured]
			_draw_board_reward_light(peg,projection,zoom*(1.0+0.16*strength),featured)
			_draw_board_peg(peg,projection,zoom)
	for effect in impacts:
		var age: float = board_elapsed-float(effect.at)
		var name := "pin_hit" if effect.kind == "white" else "amulet_get"
		var last_frame := 15.0 if name == "pin_hit" else 19.0
		var frame := 1.0+age*60.0
		if age < 0.0 or frame > last_frame: continue
		var point: Vector2 = projection*Vector2(effect.point)
		_clip(name,frame,Transform2D(0,Vector2.ONE*(0.55 if name == "pin_hit" else 1.0)*zoom,0,point))
	if rainbow_elapsed >= 0.0 and board_elapsed >= rainbow_elapsed:
		var wave_age: float = board_elapsed-rainbow_elapsed
		var wave_origin: Vector2 = projection*rainbow_origin
		BoardEffects.draw_rainbow_wave(self,wave_origin,wave_age,zoom)
		if wave_age < RAINBOW_FLASH_DURATION:
			var glow_opacity := 0.84*(1.0-smoothstep(0.09,RAINBOW_FLASH_DURATION,wave_age))
			_clip("amulet_get",RAINBOW_FLASH_START+wave_age*60.0,Transform2D(0,Vector2.ONE*0.70*zoom,0,wave_origin),Color(1,1,1,glow_opacity))
		var drawn_fragments: Dictionary = {}
		for i: int in shattered:
			var age: float = wave_age-float(shattered[i])
			if age > BoardEffects.SHARD_DURATION: continue
			var peg: Array = presentation_trace.objects[i]
			var point := projection*_peg_position(peg)
			if not Rect2(-120,-120,960,1520).has_point(point) or drawn_fragments.has(point): continue
			drawn_fragments[point] = true
			BoardEffects.draw_shards(self,point,age,i,str(peg[0]))
	if not with_orb:
		return
	var number = [6,12,18,24,30,36,42,48,55][int(board_elapsed*12.0)%9]+(ball_level-1)*55
	var arrival_scale := 1.0
	var arrival_opacity := 1.0
	if board_elapsed < BOARD_ARRIVAL_DURATION:
		var progress: float = board_elapsed/BOARD_ARRIVAL_DURATION
		var first: Array = presentation_trace.frames[0]
		var origin := projection*BoardPlayback.board_point(float(first[1]),float(first[2]))
		var appear_frame := ENTRY_APPEAR_START+progress*19.0
		_clip("starting_effect",appear_frame,Transform2D(0,Vector2.ONE*0.52,0,origin),Color(1,1,1,0.72*(1.0-smoothstep(0.56,1.0,progress))))
		BoardEffects.draw_ball_arrival(self,origin,progress,ball_level)
		arrival_scale = lerpf(0.76,1.0,smoothstep(0.0,0.52,progress))
		arrival_opacity = smoothstep(0.0,0.28,progress)
	_part("ball_f%04d"%number,projection*ball_position,(3.3+flash)*zoom*arrival_scale,Color(1.0,1.0,1.0,arrival_opacity))
	if flash > 0: draw_rect(Rect2(0,0,720,1280),Color(1,0.94,0.76,flash*0.32))

func _sound(cue: String) -> void:
	cues_played.append(cue)
	if not sound_enabled: return
	var path = BASE.path_join("audio/"+cue+".mp3")
	if not ResourceLoader.exists(path): return
	var player := AudioStreamPlayer.new()
	player.bus = &"Effects"
	player.stream = load(path)
	player.volume_db = -8.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
