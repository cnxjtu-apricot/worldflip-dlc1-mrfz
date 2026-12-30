extends Node3D
## Sliding bar stool and cantilevered writing shelf at the long window.
const Pull := preload("res://home/window_pull.gd")
const WALNUT := Color("#704d3b")
const BRASS := Color("#d49846")
const IRON := Color("#383639")
const PIPING := Color("#9f7954")
const LEATHER := Color("#28544e")
var extension := Node3D.new()
const Seat := preload("res://home/seat_motion.gd")
const PARKED := Vector3(Seat.PARK,0.,Seat.TRACK_Z)
const DOCK := Vector3(Seat.DOCK,0.,Seat.TRACK_Z)
const FULL := Seat.HEIGHT
var stool := Node3D.new()
var cushion := Node3D.new()
var stool_grip: MeshInstance3D
var seat_shade := ShaderMaterial.new()
var carriage := Node3D.new()
var grip: MeshInstance3D
const TEA := Vector3(1.603,.9305,-.757)
var _paint := {}
var floor_shade := ShaderMaterial.new()
var pad_shade := ShaderMaterial.new()

func _shade(parent: Node3D, target: ShaderMaterial, at: Vector3, size: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var surface := MeshInstance3D.new()
	surface.mesh = plane
	target.shader = preload("res://home/nook_shade.gdshader")
	surface.material_override = target
	surface.position = at
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(surface)

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	if not _paint.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = .92
		mat.metallic_specular = .09
		_paint[tint] = mat
	part.material_override = _paint[tint]
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _round(parent: Node3D, at: Vector3, r: float, h: float, color: Color, top := 1.) -> MeshInstance3D:
	var cut := CylinderMesh.new()
	cut.radial_segments = 40
	cut.rings = 1
	cut.top_radius = r*top
	cut.bottom_radius = r
	cut.height = h
	return _piece(parent,cut,at,color)

func _rail(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var cut := BoxMesh.new()
	cut.size = size
	return _piece(self,cut,at,color)

func _leaf(at: Vector3, size: Vector3, tint: Color) -> void:
	var piece := _rail(at,size,tint)
	piece.reparent(extension,false)

func _pull_loop() -> void:
	# Join the D-pull below the piping. Box-section brackets are
	# tucked under the lip, away from both the moving skirt and hand.
	var hub := Seat.GRIP
	stool_grip = _round(stool,hub,Seat.RADIUS,Seat.HALF*2.,Color("#463735"))
	stool_grip.rotation.z = PI*.5
	stool_grip.name = "SeatGrip"
	for side: float in [-1.,1.]:
		var tip := hub+Vector3.RIGHT*(Seat.HALF+.004)*side
		var foot := Vector3(tip.x*.82,.568,.098)
		var knee := Vector3(tip.x,.584,tip.z-.022)
		for pair in [[foot,knee],[knee,tip]]:
			var a: Vector3 = pair[0]
			var b: Vector3 = pair[1]
			var link := BoxMesh.new()
			link.size = Vector3(.016,a.distance_to(b)+.012,.015)
			_piece(stool,link,(a+b)*.5,BRASS).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
		var ferrule := BoxMesh.new()
		ferrule.size = Vector3(.016,.031,.033)
		_piece(stool,ferrule,tip,BRASS)

func _ready() -> void:
	stool.name = "WindowStool"
	add_child(stool)
	extension.name = "PulloutShelf"
	add_child(extension)
	# The foot rides in a flush channel. Stem and cushion form one rigid
	# assembly from floor to leather, including the camera-side handle.
	cushion.name = "SeatTop"
	stool.add_child(cushion)
	cushion.position.y = FULL
	var bearing := (PARKED+DOCK)*.5
	var slide := DOCK-PARKED
	var axis := -atan2(slide.z,slide.x)
	# Flush inlay, kept below the boot tread on the last two steps.
	for r in [[.00020,.116,IRON],[.00052,.082,WALNUT],[.00084,.031,IRON]]:
		_rail(bearing+Vector3.UP*r[0],Vector3(slide.length()+.19,.0002,r[1]),r[2]).rotation.y = axis
	for row in [[.026,.153,.025,IRON,.94],[.044,.132,.017,PIPING,.72],[.074,.075,.056,IRON,.65],
			[.161,.043,.154,IRON,1.],[.237,.046,.016,BRASS,1.]]:
		_round(stool,Vector3.UP*row[0],row[1],row[2],row[3],row[4])
	_round(stool,Vector3.UP*.007,.122,.014,IRON)
	_round(stool,Vector3.UP*.350,.036,.228,PIPING)
	_round(stool,Vector3.UP*.458,.041,.014,IRON)
	_round(cushion,Vector3.DOWN*.144,.030,.098,BRASS)
	_pull_loop()
	for row in [[-.109,.048,.053,IRON,1.7],[-.074,.135,.026,WALNUT,1.2],[-.055,.164,.013,BRASS,1.],
			[-.031,.164,.042,LEATHER,1.04],[-.012,.171,.006,Color("#68a599"),1.],
			[-.005,.171,.010,Color("#417168"),.94]]:
		_round(cushion,Vector3.UP*row[0],row[1],row[2],row[3],row[4])
	_shade(cushion,seat_shade,Vector3.UP*.00035,Vector2(.317,.317))
	seat_shade.set_shader_parameter("cushion",true)
	# Two wall brackets leave the entire knee and boot arc free.
	for z in [-.855,-.14]:
		_rail(Vector3(1.704,.703,z),Vector3(.049,.33,.046),IRON)
		_rail(Vector3(1.623,.832,z),Vector3(.174,.024,.046),IRON)
		_rail(Vector3(1.62,.744,z),Vector3(.204,.026,.026),PIPING).rotation.z = -.91
		_leaf(Vector3(1.35,.855,z),Vector3(.48,.019,.032),IRON)
		_leaf(Vector3(1.25,.842,z),Vector3(.25,.008,.021),BRASS)
	_rail(Vector3(1.611,.879,-.495),Vector3(.229,.077,.84),WALNUT)
	_rail(Vector3(1.611,.921,-.495),Vector3(.23,.019,.84),Color("#d6b17f"))
	_rail(Vector3(1.691,.937,-.495),Vector3(.019,.026,.819),WALNUT)
	_leaf(Vector3(1.277,.881,-.495),Vector3(.467,.032,.82),WALNUT)
	_leaf(Vector3(1.277,.883,-.495),Vector3(.472,.006,.823),PIPING)
	_leaf(Vector3(1.277,.898,-.495),Vector3(.475,.016,.83),Color("#d6b17f"))
	# The extending ledge is out of the aisle while she walks past.
	_leaf(Vector3(1.264,.907,-.43),Vector3(.402,.002,.57),Color("#654837"))
	_leaf(Vector3(1.264,.9082,-.43),Vector3(.39,.001,.557),Color("#8e6952"))
	# A leather grip with brass cheeks. Its posts share the leaf origin
	# so contact never drifts when the cabin camera changes.
	carriage.name = "GripPlungers"
	extension.add_child(carriage)
	_leaf(Vector3(Pull.BAR.x,.9063,Pull.BAR.z),Vector3(.029,.001,.168),IRON)
	grip = _round(carriage,Pull.BAR,Pull.RADIUS,2.*Pull.HALF,Color("#413537"))
	grip.name = "ShelfGrip"
	grip.rotation.x = PI*.5
	for side: float in [-1.,1.]:
		var post := Pull.BAR+Vector3.BACK*side*Pull.HALF
		_round(carriage,post,.014,.009,BRASS).rotation.x = PI*.5
		_round(carriage,post+Vector3.DOWN*.020,.009,.039,BRASS)
		_round(extension,post+Vector3.DOWN*.038,.014,.006,PIPING)
	var tea := TEA
	for row in [[.002,.069,.004,WALNUT,1.],[.007,.051,.009,Color("#c1a284"),1.26],
			[.012,.065,.003,Color("#f5e2bf"),1.],[.056,.041,.086,Color("#407978"),1.1],
			[.093,.045,.009,BRASS,1.],[.1,.046,.006,Color("#ebd6b0"),1.],[.103,.04,.001,WALNUT,1.]]:
		_round(self,tea+Vector3.UP*row[0],row[1],row[2],row[3],row[4])
	var handle := TorusMesh.new()
	handle.outer_radius = .030
	handle.inner_radius = .019
	_piece(self,handle,tea+Vector3(-.045,.055,0),Color("#356760")).rotation.x = PI*.5
	_shade(self,floor_shade,Vector3(.26,.001,.0),Vector2(3.,3.68))
	_shade(extension,pad_shade,Vector3(1.264,.909,-.43),Vector2(.389,.556))
	pad_shade.set_shader_parameter("leather",true)
	place(0.)

func light_window(daylight: Vector4) -> void:
	var tint := Color("#fff3e9")*daylight.x+Color.WHITE*daylight.y \
		+ Color("#ffddbf")*daylight.z+Color("#b4bdd9")*daylight.w
	for swatch: Color in _paint:
		_paint[swatch].albedo_color = swatch*tint

func place(arrive: float, reach := 0., boots: Array[Node3D] = [], hip := Vector3.ZERO) -> void:
	extension.position.x = Pull.offset(reach)
	# The grip returns into its recessed channel once the fingers open,
	# clearing the elbow before any weight rests on the leather.
	carriage.position.y = -.052*smoothstep(.456,.58,reach)
	stool.position = PARKED.lerp(DOCK,arrive)
	var d := hip-stool.position
	seat_shade.set_shader_parameter("base",Vector2(hip.x,hip.z))
	seat_shade.set_shader_parameter("weight",smoothstep(.74,.91,reach)*(1.-smoothstep(.012,.18,Vector2(d.x,d.z).length())))
	pad_shade.set_shader_parameter("weight",smoothstep(.77,.998,reach))
	pad_shade.set_shader_parameter("press",smoothstep(.30,.44,reach)*(1.-smoothstep(.85,.956,reach)))
	floor_shade.set_shader_parameter("base",Vector2(stool.position.x,stool.position.z))
	if boots.size()==2:
		var centers := PackedVector2Array()
		var h := Vector2.ZERO
		for i in 2:
			var p := boots[i].to_global(Vector3(.0,-.077,.04))
			centers.append(Vector2(p.x,p.z))
			h[i] = p.y
		floor_shade.set_shader_parameter("feet",centers)
		floor_shade.set_shader_parameter("heels",h)
