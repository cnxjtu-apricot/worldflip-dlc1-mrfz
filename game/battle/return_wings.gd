extends RefCounted
## A local bank on each side follows the same samples as the collision solver.
## Highlight the projected scenery on impact without drawing a second wall.
const Blades := preload("res://battle/host_paddles.gd")
const Track := preload("res://battle/return_track.gd")
const Parts := preload("res://battle/return_parts.gd")
const Biome := preload("res://battle/biome.gd")
const OFF := -10.0
var bearing: Texture2D
var ramps: Array[Dictionary] = []

static func pivot_art(world: String) -> AtlasTexture:
	# Keep the surveyed tyre joint on the expressway.
	if world=="cyber_punk_highway": return Biome.fixture(world,0)
	return Biome.post(world,1 if world=="beast_dog_fort" else 0)

func reset(level: Dictionary) -> void:
	ramps.clear()
	var z: float = level.zoom
	var rim: PackedVector2Array = level.rim
	bearing = Parts.piece(pivot_art(level.world),29.*z)
	for side in 2:
		var pivot: Vector2 = level.hinges[side]
		var run := PackedVector2Array()
		var under := PackedVector2Array([pivot])
		var step := 1 if side==0 else -1
		var k := 0 if side==0 else rim.size()-1
		while rim[k].y>level.shoulder_y+.01:
			if rim[k].y<pivot.y-.01: run.append(rim[k])
			elif rim[k].y>pivot.y+.01 and rim[k].y<level.drain_center.y-.01:
				under.insert(1,rim[k])
			k += step
		run.append(rim[k])
		run.reverse()
		run.append(pivot)
		# Stop before the last turn to keep the mouth open on deep fields.
		under[-1] = under[-1].lerp(under[-2],.13)
		var bank := Track.new(run,side)
		var lip := Track.new(under,side)
		ramps.append({"run":bank,"under":lip,"pivot":pivot,"side":side,"center":level.paddle_center.x,
			"roll":OFF,"kick":OFF,"power":0})

func roll(surface: Vector2, clock: float) -> void:
	if ramps.is_empty(): return
	var ramp := ramps[0 if surface.x<ramps[0].center else 1]
	if surface.y<=ramp.pivot.y and clock-ramp.roll>.25:
		ramp.roll = clock

func kick(side: int, clock: float, combo: int) -> void:
	if ramps.is_empty(): return
	ramps[side].kick = clock
	ramps[side].power = Blades.level(combo)

func draw(board, field: Transform2D, _combo: int) -> void:
	board.draw_set_transform_matrix(field)
	if not is_instance_valid(board.ground): return
	var pulse := Vector2.ZERO
	for ramp in ramps:
		var touch := 1.-smoothstep(.035,.19,board.clock-ramp.roll)
		var hit := 1.-smoothstep(.02,.21,board.clock-ramp.kick)
		pulse[ramp.side] = maxf(touch,hit)
	board.ground.material.set_shader_parameter("pulse",pulse)
