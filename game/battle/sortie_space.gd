extends RefCounted
## Tells are computed from the enemy's current position, never from a ball
## lane. The coarse grid is a search aid only. Every accepted chord, including
## shortcuts and first/last cells, is swept at the actual enemy radius.
const Solids := preload("res://battle/ground_solids.gd")

static func _mesh(board) -> Dictionary:
	var level: Dictionary = board.level
	var revision: int = level.get("solid_revision",0)
	var state: Dictionary = level.get("_sortie_space",{})
	if state.get("revision",-1) == revision: return state
	var bounds := Rect2(board.rim[0],Vector2.ZERO)
	var obstacles: Array = []
	for obj: Dictionary in level.get("solids",level.get("hardware",[])):
		if not obj.get("disabled",false): obstacles.append(obj)
	# The two open ends are far below all relays. Keep the search on the
	# playable side of the rim, including at concave upper banks.
	for i in board.rim.size():
		var p: Vector2 = board.rim[i]
		var q: Vector2 = board.rim[i-1]
		bounds = bounds.expand(p)
		if p != q: obstacles.append({"a":p,"b":q,"radius":0.})
	var bottom: float = level.paddle_center.y-66./board.zoom
	bounds.end.y = bottom
	state = {"revision":revision,"bounds":bounds,"solids":obstacles,"grids":{},"local":{}}
	level._sortie_space = state
	return state

static func clear(board, p: Vector2, r: float) -> bool:
	return Geometry2D.is_point_in_polygon(p,board.rim) and Solids.clear(_mesh(board),p,r)

static func segment(board, a: Vector2, b: Vector2, r: float) -> bool:
	# Cache a conservative neighbourhood for the frequent single-tick steps.
	# A forced displacement can cross many cells, so keep its full sweep.
	var state := _mesh(board)
	const CELL := 128.
	var key := Vector2i((a/CELL).floor())
	if r > 32. or Vector2i((b/CELL).floor())!=key:
		return Solids.segment_clear(state,a,b,r)
	if not state.local.has(key):
		var nearby := []
		var bounds := Rect2(Vector2(key)*CELL,Vector2.ONE*CELL).grow(33.)
		for obj: Dictionary in state.solids:
			var box := Rect2(obj.a,Vector2.ZERO).expand(obj.b).grow(obj.radius)
			if bounds.intersects(box,true): nearby.append(obj)
		state.local[key] = {"solids":nearby}
	return Solids.segment_clear(state.local[key],a,b,r)

static func safe_point(board, p: Vector2, radius: float) -> Vector2:
	if clear(board,p,radius): return p
	# A shifted gate or a forced ground landing can be inside a closing solid.
	# Search outwards only for this exceptional case, never to steer roam.
	for gap in range(2,242,4):
		for i in 20:
			var candidate := p+Vector2.DOWN.rotated(i*TAU/20.)*gap
			if clear(board,candidate,radius): return candidate
	return p

static func _grid(state: Dictionary, r: float, span: float) -> AStarGrid2D:
	var key := Vector2(r,span)
	if state.grids.has(key): return state.grids[key]
	var grid := AStarGrid2D.new()
	var bounds: Rect2 = state.bounds
	grid.region = Rect2i(Vector2i.ZERO,Vector2i((bounds.size/span).ceil())+Vector2i.ONE)
	grid.offset = bounds.position
	grid.cell_size = Vector2.ONE*span
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	# Rasterize capsules inside their own bounds, not over the entire table.
	for body: Dictionary in state.solids:
		var a: Vector2 = (body.a-grid.offset)/span
		var b: Vector2 = (body.b-grid.offset)/span
		# Sagitta of a segment crossing a cell diagonal. The same edge
		# remains physically clear between nodes, even near a convex corner.
		var size := sqrt(pow((body.radius+r+.15)/span,2.)+.5)
		var lo := Vector2i((a.min(b)-Vector2.ONE*size).ceil()).maxi(0)
		var hi := Vector2i((a.max(b)+Vector2.ONE*size).floor()).min(grid.region.end-Vector2i.ONE)
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var p := Vector2(x,y)
				var near := a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
				if near.distance_squared_to(p) < size*size:
					grid.set_point_solid(Vector2i(x,y))
	state.grids[key] = grid
	return grid

static func _anchor(grid: AStarGrid2D, state: Dictionary, p: Vector2, r: float) -> Vector2i:
	var id := Vector2i(((p-grid.offset)/grid.cell_size).round())
	for rings in 4:
		var best := INF
		var point := Vector2i(-1,-1)
		for y in range(id.y-rings,id.y+rings+1):
			for x in range(id.x-rings,id.x+rings+1):
				if maxi(absi(x-id.x),absi(y-id.y)) != rings: continue
				var cell := Vector2i(x,y)
				if not grid.region.has_point(cell) or grid.is_point_solid(cell): continue
				var pos := grid.get_point_position(cell)
				var gap := p.distance_squared_to(pos)
				if gap < best and Solids.segment_clear(state,p,pos,r):
					point = cell
					best = gap
		if point.x>=0: return point
	return Vector2i(-1,-1)

static func _smooth(state: Dictionary, raw: PackedVector2Array, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var start := 0
	while start < raw.size()-1:
		var end := raw.size()-1
		while end>start and not Solids.segment_clear(state,raw[start],raw[end],r):
			end -= 1
		if end==start: return PackedVector2Array()
		points.append(raw[end])
		start = end
	return points

static func path(board, p: Vector2, goal: Vector2, radius: float) -> PackedVector2Array:
	var state := _mesh(board)
	if Solids.segment_clear(state,p,goal,radius):
		return PackedVector2Array([goal])
	if not Solids.clear(state,goal,radius): return PackedVector2Array()
	for span: float in [18.,9.,4.5]:
		var grid := _grid(state,radius,span)
		var a := _anchor(grid,state,p,radius)
		var b := _anchor(grid,state,goal,radius)
		if a.x<0 or b.x<0: continue
		var nodes := grid.get_point_path(a,b)
		if nodes.is_empty(): continue
		nodes.insert(0,p)
		nodes.append(goal)
		var result := _smooth(state,nodes,radius)
		if not result.is_empty(): return result
	return PackedVector2Array()
