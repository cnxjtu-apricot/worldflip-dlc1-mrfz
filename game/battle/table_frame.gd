extends RefCounted
## Reserve actual open floor for the four FEVER panels.
const SkyRail := preload("res://battle/sky_rail.gd")
const PANEL_TARGETS := [Vector2(182,490),Vector2(538,490),Vector2(245,718),Vector2(475,718)]
static var plans := {}

static func fit(level: Dictionary) -> void:
	if level.has("ports"): return
	var key := "%s/%d" % [level.world,level.edition]
	if not plans.has(key): plans[key] = _panel_seats(level)
	level.ports = plans[key]

static func _margin(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

static func _panel_seats(level: Dictionary) -> PackedVector2Array:
	# Pick a clear throw in each quadrant. Artwork, contact and aiming all
	# read the very same positions. Cache the result with the cabinet plan.
	var z: float = level.zoom
	var seats := PackedVector2Array()
	var obstacles := SkyRail._obstacles(level)
	for goal: Vector2 in PANEL_TARGETS:
		var best := -INF
		var seat := goal
		for x in range(86,638,15):
			if (x<360)!=(goal.x<360): continue
			for y in range(295,803,15):
				if (y<592)!=(goal.y<592): continue
				var p := Vector2(x,y)
				var cost := p.distance_to(goal)*.078
				var room := SkyRail._space(p,obstacles)
				if room-cost<=best: continue
				var at := p/z
				if not Geometry2D.is_point_in_polygon(at,level.rim): continue
				for i in range(1,level.rim.size()):
					room = minf(room,_margin(at,level.rim[i-1],level.rim[i])*z-7.)
				for rail: Dictionary in level.skies:
					room = minf(room,rail.curve.get_closest_point(at).distance_to(at)*z-rail.width*.52)
				if room-cost<=best: continue
				var score := room-cost
				if score>best:
					best = score
					seat = p
		seats.append(seat)
		obstacles.append(Vector3(seat.x,seat.y,51.))
	return seats
