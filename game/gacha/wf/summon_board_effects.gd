extends RefCounted
## Screen-space effects for the 720 × 1280 recruitment board.

const BOARD_SIZE := Vector2(720.0,1280.0)
const WAVE_DURATION := 0.52
const WAVE_LAUNCH := 0.025
const WAVE_SPEED := 4200.0
const SHARD_DURATION := 0.29
const ANGLE_STEP := 2.39996323
const SPECTRUM_SEGMENTS := 64
const SPECTRUM_RADII := [0.78,0.91,0.968,1.0,1.036,1.093,1.17]
const SPECTRUM_ALPHA := [0.0,0.12,0.45,0.94,0.51,0.14,0.0]

static var focus_veil := make_radial([0.0,0.13,0.25,0.43,0.68,1.0],[
	Color(0.008,0.016,0.060,0.0),Color(0.008,0.016,0.060,0.0),
	Color(0.008,0.016,0.060,0.33),Color(0.008,0.016,0.060,0.65),
	Color(0.008,0.016,0.060,0.76),Color(0.008,0.016,0.060,0.81),
])
static var glow := make_radial([0.0,0.27,0.62,1.0],[
	Color(1.0,1.0,1.0,0.88),Color(1.0,1.0,1.0,0.43),
	Color(1.0,1.0,1.0,0.15),Color(1.0,1.0,1.0,0.0),
])
static var reward_halo := make_radial([0.0,0.14,0.29,0.49,0.73,1.0],[
	Color(1.0,1.0,1.0,1.0),Color(1.0,1.0,1.0,0.89),Color(1.0,1.0,1.0,0.63),
	Color(1.0,1.0,1.0,0.34),Color(1.0,1.0,1.0,0.12),Color(1.0,1.0,1.0,0.0),
])
static var wave_edge := make_wave_edge()

static func draw_descent_glints(canvas: Node2D, descent: float, opacity: float) -> void:
	if opacity <= 0.0:
		return
	for i in 10:
		var x := 27.0 + fposmod(float(i)*213.0,666.0)
		var y := fposmod(float(i)*227.0-descent*(3700.0+float(i%3)*490.0),1320.0)-20.0
		var length := 13.0+float(i%4)*8.0
		canvas.draw_line(Vector2(x,y),Vector2(x,y+length),Color(0.60,0.84,1.0,opacity*0.57),1.5,true)

static func draw_updraft(canvas: Node2D, elapsed: float) -> void:
	var channel := Color(0.39,0.68,1.0,0.29)
	canvas.draw_texture_rect(glow,Rect2(-48.0,-320.0,176.0,1920.0),false,channel)
	canvas.draw_texture_rect(glow,Rect2(592.0,-320.0,176.0,1920.0),false,channel)
	for index in 6:
		var lane := floorf(float(index)*0.5)
		var edge := 14.0+lane*28.0
		var x := edge if index%2 == 0 else BOARD_SIZE.x-edge
		var length := 374.0+float(index%3)*63.0
		var y := fposmod(BOARD_SIZE.y+float(index)*311.0-elapsed*(330.0+lane*55.0),BOARD_SIZE.y+length)-length
		var tint := Color(0.32,0.88,1.0,0.82) if index%2 == 0 else Color(0.56,0.75,1.0,0.82)
		canvas.draw_texture_rect(reward_halo,Rect2(x-26.0,y,52.0,length),false,tint)
		canvas.draw_texture_rect(reward_halo,Rect2(x-3.5,y,7.0,length),false,Color(0.92,0.99,1.0,0.92))
	for index in 12:
		var seed := float(index)
		var y := fposmod(BOARD_SIZE.y+seed*173.0-elapsed*(70.0+float(index%4)*24.0),BOARD_SIZE.y+44.0)-22.0
		var x := 53.0+fposmod(seed*143.0,BOARD_SIZE.x-106.0)+sin(seed*2.1+y*0.005)*18.0
		var opacity := 0.27+0.26*(0.5+sin(seed+elapsed*2.6)*0.5)
		canvas.draw_circle(Vector2(x,y),1.2+float(index%4)*0.48,Color(0.71,0.93,1.0,opacity),true,-1.0,true)

static func draw_reward_aura(canvas: Node2D, point: Vector2, rainbow: bool, clock: float, zoom: float) -> void:
	var pulse := 0.5+0.5*sin(clock*3.6)
	var radius := ((225.0 if rainbow else 202.0)+30.0*pulse)*zoom
	var tint := Color(0.67,0.58,1.0,0.75) if rainbow else Color(1.0,0.89,0.39,0.81)
	canvas.draw_texture_rect(reward_halo,centered_square(point,radius),false,tint)
	if rainbow:
		var shift := Vector2.from_angle(clock*1.15)*(44.0+18.0*pulse)*zoom
		canvas.draw_texture_rect(glow,centered_square(point+shift,150.0*zoom),false,Color(1.0,0.37,0.82,0.79))
		canvas.draw_texture_rect(glow,centered_square(point-shift,150.0*zoom),false,Color(0.38,1.0,0.90,0.79))

static func draw_reward_core(canvas: Node2D, point: Vector2, rainbow: bool, clock: float, zoom: float) -> void:
	var pulse := 0.5+0.5*sin(clock*4.8)
	var tint := Color(1.0,0.97,1.0,0.99) if rainbow else Color(1.0,0.99,0.80,0.99)
	canvas.draw_texture_rect(reward_halo,centered_square(point,(70.0+20.0*pulse)*zoom),false,tint)
	for index in 5:
		var cycle := float(index)/5.0
		var flare := smoothstep(0.3,0.9,0.5+0.5*sin(clock*5.6+cycle*TAU))
		var ray := Vector2.from_angle(cycle*TAU+clock*0.9)
		var center := point+ray*(67.0+19.0*flare)*zoom
		var color := spectrum(cycle+clock*0.12,0.47,flare) if rainbow else Color(1.0,0.98,0.62,flare)
		draw_fragment(canvas,center,ray,(6.0+6.0*flare)*zoom,color)

static func draw_ball_arrival(canvas: Node2D, point: Vector2, progress: float, tier: int) -> void:
	if progress < 0.0 or progress >= 1.0: return
	var opening := smoothstep(0.0,0.46,progress)
	var light := smoothstep(0.0,0.08,progress)*(1.0-smoothstep(0.28,1.0,progress))
	var tint := Color(0.72,0.91,1.0)
	match tier:
		2: tint = Color(1.0,0.84,0.43)
		3: tint = Color(0.79,0.65,1.0)
	var center := point+Vector2(0.0,-16.0-27.0*progress)
	var radius := lerpf(22.0,93.0,opening)
	var bloom := Vector2(radius*1.45,48.0+14.0*opening)
	canvas.draw_texture_rect(glow,Rect2(center-bloom,bloom*2.0),false,Color(tint,0.70*light))
	draw_arrival_ring(canvas,center,Vector2(radius,radius*0.17),Color(tint,0.72*light),3.0)
	draw_arrival_ring(canvas,center+Vector2(0.0,7.0),Vector2(radius*0.81,radius*0.12),Color(0.92,0.98,1.0,0.47*light),1.4)
	for index in 8:
		var ray := Vector2.from_angle(float(index)*ANGLE_STEP+0.3)
		var offset := ray*Vector2(radius*0.84,30.0+55.0*progress)
		var spark := center+offset
		var color := spectrum(float(index)/8.0,0.55,light) if tier == 3 else Color(tint,light)
		canvas.draw_line(spark-ray*12.0,spark,Color(color,0.45*light),1.4,true)
		draw_fragment(canvas,spark,ray,4.6+float(index%3)*0.9,color)

static func draw_arrival_ring(canvas: Node2D, point: Vector2, radii: Vector2, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for index in 41:
		points.append(point+Vector2.from_angle(float(index)*TAU/40.0)*radii)
	canvas.draw_polyline(points,color,width,true)

static func draw_focus(canvas: Node2D, point: Vector2, strength: float) -> void:
	var amount := clampf(strength,0.0,1.0)
	if amount <= 0.0: return
	var far_corner := Vector2(maxf(point.x,BOARD_SIZE.x-point.x),maxf(point.y,BOARD_SIZE.y-point.y))
	var veil_radius := maxf(820.0,far_corner.length())
	canvas.draw_texture_rect(focus_veil,centered_square(point,veil_radius),false,Color(1.0,1.0,1.0,amount))
	canvas.draw_texture_rect(glow,centered_square(point,162.0),false,Color(0.44,0.78,1.0,0.24*amount))
	var radius := lerpf(110.0,79.0,amount)
	canvas.draw_arc(point,radius,0.0,TAU,56,Color(0.55,0.82,1.0,0.15*amount),2.0,true)
	for quadrant in 4:
		var angle := float(quadrant)*TAU/4.0-0.49
		canvas.draw_arc(point,radius,angle,angle+0.48,12,Color(0.85,0.96,1.0,0.41*amount),2.0,true)

static func break_age(distance: float) -> float:
	return WAVE_LAUNCH+maxf(0.0,distance)/WAVE_SPEED

static func draw_rainbow_wave(canvas: Node2D, origin: Vector2, age: float, zoom: float = 1.0) -> void:
	if age < 0.0 or age >= WAVE_DURATION: return
	var shade := 0.62*(1.0-smoothstep(0.17,0.48,age))
	canvas.draw_rect(Rect2(Vector2.ZERO,BOARD_SIZE),Color(0.016,0.025,0.090,shade))
	var radius := maxf(0.0,(age-WAVE_LAUNCH)*WAVE_SPEED*zoom)
	var energy := 1.0-smoothstep(0.28,WAVE_DURATION,age)
	if radius > 1.0:
		var transform := Transform2D(age*0.38,Vector2.ONE*radius,0.0,origin)
		canvas.draw_mesh(wave_edge,null,transform,Color(1.0,1.0,1.0,energy))
	var bloom := 0.62*(1.0-smoothstep(0.055,0.27,age))
	canvas.draw_texture_rect(glow,centered_square(origin,(111.0+290.0*age)*zoom),false,Color(0.77,0.71,1.0,bloom))
	var flare := 1.0-smoothstep(0.043,0.16,age)
	if flare > 0.0:
		var spread := (105.0+400.0*age)*zoom
		var center := 37.0*zoom
		var white := Color(0.91,0.96,1.0,0.89*flare)
		var horizontal := Vector2(spread,center)
		var vertical := Vector2(center,spread*0.84)
		canvas.draw_texture_rect(glow,Rect2(origin-horizontal,horizontal*2.0),false,white)
		canvas.draw_texture_rect(glow,Rect2(origin-vertical,vertical*2.0),false,white)
	var spark := smoothstep(0.0,0.055,age)*(1.0-smoothstep(0.22,0.46,age))
	for index in 12:
		var ray := Vector2.from_angle(float(index)*ANGLE_STEP)
		var reach := (42.0+age*(516.0+float(index%5)*154.0))*zoom
		var size := (5.0+float(index%4))*(0.43+spark*0.57)*zoom
		var point := origin+ray*reach
		var tint := spectrum(float(index)/12.0,0.32,0.94*spark)
		canvas.draw_line(point-ray*(22.0*zoom+size),point,Color(tint,0.72*tint.a),2.4*zoom,true)
		draw_fragment(canvas,point,ray,size,tint)

static func draw_shards(canvas: Node2D, point: Vector2, age: float, index: int, rarity: String) -> void:
	var duration := 0.20 if rarity == "white" else SHARD_DURATION
	if age < 0.0 or age >= duration: return
	var progress := age/duration
	var opacity := 1.0-smoothstep(0.16,1.0,progress)
	var count := 3 if rarity == "white" else 6
	var turn := fmod(float(index)*ANGLE_STEP,TAU)
	for i in count:
		var seed := index*13+i*29
		var angle := turn+float(i)*TAU/float(count)+(float(seed%9)-4.0)*0.12
		var ray := Vector2.from_angle(angle)
		var speed := 92.0+float(seed%7)*16.0
		var center := point+ray*(7.0+age*speed)+Vector2(0.0,age*age*120.0)
		var size := (4.0+float(seed%5)*0.9)*(1.0-progress*0.48)
		var tint := Color(0.74,0.86,0.99,0.82*opacity)
		match rarity:
			"golden": tint = Color(1.0,0.81,0.38,0.88*opacity)
			"rainbow": tint = spectrum(float(seed%21)/21.0,0.45,0.93*opacity)
		canvas.draw_line(center-ray*size*2.4,center,Color(tint,0.32*tint.a),1.0,true)
		draw_fragment(canvas,center,ray.rotated(age*5.5),size,tint)

static func draw_fragment(canvas: Node2D, center: Vector2, ray: Vector2, size: float, tint: Color) -> void:
	var side := ray.orthogonal()*size*0.45
	var points := PackedVector2Array([center+ray*size,center+side,center-ray*size*0.62,center-side])
	canvas.draw_colored_polygon(points,tint)

static func centered_square(point: Vector2, radius: float) -> Rect2:
	var half_size := Vector2.ONE*radius
	return Rect2(point-half_size,half_size*2.0)

static func spectrum(hue: float, saturation: float, alpha: float) -> Color:
	return Color.from_hsv(fmod(hue+0.76,1.0),saturation,1.0,alpha)

static func make_radial(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var stops := Gradient.new()
	stops.offsets = offsets
	stops.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = stops
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1.0,0.5)
	return texture

static func make_wave_edge() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var stride := SPECTRUM_SEGMENTS+1
	for band in SPECTRUM_RADII.size():
		for index in stride:
			var cycle := float(index)/SPECTRUM_SEGMENTS
			vertices.append(Vector2.from_angle(cycle*TAU)*float(SPECTRUM_RADII[band]))
			var saturation := 0.22 if band == 3 else 0.58
			colors.append(spectrum(cycle,saturation,float(SPECTRUM_ALPHA[band])))
	for band in SPECTRUM_RADII.size()-1:
		for index in SPECTRUM_SEGMENTS:
			var here := band*stride+index
			var next := here+stride
			indices.append_array(PackedInt32Array([here,next,next+1,here,next+1,here+1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
