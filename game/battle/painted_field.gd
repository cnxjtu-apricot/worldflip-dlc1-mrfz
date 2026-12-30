extends RefCounted
## Fixed screen survey, in the same 720 x 1280 plane as the texture.
const Biome := preload("res://battle/biome.gd")
const ORIGIN := Vector2(0,112)
const SIZE := Vector2(720,1016)
const CENTER := Vector2(180,182)
const SIDE_PX := 34.

static func contour(level: Dictionary, pins: Array) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for p: Vector2 in level.rim:
		if p.y<=level.shoulder_y+.1: continue
		if p.x*level.zoom<360.: left.append(p)
		else: right.append(p)
	left.append(Vector2(SIDE_PX/level.zoom,level.shoulder_y))
	for pos: Array in pins:
		left.append(Vector2(pos[0],pos[1])/level.zoom)
	left.append(Vector2((SIZE.x-SIDE_PX)/level.zoom,level.shoulder_y))
	left.append_array(right)
	level.rim = left

static func fit(level: Dictionary, site: int, nearest: float, farthest: float) -> void:
	var z: float = level.zoom
	var distance := inverse_lerp(nearest,farthest,z)
	var scale_px := 2.*lerpf(1.,.786,distance)
	var basis := Vector2.ONE*scale_px
	level.frame = Transform2D(0.,basis/z,0.,(ORIGIN+CENTER*2.-CENTER*basis)/z)
	level.site = site
	level.scale_px = scale_px
	level.flipped = false
	level.backdrop = Biome.land_path(site,level.edition)
	level.panel = Vector2(level.edition,2.) if level.edition<2 else Vector2(level.edition-2,3.)
