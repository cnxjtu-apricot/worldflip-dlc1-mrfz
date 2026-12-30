extends RefCounted
## Fixed scenery belongs to the full illustration. Only an impact or spell
## lights up its physical surface, at the point where the collision occurred.
const Art := preload("res://battle/field_art.gd")
const Terrain := preload("res://battle/field_terrain.gd")
const Sprites := preload("res://battle/field_sprites.gd")
const Biome := preload("res://battle/biome.gd")

static func banks(canvas, _level: Dictionary, field: Transform2D) -> void:
	canvas.draw_set_transform_matrix(field)

static func draw_world(board) -> void:
	Terrain.draw(board)

static func _station(canvas, level: Dictionary, pos: Vector2, shield: bool, now:=0.) -> void:
	var scale: float = level.scale_px/level.zoom
	if shield:
		var shape := Vector2(26,29)*scale
		var box := Rect2(pos-shape*Vector2(.5,.72),shape)
		var art := preload("res://battle/return_parts.gd").piece(Biome.landmark(level.site,true),shape.x*level.zoom,shape.y*level.zoom)
		canvas.draw_texture_rect(art,Rect2(box.position+Vector2(2,2)*scale,shape),false,Color("#120d177f"))
		canvas.draw_texture_rect(art,box,false)
		var extent := Vector2(24,26)*scale
		Art._lit(canvas,pos-Vector2(0.,extent.y*.45),extent,Color(.22,1.,.95,.23+.09*sin(now*4.)))
	else:
		# The original entrance, carved into the painted wall, remains visible.
		# Its landing pool catches the red light from incoming troops.
		var p := pos
		var best := INF
		for i in range(1,level.rim.size()):
			var q := Geometry2D.get_closest_point_to_segment(pos,level.rim[i-1],level.rim[i])
			if pos.distance_squared_to(q)<best:
				best=pos.distance_squared_to(q)
				p=q
		var pulse := .5+.5*sin(now*3.9+pos.x)
		Art._lit(canvas,p.lerp(pos,.26),Vector2(54.,46.)*scale,Color(1.,.30,.07,.32+.16*pulse))
		if now>0.:
			for j in 5:
				var t:=fposmod(now*.58+j*.2,1.)
				var at:=pos.lerp(p,t)+Vector2(13.*sin(34.*j+t*1.8),-7.*t)*scale
				Art._lit(canvas,at,Vector2(2.8,5.)*scale,Color(1.,.57,.16,sin(t*PI)))

static func station(board, pos: Vector2, shield: bool) -> void:
	_station(board,board.level,pos,shield,board.clock)

static func preview(canvas, level: Dictionary, field: Transform2D) -> void:
	banks(canvas,level,field)
	Art.draw(canvas,level,field,0.)
	preload("res://battle/ground_routes.gd").draw(canvas,level,field,0.)
	Terrain.preview(canvas,level)
	for p: Vector2 in level.gates: _station(canvas,level,p,false)
	for p: Vector2 in level.goals: _station(canvas,level,p,true)

# GroundSolids owns the entire sweep including rebound. Apply a localized
# impulse only on a closing contact, once, without teleporting the centre.
static func touch(board, team: Dictionary, item: Dictionary, point: Vector2, normal: Vector2) -> void:
	var speed: float = board.launch_speed_scale
	if item.type in ["spring","relay"]:
		var inward: float = -team.solid_incoming.dot(normal)
		var side := signf(board.level.paddle_center.x-point.x)
		if team.solid_incoming.y < -380.*speed and normal.x*side>.19 and normal.y>-.3:
			var up := normal.orthogonal()*side
			var drive := clampf(team.solid_incoming.length(),990.*speed,1440.*speed)
			team.vel = (up+normal*.16).normalized()*drive
		else:
			var pulse := maxf(0.,420.*speed-inward)
			team.vel = (team.vel+normal*pulse).limit_length(1060.*speed)
		var charged: bool = item.type=="relay" and board.clock>=team.relay_ready.get(item.token,-1.)
		if charged: board.charge_bumper(team,item.token)
		board.play_bumper(charged)
	item.hit_at = point-normal*board.Radius
	item.departure = team.vel.normalized()
	item.strength = clampf(team.vel.length()/(690.*speed),.68,1.1)
	item.flash_until = board.clock+.24
	item.impact_until = item.flash_until

static func draw(board, item: Dictionary, field: Transform2D) -> void:
	if item.flash_until<=board.clock: return
	var flash := clampf((float(item.flash_until)-float(board.clock))/.24,0.,1.)
	Sprites.impact(board,item,field,flash)
