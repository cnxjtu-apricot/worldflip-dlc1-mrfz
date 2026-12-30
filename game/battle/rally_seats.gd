extends RefCounted
## Keep ground deployment flags clear of the painted obstacles and the
## upper posts. Positions are in field units, touch and icon sizes in pixels.
const TAP := 36.
const FLAG := 25.
const SkyRail := preload("res://battle/sky_rail.gd")
const Terrain := preload("res://battle/field_terrain.gd")
const POST_TARGETS := [Vector2(195,361),Vector2(506,355),Vector2(156,600),Vector2(542,601),
	Vector2(360,506),Vector2(358,723)]
static var plans := {}


# Reserve space for the full platform and its steps, plus the standing
# operator. Bridges and hazards must still be readable while it is occupied.
static func _posts(level: Dictionary) -> Array[Vector2]:
	var z: float = level.zoom
	var spaces: Array[Vector3] = []
	var obstacles := SkyRail._obstacles(level)
	var tower := Rect2()
	for hazard in level.terrain:
		if hazard.has("tower"):
			tower = Terrain.tower_rect(hazard).grow(maxf(34.*z,30.))
	for x in range(90,636,12):
		for y in range(248,778,12):
			var at := Vector2(x,y)
			if tower.has_point(at): continue
			var p := at/z
			if not Geometry2D.is_point_in_polygon(p,level.rim): continue
			var gap := SkyRail._space(at,obstacles)
			for i in range(1,level.rim.size()):
				var edge := Geometry2D.get_closest_point_to_segment(p,level.rim[i-1],level.rim[i])
				gap = minf(gap,edge.distance_to(p)*z-6.)
			for rail: Dictionary in level.skies:
				var near: Vector2 = rail.curve.get_closest_point(p)
				gap = minf(gap,p.distance_to(near)*z-rail.width*.56)
				gap = minf(gap,p.distance_to(rail.entry)*z-36.)
				gap = minf(gap,p.distance_to(rail.exit)*z-18.*level.scale_px)
			spaces.append(Vector3(x,y,gap))
	var posts: Array[Vector2] = []
	for i in (5 if level.edition<2 else 6):
		var seat := Vector2.ZERO
		var best := -INF
		for spot in spaces:
			var at := Vector2(spot.x,spot.y)
			var gap := spot.z
			for other in posts:
				gap = minf(gap,at.distance_to(other*z)-maxf(50.,48.*z))
			var score := minf(gap,48.*z+12.)-.14*at.distance_to(POST_TARGETS[i])
			if gap<maxf(24.,34.*z): score -= 160.
			if score>best:
				best = score
				seat = at/z
		posts.append(seat)
	return posts


static func _clear(level: Dictionary, p: Vector2, placed: PackedVector2Array) -> bool:
	var z: float = level.zoom
	var radius := maxf(FLAG,19.*z)
	var screen := p*z
	if p.y>=level.paddle_center.y-2.*radius/z: return false
	for other in placed:
		if other.distance_to(p)*z<2.*TAP: return false
	if not Geometry2D.is_point_in_polygon(p,level.rim): return false
	for i in range(1,level.rim.size()):
		var edge := Geometry2D.get_closest_point_to_segment(p,level.rim[i-1],level.rim[i])
		if p.distance_to(edge)*z<radius+6.*z: return false
	if not preload("res://battle/ground_solids.gd").clear(level,p,maxf(19.,radius/z)): return false
	for item: Dictionary in level.hardware:
		if p.distance_to(item.a)*z<=maxf(TAP,radius+item.radius*z): return false
	for hazard: Dictionary in level.terrain:
		if hazard.has("tower") and Terrain.tower_rect(hazard).grow(radius).has_point(screen): return false
		var delta: Vector2 = screen-hazard.at
		var gap := Vector2(maxf(0.,absf(delta.x)-hazard.arm.x),delta.y)
		if gap.length()<radius+hazard.size.y*.5: return false
	# The hero standing directly above a flag would take its drop instead.
	for rail: Dictionary in level.skies:
		if p.distance_to(rail.curve.get_closest_point(p))*z < 2.*FLAG: return false
	for lane in level.get("ground_routes",[]):
		if p.distance_to(lane.curve.get_closest_point(p))*z<FLAG+lane.width*.62: return false
	for post: Vector2 in level.posts:
		if p.distance_to(post)*z<TAP+maxf(TAP,35.*z): return false
	for point in level.gates+level.goals:
		if p.distance_to(point)*z<FLAG+21.*level.scale_px: return false
	return true


static func fit(level: Dictionary) -> void:
	var key := "%s/%d"%[level.world,level.edition]
	if not level.has("solids"):
		level.posts = []
		if not plans.has(key): plans[key] = _posts(level)
		level.posts = plans[key].duplicate()
	var placed := PackedVector2Array()
	for anchor: Vector2 in level.rallies:
		# Leave a clear anchor untouched. Search outwards only when a change
		# of artwork, mirror direction or zoom invalidates the original spot.
		for ring in 24:
			var count := 1 if ring==0 else 16
			var found := false
			for i in count:
				var pos := anchor+Vector2.from_angle(TAU*i/count)*(ring*12./float(level.zoom))
				if not _clear(level,pos,placed): continue
				placed.append(pos)
				found = true
				break
			if found: break
	level.rallies = placed
