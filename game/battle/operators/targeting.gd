extends "res://battle/operators/passives.gd"
## Tap to use the normal skill. Drag a portrait to set the next device's
## position, including for automatic refills. No mark persists on a new sortie.
const CHOICE := ["drone","mine","raise","turrets","obelisk","wave","play","airdrop"]
const PRECISE := ["巫恋","麦哲伦","稀音","白铁","维什戴尔","锡人","衡沙","电弧","令","深海色"]
const ROAD := ["W","罗宾","霜华","钼铅","多萝西"]


func aiming(m: Dictionary) -> bool:
	for finger in b.swipe_fingers.values():
		if finger.get("aim",false) and finger.serial==m._serial: return true
	return false


func aimable(m: Dictionary) -> bool:
	if not m.has("move") or m.casting or m.hp<=0.: return false
	if m.move.has("outpost") or m.kit.has("outpost"): return m.get("can_move_station",false) or m.get("first_station",false)
	if m.name=="哈蒂娅" and m.get("rank",1)>=3 and m.eq==5 and m.casts==0: return true
	if m.name in ["凯瑟琳","阿兰娜"] or m.move.has("arm"): return true
	if active(m): return m.live.has("play") or m.live.has("wave") and not m.turned
	if m.move.has("wave"): return false
	return m.name in PRECISE or m.move.keys().any(func(k): return k in CHOICE)


func may_plan(m: Dictionary) -> bool:
	return m.has("move") and (m.move.has("mine") or m.move.has("drone") or m.name=="巫恋")


func site_allowed(m: Dictionary, at: Vector2) -> bool:
	if at==Vector2.INF or not Geometry2D.is_point_in_polygon(at,b.rim) or at.y>b.level.paddle_center.y-98.: return false
	if m.move.has("wave"): return true
	if m.kit.has("outpost"):
		if m.get("can_move_station",false) and m.has("station") and at.distance_to(m.station)<unit_size*.55: return false
		return b._launch_room(at,Vector2.ZERO) and not b.level.posts.any(func(x):return at.distance_to(x)<unit_size*.45) and (position(m).distance_to(at)<=unit_size*1.65 or in_field(m,at,m.kit) and m.get("first_station",false) and not m.get("can_move_station",false))
	if m.name=="哈蒂娅": return true
	if m.name in ["凯瑟琳","阿兰娜"]: return not fitting_at(m,at).is_empty()
	if m.name in ROAD:
		if b.level.posts.any(func(pos): return at.distance_to(pos)<unit_size*.55): return false
		if not b._launch_room(at,Vector2.ZERO): return false
		for f: Dictionary in b.foes:
			if real_foe(f) and not flying(f) and at.distance_to(f.at)<maxf(unit_size*.44,f.get("radius",0.)): return false
		if owned(m,"mine").any(func(e): return at.distance_to(e.at)<unit_size*.38): return false
	if m.move.has("raise"):
		if owned(m,"platform").any(func(e): return e.level<2 and at.distance_to(e.at)<unit_size*.75): return true
		if not b._launch_room(at,Vector2.ZERO) or b.level.posts.any(func(e): return at.distance_to(e)<unit_size): return false
		return not b.foes.any(func(e): return real_foe(e) and not flying(e) and at.distance_to(e.at)<unit_size*.8)
	if m.move.has("drone") or m.name in ["巫恋","锡人"]: return true
	if m.move.has("turret"):
		for i in b.level.posts.size():
			if b.Highland.vacant(b,i) and b.level.posts[i].distance_to(at)<unit_size*.8: return true
		return false
	return in_field(m,at,m.template)


func mine_site(m: Dictionary, at: Vector2) -> Vector2:
	if at==Vector2.INF: return Vector2.INF
	if site_allowed(m,at): return at
	# The rush front points at the relay. Put the mine ahead of the next
	# walker, never directly underneath it. Keep the original range mask.
	var forward := axis(m)
	var closest := unit_size*1.25
	for foe: Dictionary in b.foes:
		if not real_foe(foe) or flying(foe) or not foe.has("target_goal"): continue
		if foe.at.distance_to(at)>=closest: continue
		closest = foe.at.distance_to(at)
		forward = foe.at.direction_to(foe.target_goal)
	if forward.is_zero_approx(): forward = Vector2.UP
	for distance in [.61,.97,1.54,2.1,2.9]:
		for yaw in [0.,.55,-.55,1.05,-1.05,1.57,-1.57,2.1,-2.1,2.62,-2.62,PI]:
			var point: Vector2 = at+forward.rotated(yaw)*unit_size*float(distance)
			if site_allowed(m,point): return point
	var p := position(m)
	for i in [1.,1.6,.5,2.3,2.95]:
		var fallback := p+axis(m)*unit_size*float(i)
		if site_allowed(m,fallback): return fallback
	var mask: Array = []
	if m.has("post_id"):
		mask = POST._profile(m,dynamic_mask(m)).cells.keys()
	else:
		for xy in (m.skill_mask if dynamic_mask(m) else m.range_mask): mask.append(Vector2i(xy[0],xy[1]))
	var face := axis(m)
	var best := INF
	var empty := Vector2.INF
	for xy: Vector2i in mask:
		var tile := p+(float(xy.x)*face-float(xy.y)*face.orthogonal())*unit_size
		var dist := at.distance_squared_to(tile)
		if dist<best and site_allowed(m,tile):
			empty = tile
			best = dist
	return empty


func dynamic_mask(m: Dictionary) -> bool:
	return m.template.has("_skill") and not m.get("skill_mask",[]).is_empty()


func mark_site(m: Dictionary, at: Vector2) -> bool:
	if not present(m) or not aimable(m) or not site_allowed(m,at): return false
	if m.kit.has("outpost"):
		var moved: bool = m.get("can_move_station",false)
		for station in owned(m,"outpost"): devices.erase(station)
		patch(m,"outpost",at,.7,FAR,{"icon":2})
		m["station"]=at
		m["first_station"]=false
		m["can_move_station"]=false
		if moved and b.potential.active: b.potential.event("switch",m,{},{"kind":"station"})
		return true
	if m.name=="哈蒂娅" and m.charge>=1.:
		m["fortify"]=true
		if b.program.invoke(m): return true
		m.erase("fortify")
		return false
	if m.name in ["凯瑟琳","阿兰娜"]:
		var v := fitting_at(m,at)
		if v.is_empty(): return false
		if m.name=="凯瑟琳":
			var prev := actor(m.get("shield_link",-1))
			if is_same(v,prev): return false
			var value := minf(m.hp_max*.10,prev.get("shield",0.))
			if not prev.is_empty(): prev.shield -= value
			m.shield_link=v._serial
			shield(v,value)
			b._fx("line",position(m),at,ink(m),4.,.18)
			return true
		var result := {"kind":"fitting","ok":false}
		b.potential.event("supply",m,{},result,v)
		return result.ok
	if m.move.has("arm") and m.get("ore_stock",0)>0 and owned(m,"mine").size()<(3 if m.get("rank",1)>=2 else 2):
		m.ore_stock-=1
		plant(m,at,m.template)
		return true
	if active(m):
		if m.live.has("wave"): return close(m,position(m).direction_to(at))
		if m.live.has("play"): return place_stones(m,at)
		return false
	if m.move.has("play") and m.charge<1.:
		return place_stones(m,at)
	if m.move.has("wave") and not active(m): return false
	if not may_plan(m) and (m.charge<1. or not legal(m,m.template,true)): return false
	m["point"] = at
	b._fx("ring",at,at,ink(m),unit_size*.57,.24)
	if m.charge>=1. and legal(m,m.template,true):
		if b.program.invoke(m):
			note("aim",m)
			return true
	if may_plan(m):
		note("plan",m)
		return true
	m.erase("point")
	return false


func detonate_ore(m: Dictionary, at := Vector2.INF) -> bool:
	if not m.get("move",{}).has("arm") or not present(m): return false
	var ready := owned(m,"mine").filter(func(e): return e.ready<=b.clock+EPS)
	if at!=Vector2.INF:
		var match_ := {}
		var dist := unit_size*.54
		for e in owned(m,"mine"):
			if at.distance_to(e.at)>dist: continue
			match_ = e
			dist = at.distance_to(e.at)
		if match_.is_empty(): return false
		if not ready.has(match_):
			var state := {"kind":"ore","ok":false}
			b.potential.event("return",m,{},state,{},match_)
			return state.ok
		ready.erase(match_)
		ready.push_front(match_)
	if ready.is_empty(): return false
	var order := uid()
	b.potential.event("switch",m,{},{"kind":"ore","sequence":order})
	for i in ready.size():
		ready[i]["ore_first"]=i==0
		ready[i]["ore_code"]=order
		detonate(m,ready[i])
	return true


func place_stones(m: Dictionary, at: Vector2) -> bool:
	if m.pieces<=0 or b.clock<m.get("laid_at",-1.)+.15: return false
	var opened := active(m)
	var limit := mini(int(m.live.play),m.ammo_left) if opened else 2
	var count := 0
	var direction := axis(m)
	for i in mini(limit,int(m.pieces)):
		var landing_at := at+direction*unit_size*i
		if not site_allowed(m,landing_at) or owned(m,"mine").any(func(e): return landing_at.distance_to(e.at)<unit_size*.42): break
		plant(m,landing_at,m.live if opened else m.template)
		count += 1
	if count==0: return false
	m["laid_at"] = b.clock
	m.pieces -= count
	if opened:
		m.ammo_left -= count
		if m.pieces<=0 or m.ammo_left<=0: finish(m)
	note("stones",m,count)
	return true


func blast_ready(m: Dictionary) -> bool:
	return m.get("move",{}).has("arm") and owned(m,"mine").any(func(e): return e.ready<=b.clock+EPS)


func display_meter(m: Dictionary, fallback: String) -> String:
	if not m.has("kit"): return fallback
	if blast_ready(m): return "引爆 %d"%m.ore_stock if m.get("ore_stock",0)>0 else "引爆"
	if m.get("ore_stock",0)>0: return "库存 %d"%m.ore_stock
	if active(m):
		var d: Dictionary = m.live
		if d.has("play"): return "棋 %d/%d"%[m.pieces,m.ammo_left]
		if d.has("ammo"): return "余 %d 发"%m.ammo_left
		if d.has("plates"): return "余 %d 层"%m.plates
		if d.has("toggle") or d.has("permanent"): return "收技" if closeable(m) else "持续"
		if d.has("wave") and not m.turned: return "转向"
		if m.active_until-b.clock>999.: return "持续"
	elif m.move.has("deployUses") and m.deploy_casts>=m.move.deployUses or m.move.has("uses") and m.casts>=m.move.uses: return "已用尽"
	elif m.sp_cost==0: return "已部署"
	elif m.has("point"): return "已选点"
	elif m.charge>=1. and aimable(m): return "拖放"
	elif m.carry>=.99999: return "储备 %d"%floori(m.charge+m.carry)
	return fallback


func draw_aim() -> void:
	if not enabled or b.paused or b.ended or b.drawer_open or b.selected_team>=b.teams.size(): return
	var members: Array = b.teams[b.selected_team].members
	for m in members:
		if not m.has("point"): continue
		b.draw_arc(m.point,unit_size*.34,0.,TAU,28,Color(ink(m),.65),2.5/b.zoom,true)
	for finger in b.swipe_fingers.values():
		if not finger.get("aim",false) or not finger.moved or finger.team!=b.selected_team or finger.slot>=members.size(): continue
		var m: Dictionary = members[finger.slot]
		if m._serial!=finger.serial or not aimable(m): continue
		var at: Vector2 = finger.at/b.zoom
		var valid := site_allowed(m,at)
		var color := Color(ink(m),.85) if valid else Color("#eb7255")
		var r := unit_size*float(m.move.get("r",.56))
		if m.has("post_id") and not m.move.has("drone") and not m.move.has("raise"): POST.paint(b,m,position(m),axis(m),true,false)
		b.draw_line(position(m),at,Color(color,.65),2./b.zoom,true)
		b.draw_circle(at,r,Color(color,.15))
		b.draw_arc(at,r,0.,TAU,48,color,2.5/b.zoom,true)
		if not valid: b.draw_line(at-Vector2.ONE*r*.66,at+Vector2.ONE*r*.66,color,2.5/b.zoom,true)


func fitting_at(m: Dictionary, at: Vector2) -> Dictionary:
	if m.name=="阿兰娜" and m.get("rank",1)<2: return {}
	var which := {}
	var dist := unit_size*.8
	for v in living():
		if is_same(m,v): continue
		var gap := at.distance_to(position(v))
		if gap>=dist: continue
		which=v
		dist=gap
	return which
