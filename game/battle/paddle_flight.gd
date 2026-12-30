extends RefCounted
## Launch feedback from game/scripts/expedition/squad_motion_visual.gd.
## Keep the native wind_pressure.gdshader and sample actual travelled points.
## Use the project's halo and soft light textures for the pulse and wake.
const WIND := preload("res://battle/native/wind_pressure.gdshader")
const HALO := preload("res://assets/beacon/native/starting_effect_a.png")
const LIGHT := preload("res://assets/beacon/native/starting_effect_e.png")
const LIFE := .74
const PULSE := .35
const STEP := 3.
const LIMIT := 92
var winds := {}


func begin(board, team: Dictionary) -> void:
	team.launch_trace = {"start":board.clock,"origin":team.at,"path":PackedVector2Array([team.at])}
	if DisplayServer.get_name()=="headless" or winds.has(team.id): return
	var wind := Sprite2D.new()
	wind.name = "LaunchPressure%d" % team.id
	wind.texture = LIGHT
	wind.show_behind_parent = true
	wind.hide()
	var material := ShaderMaterial.new()
	material.shader = WIND
	wind.material = material
	board.add_child(wind)
	winds[team.id] = wind


func advance(board) -> void:
	for team: Dictionary in board.teams:
		if not team.has("launch_trace"): continue
		var trace: Dictionary = team.launch_trace
		if team.members.is_empty() or team.recover>0. or board.clock-trace.start>=LIFE:
			team.erase("launch_trace")
			continue
		var path: PackedVector2Array = trace.path
		var from := path[-1]
		var distance: float = from.distance_to(team.at)/board.HostScale
		if distance>48.:
			path.clear()
			path.append(team.at)
		else:
			# The host appends a point at each physical substep. Only the
			# flippers substep here, so resample long flight steps by distance.
			var count := floori(distance/STEP)
			for i in count:
				path.append(from.lerp(team.at,float(i+1)/count))
			while path.size()>LIMIT: path.remove_at(0)


func draw(board, field: Transform2D) -> void:
	for wind: Sprite2D in winds.values(): wind.hide()
	for team: Dictionary in board.teams:
		if not team.has("launch_trace") or team.members.is_empty() or team.recover>0. or team.highland: continue
		var trace: Dictionary = team.launch_trace
		var age: float = board.clock-trace.start
		if age<0. or age>=LIFE: continue
		var unit: float = board.HostScale
		if age<PULSE:
			var t := age/PULSE
			var radius := (18.+32.*t)*unit
			var alpha := minf(1.,(1.-t)*1.5)
			board.draw_set_transform_matrix(field*Transform2D(0.,trace.origin))
			board.draw_texture_rect(HALO,Rect2(-radius,-radius,2.*radius,2.*radius),false,Color(.7,1.,.9,alpha*.68))
			if t<.24:
				board.draw_texture_rect(LIGHT,Rect2(-radius,-radius,2.*radius,2.*radius),false,Color(.7,.98,1.,(.24-t)*2.))
		_wake(board,field,trace.path,minf(1.,(LIFE-age)/.26),unit)
		var power := smoothstep(555.,925.,team.vel.length()/(unit*board.launch_speed_scale))
		if power<=0. or not winds.has(team.id): continue
		var wind: Sprite2D = winds[team.id]
		var scale := Vector2(88,92)*unit/LIGHT.get_size()
		wind.transform = field*Transform2D(team.vel.angle(),scale,0.,team.at+Vector2(0,5)*unit)
		wind.material.set_shader_parameter("intensity",power)
		wind.material.set_shader_parameter("phase",fposmod(board.clock,TAU))
		wind.show()
	board.draw_set_transform_matrix(field)


static func _wake(board, field: Transform2D, path: PackedVector2Array, opacity: float, unit: float) -> void:
	if path.size()<2: return
	var head := path[0]
	for i in range(1,path.size()):
		var tip := path[i]
		var fade := opacity*smoothstep(0.,.55,float(i)/path.size())
		var size := Vector2(head.distance_to(tip)*2.2,unit*7.)
		var center := (head+tip)*.5-Vector2(0,8)*unit
		board.draw_set_transform_matrix(field*Transform2D(head.angle_to_point(tip),center))
		board.draw_texture_rect(LIGHT,Rect2(-size*.5,size),false,Color(.12,.58,.82,fade*.22))
		size.y = unit*3.2
		board.draw_texture_rect(LIGHT,Rect2(-size*.5,size),false,Color(.28,.82,.99,fade*.83))
		head = tip
