extends Node2D
## All authored points are in 470 × 836 local coordinates. Only the transparent parcel
## surfaces enter the cloth deformation; the clean desk has its own rigid transform.
const DESK = preload("res://assets/beacon/desk_clean.webp")
const CLOTH = preload("res://assets/beacon/parcel_cloth.webp")
const LINING = preload("res://assets/beacon/interior.webp")
const SLIDER = preload("res://assets/beacon/slider.png")
const FOOTER = preload("res://assets/beacon/footer.webp")
const Glow = preload("res://gacha/wf/summon_board_effects.gd")
const FireShader = preload("res://gacha/parcel_flame.gdshader")
const CLOTH_RECT := Rect2(12,207,443,333)
const PIVOT := Vector2(235,538.83)
const LOGICAL_SCALE := Vector2(720.0/470,1280.0/836)
const ZIP_HUES := {4:Color("#bf80ff"), 5:Color("#ffcc5a"), 6:Color("#ff942e")}
const POINTS := [ # closed x/y, fully open x/upper y/lower y
	Vector4(0,444,0,444), Vector4(50,420,50,444),
	Vector4(84,397,55,442), Vector4(110,382,80,386), Vector4(140,370,111,356),
	Vector4(170,357,146,340), Vector4(201,344,181,325), Vector4(234,330,218,306),
	Vector4(268,317,254,300), Vector4(303,302,294,297), Vector4(340,289,334,290),
	Vector4(371,276,368,281), Vector4(401,266,401,266),
	Vector4(424,284,424,284), Vector4(470,315,470,315),
]
const FRONT_Y := [444.,444.,442.,426.,422.,426.,435.,434.,428.,417.,397.,363.,266.,284.,315.]
const LAYERS := [0., 0.28, 0.64, 0.86, 1.]
const INSIDE_RECT := Rect2(52,261,354,186)
const COLS := 86
var progress := 0.0
var animating := false
var upper: ArrayMesh
var lower: ArrayMesh
var inner: ArrayMesh
var slider := Vector2(90,393)
var lamp := 0.0
var tier := 4
var delivery_height := 0.0
var delivery_alpha := 1.0
var delivery_scale := 1.0
var burst_age := -1.0
var burst_emitted := false
var camera := Node2D.new()
var desk := Node2D.new()
var carrier := Node2D.new()
var back_shell := MeshInstance2D.new()
var lining := MeshInstance2D.new()
var glow_strip := MeshInstance2D.new()
var front_shell := MeshInstance2D.new()
var hardware := Node2D.new()
var afterglow := Node2D.new()
var flame_material := ShaderMaterial.new()


func _ready() -> void:
	scale = LOGICAL_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(camera)
	desk.draw.connect(_draw_desk)
	camera.add_child(desk)
	camera.add_child(carrier)
	back_shell.texture = CLOTH
	lining.texture = LINING
	front_shell.texture = CLOTH
	flame_material.shader = FireShader
	glow_strip.material = flame_material
	for layer in [back_shell, lining, glow_strip, front_shell, hardware]:
		carrier.add_child(layer)
	hardware.draw.connect(_draw_hardware)
	camera.add_child(afterglow)
	afterglow.draw.connect(_draw_discharge)
	set_delivery(delivery_height, delivery_alpha, delivery_scale)
	set_tier(tier)
	set_progress(progress)


func set_tier(value: int) -> void:
	tier = clampi(value, 4, 6)
	flame_material.set_shader_parameter("tier", tier)


## Positive height lifts only the parcel. Its footprint is anchored at (360,825) on screen.
func set_delivery(height: float, opacity := 1.0, parcel_scale := 1.0) -> void:
	delivery_height = height
	delivery_alpha = clampf(opacity, 0, 1)
	delivery_scale = maxf(0.001, parcel_scale)
	carrier.position = PIVOT * (1.0-delivery_scale) - Vector2(0, height/LOGICAL_SCALE.y)
	carrier.scale = Vector2.ONE*delivery_scale
	carrier.modulate.a = delivery_alpha
	desk.queue_redraw()


func set_progress(value: float) -> void:
	progress = clampf(value,0,1)
	if not carrier.is_inside_tree():
		return
	upper = _make_surface(-1)
	lower = _make_surface(1)
	inner = _make_surface(0)
	back_shell.mesh = upper
	front_shell.mesh = lower
	lining.mesh = inner
	glow_strip.mesh = _make_light_strip()
	glow_strip.visible = progress > 0.01
	var raw_x := lerpf(84.0,401.0,progress)
	var seam := _station(raw_x)
	slider = Vector2(seam.x,seam.y) + Vector2(6,-4)
	if progress <= 0:
		burst_emitted = false
		burst_age = -1.0
		camera.position = Vector2.ZERO
	elif progress == 1.0 and not burst_emitted:
		burst_emitted = true
		burst_age = 0.0
	hardware.queue_redraw()
	afterglow.queue_redraw()
	set_process(progress > 0)


func _process(delta: float) -> void:
	lamp += delta
	flame_material.set_shader_parameter("clock", lamp)
	if burst_age >= 0:
		burst_age += delta
		# One kick and one eased return. Every pixel of the desk shares this transform.
		var phase := clampf(burst_age / 0.14, 0, 1)
		camera.position = Vector2(-1.5, 2.5)*sin(PI*phase)*(1.0-phase)
		if burst_age > 0.50:
			burst_age = -1.0
	hardware.queue_redraw()
	afterglow.queue_redraw()


func _station(x: float) -> Vector4:
	var left := 0
	while left < POINTS.size()-2 and POINTS[left+1].x < x:
		left += 1
	var a: Vector4 = POINTS[left]
	var b: Vector4 = POINTS[left+1]
	var k := clampf((x-a.x)/(b.x-a.x),0,1)
	var shut := lerpf(a.y,b.y,k)
	var opened_x := lerpf(a.z,b.z,k)
	var upper_y := lerpf(a.w,b.w,k)
	var lower_y := lerpf(FRONT_Y[left],FRONT_Y[left+1],k)
	var traveled := (84.0 + 317.0*progress-x)/77.0
	var opening := smoothstep(0,1,traveled) * smoothstep(0,0.14,progress)
	var seam_x := lerpf(x,opened_x,opening)
	return Vector4(seam_x,lerpf(shut,upper_y,opening),lerpf(shut,lower_y,opening),shut)


func _make_surface(side: int) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var rows := LAYERS.size() if side != 0 else 2
	for col in COLS+1:
		var x := float(col)/COLS*470.0
		var seam := _station(x)
		for row in rows:
			var level: float = LAYERS[row] if side != 0 else float(row)
			var point: Vector2
			var source: Vector2
			var shade := 1.0
			if side == 0:
				point = Vector2(seam.x,lerpf(seam.y,seam.z,level))
				source = (point-INSIDE_RECT.position)/INSIDE_RECT.size
			else:
				var anchor := CLOTH_RECT.position.y if side < 0 else CLOTH_RECT.end.y
				var old_y := lerpf(anchor,seam.w,level)
				var weight := smoothstep(0.38,1.0,level)
				var y := seam.y if side < 0 else seam.z
				point = Vector2(x+(seam.x-x)*weight,old_y+(y-seam.w)*weight)
				source = (Vector2(x,old_y)-CLOTH_RECT.position)/CLOTH_RECT.size
				shade -= minf((seam.z-seam.y)/130.0,1.0)*weight*0.08
			vertices.push_back(point)
			uv.push_back(source)
			colors.push_back(Color(shade,shade,shade))
			if col < COLS and row < rows-1:
				var i := col*rows+row
				indices.append_array([i,i+rows,i+1,i+1,i+rows,i+rows+1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result


func _make_light_strip() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(65):
		var t := float(i)/64.0
		var seam := _station(84.0+317*t)
		var opening := smoothstep(0.3,18,seam.z-seam.y)
		# Bury the bottom of the light in the front lip. The opaque front cloth
		# naturally clips it as the two sides move apart.
		var base := Vector2(seam.x,seam.z+2.0)
		var reach := lerpf(30.0,110.0,sin(t*PI)) if tier == 6 else lerpf(12.0,39.0,sin(t*PI))
		vertices.append_array([base-Vector2(0,reach*opening),base])
		uv.append_array([Vector2(t,0),Vector2(t,1)])
		var color := Color(1,1,1,opening)
		colors.append_array([color,color])
		if i < 64:
			var idx := i*2
			indices.append_array([idx,idx+2,idx+1,idx+1,idx+2,idx+3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh


func _draw_desk() -> void:
	if animating:
		# Do not draw the old purchase controls underneath the translucent arrival.
		desk.draw_texture_rect_region(DESK,Rect2(0,0,470,708),Rect2(0,0,940,1416))
		desk.draw_texture_rect(FOOTER,Rect2(0,708,470,128),false)
	else:
		desk.draw_texture_rect(DESK,Rect2(0,0,470,836),false)
	var height_ratio := clampf(delivery_height/320.0,0,1)
	var shade := (1.0-height_ratio*0.82)*delivery_alpha
	var width := 225.0 * lerpf(0.5,1.0,delivery_scale)
	var corner := Vector2(PIVOT.x-width,476)
	desk.draw_texture_rect(Glow.glow,Rect2(corner,Vector2(width*2,82)),false,Color(0.015,0.02,0.025,0.65*shade))


func _draw_hardware() -> void:
	var hue: Color = ZIP_HUES[tier]
	# The teeth run along both new cloth boundaries; each tooth stops at the slider.
	if progress > 0:
		for i in 101:
			var x := 84.0+i*3.17
			var seam := _station(x)
			var spread := smoothstep(0.6,11.0,seam.z-seam.y)
			if spread <= 0.0: continue
			for y: float in [seam.y,seam.z]:
				hardware.draw_line(Vector2(seam.x-0.6,y-0.8),Vector2(seam.x+0.1,y+1.1),Color(hue,spread*0.83),1.1,true)
		var hot := slider+Vector2(-5,3)
		var beam := Vector2(13,9) * (1.0-smoothstep(0.84,1.0,progress))
		hardware.draw_texture_rect(Glow.glow,Rect2(hot-beam,beam*2),false,Color(hue,0.82))
		if tier == 6:
			_draw_embers()
	# The camera-facing hardware and orange strap rotate around the slider pin as a single piece.
	var swing := -0.41*smoothstep(0.02,0.7,progress) - sin(progress*PI*3.2)*0.12*sin(progress*PI)
	hardware.draw_set_transform(slider,swing,Vector2.ONE)
	hardware.draw_texture_rect(SLIDER,Rect2(-44,-13,62,165),false)
	hardware.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_embers() -> void:
	for i in 25:
		var seam := _station(100.0+fposmod(float(i)*83.73,281.0))
		var fuel := smoothstep(3.0,28.0,seam.z-seam.y)
		if fuel <= 0:
			continue
		var age := fposmod(lamp*(0.62+0.02*(i%7))+float(i)*0.618,1.0)
		var point := Vector2(seam.x+11.0*sin(age*3.5+i),seam.y-age*(55.0+5.0*(i%9)))
		var ink := Color("#ffd57a")
		ink.a = fuel*sin(age*PI)
		hardware.draw_line(point,point+Vector2(1.2,2.0+2.1*(i%3)),ink,1.4,true)


func _draw_discharge() -> void:
	if burst_age < 0:
		return
	var midpoint := Vector2(236,347)
	var u := clampf(burst_age/0.46,0,1)
	var radius := lerpf(13,431,1.0-pow(1.0-u,1.75))
	var alpha := (1.0-smoothstep(0.32,1,u))*(0.52 if tier==4 else 0.74 if tier==5 else 0.98)
	var shape := Transform2D(-0.08,Vector2(radius,radius*0.78),0,midpoint)
	afterglow.draw_mesh(Glow.wave_edge,null,shape,Color(1,1,1,alpha))
	var ext := Vector2(155.0,49.0)*(1.0+u)
	afterglow.draw_texture_rect(Glow.glow,Rect2(midpoint-ext,ext*2.0),false,Color(1.0,0.89,0.72,alpha*(1.0-smoothstep(0.06,0.35,u))))
