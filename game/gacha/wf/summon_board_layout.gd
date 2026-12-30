extends RefCounted
## Fills a few visual gaps on the recorded staggered grid, clear of every recorded bounce.

const Playback = preload("res://gacha/wf/summon_board_playback.gd")
const GRID_PITCH := 150
const BOARD_WIDTH := 720
const EDGE_CLEARANCE := 34.0
const BALL_CLEARANCE := 64.0
const REWARD_CLEARANCE := 94.0
const TAIL_CLEARANCE := 220.0
const MIN_PINS_PER_ROW := 3
const MAX_ADDED_PINS := 12


static func with_orderly_pin_rows(trace: Dictionary) -> Dictionary:
	var result := trace.duplicate()
	var source_objects: Array = trace.get("objects", [])
	var objects := source_objects.duplicate()
	result.objects = objects
	var path := PackedVector2Array()
	for frame in trace.get("frames", []):
		path.append(Playback.board_point(frame[1], frame[2]))
	if path.size() < 2:
		return result
	var rows := {}
	var rewards := PackedVector2Array()
	for peg in source_objects:
		if peg[0] == "white":
			var y := int(peg[2])
			if not rows.has(y):
				rows[y] = {}
			rows[y][int(peg[1])] = true
		else:
			rewards.append(Playback.board_point(peg[1], peg[2]))
	var authored_rows := rows.keys()
	authored_rows.sort()
	var pitch := int(trace.get("pin_pitch",GRID_PITCH))
	var first_column := 50 if pitch!=GRID_PITCH else 0
	var minimum := 2 if pitch!=GRID_PITCH else MIN_PINS_PER_ROW
	var added_limit := 4 if pitch!=GRID_PITCH else MAX_ADDED_PINS
	var tail_limit := _tail_limit(trace, path[-1].y)
	for y: int in authored_rows:
		if Playback.board_point(0.0, y).y >= tail_limit:
			break
		var occupied: Dictionary = rows[y]
		if occupied.size() >= minimum:
			continue
		var free_columns := _clear_columns(y, occupied, path, rewards,pitch,first_column)
		while occupied.size() < minimum and not free_columns.is_empty():
			var x := _widest_gap(free_columns, occupied)
			objects.append(["white", x, y])
			occupied[x] = true
			free_columns.erase(x)
			if objects.size() - source_objects.size() >= added_limit:
				return result
	return result


static func _tail_limit(trace: Dictionary, final_y: float) -> float:
	# A gold-start five-star can leave after the first recorded gold hit.
	# Leave the approach to every possible exit free of added pegs.
	var earliest_exit_y := final_y
	if int(trace.get("rarity", 0)) == 5:
		for hit in trace.get("hits", []):
			earliest_exit_y = minf(earliest_exit_y, Playback.trace_sample(trace, float(hit[0])).y)
	return earliest_exit_y - TAIL_CLEARANCE


static func _clear_columns(y: int, occupied: Dictionary, path: PackedVector2Array, rewards: PackedVector2Array, pitch: int, origin: int) -> Array[int]:
	var columns: Array[int] = []
	if y % pitch != 0:
		return columns
	var row := roundi(float(y) / pitch)
	var first_x := origin+(pitch/2 if row%2==0 else 0)
	for x in range(first_x, BOARD_WIDTH, pitch):
		if occupied.has(x) or x < EDGE_CLEARANCE or x > BOARD_WIDTH - EDGE_CLEARANCE:
			continue
		var point := Playback.board_point(x, y)
		if _reward_clear(point, rewards) and _swept_path_clear(point, path):
			columns.append(x)
	return columns


static func _reward_clear(point: Vector2, rewards: PackedVector2Array) -> bool:
	for peg in rewards:
		if peg.distance_squared_to(point) < REWARD_CLEARANCE * REWARD_CLEARANCE:
			return false
	return true


static func _swept_path_clear(point: Vector2, path: PackedVector2Array) -> bool:
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		if point.y < minf(a.y, b.y) - BALL_CLEARANCE or point.y > maxf(a.y, b.y) + BALL_CLEARANCE:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(point, a, b)
		if point.distance_squared_to(nearest) < BALL_CLEARANCE * BALL_CLEARANCE:
			return false
	return true


static func _widest_gap(columns: Array[int], occupied: Dictionary) -> int:
	var best := columns[0]
	var largest_gap := -1.0
	for x in columns:
		var gap := INF
		for present: int in occupied:
			gap = minf(gap, absf(x - present))
		if gap > largest_gap or (gap == largest_gap and absf(x - BOARD_WIDTH * 0.5) < absf(best - BOARD_WIDTH * 0.5)):
			best = x
			largest_gap = gap
	return best
