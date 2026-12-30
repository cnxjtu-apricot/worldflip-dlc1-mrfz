extends RefCounted
## Ground squads can use the elevated shortcuts on their upward flight.
const Biome := preload("res://battle/biome.gd")
# Both ramps are optional. A normal crossing stays on the ground unless
# it reaches the actual foot travelling uphill, or the player aims there.
static func target(board, at: Vector2) -> Dictionary:
	for rail: Dictionary in board.level.skies:
		if at.distance_to(rail.entry*board.zoom)<=maxf(30.,rail.width*.64):
			return {"at":rail.entry,"ramp":rail.id}
	return {}

static func aim(board, team: Dictionary, goal: Dictionary) -> void:
	team.ramp_id = int(goal.get("ramp",-1))
	team.ramp_until = board.clock+1.0
	team.road_id = int(goal.get("road",-1))
	team.road_until = board.clock+1.


static func riding(team: Dictionary) -> bool:
	return not team.get("ride",{}).is_empty()

static func clear(team: Dictionary) -> void:
	team.ride = {}
	team.ramp_id = -1

static func advance(board, team: Dictionary, dt: float) -> bool:
	if not riding(team):
		if board.clock < team.get("ramp_lock",-1.): return false
		var z: float = board.zoom
		for rail: Dictionary in board.level.skies:
			var aimed: bool = team.get("ramp_id",-1)==rail.id and board.clock<=team.get("ramp_until",-1.)
			var heading: Vector2 = team.vel.normalized()
			if not aimed and (team.vel.y>=-120. or heading.dot(rail.direction)<.48): continue
			var p: Vector2 = team.at
			var entry: Vector2 = rail.entry
			var radius: float = rail.width*(.59 if aimed else .40)/z
			if p.distance_squared_to(entry)>radius*radius: continue
			team.ride = {"id":rail.id,"offset":0.,"speed":clampf(team.vel.length()*z,610.,990.)/z}
			team.ramp_id = -1
			team.contacts.clear()
			# The uphill run already sounded at the mouth. A side entry
			# at this point is a new contact.
			if not (aimed and p.is_equal_approx(entry) and team.get("road_lock",-1.)>board.clock):
				board.play_bumper(false)
			break
	if not riding(team): return false
	var ride: Dictionary = team.ride
	var ramp: Dictionary = board.level.skies[ride.id]
	var curve: Curve2D = ramp.curve
	var speed: float = ride.speed
	var s := minf(ramp.length,ride.offset+dt*speed)
	ride.offset = s
	team.at = curve.sample_baked(s)
	team.vel = curve.sample_baked(maxf(s-5.,0.)).direction_to(curve.sample_baked(minf(ramp.length,s+5.)))*speed
	if s>=ramp.length:
		var seal: Dictionary = board.level.switches[ride.id]
		board.Links.trigger(board,team,seal)
		team.vel = team.vel.normalized()*maxf(speed,735.*board.launch_speed_scale)
		team.pierce_until = board.clock+.45
		team.ramp_lock = board.clock+.43
		team.ride = {}
	return true


static func _obstacles(level: Dictionary) -> Array[Vector3]:
	var list: Array[Vector3] = []
	var z: float = level.zoom
	for item: Dictionary in level.hardware:
		var steps := maxi(1,ceili(item.a.distance_to(item.b)*z/12.0))
		for i in (1 if item.a==item.b else steps+1):
			var p: Vector2 = item.a.lerp(item.b,float(i)/steps)*z
			list.append(Vector3(p.x,p.y,item.radius*z+3.0))
	for bank: Dictionary in level.get("banks",[]):
		var steps := maxi(1,ceili(bank.a.distance_to(bank.b)*z/12.0))
		for i in steps+1:
			var p: Vector2 = bank.a.lerp(bank.b,float(i)/steps)*z
			list.append(Vector3(p.x,p.y,bank.radius*z+3.0))
	for run in level.get("ground_routes",[]):
		var steps := ceili(run.length*z/19.)
		for i in steps+1:
			var p: Vector2 = run.curve.sample_baked(run.length*i/steps)*z
			list.append(Vector3(p.x,p.y,run.width*.62))
	for point: Vector2 in level.rallies: list.append(Vector3(point.x*z,point.y*z,24))
	for point: Vector2 in level.posts: list.append(Vector3(point.x*z,point.y*z,35*z))
	for point: Vector2 in level.gates: list.append(Vector3(point.x*z,point.y*z-8,35))
	for point: Vector2 in level.goals: list.append(Vector3(point.x*z,point.y*z-15,43))
	for site in level.terrain:
		var n := maxi(1,ceili(site.arm.length()/12.))
		for i in n+1:
			var p: Vector2 = site.at+site.arm*lerpf(-1.,1.,float(i)/n)
			list.append(Vector3(p.x,p.y,site.size.y*.47))
	return list


static func _space(at: Vector2, obstacles: Array[Vector3]) -> float:
	var room := 94.0
	for o in obstacles:
		room = minf(room,at.distance_to(Vector2(o.x,o.y))-o.z)
	return room


const Paint := preload("res://battle/field_art.gd")
const ARROW := preload("res://battle/art/fields/sky_arrow.png")
const TRACK := [Color("#75daff"),Color("#ffad51")]

# The two movement modes follow consecutive spans of one spline. There is
# no new threshold, end cap, UV origin or fresh pair of vertices at the rise.
static func continuous_deck(rail: Dictionary, run: Dictionary) -> void:
	var low: Curve2D = run.curve
	var high: Curve2D = rail.curve
	var last := low.point_count-1
	var tangent := (high.get_point_out(0).normalized()-low.get_point_in(last).normalized()).normalized()
	low.set_point_in(last,-tangent*low.get_point_in(last).length())
	high.set_point_out(0,tangent*high.get_point_out(0).length())
	run.length = low.get_baked_length()
	rail.length = high.get_baked_length()
	rail.direction = high.sample_baked(0.).direction_to(high.sample_baked(8.))
	var deck: Curve2D = low.duplicate()
	deck.set_point_out(last,high.get_point_out(0))
	for i in range(1,high.point_count):
		deck.add_point(high.get_point_position(i),high.get_point_in(i),high.get_point_out(i))
	rail.deck = deck
	rail.approach = run


static func _build(level: Dictionary, rail: Dictionary, paving: Texture2D = null) -> Dictionary:
	var curve: Curve2D = rail.get("deck",rail.curve)
	var length := curve.get_baked_length()
	var width: float = rail.width/level.zoom
	var entry: Dictionary = rail.get("approach",rail)
	var mouth_width: float = entry.width/level.zoom
	var rise: float = entry.length if rail.has("deck") else 0.
	var sheet := Biome.DECKS if paving==null else paving
	var to_uv := Vector2.ONE/sheet.get_size()
	var source: Rect2 = Biome.BRIDGE_CELLS[level.site] if paving==null else Rect2(Vector2.ZERO,paving.get_size()).grow(-1.)
	var points := PackedVector2Array()
	var shadow := PackedVector2Array()
	var surface := PackedColorArray()
	var cover := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var repeats := maxi(1,roundi(length/(width*(3.7 if paving==null else 2.55))))
	var slices := maxi(2,ceili(length*level.zoom/4./repeats))
	for j in repeats*slices+1:
		var s := length*float(j)/(repeats*slices)
		var p := curve.sample_baked(s)
		var axis := curve.sample_baked(maxf(0.,s-width*.51)).direction_to(curve.sample_baked(minf(length,s+width*.51)))
		var lift := smoothstep(rise-width*1.65,rise+width*.9,s)*smoothstep(0.,width*1.5,length-s) if rise>0. else 0.
		var breadth := lerpf(mouth_width,width,smoothstep(0.,rise+width*.12,s))
		var half := axis.orthogonal()*breadth*(.43 if paving!=null else .455)
		var k := points.size()
		var fade := smoothstep(.02*mouth_width,mouth_width*1.07,s)*smoothstep(0.,width*1.4,length-s)
		# Mirror at integral planks so both neighbours use exactly the same
		# texel and vertex, even along the outside of a tight bend.
		# A water run continues in the painted channel. Fade the dry ramp
		# before the first weir so it cannot visually cross its stonework.
		if rail.has("conduit"): fade*=1.-smoothstep(rise-21./level.zoom,rise+33./level.zoom,s)
		var u := pingpong(float(j)/slices,1.)
		for edge in 2:
			var vertex := p+half if edge==0 else p-half
			points.append(vertex)
			surface.append(Color(1.,1.,1.,fade))
			uv.append((source.position+source.size*Vector2(u,edge))*to_uv)
			if rise>0.:
				shadow.append(vertex+Vector2(4,10)*level.scale_px/level.zoom*lerpf(.24,1.,lift))
				cover.append(Color(1.,1.,1.,.39*fade*smoothstep(rise,rise+width*.75,s)))
		if j: indices.append_array(PackedInt32Array([k-2,k-1,k,k-1,k+1,k]))
	var material := CanvasTexture.new()
	material.diffuse_texture = sheet
	material.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return {"points":points,"shadow":shadow,"surface":surface,"cover":cover,"tints":{},"indices":indices,"uv":uv,"texture":material}

static func _strip(canvas, rail: Dictionary, tint: Color, layer := "surface") -> void:
	var strip: Dictionary = rail.mesh
	var colors: PackedColorArray = strip.cover if layer=="cover" else strip.surface
	if tint!=Color.WHITE:
		if not strip.tints.has(tint):
			var shaded := colors.duplicate()
			for i in shaded.size(): shaded[i] *= tint
			strip.tints[tint] = shaded
		colors = strip.tints[tint]
	var vertices: PackedVector2Array = strip.shadow if layer=="shadow" else strip.points
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),strip.indices,vertices,colors,
		strip.uv,PackedInt32Array(),PackedFloat32Array(),strip.texture.get_rid())

# One illuminated direction mark printed inside the first span of deck.
static func mouth(canvas, field: Transform2D, road: Dictionary, seconds: float, tint: Color, size: float) -> void:
	var curve: Curve2D = road.curve
	var dist := size*.60
	var pos := curve.sample_baked(dist)
	var facing: Vector2 = road.entry.direction_to(curve.sample_baked(dist*1.6))
	canvas.draw_set_transform_matrix(field*Transform2D(facing.angle()+PI,pos))
	var pulse := .8 if road.flash>seconds else .39+.12*sin(seconds*4.)
	Paint._lit(canvas,Vector2.ZERO,Vector2(1.6,.76)*size,Color(tint,pulse))
	canvas.draw_texture_rect(ARROW,Rect2(-Vector2.ONE*size*.27,Vector2.ONE*size*.54),false,tint.lightened(.39))
	canvas.draw_set_transform_matrix(field)

static func _paint(canvas, level: Dictionary, field: Transform2D, seconds: float) -> void:
	var scale: float = level.scale_px/level.zoom
	for rail: Dictionary in level.skies:
		if not rail.has("mesh"): rail.mesh = _build(level,rail)
		var seal: Dictionary = level.switches[rail.id]
		var ready: bool = seconds>=seal.ready_at or seconds<seal.active_until
		var tint: Color = TRACK[rail.id] if ready else Color("#778090")
		canvas.draw_set_transform_matrix(field)
		_strip(canvas,rail,Color("#120e1644"),"shadow")
		canvas.draw_set_transform_matrix(field*Transform2D(0.,Vector2(0,1.75)*scale))
		_strip(canvas,rail,Color("#49352f81"))
		canvas.draw_set_transform_matrix(field)
		_strip(canvas,rail,Color(.98,1.,.95,.76))
		if rail.has("conduit"):
			for i in 4:
				var f:=fposmod(seconds*1.42+i*.25,1.)
				var p:Vector2=rail.curve.sample_baked(rail.length*f)
				Paint._lit(canvas,p,Vector2(8,21)*scale,Color(.69,1.,1.,.55*sin(f*PI)))
		mouth(canvas,field,rail.approach,seconds,tint,rail.approach.width/level.zoom)

static func draw(board, field: Transform2D) -> void:
	_paint(board,board.level,field,board.clock)

static func preview(canvas, level: Dictionary, field: Transform2D) -> void:
	_paint(canvas,level,field,0.)

static func overpass(board, field: Transform2D) -> void:
	board.draw_set_transform_matrix(field)
	for rail: Dictionary in board.level.skies:
		if not rail.has("mesh"): rail.mesh = _build(board.level,rail)
		_strip(board,rail,Color.WHITE,"cover")
