extends RefCounted
## All the coordinates below are in the 720-wide field painting. Motion is
## solved in world units. The actor on the overpass never touches this layer.
const Water := preload("res://battle/channel_profile.gd")
const Biome := preload("res://battle/biome.gd")
const PF := preload("res://battle/native/power_flip_data.gd")
const LIGHT := preload("res://assets/beacon/native/starting_effect_e.png")
const HALO := preload("res://assets/beacon/native/starting_effect_a.png")
enum {BRIAR, PIT, WAVE, SPIKES, DRIVE, WIND, FROST, RIFT, LIVE_WIRE, TOWER, WARNING, RUBBLE}

const FIELD_NOTES := {
	"tree_forest":["荆棘藤闸","穿藤会减速。从下往上穿透两次，或用剑型强力弹射斩开，浅滩开放八秒。"],
	"sand_sand03":["半埋水轮","正撞水轮会弹回。向上擦过左沿可开右渠，擦右沿开左渠。六秒内渠中双方提速。"],
	"sea_ship":["横浪导流缆","缆绳亮起时顺浪横穿，让接下来的浪头推走附近游走的地面敌人。"],
	"beast_dog_fort":["联锁双门","撞开门一侧的绞盘切换左右门。门槛被占用时延后关门，刺板发红时避开。"],
	"mecha_old_town":["换向传送带","横带每六秒换向。铜边亮起时从下往上穿过带缝，可横推带上游走的地面敌人。"],
	"japan_shrine":["回音钟庭","撞钟后三秒内用同一球撞亮起的檐角，清除该侧敌弹并停风两秒。回板会消音。"],
	"snow_plain":["融雪道岔","穿过两炉之间，五秒内触碰积雪可融雪八秒。冷处减速，融化后加速。"],
	"hell_valley":["重影索桥","入缝后从对岸弹出。重影会镜像重放入缝前的球路，碰到索结可拦下一名轻敌。"],
	"cyber_punk_highway":["内环电轨","两侧护栏会反弹。电轨预警后放电，触电会受伤并减速，可从外侧绕行。"],
	"shibuya_street":["倾楼落桥","路面交替亮红、坠落，砸晕附近的地面敌人。落稳后开放五秒，队伍通过前不会升起。"]
}
# period, seconds of warning, seconds of contact, damage per cycle
const TRAPS := {
	SPIKES: Vector4(4.4,1.10,.85,13.),
	LIVE_WIRE: Vector4(5.2,1.18,1.08,11.),
	TOWER: Vector4(5.6,1.45,.36,20.)
}
static var art := {}

# The warning light is a separate landmark from the impact circle.
# Keep its drawing bounds available when placing deployment stations.
static func tower_rect(site: Dictionary) -> Rect2:
	var size := Vector2(.88,1.22)*float(site.size.y)
	return Rect2(site.tower-size*.5,size)


static func belt_direction(at: float) -> int:
	return 1 if int(at/6.0)%2 == 0 else -1


# One clock for the artwork and the contact window. Zero is the frame
# the spikes rise, the current arcs or the falling block hits the ground.
static func phase(id: int, seconds: float) -> float:
	var rule: Vector4 = TRAPS[id]
	return fposmod(seconds,rule.x)-(rule.x-rule.z-.45)


static func _trap(board, team: Dictionary, site: Dictionary, p: Vector2) -> void:
	var id: int = site.id
	var rule: Vector4 = TRAPS[id]
	var time := phase(id,board.clock)
	var cycle := floori(board.clock/rule.x)
	if time<0. or time>=rule.z or team.get("trap_cycle",-1)==cycle: return
	team.trap_cycle = cycle
	var direction := Vector2.UP if p.distance_squared_to(site.at)<.25 else Vector2(site.at).direction_to(p)
	if id==LIVE_WIRE:
		team.vel *= .55
	else:
		team.vel += direction*235./board.zoom
	board._harm_member(team,team.members.front(),rule.w,true,{"terrain":id,"elemental":id==LIVE_WIRE},id==LIVE_WIRE,direction)


static func _thorns(board, team: Dictionary, site: Dictionary, gap: float, dt: float) -> void:
	if board.clock<site.get("grows",-1.):
		team.tangled = false
		return
	for cast: Dictionary in board.sword_casts:
		if cast.team.id!=team.id or not cast.member in team.members: continue
		if board.clock-cast.start>PF.duration("sword",cast.rank): continue
		if gap>PF.sword_radius(cast.rank)*board.zoom: continue
		site.grows = board.clock+8.
		team.tangled = false
		board._fx("slash",team.at,site.at/board.zoom,Color("#dcf093"),site.size.x*.72/board.zoom,.22)
		return
	if gap>0.:
		team.tangled = false
		return
	if not team.get("tangled",false):
		team.tangled = true
		team.vel *= .59
		site.touch = board.clock
	team.vel *= exp(-1.36*dt)


static func _teleport(board, team: Dictionary, index: int) -> void:
	if board.clock<team.get("gate_ready",-1.): return
	var exit: Dictionary = board.level.terrain[1-index]
	var outward: Vector2 = exit.outward
	team.at = (exit.at+outward*34.)/board.zoom
	team.vel = outward*clampf(team.vel.length(),460.,1040.*board.launch_speed_scale)
	team.facing = outward
	board._reset_formation(team)
	team.contacts.clear()
	team.gate_ready = board.clock+.65
	board._clear_meeting(team)
	for rift in board.level.terrain: rift.touch = board.clock
	board._fx("ring",team.at,team.at,Color("#e7a3ff"),36,.28)


static func advance(board, team: Dictionary, dt: float) -> void:
	if team.highland or team.members.is_empty() or team.recover>0.: return
	var z: float = board.zoom
	var p: Vector2 = team.at*z
	var sites: Array = board.level.terrain
	for i in sites.size():
		var site: Dictionary = sites[i]
		var local: Vector2 = p-site.at
		var offset := Vector2(maxf(0.,absf(local.x)-site.arm.x),local.y)
		var radius: float = site.size.y*.46
		if site.id==BRIAR:
			_thorns(board,team,site,offset.length()-radius,dt)
			return
		if site.id==RIFT: radius *= .73
		if offset.length_squared()>radius*radius:
			if site.id==WIND: team.turn_left = 1.27
			continue
		match site.id:
			PIT:
				var pull := 1.-offset.length()/radius
				team.vel = team.vel*exp(-1.90*dt)-local.normalized()*(.2+.8*pull)*440.*dt/z
			WAVE:
				team.vel.x += (1. if site.at.x<360. else -1.)*1700.*dt/z
			DRIVE:
				team.vel.x += belt_direction(board.clock)*1450.*dt/z
			WIND:
				# The wind turns a pass by at most 73 degrees. A slow ball
				# can always fall through the centre instead of orbiting it.
				var turn := minf(team.get("turn_left",1.27),5.8*dt)
				team.vel = team.vel.rotated(turn)
				team.turn_left = maxf(0.,team.get("turn_left",1.27)-turn)
			FROST:
				if board.clock>=site.get("thaw",-1.):
					team.vel *= .79
					site.thaw = board.clock+8.
				else:
					team.vel = (team.vel*exp(1.45*dt)).limit_length(1100.*board.launch_speed_scale)
			RIFT:
				_teleport(board,team,i)
			SPIKES,LIVE_WIRE,TOWER:
				_trap(board,team,site,p)
		return


# Only moving parts of triggered traps need a separate sprite.
static func _art(id: int, size: Vector2) -> Texture2D:
	var key := Vector3i(id,roundi(size.x),roundi(size.y))
	if not art.has(key):
		var image := Biome.hazard(id).get_image()
		if image.is_compressed(): image.decompress()
		image.resize(key.y,key.z,Image.INTERPOLATE_LANCZOS)
		art[key] = ImageTexture.create_from_image(image)
	return art[key]


static func _stamp(canvas: CanvasItem, tex: Texture2D, at: Vector2, size: Vector2, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect(tex,Rect2(at-size.abs()*.5,size),false,tint)


static func _danger(canvas: CanvasItem, site: Dictionary, seconds: float) -> void:
	var id: int = site.id
	var rule: Vector4 = TRAPS[id]
	var time := phase(id,seconds)
	if time < -rule.y or time>=rule.z: return
	var hot := time>=0.
	var at: Vector2 = site.at
	var size: Vector2 = site.size
	var beat := .5+.5*cos(time*18.)
	var glow := Color("#6762ff") if hot and id==LIVE_WIRE else Color("#ff5428")
	_stamp(canvas,LIGHT,at,size*1.65,Color(glow,.43+.32*beat))
	if id==TOWER:
		var block := size*.70
		if not hot:
			var t := 1.+time/rule.y
			var near := smoothstep(.47,1.,t)
			var flying: Vector2 = site.tower.lerp(at,near)-Vector2(0,block.y*.65*sin(near*PI))
			_stamp(canvas,HALO,site.tower,block,Color("#ff5827",.58+.38*beat))
			_stamp(canvas,LIGHT,at,size*(.27+t*.39),Color("#110916",.63))
			_stamp(canvas,_art(RUBBLE,block),flying,block*(.65+near*.35))
		else:
			var u := time/rule.z
			_stamp(canvas,_art(RUBBLE,block),at,block*(1.+.20*sin(u*PI)),Color(1.,1.,1.,1.-smoothstep(.56,1.,u)))
	elif hot:
		var rise := smoothstep(0.,.09,minf(time,rule.z-time))
		var tex := _art(id,size)
		_stamp(canvas,tex,at-Vector2(0.,size.y*.22*rise),size*Vector2(1.,.75+.52*rise),Color(1.25,1.2,1.35,rise))
		if id==LIVE_WIRE:
			_stamp(canvas,HALO,at,size*1.2,Color("#8eaeff",.38+.39*beat))

static func _surface(canvas, site: Dictionary, time: float, ratio: Vector2) -> void:
	var id: int = site.id
	var size: Vector2 = site.size
	var at: Vector2 = site.at*ratio
	var ink := Color.WHITE
	if id==BRIAR:
		var gone := smoothstep(0.,.32,site.get("grows",-1.)-time)
		if gone>=1.: return
		ink.a = 1.-gone
	if id==FROST: ink.a = .70 if time>=site.get("thaw",-1.) else 1.
	if id==DRIVE and belt_direction(time)<0: size.x = -size.x
	if id==TOWER:
		var tower: Vector2 = site.tower
		var high := tower_rect(site).size
		_stamp(canvas,_art(TOWER,high),tower*ratio,high*ratio)
		id = WARNING
	if id in [SPIKES,LIVE_WIRE,WARNING]:
		ink = Color(.8,.79,.83,.88) if id==SPIKES else Color(.82,.75,.81,.69)
	if id in [PIT,WIND]:
		var angle := time*(.38 if id==PIT else .85)
		canvas.draw_set_transform_matrix(Transform2D(0.,ratio,0.,at)*Transform2D(angle,Vector2.ZERO))
		_stamp(canvas,_art(id,size),Vector2.ZERO,size)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		var tex := _art(id,size.abs())
		if id in [BRIAR,DRIVE,RIFT]:
			_stamp(canvas,tex,at+Vector2(0,size.y*.075)*ratio,size*ratio,Color("#180f17a0"))
		_stamp(canvas,tex,at,size*ratio,ink)

static func preview(canvas, level: Dictionary) -> void:
	for site: Dictionary in level.terrain:
		_stamp(canvas,_art(WARNING if site.id==TOWER else site.id,site.size),site.at/level.zoom,site.size/level.zoom)

# Local water motion belongs to the lane the actor is actually in.
# Prefer the fastest passing unit when several touch the same narrow run.
static func _wash(board, lane:int) -> Vector4:
	var l:Dictionary=board.level
	var best:=Vector4.ZERO
	var speed:=0.
	for team:Dictionary in board.teams:
		if team.highland or team.members.is_empty() or team.recover>0.: continue
		var at:Vector2=team.at
		var gap:=Water.room(l,lane,at)
		if gap<=0.: continue
		var vel:Vector2=team.vel*l.zoom
		var rate:=smoothstep(56.,520.,vel.length())*smoothstep(0.,8.,gap)
		if rate<=speed: continue
		speed=rate
		var p:Vector2=at*l.zoom-Vector2(0.,112.)
		var dir:=vel.normalized()*rate
		best=Vector4(p.x,p.y,dir.x,dir.y)
	return best

static func draw(board) -> void:
	var seconds: float = board.clock
	var scale: Vector2 = board.DrawerScale if board.drawer_open else Vector2.ONE
	for site: Dictionary in board.level.terrain:
		board.draw_set_transform(Vector2.ZERO)
		_surface(board,site,seconds,scale)
		board.draw_set_transform(Vector2.ZERO,0.,scale)
		if TRAPS.has(site.id): _danger(board,site,seconds)
		if site.id in [RIFT,BRIAR]:
			var pulse := 1.-smoothstep(0.,.42,seconds-site.get("touch",-1.))
			if pulse>0.:
				_stamp(board,HALO,site.at,site.size*1.27,Color(1.,.51,.35,pulse*.63))
	if board.ground:
		board.ground.material.set_shader_parameter("seconds",seconds)
		if board.level.site==WAVE:
			var ship: Dictionary = board.level.get("action",{})
			board.ground.material.set_shader_parameter("wave_dir",float(ship.get("wave_side",1)))
			board.ground.material.set_shader_parameter("hooked",ship.get("hooked",false))
		if board.level.site==TOWER:
			var clock:Dictionary=board.level.action
			var phase_now:float=clock.get("slab_phase",0.)
			var heights:=Vector4(1.,1.,0.,0.)
			for block:Dictionary in board.level.solids:
				if block.kind!="slab": continue
				var i:=0 if block.id=="slab_l" else 1
				if block.disabled:
					heights[i]=0.
					continue
				if (i*2-1)!=clock.get("slab_side",0) or phase_now>=1.81: continue
				heights[i+2]=.55+.37*cos(phase_now*17.)
				heights[i]+=1.15*sin(PI*clampf((phase_now-.99)/.46,0.,1.))
				heights[i]*=1.-.78*smoothstep(1.45,1.54,phase_now)
			board.ground.material.set_shader_parameter("slabs",heights)
		if board.level.site==PIT:
			board.ground.material.set_shader_parameter("wash_l",_wash(board,0))
			board.ground.material.set_shader_parameter("wash_r",_wash(board,1))
			var state:Dictionary=board.level.get("action",{})
			board.ground.material.set_shader_parameter("flood",float(state.get("wet_side",0)) if seconds<state.get("wet_until",0.) else 0.)
	board.draw_set_transform(Vector2.ZERO,0.,scale*board.zoom)
