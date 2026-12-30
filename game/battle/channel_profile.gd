extends RefCounted
## Each pool has two measured banks, including the splayed mouth and the
## closed upper end of the fifth oasis. All positions here are in world units.
const Contact := preload("res://battle/ground_solids.gd")

static func room(l: Dictionary, lane: int, p: Vector2) -> float:
	var pool: Dictionary = l.water[lane]
	if not pool.bounds.has_point(p) or not Geometry2D.is_point_in_polygon(p,pool.outline): return 0.
	var gap:=INF
	var outline: PackedVector2Array=pool.outline
	for i in outline.size():
		var q:=Contact._nearest(p,outline[i-1],outline[i])
		gap=minf(gap,p.distance_squared_to(q))
	gap=sqrt(gap)
	for wall: Dictionary in pool.banks:
		var q:=Contact._nearest(p,wall.a,wall.b)
		gap=minf(gap,p.distance_to(q)-wall.radius)
	return maxf(0.,gap*l.zoom)

static func inside(l: Dictionary, lane: int, p: Vector2) -> bool:
	var pool:Dictionary=l.water[lane]
	if not pool.bounds.has_point(p) or not Geometry2D.is_point_in_polygon(p,pool.outline): return false
	for wall:Dictionary in pool.banks:
		if p.distance_squared_to(Contact._nearest(p,wall.a,wall.b))<=wall.radius*wall.radius: return false
	return true

static func pool(outline:PackedVector2Array, banks:Array) -> Dictionary:
	var rect:=Rect2(outline[0],Vector2.ZERO)
	for v in outline: rect=rect.expand(v)
	return {"outline":outline,"banks":banks,"bounds":rect}
