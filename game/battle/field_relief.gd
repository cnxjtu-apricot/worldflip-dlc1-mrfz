extends RefCounted
## A handful of windblown leaves or flakes above the painted site.
const COVER := preload("res://battle/art/fields/floor.png")
const DRIFT := {
	0:Rect2(70,202,65,60),3:Rect2(779,448,67,52),5:Rect2(592,695,43,34),
	6:Rect2(25,1088,36,36),9:Rect2(908,1396,57,39)}

static func breeze(board,field: Transform2D) -> void:
	var site: int = board.level.site
	if not DRIFT.has(site): return
	var source: Rect2 = DRIFT[site]
	var snow := site==6
	var pixels: float = 1.0/board.zoom
	# Each fall is anchored in field space. The drawer, hitstop and pause
	# therefore affect the scenery exactly as they do the fighters.
	for i in (16 if snow else 8):
		var t := fposmod(board.clock/(4.9+i%4*.72)+i*.618,1.)
		var wind := sin(t*TAU+i*3.75)
		var p := Vector2(70+(i*223+site*37)%555,128+(i*137)%637)
		p += Vector2(wind*28.+t*54.,t*230.)
		var size := (5. if snow else 9.)+i%3
		var ink := Color(1.,.97,.92,sin(t*PI)*(.68 if snow else .8))
		var angle := t*3.6+wind*.9
		var stamp := Vector2(size*(.68+wind*.32),size)
		board.draw_set_transform_matrix(field*Transform2D(angle,Vector2.ONE*pixels,0,p*pixels))
		board.draw_texture_rect_region(COVER,Rect2(-stamp*.5,stamp),source,ink)
	board.draw_set_transform_matrix(field)
