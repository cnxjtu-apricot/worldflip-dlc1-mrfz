extends RefCounted
## Samples the recorded path and briefly slows near featured reward pegs.

const VERTICAL_SCALE := 0.5
const BOARD_SPEED := 1.8
const CAMERA_ANCHOR := 640.0
const CAMERA_LIMIT := (3860.0 + 1280.0) * VERTICAL_SCALE - 1280.0
const CAMERA_EASE_DISTANCE := 80.0
const ENTRY_TOP_BUFFER := 142.0
const ENTRY_CAMERA_SETTLE_FROM := 200.0
const FOCUS_LEAD := 0.32
const FOCUS_DELAY := 0.21
const FOCUS_RELEASE := 0.14
const NEAR_MISS_LEAD := 0.26
const NEAR_MISS_DELAY := 0.12
const NEAR_MISS_GAP := FOCUS_RELEASE * BOARD_SPEED + 0.06
const NEAR_MISS_MIN_DISTANCE := 70.0
const NEAR_MISS_MAX_DISTANCE := 118.0
const NEAR_MISS_MIN_VISIBLE_DISTANCE := 42.0
const NEAR_MISS_MAX_VISIBLE_DISTANCE := 106.0
const NEAR_MISS_VIEW := Rect2(16.0, 72.0, 688.0, 1136.0)

var rainbow_time := -1.0
var motion_end := 0.0
var focus_windows: Array[Dictionary] = []


static func board_point(x: float, y: float) -> Vector2:
	return Vector2(x, y * VERTICAL_SCALE)


static func trace_sample(trace: Dictionary, at: float) -> Vector3:
	var frames: Array = trace.get("frames", [])
	if frames.is_empty():
		return Vector3.ZERO
	var index := _frame_at_or_before(frames, at)
	var raw := _sample_point(frames, index, at)
	var position := board_point(raw.x, raw.y)
	# The camera follows the deepest descent so upward rebounds stay on screen
	# without briefly reversing the whole board.
	var deepest_y := position.y
	for i in range(index + 1):
		deepest_y = maxf(deepest_y, float(frames[i][2]) * VERTICAL_SCALE)
	var camera_y := clampf(deepest_y - CAMERA_ANCHOR, 0.0, CAMERA_LIMIT)
	if camera_y < CAMERA_EASE_DISTANCE:
		camera_y = _ease_camera_edge(camera_y)
	elif camera_y > CAMERA_LIMIT - CAMERA_EASE_DISTANCE:
		camera_y = CAMERA_LIMIT - _ease_camera_edge(CAMERA_LIMIT - camera_y)
	# Frame the launch above the first row. Ease into the normal board camera
	# using the same projection for the ball, pegs and their contact effects.
	camera_y -= ENTRY_TOP_BUFFER * (1.0 - smoothstep(ENTRY_CAMERA_SETTLE_FROM, CAMERA_ANCHOR, deepest_y))
	return Vector3(position.x, position.y, camera_y)


static func _ease_camera_edge(distance: float) -> float:
	var progress := distance / CAMERA_EASE_DISTANCE
	return distance * progress * (2.0 - progress)


static func _frame_at_or_before(frames: Array, at: float) -> int:
	var low := 0
	var high := frames.size() - 1
	while low < high:
		var middle := (low + high + 1) >> 1
		if float(frames[middle][0]) <= at:
			low = middle
		else:
			high = middle - 1
	return low


static func _sample_point(frames: Array, index: int, at: float) -> Vector2:
	var a: Array = frames[index]
	var b: Array = frames[mini(index + 1, frames.size() - 1)]
	var span := float(b[0]) - float(a[0])
	var weight := clampf((at - float(a[0])) / span, 0.0, 1.0) if span > 0.0 else 0.0
	return Vector2(a[1], a[2]).lerp(Vector2(b[1], b[2]), weight)


static func hit_object_index(trace: Dictionary, at: float, kind: String) -> int:
	var frames: Array = trace.get("frames", [])
	if frames.is_empty():
		return -1
	var objects: Array = trace.get("objects", [])
	var position := _sample_point(frames, _frame_at_or_before(frames, at), at)
	var nearest := -1
	var nearest_distance := INF
	for event in trace.get("events", []):
		var time := float(event[0])
		if time > at + 0.0001:
			break
		if time < at - 0.0001:
			continue
		var index := int(event[1])
		var peg: Array = objects[index]
		if str(peg[0]) != kind:
			continue
		# A rainbow hit removes the entire board with one timestamp. The matching
		# peg nearest the recorded ball in the original geometry is the contact.
		var distance := position.distance_squared_to(Vector2(peg[1], peg[2]))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = index
	return nearest


func prepare(trace: Dictionary, initial_level: int, final_level: int) -> void:
	focus_windows.clear()
	rainbow_time = -1.0
	motion_end = float(trace.get("duration", 0.0))
	var level := initial_level
	var last_focus_end := 0.0
	var contacts := {}
	for hit in trace.get("hits", []):
		var at := float(hit[0])
		var kind := str(hit[1])
		var index := hit_object_index(trace, at, kind)
		if index >= 0:
			contacts[index] = true
		var upgraded := mini(final_level, 3 if kind == "rainbow" else level + 1)
		if upgraded <= level:
			continue
		level = upgraded
		var start := maxf(last_focus_end, at - FOCUS_LEAD)
		if index >= 0 and at > start:
			focus_windows.append(_focus_window(trace, index, start, at, false))
			last_focus_end = at
		if level == 3:
			rainbow_time = at
			motion_end = at
			break
	var near_miss := _find_near_miss(trace, contacts)
	if not near_miss.is_empty():
		focus_windows.append(near_miss)
		focus_windows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.start_trace < b.start_trace)
	var delay_so_far := 0.0
	for window in focus_windows:
		window.start_elapsed = float(window.start_trace) / BOARD_SPEED + delay_so_far
		delay_so_far += float(window.delay)
		window.hit_elapsed = float(window.hit_trace) / BOARD_SPEED + delay_so_far


static func _focus_window(trace: Dictionary, index: int, start: float, at: float, near_miss: bool) -> Dictionary:
	var peg: Array = trace.objects[index]
	return {
		"start_trace": start,
		"hit_trace": at,
		"object_index": index,
		"target": board_point(peg[1], peg[2]),
		"delay": NEAR_MISS_DELAY if near_miss else FOCUS_DELAY,
		"near_miss": near_miss,
	}


func _find_near_miss(trace: Dictionary, contacts: Dictionary) -> Dictionary:
	var frames: Array = trace.get("frames", [])
	var pegs: Array = trace.get("objects", [])
	var removed_at := {}
	for event in trace.get("events", []):
		var index := int(event[1])
		if not removed_at.has(index):
			removed_at[index] = float(event[0])
	var best := {}
	var best_distance_squared := NEAR_MISS_MAX_DISTANCE * NEAR_MISS_MAX_DISTANCE
	for index in range(pegs.size()):
		var peg: Array = pegs[index]
		if peg[0] == "white" or contacts.has(index):
			continue
		var target := Vector2(peg[1], peg[2])
		var until := minf(motion_end, removed_at.get(index, motion_end))
		var nearest := _closest_pass(frames, target, until)
		var distance_squared := float(nearest.distance_squared)
		if distance_squared < NEAR_MISS_MIN_DISTANCE * NEAR_MISS_MIN_DISTANCE or distance_squared >= best_distance_squared:
			continue
		var at := float(nearest.time)
		var start := at - NEAR_MISS_LEAD
		if start < NEAR_MISS_GAP or at + NEAR_MISS_GAP >= until or _overlaps_focus(start, at):
			continue
		var center: Vector2 = nearest.position
		var screen_separation := board_point(center.x - target.x, center.y - target.y).length()
		if screen_separation < NEAR_MISS_MIN_VISIBLE_DISTANCE or screen_separation > NEAR_MISS_MAX_VISIBLE_DISTANCE:
			continue
		var projected_target := board_point(target.x, target.y)
		if not _pass_visible(trace, start, projected_target) or not _pass_visible(trace, at, projected_target):
			continue
		best_distance_squared = distance_squared
		best = _focus_window(trace, index, start, at, true)
	return best


func _overlaps_focus(start: float, end: float) -> bool:
	for window in focus_windows:
		if start < float(window.hit_trace) + NEAR_MISS_GAP and end + NEAR_MISS_GAP > float(window.start_trace):
			return true
	return false


static func _pass_visible(trace: Dictionary, at: float, target: Vector2) -> bool:
	var sample := trace_sample(trace, at)
	return NEAR_MISS_VIEW.has_point(Vector2(sample.x, sample.y - sample.z)) and NEAR_MISS_VIEW.has_point(target - Vector2(0.0, sample.z))


static func _closest_pass(frames: Array, target: Vector2, until: float) -> Dictionary:
	var nearest_distance_squared := INF
	var nearest_time := 0.0
	var nearest_position := Vector2.ZERO
	for i in range(1, frames.size()):
		var previous: Array = frames[i - 1]
		var next: Array = frames[i]
		var start := float(previous[0])
		if start >= until:
			break
		var duration := float(next[0]) - start
		var from := Vector2(previous[1], previous[2])
		var motion := Vector2(next[1], next[2]) - from
		var length_squared := motion.length_squared()
		if duration <= 0.0 or length_squared <= 0.0:
			continue
		var limit := minf(1.0, (until - start) / duration)
		var progress := clampf((target - from).dot(motion) / length_squared, 0.0, limit)
		var candidate := from + motion * progress
		var distance_squared := candidate.distance_squared_to(target)
		if distance_squared < nearest_distance_squared:
			nearest_distance_squared = distance_squared
			nearest_time = start + duration * progress
			nearest_position = candidate
	return {"time": nearest_time, "distance_squared": nearest_distance_squared, "position": nearest_position}


func trace_to_elapsed(at: float) -> float:
	var elapsed := at / BOARD_SPEED
	for window in focus_windows:
		var start := float(window.start_trace)
		if at <= start:
			break
		var progress := clampf(inverse_lerp(start, window.hit_trace, at), 0.0, 1.0)
		elapsed += float(window.delay) * progress * progress
	return elapsed


func elapsed_to_trace(at: float) -> float:
	var accumulated_delay := 0.0
	for window in focus_windows:
		var start_elapsed := float(window.start_elapsed)
		var delay := float(window.delay)
		if at < start_elapsed:
			break
		if at <= float(window.hit_elapsed):
			if at == float(window.hit_elapsed):
				return float(window.hit_trace)
			var span := float(window.hit_trace) - float(window.start_trace)
			var natural_duration := span / BOARD_SPEED
			var after_start := at - start_elapsed
			# Invert natural travel plus the quadratic delay, without frame stepping.
			var root := sqrt(natural_duration * natural_duration + 4.0 * delay * after_start)
			var progress := 2.0 * after_start / (natural_duration + root)
			return float(window.start_trace) + span * progress
		accumulated_delay += delay
	return (at - accumulated_delay) * BOARD_SPEED


func focus_at(elapsed: float) -> Dictionary:
	var active: Dictionary = {}
	var strength := 0.0
	for window in focus_windows:
		if elapsed <= float(window.start_elapsed):
			break
		active = window
		if elapsed <= float(window.hit_elapsed):
			strength = smoothstep(window.start_elapsed, window.hit_elapsed, elapsed)
			break
		strength = 1.0 - smoothstep(window.hit_elapsed, float(window.hit_elapsed) + FOCUS_RELEASE, elapsed)
	if strength <= 0.0:
		return {}
	return {"strength": strength, "target": active.target, "object_index": active.object_index, "near_miss": active.near_miss}
