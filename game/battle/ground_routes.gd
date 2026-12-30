extends RefCounted
## The painted runs below the relays only catch an uphill shot. The enemy
## steering, a falling ball and the edges of a road have no collision here.
const Biome := preload("res://battle/biome.gd")
const Rail := preload("res://battle/sky_rail.gd")

const COLORS := [Color("#78eaff"),Color("#ffaf47"),Color("#71ffdb"),Color("#ffe28c")]
const FEED := 0
const POWER := 1
const GUARD := 2
static var materials := {}

static func _make(level: Dictionary, coordinates: PackedVector2Array, kind: int, side: int, ramp: int, span: float) -> void:
	var z: float = level.zoom
	var curve := Curve2D.new()
	curve.bake_interval = 3.
	for i in coordinates.size():
		var p := coordinates[i]/z
		var before := coordinates[maxi(0,i-1)]/z
		var after := coordinates[mini(i+1,coordinates.size()-1)]/z
		var axis := before.direction_to(after)
		curve.add_point(p,-axis*p.distance_to(before)*.32,axis*p.distance_to(after)*.32)
	var length := curve.get_baked_length()
	var tint: Color = COLORS[ramp] if kind==FEED else COLORS[kind+1]
	level.ground_routes.append({"id":level.ground_routes.size(),"curve":curve,"length":length,
		"width":span*level.scale_px,"entry":coordinates[0]/z,"exit":coordinates[-1]/z,
		"direction":coordinates[0].direction_to(coordinates[1]),"ramp":ramp,"side":side,
		"kind":kind,"color":tint,"ready":0.,"flash":-1.})

# The start, bank and landing are authored separately for every route.
static func fit(level: Dictionary, approaches: Array) -> void:
	var z: float = level.zoom
	level.ground_routes = []
	for spec: Dictionary in approaches:
		var path := PackedVector2Array()
		for xy: Array in spec.path: path.append(Vector2(xy[0],xy[1]))
		var kind := int(spec.kind)
		var ramp := int(spec.get("ramp",-1))
		var side := int(spec.side)
		if kind==FEED: path.append(level.skies[ramp].entry*z)
		_make(level,path,kind,side,ramp,spec.width)
		var run: Dictionary = level.ground_routes.back()
		if kind==GUARD: run.goal=level.goals[int(spec.goal)]
		if kind!=FEED: continue
		var arc: Curve2D = run.curve
		run.direction = Vector2(spec.tangent[0],spec.tangent[1]).normalized()
		arc.set_point_out(0,run.direction*path[0].distance_to(path[1])*.48/z)
		arc.set_point_in(1,Vector2.DOWN*path[0].distance_to(path[1])*.41/z)
		arc.set_point_out(1,Vector2.UP*path[1].distance_to(path[2])*.41/z)
		arc.set_point_in(2,Vector2.DOWN*path[1].distance_to(path[2])*.4/z)
		Rail.continuous_deck(level.skies[ramp],run)

static func target(board, at: Vector2) -> Dictionary:
	for road in board.level.ground_routes:
		if at.distance_to(road.entry*board.zoom)<maxf(26.,road.width*.61):
			return {"at":road.entry,"road":road.id}
	return {}

static func _complete(board, team: Dictionary, road: Dictionary, speed: float) -> void:
	team.erase("ground_run")
	team.road_lock = board.clock+.25
	if road.kind==FEED:
		var ramp: Dictionary = board.level.skies[road.ramp]
		team.vel = ramp.direction*speed
		team.ramp_id = ramp.id
		team.ramp_until = board.clock+.12
		return
	if road.has("cell"):
		board.Links.trigger(board,team,board.level.switches[road.cell])
	team.pierce_until = board.clock+.48
	if road.kind==POWER:
		team.vel = Vector2.UP*speed
		if board.clock>=road.ready:
			road.ready = board.clock+6.
			var granted: int = mini(2,board.MaxDP-board._budget())
			board.gain_cost(2.)
			if granted>0: board._fx("skill_name",road.exit,road.exit,road.color,0.,.62,"+%d 费"%granted)
			board.charge_bumper(team,"center")
			board.play_bumper(true)
			board._fx("ring",road.exit,road.exit,road.color,55./board.zoom,.32)
	else:
		var relay: Vector2 = road.goal
		var destination := relay
		var priority := INF
		for foe in board.foes:
			if foe.hp<=0 or foe.get("motion","") not in ["warning","rush"]: continue
			if foe.target_goal.distance_to(relay)*board.zoom>2.: continue
			if foe.at.distance_to(relay)*board.zoom>215.: continue
			if foe.at.y>road.exit.y or foe.at.distance_squared_to(road.exit)<1.: continue
			var rank: float = board.Sortie.priority(foe)
			if rank>=priority: continue
			priority = rank
			destination = foe.at
		team.vel = road.exit.direction_to(destination)*speed
		board._fx("dash",road.exit,destination,road.color,16.,.16)

static func advance(board, team: Dictionary, dt: float) -> bool:
	if team.highland or board.SkyRail.riding(team): return false
	var z: float = board.zoom
	if not team.has("ground_run"):
		if board.clock<team.get("road_lock",-1.) or team.vel.y>=-105.: return false
		if team.get("ramp_id",-1)>=0 and board.clock<team.get("ramp_until",-1.): return false
		for road: Dictionary in board.level.ground_routes:
			var aimed: bool = board.clock<team.get("road_until",-1.) and team.get("road_id",-1)==road.id
			if not aimed and team.vel.normalized().dot(road.direction)<.43: continue
			var distance: float = team.at.distance_to(road.entry)*z
			if distance>road.width*(.67 if aimed else .46): continue
			team.ground_run = {"id":road.id,"s":0.,"speed":clampf(team.vel.length()*z,624.,925.)/z,
				"offset":team.at-road.entry}
			road.flash = board.clock+.31
			team.road_until = -1.
			board.play_bumper(false)
			break
	if not team.has("ground_run"): return false
	var ride: Dictionary = team.ground_run
	var road: Dictionary = board.level.ground_routes[ride.id]
	var curve: Curve2D = road.curve
	ride.s = minf(ride.s+dt*ride.speed,road.length)
	team.at = curve.sample_baked(ride.s)+ride.offset*(1.-smoothstep(0.,road.width/z,ride.s))
	team.vel = curve.sample_baked(maxf(0.,ride.s-4.)).direction_to(curve.sample_baked(minf(road.length,ride.s+4.)))*ride.speed
	if ride.s>=road.length: _complete(board,team,road,ride.speed)
	return true

static func draw(canvas, level: Dictionary, field: Transform2D, seconds: float) -> void:
	var z: float = level.zoom
	for road in level.ground_routes:
		# A bridge owns its full surface, from the flippers to the upper exit.
		if road.kind==FEED: continue
		if not road.has("mesh"):
			if not materials.has(level.site):
				materials[level.site] = load(Biome.ROOT+level.world+"/road_straight.png")
			road.mesh = Rail._build(level,road,materials[level.site])
		var charged: bool = seconds>=road.ready
		var size: float = road.width/z
		canvas.draw_set_transform_matrix(field*Transform2D(0.,Vector2(.04,.12)*size))
		Rail._strip(canvas,road,Color("#170e1430"))
		canvas.draw_set_transform_matrix(field)
		Rail._strip(canvas,road,Color(1.,.99,.96,.54) if charged else Color("#94877684"))
		Rail.mouth(canvas,field,road,seconds,road.color if charged else Color("#998d7f"),size)
	canvas.draw_set_transform_matrix(field)
