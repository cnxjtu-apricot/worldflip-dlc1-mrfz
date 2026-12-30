extends RefCounted
## Pure visual sampling of the verified subset of native effect parts.
## Frames are zero-based; timeline sequence begin/end values remain one-based.
## This module never advances gameplay, emits damage, plays sounds or uses RNG.
const DEFAULT_BASE = "res://assets/common/effects"
const FIXED_POINT = 4096.0
const MAX_DEPTH = 64
const CACHE_FRAME_LIMIT := 360
const CACHE_CLIP_LIMIT := 32
const EMPTY_POSES: Array = []
const DECODE_NOTES = [
	"g[0] is the root; tracks keep native painter order and trim offsets.",
	"m bits 12+ select a fixed-point affine matrix; low byte is opacity.",
	"t low 16 bits are key duration; high 16 bits select hold, linear or cubic easing.",
	"c stores cubic easing control points at 1e6 scale; it is not a color table.",
	"Native 10-value curves continue through an interior anchor: C1/C2/anchor/C1/C2, with implicit (0,0)/(1,1) endpoints.",
	"Child r high-bit modes are inferred as fixed/clamped/looping graphic playback; low bits are the frame offset.",
	"Native a/s and other undocumented fields are retained for inspection but not interpreted as blending or brightness.",
	"This is a sampled visual subset, not an ActionDSL or complete native runtime implementation."
]
static var _clips: Dictionary = {}
var duration_frames = 0
var sequences: Array = []
var sounds: Array = []
var diagnostics: Array = []
var errors: Array = []
var valid = false
var source_path = ""
var native_metadata: Dictionary = {}
var _groups: Array = []
var _images: Array = []
var _matrices: Array = []
var _curves: Array = []
var _frame_cache: Dictionary = {}

static func load_clip(group: String, branch: String, base_path: String = DEFAULT_BASE, defer_textures: bool = false) -> RefCounted:
	var directory = base_path.path_join(group)
	var path = directory.path_join(branch + ".parts.json")
	var key = path + ":deferred" if defer_textures else path
	if _clips.has(key): return _clips[key]
	var clip = load("res://assets/promotion/native_effect_clip.gd").new()
	clip.source_path = path
	var graph = clip._read_json(path)
	var timeline = clip._read_json(directory.path_join(branch + ".timeline.json"))
	var slices = clip._read_json(directory.path_join("parts.json"))
	var atlas = clip._read_json(directory.path_join("native_atlas.json"))
	var sprites: Dictionary = {}
	var referenced: Dictionary = {}
	if graph is Dictionary and graph.get("i") is Array:
		for entry in graph.i:
			if entry is Dictionary and entry.has("p"): referenced[str(entry.p)] = true
	if not slices is Array or not atlas is Array:
		clip._error("parts.json and native_atlas.json must contain arrays")
	else:
		var native: Dictionary = {}
		for entry in atlas:
			if entry is Dictionary and entry.has("n"): native[str(entry.n)] = entry
		for entry in slices:
			if not entry is Dictionary or not entry.has("name") or not entry.has("file"):
				clip._error("invalid slice entry")
				continue
			var name = str(entry.name)
			if not native.has(name):
				clip._error("slice has no native atlas metadata: " + name)
				continue
			var texture_path = directory.path_join(str(entry.file))
			if not defer_textures and not ResourceLoader.exists(texture_path):
				clip._error("missing slice texture: " + texture_path)
				continue
			if not referenced.has(name): continue
			var texture: Texture2D = null if defer_textures else load(texture_path) as Texture2D
			if not defer_textures and texture == null:
				clip._error("slice is not a Texture2D: " + texture_path)
				continue
			sprites[name] = {"texture":texture, "path":texture_path if defer_textures else "", "fx":float(native[name].get("fx", 0.0)), "fy":float(native[name].get("fy", 0.0)), "drawable":bool(entry.get("drawable", true))}
	if not graph is Dictionary or not timeline is Dictionary:
		clip._error("parts graph and timeline must contain dictionaries")
	else:
		clip._compile(graph, sprites, timeline)
	if _clips.size() >= CACHE_CLIP_LIMIT: _clips.erase(_clips.keys().front())
	_clips[key] = clip
	return clip

## Also supports small in-memory fixtures and preview tools. Sprite entries use
## exact native image names and {texture: Texture2D, fx: number, fy: number}.
static func from_data(graph: Dictionary, sprites: Dictionary, timeline: Dictionary = {}) -> RefCounted:
	var clip = load("res://assets/promotion/native_effect_clip.gd").new()
	clip._compile(graph, sprites, timeline)
	return clip

static func clear_cache() -> void:
	_clips.clear()

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		_error("missing metadata: " + path)
		return null
	var parser = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		_error("invalid JSON: " + path + " at line " + str(parser.get_error_line()))
		return null
	return parser.data

func _error(message: String) -> void:
	errors.append(message)
	diagnostics.append("error: " + message)
	valid = false

func _compile(graph: Dictionary, sprites: Dictionary, timeline: Dictionary) -> void:
	native_metadata = {"a":graph.get("a"), "s":graph.get("s"), "m":graph.get("m"), "o":graph.get("o")}
	sequences = timeline.get("sequences", []).duplicate(true)
	sounds = timeline.get("sounds", []).duplicate(true)
	if not graph.get("g") is Array or not graph.get("i") is Array or not graph.get("t") is Array or not graph.get("c", []) is Array:
		_error("graph requires g/i/t/c arrays")
		return
	_curves = graph.get("c", []).duplicate(true)
	for entry in graph.t:
		if not entry is Dictionary:
			_error("invalid affine matrix")
			_matrices.append(Transform2D.IDENTITY)
			continue
		_matrices.append(Transform2D(
			Vector2(float(entry.get("a", 4096)), float(entry.get("b", 0))) / FIXED_POINT,
			Vector2(float(entry.get("c", 0)), float(entry.get("d", 4096))) / FIXED_POINT,
			Vector2(float(entry.get("x", 0)), float(entry.get("y", 0))) / FIXED_POINT))
	for entry in graph.i:
		if not entry is Dictionary or not entry.has("p"):
			_error("image reference has no native name")
			_images.append({})
			continue
		var name = str(entry.p)
		var sprite: Dictionary = sprites.get(name, {})
		if not sprite.get("texture") is Texture2D and str(sprite.get("path", "")).is_empty():
			_error("unresolved native image: " + name)
			_images.append({})
			continue
		_images.append({"name":name, "texture":sprite.get("texture"), "path":sprite.get("path", ""), "trim":Vector2(-float(sprite.get("fx", 0.0)), -float(sprite.get("fy", 0.0))), "native_s":entry.get("s"), "drawable":bool(sprite.get("drawable", true))})
	for group_index in graph.g.size():
		var source = graph.g[group_index]
		if not source is Dictionary or not source.get("s") is Array or int(source.get("t", 0)) <= 0:
			_error("invalid group %d" % group_index)
			_groups.append({"duration":1, "tracks":[]})
			continue
		var group = {"duration":int(source.t), "tracks":[]}
		for track in source.s:
			if not track is Dictionary or not track.get("l") is Array:
				_error("invalid track in group %d" % group_index)
				continue
			var packed_start = int(track.get("s", 0)) & 0xffffffff
			var child = (packed_start & 0x80000000) != 0
			var index = int(track.get("i", -1))
			if index < 0 or index >= (graph.g.size() if child else _images.size()):
				_error("group %d reference %d out of range (%s)" % [group_index, index, "group" if child else "image"])
				continue
			var compiled = {"start":float(packed_start & 0x7fffffff), "child":child, "index":index, "keys":[]}
			var key_start = 0.0
			for key in track.l:
				if not key is Dictionary:
					_error("invalid key in group %d" % group_index)
					continue
				var packed_matrix = int(key.get("m", 255)) & 0xffffffff
				var matrix = packed_matrix >> 12
				var packed_duration = int(key.get("t", 1)) & 0xffffffff
				var duration = packed_duration & 0xffff
				var easing = packed_duration >> 16
				var packed_child = int(key.get("r", 0)) & 0xffffffff
				var mode = packed_child >> 30
				if matrix >= _matrices.size(): _error("matrix %d out of range in group %d" % [matrix, group_index])
				if (packed_matrix & 0xf00) != 0: _error("unsupported matrix flags in group %d" % group_index)
				if duration <= 0: _error("zero key duration in group %d" % group_index)
				if easing != 0 and easing != 254:
					var curve = (easing - 1) / 4
					if easing % 4 != 1 or curve < 0 or curve >= _curves.size() or not _supported_curve(_curves[curve]):
						_error("unsupported easing %d in group %d" % [easing, group_index])
				if child and mode == 3: _error("unsupported child playback mode 3 in group %d" % group_index)
				compiled.keys.append({"start":key_start, "duration":maxi(1, duration), "matrix":matrix, "alpha":float(packed_matrix & 255)/255.0, "easing":easing, "mode":mode, "offset":float(packed_child & 0x3fffffff)})
				key_start += maxi(1, duration)
			compiled.end = key_start
			group.tracks.append(compiled)
		_groups.append(group)
	if _groups.is_empty():
		_error("empty graph")
		return
	duration_frames = _groups[0].duration
	var checked: Dictionary = {}
	for index in _groups.size(): _validate_acyclic(index, {}, checked, 0)
	valid = errors.is_empty()

func _validate_acyclic(index: int, path: Dictionary, checked: Dictionary, depth: int) -> void:
	if checked.has(index): return
	if path.has(index) or depth >= MAX_DEPTH:
		_error("recursive or excessive group nesting at %d" % index)
		return
	path[index] = true
	for track in _groups[index].tracks:
		if track.child: _validate_acyclic(track.index, path, checked, depth+1)
	path.erase(index)
	checked[index] = true

func sample(frame0: float) -> Array:
	# Analysis tools can edit a sample independently of the clip.
	return render_poses(frame0).duplicate(true)

func render_poses(frame0: float) -> Array:
	if not valid or not is_finite(frame0) or frame0 < 0.0 or frame0 >= duration_frames: return EMPTY_POSES
	var integer_frame = roundi(frame0)
	var cacheable = absf(frame0 - integer_frame) < 0.000001
	if cacheable and _frame_cache.has(integer_frame): return _frame_cache[integer_frame]
	var poses: Array = []
	_sample_group(0, frame0, Transform2D.IDENTITY, 1.0, poses, 0)
	# Drawing and bounds calculations share the same immutable poses.
	for pose in poses: pose.make_read_only()
	poses.make_read_only()
	if cacheable:
		if _frame_cache.size() >= CACHE_FRAME_LIMIT:
			var oldest := 0
			for cached_frame in _frame_cache:
				oldest = cached_frame
				break
			_frame_cache.erase(oldest)
		_frame_cache[integer_frame] = poses
	return poses

func _sample_group(group_index: int, frame0: float, parent: Transform2D, opacity: float, output: Array, depth: int) -> void:
	if depth >= MAX_DEPTH or opacity <= 0.000001: return
	for track in _groups[group_index].tracks:
		var local: float = frame0 - track.start
		if local < 0.0 or local >= track.end: continue
		for key_index in track.keys.size():
			var key: Dictionary = track.keys[key_index]
			if local < key.start or local >= key.start + key.duration: continue
			var matrix: Transform2D = _matrices[key.matrix]
			var alpha: float = key.alpha
			var relative: float = local - key.start
			if key.easing != 0 and key_index+1 < track.keys.size():
				var following: Dictionary = track.keys[key_index+1]
				var weight = _ease(relative / key.duration, key.easing)
				var target: Transform2D = _matrices[following.matrix]
				# Interpolate affine coefficients explicitly: decomposing to rotation
				# loses native reflections/skews and may choose the wrong turn.
				matrix = Transform2D(matrix.x.lerp(target.x, weight), matrix.y.lerp(target.y, weight), matrix.origin.lerp(target.origin, weight))
				alpha = lerpf(alpha, following.alpha, weight)
			var combined: Transform2D = parent * matrix
			var combined_alpha: float = opacity * alpha
			if combined_alpha > 0.000001:
				if track.child:
					var child_duration: int = _groups[track.index].duration
					var child_frame: float = key.offset
					if key.mode == 1: child_frame = minf(child_duration-1.0, child_frame+relative)
					elif key.mode == 2: child_frame = fposmod(child_frame+relative, float(child_duration))
					# Fixed-frame mode has no implicit progression. Clamp invalid
					# fixed offsets to the final child frame as graphic symbols do.
					child_frame = clampf(child_frame, 0.0, child_duration-1.0)
					_sample_group(track.index, child_frame, combined, combined_alpha, output, depth+1)
				else:
					var sprite: Dictionary = _images[track.index]
					# Keep excluded atlas entries addressable without drawing them.
					if sprite.drawable:
						var texture := _sprite_texture(sprite)
						if texture != null:
							var trim: Vector2 = sprite.trim
							output.append({"texture":texture, "transform":combined * Transform2D(0.0, trim), "native_transform":combined, "trim_offset":trim, "alpha":combined_alpha, "name":sprite.name, "native_image_s":sprite.native_s, "image_index":track.index, "matrix_index":key.matrix, "group_index":group_index})
			break

func _sprite_texture(sprite: Dictionary) -> Texture2D:
	if sprite.texture == null and not sprite.path.is_empty():
		var path: String = sprite.path
		sprite.texture = load(path) as Texture2D
		sprite.path = ""
		if sprite.texture == null: _error("could not load native slice texture: " + path)
	return sprite.texture

func _ease(progress: float, easing: int) -> float:
	var x = clampf(progress, 0.0, 1.0)
	if easing == 254: return x
	if easing == 0: return 0.0
	var control: Array = _curves[(easing-1)/4]
	if control.size()>4: return _piecewise_ease(x,control)
	var x1: float = float(control[0])/1000000.0
	var y1: float = float(control[1])/1000000.0
	var x2: float = float(control[2])/1000000.0
	var y2: float = float(control[3])/1000000.0
	# Invert cubic X with bounded bisection; using Y(progress) directly is wrong.
	var low = 0.0
	var high = 1.0
	for iteration in 18:
		var t = (low+high)*0.5
		if _cubic(t, x1, x2) < x: low = t
		else: high = t
	return _cubic((low+high)*0.5, y1, y2)

static func _supported_curve(value: Variant) -> bool:
	if not value is Array or value.size()<4 or value.size()%6!=4: return false
	# Keep the old four-control-value path unchanged. Longer native curves
	# need strictly ordered time anchors so choosing a segment is unambiguous.
	if value.size()==4: return true
	for coordinate in value:
		if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)): return false
	var start_x=0.0
	for offset in range(0,value.size(),6):
		var end_x=float(value[offset+4])/1000000.0 if offset+4<value.size() else 1.0
		if end_x<=start_x or end_x>1.0: return false
		for index in [offset,offset+2]:
			var control_x=float(value[index])/1000000.0
			if control_x<start_x or control_x>end_x: return false
		start_x=end_x
	return true

static func _piecewise_ease(x: float, control: Array) -> float:
	if x<=0.0: return 0.0
	if x>=1.0: return 1.0
	var start=Vector2.ZERO
	for offset in range(0,control.size(),6):
		var first=Vector2(float(control[offset]),float(control[offset+1]))/1000000.0
		var second=Vector2(float(control[offset+2]),float(control[offset+3]))/1000000.0
		var end=Vector2(float(control[offset+4]),float(control[offset+5]))/1000000.0 if offset+4<control.size() else Vector2.ONE
		if x<=end.x:
			if is_equal_approx(x,end.x): return end.y
			var low=0.0; var high=1.0
			for iteration in 24:
				var t=(low+high)*0.5
				if _cubic_segment(t,start.x,first.x,second.x,end.x)<x: low=t
				else: high=t
			return _cubic_segment((low+high)*0.5,start.y,first.y,second.y,end.y)
		start=end
	return 1.0

static func _cubic_segment(t: float, p0: float, p1: float, p2: float, p3: float) -> float:
	var inverse=1.0-t
	return inverse*inverse*inverse*p0+3.0*inverse*inverse*t*p1+3.0*inverse*t*t*p2+t*t*t*p3

static func _cubic(t: float, p1: float, p2: float) -> float:
	var inverse = 1.0-t
	return 3.0*inverse*inverse*t*p1 + 3.0*inverse*t*t*p2 + t*t*t

static func pose_bounds(pose: Dictionary) -> Rect2:
	var texture: Texture2D = pose.texture
	var size = texture.get_size()
	var matrix: Transform2D = pose.transform
	var rectangle = Rect2(matrix * Vector2.ZERO, Vector2.ZERO)
	for corner in [Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]:
		rectangle = rectangle.expand(matrix * corner)
	return rectangle

func bounds(frame0: float, minimum_alpha: float = 0.01) -> Rect2:
	var result = Rect2()
	var started = false
	for pose in render_poses(frame0):
		if pose.alpha < minimum_alpha: continue
		var rectangle = pose_bounds(pose)
		result = result.merge(rectangle) if started else rectangle
		started = true
	return result

func sequence(name: String) -> Dictionary:
	for entry in sequences:
		if str(entry.get("name", "")) == name: return entry.duplicate(true)
	return {}

func cached_frames() -> int:
	return _frame_cache.size()
