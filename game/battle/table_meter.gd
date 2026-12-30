extends RefCounted
## A single transparent brush of light fades in before FEVER. Its painted
## tip follows the same direction as the impending impulse.
const CURRENT := preload("res://battle/art/fields/survey/current.png")
const READY := .90

static var filtered: CanvasTexture

# The 90% preview tracks the very same enemy as the live launch.
static func aim(board, origin: Vector2) -> Vector2:
	var target: Dictionary = {}
	for enemy: Dictionary in board.foes:
		if enemy.hp <= 0: continue
		if not target.is_empty():
			if target.kind=="boss" and enemy.kind!="boss": continue
			if (enemy.kind=="boss")==(target.kind=="boss") and origin.distance_squared_to(target.at)<=origin.distance_squared_to(enemy.at): continue
		target=enemy
	if target.is_empty(): return Vector2.ZERO
	var facing := origin.direction_to(target.at)
	return Vector2.UP if facing.is_zero_approx() else facing

static func strength(fever, clock: float) -> float:
	if fever.remaining>0.: return 0.
	var ratio: float = fever.ratio()
	if ratio<READY: return 0.
	return (.28+.19*smoothstep(READY,1.,ratio))*(.80+.20*sin(clock*7.))

static func current(board, field: Transform2D, index: int, direction: Vector2, opacity: float, hit: float) -> void:
	var wave := sin(board.clock*6.8+index*1.8)
	var height := maxf(41./float(board.zoom),53.)
	var center: Vector2 = board.level.ports[index]/board.zoom + direction*height*(wave*.038+hit*.08)
	var size := Vector2(.81,1.+.13*hit)*height
	board.draw_set_transform_matrix(field*Transform2D(direction.angle()+PI*.5,center))
	if not filtered:
		filtered=CanvasTexture.new()
		filtered.diffuse_texture=CURRENT
		filtered.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var light_sand: bool = board.level.site==1 or board.level.site==6 or (board.level.site==4 and board.level.edition==1) or (board.level.site==3 and board.level.edition==3) or (board.level.site==5 and board.level.edition==0)
	var shade := Color(.025,.11,.23,opacity*(.81 if light_sand else .36))
	board.draw_texture_rect(filtered,Rect2(Vector2(-.53,-.47)*size,size*1.06),false,shade)
	var colour := Color(.33,.89,1.) if light_sand else Color.WHITE
	colour=colour.lerp(Color(1.3,1.,1.),hit)
	colour.a=opacity*(.93+.07*wave)
	board.draw_texture_rect(filtered,Rect2(-.5*size,size),false,colour)

static func draw(board, field: Transform2D) -> void:
	var amount := strength(board.fever,board.clock)
	if amount<=0.: return
	for i in board.level.ports.size():
		var dir := aim(board,board.level.ports[i]/board.zoom)
		current(board,field,i,Vector2.UP if dir.is_zero_approx() else dir,amount,0.)
	board.draw_set_transform_matrix(field)
