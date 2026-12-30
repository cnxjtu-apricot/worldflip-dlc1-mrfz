extends SubViewport
## Small orthographic prop on the rover's roof. The yoke turns around a
## fixed vertical axis and the reflector pitches on its own horizontal axle.
## The native signal shot and the idle pulses use the same moving feed.
const FX := preload("res://gacha/wf/summon_board_effects.gd")
const FILE := preload("res://assets/interface/cabin_review/dispatch.png")
const DARK := Color("#2a2429")
const STEEL := Color("#635751")
const RAIL := Color("#897970")
const LIGHT := Color("#eed9bd")
const IVORY := Color("#fff4df")
const AMBER := Color("#ee8e1a")
const PIVOT := Vector3(0,.765,0)
const FEED := Vector3(0,0,.758)
const ELEVATION := .145
const SPAN := 1.92
const MIDDLE := .67
const ORIGIN := Vector2(96,96+MIDDLE*100*cos(ELEVATION))
const CYCLE := 6.8
var axle := Node3D.new()
var bowl := Node3D.new()
var _surface := SurfaceTool.new()
var _clock := 0.
var _idle := 0.
var _ping := 0.

func _ready() -> void:
	name = "SignalDish"
	own_world_3d = true
	size = Vector2i(336,336)
	gui_disable_input = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SPAN
	var centre := Vector3.UP*MIDDLE
	camera.position = centre + Vector3(0,sin(ELEVATION),cos(ELEVATION))*4.
	camera.rotation.x = -ELEVATION
	var world := Environment.new()
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("#fcebe0")
	world.ambient_light_energy = .7
	camera.environment = world
	add_child(camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40.,-32.,0.)
	key.light_energy = .78
	add_child(key)
	axle.name = "Turntable"
	add_child(axle)
	bowl.name = "Reflector"
	bowl.position = PIVOT
	axle.add_child(bowl)
	_yoke()
	_reflector()
	steer(0,0,0)

func _commit(parent: Node3D) -> void:
	_surface.index()
	var skin := MeshInstance3D.new()
	skin.mesh = _surface.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.metallic_specular = .23
	paint.roughness = .63
	skin.material_override = paint
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(skin)
	_surface.clear()

func _triangle(a: Vector3,b: Vector3,c: Vector3,n: Vector3,colour: Color) -> void:
	_surface.set_normal(n)
	_surface.set_color(colour)
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)

func _rod(a: Vector3,b: Vector3,r: float,colour: Color,sides := 10) -> void:
	var axis := (b-a).normalized()
	var radial := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
	for i in sides:
		var u := radial.rotated(axis,i*TAU/sides)
		var v := radial.rotated(axis,(i+1)*TAU/sides)
		var normal := (u+v).normalized()
		_triangle(a,a+u*r,a+v*r,-axis,colour)
		_triangle(a+u*r,a+v*r,b+v*r,normal,colour)
		_triangle(a+u*r,b+v*r,b+u*r,normal,colour)
		_triangle(b,b+v*r,b+u*r,axis,colour)

func _yoke() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rod(Vector3.DOWN*.069,Vector3.UP*.036,.194,DARK,28)
	_rod(Vector3.DOWN*.025,Vector3.UP*.015,.201,RAIL,28)
	_rod(Vector3.UP*.036,Vector3.UP*.117,.128,STEEL,20)
	_rod(Vector3.UP*.07,Vector3.UP*.102,.131,AMBER,20)
	for side: int in [-1,1]:
		var p := Vector3(.434*side,.131,-.01)
		var q := Vector3(.724*side,.387,0.)
		var end := Vector3(.724*side,PIVOT.y,0.)
		for j in 2:
			var k := Vector3.BACK*.05*j
			var radius := .082 if j==0 else .041
			var colour := DARK if j==0 else RAIL
			_rod(k+Vector3.UP*.131,k+p,radius,colour,6)
			_rod(k+p,k+q,radius,colour,6)
			_rod(k+q,k+end,radius,colour,6)
		_rod(q.lerp(p,.14)+Vector3.BACK*.084,q.lerp(p,.88)+Vector3.BACK*.084,.018,AMBER)
		var axis := Vector3.RIGHT*side
		_rod(end-axis*.152,end+axis*.061,.125,DARK,20)
		_rod(end+axis*.045,end+axis*.076,.091,STEEL,20)
		_rod(end+axis*.073,end+axis*.081,.063,AMBER,20)
		_rod(end+axis*.077,end+axis*.091,.031,IVORY,14)
	_rod(Vector3(-.136,.131,.021),Vector3(.136,.131,.021),.109,STEEL,6)
	_rod(Vector3(-.06,.131,.121),Vector3(.06,.131,.121),.018,AMBER)
	_commit(axle)

func _shell(radius: float,angle: float) -> Vector3:
	return Vector3(radius*cos(angle),radius*sin(angle),.57*radius*radius-.182)

func _reflector() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		var a := i*TAU/64.
		var b := (i+1)*TAU/64.
		for step in 6:
			var r := step*.106
			var u := _shell(r,a)
			var v := _shell(r,b)
			var s := _shell(r+.106,a)
			var t := _shell(r+.106,b)
			var normal := (s-u).cross(t-u).normalized()
			var finish := LIGHT.lerp(IVORY,step*.14)
			if i%16>=8: finish = finish.darkened(.065)
			_triangle(u,s,t,normal,finish)
			if step>0: _triangle(u,t,v,normal,finish)
			if i%8==0:
				_rod(u,s,.016,STEEL,6)
				_rod(u+Vector3.BACK*.015,s+Vector3.BACK*.015,.006,RAIL,5)
		var edge := _shell(.636,a)
		var next := _shell(.636,b)
		_rod(edge-Vector3.BACK*.035,next-Vector3.BACK*.035,.048,DARK,7)
		_rod(edge,next,.022,RAIL,6)
		if i%8==0:
			_rod(edge-Vector3.BACK*.035,edge+Vector3.BACK*.026,.042,STEEL)
			_rod(edge+Vector3.BACK*.026,edge+Vector3.BACK*.038,.015,IVORY)
		if i%16==4:
			_rod(_shell(.51,a),FEED*.75,.012,DARK,7)
			_rod(_shell(.51,a),_shell(.51,a)+Vector3.BACK*.037,.032,RAIL)
			_rod(edge-Vector3.BACK*.04,next-Vector3.BACK*.04,.056,AMBER,7)
	_rod(Vector3.FORWARD*.19,Vector3.FORWARD*.113,.116,STEEL,20)
	_rod(Vector3.FORWARD*.12,Vector3.FORWARD*.08,.078,DARK,20)
	_rod(Vector3.FORWARD*.081,FEED*.884,.033,STEEL,16)
	_rod(FEED*.72,FEED*.963,.091,DARK,18)
	_rod(FEED*.763,FEED*.812,.094,RAIL,18)
	_rod(FEED*.881,FEED*.971,.094,AMBER,18)
	_rod(FEED*.963,FEED,.065,IVORY,18)
	_commit(bowl)

func steer(delta: float,focus: float,elapsed: float) -> void:
	# Local clock never touches a gameplay random stream. A confirmed pull
	# slews to the vertical transmitter, and cannot leave an idle file in flight.
	_idle = smoothstep(.52,1.,focus)*(1.-smoothstep(0.,.36,elapsed))
	if elapsed<=.0: _clock += delta*_idle
	var cycle := fposmod(_clock,CYCLE)
	var lock_on := smoothstep(.0,1.02,elapsed)
	axle.rotation.y = -1.02*cos(TAU*cycle/CYCLE)*(1.-lock_on)
	bowl.rotation.x = -lerpf(.66+.11*sin(cycle*TAU/CYCLE),1.21,lock_on)
	_ping = (1.-smoothstep(.0,.62,absf(cycle-2.92)))*_idle

func feed_offset() -> Vector2:
	var v := axle.transform*bowl.transform*FEED
	return Vector2(v.x,-v.y*cos(ELEVATION)+v.z*sin(ELEVATION))*100.

func paint(canvas: CanvasItem,base: Vector2,reveal: float) -> void:
	var extent := Vector2.ONE*(SPAN*100.)
	var height := extent.y*reveal
	var clip := Rect2(Vector2.ZERO,Vector2(size.x,size.y*reveal))
	var region := Rect2(base-ORIGIN*Vector2(1,reveal),Vector2(extent.x,height*reveal))
	canvas.draw_texture_rect_region(get_texture(),region,clip)
	if _idle<=.0: return
	var emitter := base+feed_offset()
	var light := Vector2.ONE*(12.+18.*_ping)
	canvas.draw_texture_rect(FX.glow,Rect2(emitter-light,light*2.),false,Color(.25,1.,1.,.7*_idle))
	var direction := (emitter-base+Vector2(0,75)).angle()
	for i in 2:
		var phase := fposmod(_clock*.73+i*.5,1.)
		var distance := 27.+phase*79.
		var strength := sin(phase*PI)*_idle
		canvas.draw_arc(emitter,distance,direction-.47,direction+.47,32,Color(.34,.92,1.,strength*.17),3.,true)
		canvas.draw_arc(emitter,distance,direction-.47,direction+.47,32,Color(.5,.98,1.,strength*.89),1.2,true)
	_dispatch(canvas,base)

func _dispatch(canvas: CanvasItem,base: Vector2) -> void:
	var t := fposmod(_clock,CYCLE)-2.52
	if t<.0 or t>2.69: return
	var ripple := base+Vector2(156,-231)
	if t<1.34:
		for i in 2:
			var age := fposmod(t+i*.4,.8)/.8
			var points := PackedVector2Array()
			for j in 41:
				points.append(ripple+Vector2.from_angle(j*TAU/40.)*Vector2(37,15)*age)
			canvas.draw_polyline(points,Color(.17,.85,1.,sin(age*PI)*.72*_idle),1.1,true)
	for i in 3:
		var age := (t-i*.32)/1.95
		if age<=.0 or age>=1.: continue
		var alpha := smoothstep(.0,.15,age)*(1.-smoothstep(.68,.98,age))*_idle
		var dir := Vector2(sin(age*6.+i*1.96)*17.,220.*age*age+53.*age)
		var centre := ripple+dir
		var tint := Color(1.,.85,.56,.7*alpha)
		canvas.draw_texture_rect(FX.glow,Rect2(centre-Vector2(3,66),Vector2(6,77)),false,tint)
		canvas.draw_texture_rect(FX.glow,Rect2(centre-Vector2(34,30),Vector2(68,60)),false,Color(tint,.56*alpha))
		var extent := FILE.get_size()*(.22 if i!=1 else .426)
		var pose := Transform2D(.29*sin(age*8.+i),centre)
		var uv := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		var quad := PackedVector2Array()
		for p in uv: quad.append(pose*((p-Vector2(.5,.5))*extent))
		canvas.draw_polygon(quad,PackedColorArray([Color(1,1,1,alpha)]),uv,FILE)
