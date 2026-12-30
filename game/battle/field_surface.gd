extends RefCounted
## The board, route inset, and deployment view share one set of pieces.
const Water := preload("res://battle/channel_profile.gd")
const PAVING := preload("res://battle/ground.gdshader")
const Maps := preload("res://battle/maps.gd")
const Relief := preload("res://battle/field_relief.gd")
const Biome := Maps.Biome

static var boundaries := {}

# Read a side by x+y (inward, downward). The sum increases monotonically
# from the vertical wall through the shoulder to the edge of the drain.
# Project the original painting along this contour using signed distance
# and arc length, with tangent interpolation at the bends.
const SAMPLES := 512
const SPAN := 1400.

static func _side(rim: PackedVector2Array, shoulder: float, slot: int, image: Image) -> void:
	var line := PackedVector2Array([Vector2(Maps.Painted.SIDE_PX,-64.)])
	for i in rim.size():
		var p := rim[-1-i] if slot==0 else rim[i]
		if p.y<shoulder-.01: continue
		if slot==1: p.x = Maps.PAINT_RECT.size.x-p.x
		if p.x<=360.: line.append(p)
	var lengths := PackedFloat32Array([line[0].y])
	var axes := PackedVector2Array()
	for i in line.size():
		if i>0: lengths.append(lengths[-1]+line[i].distance_to(line[i-1]))
		var before := line[maxi(0,i-1)].direction_to(line[i])
		var after := line[i].direction_to(line[mini(i+1,line.size()-1)])
		axes.append((before+after).normalized())
	var k := 1
	for i in SAMPLES:
		var sum := i*SPAN/(SAMPLES-1)
		while k<line.size()-1 and (line[k].x+line[k].y)<sum: k += 1
		var a := line[k-1]
		var b := line[k]
		var weight := clampf(inverse_lerp(a.x+a.y,b.x+b.y,sum),0.,1.)
		var u := lerpf(lengths[k-1],lengths[k],weight)
		var t := axes[k-1].lerp(axes[k],weight).normalized()
		image.set_pixel(i,slot,Color(lerpf(a.x,b.x,weight),u,t.x,t.y))

static func projection(level: Dictionary) -> ImageTexture:
	var key := "%s/%d"%[level.world,level.edition]
	if not boundaries.has(key):
		boundaries[key] = ImageTexture.create_from_image(projection_image(level))
	return boundaries[key]

static func projection_image(level: Dictionary) -> Image:
	var z: float = level.zoom
	var image := Image.create(SAMPLES,3,false,Image.FORMAT_RGBAF)
	var rim: PackedVector2Array = Transform2D(0.,Vector2.ONE*z,0.,-Maps.PAINT_RECT.position)*level.rim
	for side in 2: _side(rim,level.shoulder_y*z-Maps.PAINT_RECT.position.y,side,image)
	for i in SAMPLES:
		var x := Maps.PAINT_RECT.size.x*i/(SAMPLES-1)
		var top := 220.
		for k in range(1,rim.size()):
			var a := rim[k-1]
			var b := rim[k]
			if x>=minf(a.x,b.x) and x<=maxf(a.x,b.x) and a.x!=b.x:
				top = minf(top,remap(x,a.x,b.x,a.y,b.y))
		image.set_pixel(i,2,Color(top,0.,0.,1.))
	return image


# The image already contains both banks. This mask adds light only inside
# the measured water, never a second course or a projected terrain tile.
static var tracks := {}

static func _stroke(ink: PackedByteArray, p:Vector2, radius:float, lane:int) -> void:
	var r2:=radius*radius
	for y in range(maxi(0,floori(p.y-radius)),mini(254,ceili(p.y+radius)+1)):
		for x in range(maxi(0,floori(p.x-radius)),mini(180,ceili(p.x+radius)+1)):
			var w:=1.-Vector2(x+.5,y+.5).distance_squared_to(p)/r2
			var at:=(y*180+x)*3+lane
			if w>0. and w*255.>ink[at]: ink[at]=int(w*255.)

static func _tracks(level:Dictionary) -> Texture2D:
	var key:=Vector2i(level.site,level.edition)
	if tracks.has(key): return tracks[key]
	var ink:=PackedByteArray()
	ink.resize(180*254*3)
	if level.site==0:
		for s: Dictionary in level.solids:
			if s.kind!="river": continue
			var count:=maxi(1,ceili(s.a.distance_to(s.b)*level.zoom/7.))
			for i in range(count+1):
				var p:Vector2=s.a.lerp(s.b,float(i)/count)*level.zoom-Maps.PAINT_RECT.position
				_stroke(ink,p*.25,s.radius*level.zoom*.25,2)
	if level.site==2:
		for s: Dictionary in level.solids:
			if s.kind not in ["winch","hatch","edge"]: continue
			var steps:=maxi(1,ceili(s.a.distance_to(s.b)*level.zoom/9.))
			for i in steps+1:
				var p:Vector2=s.a.lerp(s.b,float(i)/steps)*level.zoom-Maps.PAINT_RECT.position
				_stroke(ink,p*.25,s.radius*level.zoom*.25+4.,0)
	for lane in level.water.size():
		# One mask texel covers 4x4 screen pixels. Keep a dry fringe for
		# bilinear filtering at every wall, even near a curved mouth.
		var bounds:Rect2=level.water[lane].bounds
		var start:Vector2=(bounds.position*level.zoom-Maps.PAINT_RECT.position)*.25
		var end:Vector2=(bounds.end*level.zoom-Maps.PAINT_RECT.position)*.25
		for y in range(maxi(0,floori(start.y)),mini(254,ceili(end.y))):
			for x in range(maxi(0,floori(start.x)),mini(180,ceili(end.x))):
				var point:Vector2=(Vector2(x*4+2,y*4+2)+Maps.PAINT_RECT.position)/level.zoom
				var clearance:=Water.room(level,lane,point)
				ink[(y*180+x)*3+lane]=int(255.*smoothstep(5.65,19.,clearance))
	var tex:=ImageTexture.create_from_image(Image.create_from_data(180,254,false,Image.FORMAT_RGB8,ink))
	tracks[key]=tex
	return tex

static var lane_maps := {}

# Deposit wear on the ground just outside the traffic bearing surface.
# Geometry for the lane edges and the approach light is shared with the
# live curve, including its two tangents at the elevated join.
static func _wear(level: Dictionary) -> Texture2D:
	var key:=Vector2i(level.site,level.edition)
	if lane_maps.has(key): return lane_maps[key]
	var ink:=PackedByteArray()
	ink.resize(180*254*3)
	for rail: Dictionary in level.skies+level.ground_routes:
		if rail.has("ramp") and rail.ramp>=0: continue
		var deck: Curve2D = rail.get("deck",rail.curve)
		var span: float = (rail.approach.length if rail.has("conduit") else deck.get_baked_length())*level.zoom
		var count := ceili(span/5.)
		for i in count+1:
			var s:=float(i)/count*span
			var p: Vector2 = deck.sample_baked(s/level.zoom)*level.zoom-Maps.PAINT_RECT.position
			var width: float = rail.width*.177
			var fade := .63+.37*smoothstep(0.,48.,minf(s,span-s))
			_stroke(ink,p*.25,(width+2.9)*fade,0 if rail.has("deck") else 1)
	lane_maps[key] = ImageTexture.create_from_image(Image.create_from_data(180,254,false,Image.FORMAT_RGB8,ink))
	return lane_maps[key]

static func prepare(ground: TextureRect, level: Dictionary, _paper_scale := 0.0) -> void:
	var shader := ShaderMaterial.new()
	shader.shader = PAVING
	shader.set_shader_parameter("panel",level.panel)
	shader.set_shader_parameter("lower_crop",level.lower_crop)
	shader.set_shader_parameter("boundary",projection(level))
	shader.set_shader_parameter("site",level.site)
	shader.set_shader_parameter("wear",_wear(level))
	if level.site in [0,1,2]: shader.set_shader_parameter("track_bed",_tracks(level))
	if level.site==9:
		for slab:Dictionary in level.solids:
			if slab.kind!="slab": continue
			var mid:Vector2=(slab.a+slab.b)*(.5*level.zoom)-Maps.PAINT_RECT.position
			shader.set_shader_parameter(slab.id,Vector4(mid.x,mid.y,slab.a.distance_to(slab.b)*.5*level.zoom,slab.radius*level.zoom))
	if level.site==2:
		var a: Vector2 = level.apron.position*level.zoom-Maps.PAINT_RECT.position
		var b: Vector2 = level.apron.end*level.zoom-Maps.PAINT_RECT.position
		shader.set_shader_parameter("deck_rect",Vector4(a.x,a.y,b.x,b.y))
	shader.set_shader_parameter("shoulder",level.shoulder_y*level.zoom-Maps.PAINT_RECT.position.y)
	shader.set_shader_parameter("drain",Vector2(level.drain_center.x,level.drain_half_width)*level.zoom)
	ground.texture = Biome.ground(level)
	ground.material = shader
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground.show_behind_parent = true
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.position = Maps.PAINT_RECT.position
	ground.size = Maps.PAINT_RECT.size
	ground.clip_contents = true
