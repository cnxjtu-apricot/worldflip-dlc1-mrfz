extends RefCounted
## One visual pass per sweep. Coordinates are in cells, +X follows the cast.
## Everything is sampled from phase, including jitter. No gameplay RNG or timers.

# Source layers in the host project's assets/common/roster_v098_remaining:
# ice_dragon parts 068, 070, 078, 079, 080 and ice_witch_2anv alias 018.
const ICE := preload("res://battle/native/skill_burst/ice_shard.png")
const BLADE := preload("res://battle/native/skill_burst/crescent.png")
const POWDER := preload("res://battle/native/skill_burst/powder.png")
# waterdragon_kunfu parts 006, 062, 001, 040 and 047.
const ARC := preload("res://battle/native/skill_burst/arc.png")
const DROP := preload("res://battle/native/skill_burst/drop.png")
const SPLASH := preload("res://battle/native/skill_burst/splash.png")
const WATER := preload("res://battle/native/skill_burst/water.png")
const CURL := preload("res://battle/native/skill_burst/curl.png")
const GLOW := preload("res://assets/beacon/native/starting_effect_e.png")
const STREAK := preload("res://assets/promotion/native/amulet_get_l.png")
const BLUE := Color("#2e83ff")
const SNOW_LIGHT := Color("#deffff")
const LILAC := Color("#b491ff")
const GOLD := Color("#ffec7e")
const AQUA := Color("#5df8ff")


# Liskarm keeps her electric field. SilverAsh has no persistent range marker.
static func sustain_arc(board, field: Transform2D, origin: Vector2, facing: Vector2, cell: float,
		reach: float, age: float, strength: float) -> void:
	var cast := field * Transform2D(facing.angle(),origin).scaled_local(Vector2.ONE*cell)
	var extent := reach/cell
	var tick := floorf(age*13.)
	for side in [-1.,1.]:
		var edge := Vector2(extent,.37*side)
		var p := fposmod(age*1.64+side*.18,1.)
		var start := Vector2(.40,.26*side)
		var mid := start.lerp(edge,.5)
		_stamp(board,cast,STREAK,mid,Vector2(.16,extent-.24),PI*.5,LILAC,.66*strength)
		var spark := start.lerp(edge,p)
		spark.y += sin(tick*2.57+side)*.076
		_stamp(board,cast,ARC,spark,Vector2(.31,.71),PI*.5+side*.22,
			GOLD if side>0 else LILAC,strength*sin(PI*p))
		_flare(board,cast,spark,.39,tick*.27,GOLD,strength*sin(PI*p))
	board.draw_set_transform_matrix(field)


static func draw(board, effect: Dictionary, phase: float, field: Transform2D) -> void:
	var origin: Vector2 = effect.a
	var delta: Vector2 = effect.b - origin
	var cell := float(effect.size)
	if cell <= 0.0 or phase < 0.0 or phase >= 1.0 or delta.is_zero_approx():
		return
	var cast := field * Transform2D(delta.angle(), origin).scaled_local(Vector2.ONE * cell)
	var length := delta.length() / cell
	var opening := bool(effect.get("opening", false))
	match effect.kind:
		"fan":
			_blizzard(board, cast, length, phase, opening)
		"electric":
			_discharge(board, cast, length, phase, opening)
		"spray":
			_jet(board, cast, length, phase, opening)
	board.draw_set_transform_matrix(field)


static func _stamp(board, cast: Transform2D, image: Texture2D, center: Vector2, extent: Vector2,
		turn: float, tone: Color, alpha: float) -> void:
	if alpha < 0.015 or extent.x <= 0.0 or extent.y <= 0.0:
		return
	board.draw_set_transform_matrix(cast * Transform2D(turn, center))
	board.draw_texture_rect(image, Rect2(-extent * 0.5, extent), false, Color(tone, minf(1.0, alpha)))


static func _flare(board, cast: Transform2D, center: Vector2, size: float, turn: float,
		tone: Color, alpha: float) -> void:
	if alpha < 0.015: return
	_stamp(board, cast, GLOW, center, Vector2.ONE * size, 0, tone, 0.57 * alpha)
	_stamp(board, cast, STREAK, center, Vector2(0.10, 1.38) * size, turn, Color.WHITE, alpha)
	_stamp(board, cast, STREAK, center, Vector2(0.13, 0.83) * size, turn + PI * 0.5, SNOW_LIGHT, alpha)


# A single open crescent. The outer edge leads, with a tapered, translucent wake.
# Its radius is visual only. TrialOperators.in_triangle owns the hit test.
static func _ribbon(board, radius: float, start: float, end: float, width: float,
		edge: Color, wake: Color, alpha: float) -> void:
	if alpha < .012 or absf(end-start) < .05: return
	const SEGMENTS := 36
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	points.resize(2*(SEGMENTS+1))
	colors.resize(points.size())
	for i in SEGMENTS+1:
		var u := float(i)/SEGMENTS
		var ray := Vector2.from_angle(lerpf(start,end,u))
		var taper := maxf(.015,sin(u*PI)*(.48+.82*u))
		var shade := alpha*smoothstep(.0,.27,u)*smoothstep(.0,.09,1.-u)
		var j := points.size()-1-i
		points[i] = ray*radius
		points[j] = ray*(radius-width*taper)
		colors[i] = Color(edge,edge.a*shade)
		colors[j] = Color(wake,wake.a*shade)
	board.draw_polygon(points,colors)


static func _blizzard(board, cast: Transform2D, length: float, t: float, opening: bool) -> void:
	# Show the raised blade first. Mirror the sweep with the sprite.
	if t <= .10: return
	var side := -1. if cast.x.x < -.01 else 1.
	var stroke := smoothstep(.10,.53,t)
	var tail := smoothstep(.41,.94,t)
	var head := side*lerpf(-1.40,1.46,stroke)
	var start := side*lerpf(-1.53,.98,tail)
	var travel := smoothstep(.12,.91,t)
	var radius := length*(.31+.55*smoothstep(.10,.54,t)+.14*travel)
	var shine := smoothstep(.10,.26,t)*(1.-smoothstep(.43,.89,t))
	var breadth := 1. if opening else .78
	board.draw_set_transform_matrix(cast)
	_ribbon(board,radius+.11,start,head,.32*breadth,Color(.32,.92,1.,.03),Color(.13,.59,1.,.73),shine)
	_ribbon(board,radius,start,head,.72*breadth,Color(.33,.99,1.,.94),Color(.10,.29,1.,.0),shine)
	_ribbon(board,radius+.015,start,head,.123*breadth,Color.WHITE,SNOW_LIGHT,shine)
	_ribbon(board,radius*.79,start-.09*side,head-.21*side,.063,AQUA,Color(.6,.95,1.,.05),shine*.91)
	if opening:
		_ribbon(board,radius*1.08,start+.18*side,head,.049,SNOW_LIGHT,Color(.3,.86,1.,.13),shine*.86)
	var edge := Vector2.from_angle(head)*radius
	_flare(board,cast,edge,(.57+.34*stroke)*breadth,head,AQUA,shine)
	# Cast chips off the moving edge. They drift outwards and fully dissolve
	# before the next swing, even when the caster keeps moving.
	for i in (28 if opening else 17):
		var seed := fposmod(i*.618,1.)
		var p := (t-.14-.32*seed)/(.32+.19*fposmod(i*.37,1.))
		if p <= 0. or p >= 1.: continue
		var angle := side*(-1.31+2.68*seed+.14*p)
		var distance := length*(.35+.41*seed+.19*fposmod(i*.72,1.)+.26*p)
		var at := Vector2.from_angle(angle)*distance
		var flash := sin(PI*p)
		if i%5 == 0:
			_stamp(board,cast,POWDER,at,Vector2(.53,.18)*flash,angle+PI*.5,SNOW_LIGHT,.56*flash)
		else:
			_stamp(board,cast,ICE,at,Vector2(.084,.15+.28*seed)*flash,angle+side*.45,SNOW_LIGHT,flash)


static func _discharge(board, cast: Transform2D, length: float, t: float, opening: bool) -> void:
	var flash := 0.74 + 0.26 * sin(t * 9.5 * PI)
	var alpha := smoothstep(0.0, 0.055, t) * (1.0 - smoothstep(0.53, 0.93, t))
	var muzzle := Vector2(0.43, 0)
	var end := Vector2(lerpf(0.50, length, smoothstep(0.0, 0.14, t)), 0)
	var tick := floorf(t * 13.0)
	_stamp(board, cast, GLOW, muzzle.lerp(end, 0.5), Vector2(length, 1.08), 0, Color("#7046ff"), alpha * 0.68)
	_stamp(board, cast, STREAK, muzzle.lerp(end, 0.5), Vector2(0.65, end.x), PI * 0.5, LILAC, alpha * 0.82)
	# One heavy channel and two broken branches. Re-strike at a fixed
	# cadence so 30/60/120 fps all use the same jagged path.
	for j in 3:
		var wire := PackedVector2Array([muzzle])
		var side := 0.0 if j == 0 else (1.0 if j == 1 else -1.0)
		for i in range(1, 8):
			var u := i * 0.125
			var y := sin(i * 2.67 + tick * 1.77 + j * 2.0) * (0.18 if j == 0 else 0.13)
			y += side * sin(u * PI) * 0.32
			wire.append(muzzle.lerp(end, u) + Vector2(0, y))
		wire.append(end)
		var weight := 1.0 if j == 0 else 0.49
		var tone := GOLD if j == 2 else LILAC
		board.draw_set_transform_matrix(cast)
		board.draw_polyline(wire, Color("#5425c2", alpha * 0.72), 0.21 * weight)
		board.draw_polyline(wire, Color(tone, alpha), 0.135 * weight)
		board.draw_polyline(wire, Color(Color.WHITE, alpha * flash), 0.068 * weight)
		if j > 0:
			_stamp(board, cast, ARC, wire[4], Vector2(0.50, 1.13), PI * 0.5 + side * 0.13, tone, alpha * flash)
	_flare(board, cast, muzzle, 0.78, t, LILAC, flash * alpha)
	_flare(board, cast, end, (1.31 if opening else 0.93) * flash, -t * 0.72, GOLD, alpha)
	if opening:
		var pulse := sin(PI*smoothstep(0.09,0.84,t))
		for side in [-1.0,1.0]:
			var offset := Vector2(-0.19,side*(0.36+0.20*pulse))
			var curl := Vector2(0.40,1.02+0.60*pulse)
			_stamp(board,cast,ARC,end+offset,curl,side*0.85,GOLD if side > 0 else LILAC,pulse)
			_flare(board,cast,end+offset,0.67,-side*t,LILAC,pulse*flash)
	for i in (15 if opening else 9):
		var k := (t - 0.10 - fposmod(i * 0.179, 0.44)) / 0.46
		if k <= 0.0 or k >= 1.0: continue
		var aim := Vector2.RIGHT.rotated(i * 2.4 + 0.35)
		var center := end if i % 3 else muzzle.lerp(end, 0.48)
		var at := center + aim * (0.06 + (0.52 + 0.25 * (i % 2)) * k)
		var size := Vector2(0.113, 0.64) * (1.0 - 0.69 * k)
		_stamp(board, cast, STREAK, at, size, aim.angle() + PI * 0.5, GOLD if i % 2 else LILAC, 1.0 - k)


static func _jet(board, cast: Transform2D, length: float, t: float, opening: bool) -> void:
	var drive := smoothstep(0.0, 0.18, t)
	var tail := smoothstep(0.49, 0.80, t)
	var start := lerpf(0.37, length, tail)
	var tip := lerpf(0.48, length, drive)
	var beam := tip - start
	var strength := smoothstep(0.0, 0.09, t) * (1.0 - tail)
	var spray := smoothstep(0.08, 0.23, t) * (1.0 - smoothstep(0.49, 0.90, t))
	var center := Vector2((start + tip) * 0.5, 0.0)
	var water_size := Vector2(beam * 1.09, 0.64 + 0.07 * sin(t * 42.0))
	_stamp(board, cast, GLOW, center, water_size * Vector2(1.14, 1.56), 0, BLUE, 0.72 * strength)
	_stamp(board, cast, WATER, center, water_size, PI, Color("#82c9ff"), strength)
	_stamp(board, cast, STREAK, center, Vector2(0.22, 1.13 * beam), PI * 0.5, SNOW_LIGHT, strength)
	for i in 4:
		var u := fposmod(2.38 * t + i * 0.25, 1.0)
		var at := Vector2(start + beam * u, sin(t * 28.0 + i) * 0.042)
		var size := 0.55 + u * 0.42
		_stamp(board, cast, CURL, at, Vector2(0.37, size), sin(t * 18.0 + i) * 0.19, Color.WHITE, strength * 0.93)
		_stamp(board, cast, BLADE, at, Vector2(0.24, size), 0, SNOW_LIGHT, strength)
	# Water rolls up at the leading edge, then breaks apart with a
	# short ballistic fall in world-down, independent of aim.
	var cap := Vector2(tip, 0)
	_stamp(board, cast, SPLASH, cap, Vector2(0.56, 0.72 + 0.75 * t), 0, Color.WHITE, spray)
	_stamp(board, cast, POWDER, cap, Vector2(0.46 + t * 0.5, 0.38 + t), PI * 0.5, SNOW_LIGHT, spray * 0.85)
	_flare(board, cast, cap, 0.92 if opening else 0.72, t * 0.6, AQUA, spray)
	if opening:
		for side in [-1.0,1.0]:
			var wave := Vector2(-t*0.28, side*(0.18+t*0.76))
			_stamp(board,cast,SPLASH,cap+wave,Vector2(0.86,1.25),side*0.72,SNOW_LIGHT,spray)
			_stamp(board,cast,CURL,cap+wave*1.28,Vector2(0.53,1.13),side*1.40,AQUA,spray*0.9)
	var down := Vector2.DOWN.rotated(-cast.get_rotation())
	for i in (20 if opening else 13):
		var k := (t - 0.11 - fposmod(0.071 * i, 0.36)) / 0.53
		if k <= 0.0 or k >= 1.0: continue
		var side := 1.0 if i % 2 == 0 else -1.0
		var radius := fposmod(i * 0.381, 1.0)
		var aim := Vector2.RIGHT.rotated(side * (0.72 + 2.20 * radius))
		var at := cap + aim * (0.09 + k * (0.62 + radius * 0.61)) + down * (0.52 * k * k)
		var scale := Vector2(0.165, 0.31) * (0.66 + radius * 0.79) * (1.0 - 0.5 * k)
		_stamp(board, cast, DROP, at, scale, (aim + down * k).angle() + PI * 0.5, Color.WHITE, 1.0 - k * k)
