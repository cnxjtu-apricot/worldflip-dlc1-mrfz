extends RefCounted
## 60 Hz sword animation and directional FEVER air currents.
const ROOT := "res://battle/native/"
const Clip := preload("res://assets/promotion/native_effect_clip.gd")
const PF := preload("res://battle/native/power_flip_data.gd")
var clips := {}
const Meter := preload("res://battle/table_meter.gd")
var phase := "hidden"
var phase_age := 0.0
var directions := [Vector2.UP,Vector2.UP,Vector2.UP,Vector2.UP]
var pulse := [0.0,0.0,0.0,0.0]

func clip(group: String, name_: String) -> RefCounted:
	var key := group + "/" + name_
	if not clips.has(key):
		clips[key] = Clip.load_clip(group,name_,ROOT.trim_suffix("/"))
	return clips[key]

func paint(canvas: Control, field: Transform2D, data: RefCounted, frame: float, at: Vector2, scale_by: float, opacity := 1.0) -> void:
	var mount := field * Transform2D(0,Vector2.ONE * scale_by,0,at)
	for pose in data.render_poses(floori(frame)):
		canvas.draw_set_transform_matrix(mount * pose.transform)
		canvas.draw_texture(pose.texture,Vector2.ZERO,Color(1,1,1,pose.alpha*opacity))
	canvas.draw_set_transform_matrix(field)

func sword_clip(rank: int) -> RefCounted:
	return clip("pf_spin","powerflip_attack_spin_"+PF.LEVEL_NAMES[rank])

func sword_life(rank: int) -> float:
	var end: Dictionary = sword_clip(rank).sequence("end")
	return PF.duration("sword",rank) + (float(end.end-end.begin+1)/60.0 if not end.is_empty() else 0.12)

func draw_sword(canvas: Control, field: Transform2D, rank: int, age: float, at: Vector2) -> void:
	var native := sword_clip(rank)
	var duration := PF.duration("sword",rank)
	var frame := age*60.0
	var start: Dictionary = native.sequence("start")
	var loop: Dictionary = native.sequence("loop")
	var end: Dictionary = native.sequence("end")
	if age >= duration:
		# PF1's source timeline has no end sequence. The host repeats the native
		# frames during its final 0.12-second opacity fade.
		frame = end.begin-1 + (age-duration)*60.0 if not end.is_empty() else fposmod(frame,native.duration_frames)
	elif frame >= start.end:
		frame = loop.begin-1 + fposmod(frame-start.end,loop.end-loop.begin+1)
	var scale_by := PF.sword_radius(rank)/float([0,76.3,102.1,101.7][rank])
	paint(canvas,field,native,frame,at,scale_by,minf(1,(sword_life(rank)-age)/.12))

func reset() -> void:
	phase = "hidden"
	phase_age = 0.0
	pulse.fill(0.0)
	directions.fill(Vector2.UP)

func advance_panels(board: Control, dt: float) -> void:
	var lit: bool = board.fever.remaining > 0
	if lit and phase in ["hidden","close"]:
		phase = "open"
		phase_age = 0
	elif not lit and phase in ["open","active"]:
		phase = "close"
		phase_age = 0
	phase_age += dt
	if phase == "open" and phase_age >= .6:
		phase = "active"
		phase_age -= .6
	elif phase == "close" and phase_age >= .2:
		phase = "hidden"
	if phase == "hidden": return
	for i in board.level.ports.size():
		pulse[i] = maxf(0,pulse[i]-dt)
		var origin: Vector2 = board.level.ports[i]/board.zoom
		var direction := Meter.aim(board,origin)
		if direction.is_zero_approx():
			directions[i]=Vector2.UP
			continue
		directions[i]=direction
		if not lit: continue
		for team: Dictionary in board.teams:
			if team.highland or team.has("ground_run") or not team.get("ride",{}).is_empty() or team.members.is_empty() or team.recover > 0 or team.panel_ready > board.clock: continue
			if origin.distance_squared_to(team.at) <= 23.0**2:
				team.vel = directions[i]*650.0*board.launch_speed_scale
				team.panel_ready = board.clock+.4
				pulse[i] = 10.0/60
				board.panel_hits += 1

func draw_panels(board: Control, field: Transform2D) -> void:
	if phase == "hidden": return
	var opacity := minf(1,phase_age/.15) if phase == "open" else (maxf(0,1-phase_age/.2) if phase == "close" else 1.)
	for i in board.level.ports.size():
		Meter.current(board,field,i,directions[i],opacity,pulse[i]*6.)
	board.draw_set_transform_matrix(field)

func draw_gauges(board: Control, canvas: Control) -> void:
	const Plate := preload("res://ui/ship_plate.gd")
	var origin := Vector2(462,1138)
	var active: bool = board.fever.remaining>0.0
	var ink := Plate.RUST if active else Plate.CLOTH
	var value := "%.1f 秒" % board.fever.remaining if active else "%d / %d" % [int(board.fever.points),ceili(board.fever.threshold)]
	canvas.draw_string(Plate.display_face(),origin+Vector2(0,31),"FEVER",HORIZONTAL_ALIGNMENT_LEFT,-1,24,ink)
	canvas.draw_string(Plate.display_face(),origin+Vector2(82,31),value,HORIZONTAL_ALIGNMENT_RIGHT,153,22,ink)
	board._hud_meter(origin+Vector2(0,42),Vector2(235,12),board.fever.ratio(),ink)
