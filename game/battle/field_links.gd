extends RefCounted
## Switches control a local area during a charge.
const ATLAS := preload("res://battle/art/fields/junctions.png")
const Sprites := preload("res://battle/field_sprites.gd")
const Biome := preload("res://battle/biome.gd")
const CUTS := [
	Rect2(43,92,349,284),Rect2(454,92,347,284),Rect2(823,57,431,326),
	Rect2(23,558,366,141),Rect2(440,558,366,141),Rect2(832,458,414,261),
	Rect2(6,888,404,264),Rect2(421,875,403,277),Rect2(825,813,425,431)]
const COLORS := [Color("#7edcff"),Color("#ffb655")]
const TYPES := ["frost","flame"]
const DURATION := 3.2
const RECHARGE := 8.0
const MEET_DISTANCE := 66.0
const COMBO_RADIUS := 165.0
static var pieces := {}

static func piece(index: int, world: String = "tree_forest") -> AtlasTexture:
	if index < 2: return Biome.fixture(world,Biome.ICE+index)
	if not pieces.has(index):
		var tile := AtlasTexture.new()
		tile.atlas = ATLAS
		tile.region = CUTS[index]
		tile.filter_clip = true
		pieces[index] = tile
	return pieces[index]


static func configure(item: Dictionary, which: int, zoom: float) -> void:
	item.merge({"type":TYPES[which],"art":TYPES[which],"cell":which,"ready_at":0.,
		"active_until":-1.,"reach":167./sqrt(zoom),"affected":{}},true)


static func trigger(board, team: Dictionary, item: Dictionary) -> void:
	if board.clock < item.ready_at or team.members.is_empty(): return
	item.ready_at = board.clock+RECHARGE
	item.active_until = board.clock+DURATION
	item.affected.clear()
	item.owner = team.id
	item.source = team.members.front()
	board.play_bumper(true)
	board._fx("ring",item.a,item.a,COLORS[item.cell],item.radius*2.0,.31)


static func pierce(board, team: Dictionary, first: Dictionary) -> void:
	team.pierce_until = -1.
	var dir: Vector2 = team.vel.normalized()
	for foe: Dictionary in board.foes:
		if foe.hp<=0. or not foe.get("pack",false): continue
		var d: Vector2 = (foe.at-first.at)*board.zoom
		if d.dot(dir)<-34. or d.dot(dir)>160. or absf(d.cross(dir))>49.: continue
		board._fx("dash",first.at,foe.at,board.Gold,17.,.22)
		board._damage(foe,foe.hp,team.members[0],team.id,board.Gold,"贯穿",first.at)


static func advance(board) -> void:
	for item: Dictionary in board.level.switches:
		if board.clock >= item.active_until: continue
		for foe: Dictionary in board.foes:
			if foe.hp <= 0. or foe.kind=="boss" or item.affected.has(foe.id): continue
			if item.a.distance_to(foe.at)>item.reach: continue
			item.affected[foe.id] = true
			if item.type == "frost":
				foe.stun_until = maxf(foe.get("stun_until",0.),board.clock+2.25)
				foe.locked = {}
				foe.cool = maxf(foe.cool,.45)
				board._fx("ice",foe.at,foe.at,COLORS[0],foe.radius*2.8,2.25)
			else:
				board._damage(foe,55.,item.source,item.owner,COLORS[1],"引燃",item.a)
	for team: Dictionary in board.teams:
		if team.meet_target < 0: continue
		if board.clock > team.meet_until or team.recover>0. or team.members.is_empty() or team.meet_target>=board.teams.size():
			team.meet_target = -1
			continue
		var ally: Dictionary = board.teams[team.meet_target]
		if ally.highland or ally.members.is_empty() or ally.recover>0.:
			team.meet_target = -1
			continue
		# Relative sweep also catches teams moving in opposite directions.
		var from: Vector2 = team.prev-ally.prev
		var to: Vector2 = team.at-ally.at
		var nearest := to if from.is_equal_approx(to) else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,from,to)
		if nearest.length()>MEET_DISTANCE: continue
		team.meet_target = -1
		var center: Vector2 = ally.at
		board._fx("converge",center,center,board.Teal,COMBO_RADIUS,.44)
		board.play_bumper(true)
		for foe: Dictionary in board.foes:
			if foe.hp>0. and center.distance_to(foe.at) <= COMBO_RADIUS+foe.radius:
				board._damage(foe,54.,team.members[0],team.id,board.Teal,"合击",center)
				board._add_combo(ally,1)




static func _band(board, field: Transform2D, a: Vector2, b: Vector2, width: float, id: int, tint: Color) -> void:
	var delta := b-a
	board.draw_set_transform_matrix(field*Transform2D(delta.angle(),a))
	var frame := Sprites.prepare(board,piece(id),Vector2i(42,24) if id==5 else Vector2i(36,14))
	board.draw_texture_rect(frame.art,Rect2(-1.,-width*.5,delta.length()+2.,width),false,tint)


static func draw(board, _field: Transform2D) -> void:
	for item: Dictionary in board.level.switches:
		var remaining: float = item.active_until-board.clock
		if remaining<=0.: continue
		var opacity := clampf(minf(remaining,DURATION-remaining)*6.,0.,1.)
		var diameter: Vector2 = Vector2.ONE*item.reach*2.0
		preload("res://battle/field_art.gd")._lit(board,item.a,diameter,Color(COLORS[item.cell],.35*opacity))


static func direction(board, pos: Vector2, axis: Vector2, scale: Vector2) -> void:
	var field := Transform2D(0.,scale*board.zoom,0.,Vector2.ZERO)
	var offset: float = board.Operators.cell(board)*(.88 if axis==Vector2.UP else .55)
	var unit: float = 1./board.zoom
	_band(board,field,pos+axis*offset,pos+axis*(offset+31.*unit),18.*unit,5,Color.WHITE)
	board.draw_set_transform_matrix(field)


static func effect(board, field: Transform2D, fx: Dictionary, phase: float) -> void:
	if fx.kind=="ice":
		var span: Vector2 = Vector2(1.,.62)*fx.size
		board.draw_texture_rect(piece(6),Rect2(fx.a-span*Vector2(.5,.22),span),false,Color(1,1,1,minf(.79,(1.-phase)*6.)))
		return
	var diameter: float = fx.size*2.*(1.-pow(1.-phase,5))
	board.draw_set_transform_matrix(field*Transform2D(phase*2.4,fx.a))
	board.draw_texture_rect(piece(8),Rect2(-Vector2.ONE*diameter*.5,Vector2.ONE*diameter),false,Color(1,1,1,1.-phase*phase))
	board.draw_set_transform_matrix(field)
	var flash := Vector2(148.,108.)*(.8+phase)
	board.draw_texture_rect(piece(2),Rect2(fx.a-flash*.5,flash),false,Color(1,1,1,maxf(0.,1.-phase*2.)))
