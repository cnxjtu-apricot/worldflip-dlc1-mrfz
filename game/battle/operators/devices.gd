extends "res://battle/operators/ordnance.gd"
## Summons, field projectors and traps live independently of the pinball body.
## Each records the deploy serial and a world point. Losing it is not a crew death.
const UNITS := "res://battle/operators/field_units.png"
const PET_ICON := {"深海色":4,"梅尔":5,"伺夜":6,"令":7,"凯尔希":8,"Mon3tr":8,"豆苗":9,
	"风丸":13,"特克诺":13,"死芒":8,"稀音":12,"麦哲伦":2,"白铁":2,"夜半":6,"罗宾":0,"波登可":1,
	"莫菲丝":6,"鸿雪":2,"羽毛笔":13,"电弧":12,"荒芜拉普兰德":6,"夜魔":6,"缪尔赛思":7,
	"温蒂":2,"渡桥":15,"维什戴尔":8,"夕":7,"傀影":6,"罗德岛隐秘队":6,"衡沙":12,"正义骑士号":12}
var unit_texture: Texture2D
var extra_posts: Dictionary = {}


func owned(m: Dictionary, kind := "pet") -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for e in devices:
		if e.kind==kind and e.owner==m._serial and e.get("hp",1.)>0.: arr.append(e)
	return arr


func landing(m: Dictionary, distance := 1.5, count := 0, next_to := false) -> Vector2:
	var p := position(m)
	var f := axis(m)
	if m.get("kit",{}).has("bombMark"): return safe_position(p+f*unit_size,p)
	if m.has("point") and count==0: return safe_position(m.point,p)
	var list := targets(m,p,f,m.kit)
	if list.is_empty(): list = within(p,4.,true)
	var point := p+f*distance*unit_size
	if not list.is_empty() and not next_to:
		var target := list[count%list.size()]
		point = target.at
		if target.get("motion","")=="rush": point = point.move_toward(target.target_goal,unit_size*.7)
	elif b.level.has("goals") and not b.level.goals.is_empty() and not next_to and count>0:
		point = b.level.goals[count%b.level.goals.size()]
	if count>0: point += Vector2.from_angle(count*2.399)*unit_size*.7
	return safe_position(point,p)


func place_pet(m: Dictionary, point: Vector2, d: Dictionary, cap := 3) -> Dictionary:
	var pets := owned(m)
	if m.name=="衡沙" and pets.size()>=2: return {}
	if m.name=="衡沙" or (m.name=="渡桥" and not m.has("cherry_time")):
		point = ground_for_device(m,point,pets)
		if point==Vector2.INF:
			m["waiting_device"]=true
			return {}
		m.erase("waiting_device")
	if m.name=="衡沙":
		cap=2
		d = d.merged({"petHP":40.},true)
	if d.has("scout"):
		if pets.size()>=2:
			m["lens_stock"]=1
			return {}
		var center := position(m)
		var nearest := INF
		var chosen := Vector2.INF
		for i in 26:
			var candidate := point if i==0 else center+axis(m).rotated(i*.52)*unit_size*(1. if i<=13 else 1.8)
			if not safe_position(candidate,center).is_equal_approx(candidate) or not in_field(m,candidate,m.kit): continue
			if not within(candidate,.42).is_empty() or pets.any(func(obj): return obj.at.distance_to(candidate)<unit_size*.63): continue
			if b.level.posts.any(func(loc): return loc.distance_to(candidate)<unit_size*.55): continue
			if nearest>candidate.distance_squared_to(point):
				nearest=candidate.distance_squared_to(point)
				chosen=candidate
			if nearest==0.: break
		if chosen==Vector2.INF:
			m["lens_stock"]=1
			return {}
		point = chosen
		cap = 2
	if pets.size()>=cap:
		if cap<=0: return {}
		if d.has("paint"):
			pets[0].at = point
			pets[0].until = b.clock+4.
		else: pets[0].hp = pets[0].max_hp
		return pets[0]
	var reserved := -1
	if d.get("turret",false) and not m.kit.has("paintKill"):
		var origin := point
		var best := INF
		for i in b.level.posts.size():
			if not b.Highland.vacant(b,i): continue
			var post: Vector2 = b.level.posts[i]
			var gap := origin.distance_to(post)
			if gap<best:
				point = post
				best = gap
				reserved = i
		if reserved<0: return {}
	var health := float(m.hp_max)*float(d.get("petHP",40. if d.has("scout") else 50.))*.01
	var modded := false
	var copied := -1
	var copy_atk := 0.
	var interval := 1.
	if d.has("copy") and not b.pending.is_empty():
		for donor: Dictionary in b.pending:
			if is_same(donor,m): continue
			health = donor.hp_max
			copied = donor._serial
			copy_atk = donor.atk
			modded = donor.attack_module!="contact"
			interval = maxf(.7,donor.interval)
			break
	var pet := {"owner":m._serial,"kind":"pet","at":point,"id":uid(),"hp":health,"max_hp":health,
		"at_base":point,"tier":0,"icon":PET_ICON.get(m.name,15),"radius":1.,"until":b.clock+float(d.get("petLife",FAR)),
		"beat":b.clock+.1,"aura_at":b.clock,"step":interval,"next_hurt":b.clock+.4,"copy_atk":copy_atk,
		"dmg":float(d.get("petDmg",40.)),"arts":d.get("petArts",false),"ranged":d.get("turret",false) or modded,
		"temporary":d.get("temporary",false),"disabled":0.,"count":0,"assists":{}}
	if d.has("petSlow"):
		pet["point_slow"]=d.petSlow
		pet.radius=.5
	if m.get("move",{}).has("ram"):
		pet["def"] = m.def*.6
		pet["axis"] = axis(m)
	if copied>=0:
		var source := actor(copied)
		pet["donor"] = copied
		pet["def"] = source.def
		pet["res"] = source.res
		pet["arts"] = source.get("kit",{}).get("arts",false) or source.attack_module in ["arts","arts_cast","slow_cast","flame","arts_chain"]
	if reserved>=0: pet["berth"] = reserved
	devices.append(pet)
	b._fx("ring",point,point,ink(m),.75*unit_size,.3)
	note("pet",m,health)
	if b.potential.active: b.potential.event("spawn",m,{},{"kind":"pet"},{},pet)
	return pet


func plant(m: Dictionary, p: Vector2, d: Dictionary) -> void:
	if m.name in b.program.ROAD:
		p = b.program.mine_site(m,p)
		if p==Vector2.INF: return
	var existing := owned(m,"mine")
	var max_count := 7 if d.has("chess") else (4 if d.has("resonate") or d.has("shockMine") else (3 if d.has("arm") else 2))
	if d.has("arm") and existing.size()>=(3 if m.get("rank",1)>=2 else 2):
		m["ore_stock"]=mini(4 if m.get("rank",1)>=2 else 2,m.get("ore_stock",0)+1)
		return
	if existing.size()>=max_count: devices.erase(existing[0])
	patch(m,"mine",p,float(d.get("r",1.)),FAR,{"ready":b.clock+d.get("arm",.12),"icon":1 if d.has("resonate") or d.has("chess") else 0,"config":d.duplicate()})
	if d.has("chess"):
		devices.back().config["lane"] = axis(m)
		devices.back()["live_move"] = active(m) and d.has("play")
	b._fx("ring",p,p,ink(m),unit_size*.42,.25)


func detonate(m: Dictionary, obj: Dictionary, trigger: Dictionary = {}) -> void:
	if not devices.has(obj): return
	if obj.config.has("chess") and b.potential.active:
		b.potential.event("pulse",m,trigger,{"kind":"chess"},{},obj)
	devices.erase(obj)
	var d: Dictionary = obj.config
	var zone := within(obj.at,obj.radius,true)
	if d.has("shockMine"):
		for f in zone:
			f.halt_until = b.clock+2.
			apply(f,"fragile",2.,d.shockMine)
			apply(f,"mined",2.)
		if b.potential.active and not zone.is_empty(): b.potential.event("blast",m,zone[0],{"kind":"mine","victims":zone,"n":zone.size()},{},obj)
		b._fx("ring",obj.at,obj.at,ink(m),unit_size,.26)
		return
	if not d.has("r") and not trigger.is_empty(): zone.assign([trigger])
	for f in zone:
		if obj.has("ore_code"): f["ore_code"]=obj.ore_code
		for h in int(d.get("hits",1)):
			hit(m,f,obj.at,d,obj.at)
		if d.has("chase") and in_field(m,f.at,m.kit):
			for i in 3: strike(m,f,power(m)*d.chase*.01,"速射",position(m))
	b._fx("ring",obj.at,obj.at,ink(m),unit_size*obj.radius,.35)
	if d.has("chess"):
		for mine: Dictionary in owned(m,"mine"):
			if link_cels(obj,mine): mine["force"] = b.clock+.12
	if d.has("resonate"):
		for mine: Dictionary in owned(m,"mine"):
			if obj.at.distance_to(mine.at)<=obj.radius*unit_size: mine["force"] = b.clock+d.resonate
	if b.potential.active: b.potential.event("blast",m,trigger if zone.is_empty() else zone[0],{"kind":"mine","at":obj.at,"n":zone.size(),"victims":zone},{},obj)
	note("detonate",m,zone.size())


func link_cels(left: Dictionary, right: Dictionary) -> bool:
	if is_same(left,right): return false
	var ray: Vector2 = (left.at-right.at)/unit_size
	var face: Vector2 = left.config.get("lane",Vector2.UP)
	return ray.length()>=.4 and ray.length()<=1.18 and minf(absf(ray.dot(face)),absf(ray.cross(face)))<=.23


func snow(m: Dictionary, p: Vector2) -> void:
	var snow_map := owned(m,"snow")
	for e in snow_map:
		if e.at.distance_to(p)<unit_size*.65:
			e.depth += 1
			if e.depth==5 and b.potential.active: b.potential.event("pulse",m,{},{"kind":"snow"},{},e)
			if e.depth<=5: return
			e.depth = 5
			p = e.at+axis(m)*unit_size
			break
	if snow_map.size()>=20: return
	patch(m,"snow",safe_position(p,position(m)),.65,FAR,{"depth":1,"touched":{}})


func deploy_device(m: Dictionary, d: Dictionary) -> void:
	var p := position(m)
	for i in int(d.get("pets",0)):
		var point := landing(m,1.2,i,d.has("construct") or d.has("engineer"))
		place_pet(m,point,d)
	if d.has("tide"): patch(m,"tide",landing(m),2.,5.,{"icon":4})
	if d.has("repairBot"): patch(m,"repair",p,d.repairBot,FAR,{"icon":3})
	if d.has("outpost") and m.first_life:
		m["first_station"]=m.first_life
		var point := ground_for_device(m,landing(m,1.,0,true),[])
		if point!=Vector2.INF:
			patch(m,"outpost",point,.7,FAR,{"icon":2})
			m["station"] = point
	if d.has("engineer"): place_pet(m,landing(m),{"petDmg":180,"turret":true},1)
	if d.has("mirror"): place_pet(m,p,{"petDmg":d.mirror,"petLife":4.,"petHP":70})
	if d.has("devices"):
		for i in int(d.devices): give_device(m)
	if d.has("deviceShield"):
		var best := nearby_ally(m,4.)
		if best.is_empty(): best = m
		m["shield_link"] = best._serial
		shield(best,m.hp_max*d.deviceShield*.01)
	if d.has("mobile"): patch(m,"mobile",landing(m,1.,0,true),1.,8.,{"icon":15})
	if d.has("mines"):
		for i in maxi(0,int(d.mines)-owned(m,"mine").size()):
			var at := landing(m,1.,i)
			if d.has("chess") and i==1 and not owned(m,"mine").is_empty():
				at = safe_position(owned(m,"mine")[0].at+axis(m)*unit_size,p)
			if d.has("chess"): m.pieces -= 1
			plant(m,at,m.template)
	if d.has("prism"): patch(m,"prism",landing(m,2.,0,true),.5,6.,{"icon":11,"axis":axis(m)})


func nearby_ally(m: Dictionary, r: float, role := "", forward := false) -> Dictionary:
	var chosen := {}
	var value := FAR
	var p := position(m)
	for u in living():
		if is_same(m,u) or (not role.is_empty() and u["class"]!=role): continue
		var diff := (position(u)-p)/unit_size
		var x := diff.dot(axis(m))
		if diff.length()>r or (forward and x<-.15): continue
		var merit := diff.length()+(absf(diff.cross(axis(m))) if forward else 0.)
		if merit<value:
			value = merit
			chosen = u
	return chosen


func refresh_gear(v: Dictionary) -> void:
	if v.is_empty(): return
	v["gadget_shield_t"] = 0.
	for item in devices:
		if item.kind=="gear" and item.get("holder",-1)==v._serial and not item.get("used",false):
			v.gadget_shield_t = maxf(v.gadget_shield_t,item.until)


func give_device(m: Dictionary) -> void:
	if owned(m,"gear").size()>=3: return
	var ally := nearby_ally(m,1.)
	if ally.is_empty(): ally = m
	apply(ally,"gadget",4.,10.)
	apply(ally,"gadget_shield",4.)
	patch(m,"gear",position(ally),1.,4.,{"icon":15,"holder":ally._serial,"used":false})


func summon(m: Dictionary, d: Dictionary) -> void:
	var n := int(d.get("summon",0))
	if d.has("petLife") and d.has("petSlow") and not owned(m).is_empty():
		for e in owned(m):
			e.hp = e.max_hp
			e.until = b.clock+d.petLife
		if b.potential.active: b.potential.event("switch",m,{},{"kind":"friend"})
		return
	for i in n:
		var pos := landing(m,1.,i)
		if m.name=="风丸":
			var anchor := position(m)
			for side in [.785398,-.785398,.57,-.57]:
				var spot := anchor+axis(m).rotated(side)*unit_size
				if not safe_position(spot,anchor).is_equal_approx(spot): continue
				pos = spot
				if within(spot,.4).is_empty(): break
		if d.has("feed") and n==4 and not owned(m).is_empty():
			pos = safe_position(owned(m)[0].at+Vector2.from_angle(i*PI*.5)*unit_size,position(m))
		var cfg := d.duplicate()
		cfg["temporary"] = not (d.has("keep") or d.has("petLife") or d.has("petRest") or d.has("petHalt"))
		if n==4 and d.has("feed"): cfg["petHP"] = 25.
		place_pet(m,pos,cfg,6 if d.has("servants") else maxi(n+int(m.kit.get("pets",0)),3))
	if d.has("dragon"):
		var pets := owned(m)
		if pets.size()>=2:
			if b.potential.active:
				b.potential.event("switch",m,{},{"kind":"merge","all":[pets[0],pets[1]]},{},pets[1])
			pets[0].tier = 2
			pets[0].max_hp += pets[1].max_hp
			pets[0].hp += pets[1].hp
			devices.erase(pets[1])
	if d.has("ram"):
		for e in owned(m): ram_device(m,e)
	if d.has("turrets"):
		for i in int(d.turrets):
			var pos := landing(m,2.,i)
			var contacted := within(pos,1.,true)
			patch(m,"beacon",pos,1.,m.duration,{"icon":2,"held_target":contacted[0].id if not contacted.is_empty() else -1})
			for foe in within(pos,1.): freeze_action(foe,1.)
	if d.has("sun"):
		var pos := landing(m,1.,0,true)
		patch(m,"sun",pos,1.,m.duration,{"icon":11})
		burst(m,pos,1.,power(m),"真击",1.)
	if d.has("flag"):
		m["banner_at"] = m.site
		patch(m,"flag",m.site,1.5,m.duration,{"icon":10})
	if d.has("obelisk"):
		patch(m,"tower",m.site,1.,m.duration,{"icon":11,"hold":d.obelisk})
	if d.has("drone"):
		patch(m,"drone",m.site,d.r,m.duration,{"icon":3,"heal":d.drone})
	if d.has("raise"): temporary_post(m)
	if d.has("monster"):
		for e in owned(m): e["started_kills"] = int(e.get("kills",0))
	if d.has("oath"):
		for i in 4:
			var at := safe_position(position(m)+Vector2.from_angle(i*PI*.5)*unit_size,position(m))
			if not b._launch_room(at,Vector2.ZERO): continue
			var oath := place_pet(m,at,{"temporary":true,"petHP":80,"petDmg":160},4)
			oath["icon"] = 10
			oath["oath"] = true
	if d.has("prism"):
		for e in owned(m,"prism"): devices.erase(e)
		for i in int(d.prism):
			patch(m,"prism",safe_position(position(m)+axis(m)*unit_size*(1.+i),position(m)),.5,FAR,{"icon":11,"axis":axis(m)})
	if d.has("mine"): plant(m,m.site,d)
	if d.has("relay") or d.has("transform"):
		var pets := owned(m)
		m["stand"] = pets.front().at if not pets.is_empty() else m.site
		patch(m,"relay",m.stand,2.,m.duration,{"icon":12})
	if d.has("beast"):
		for e in owned(m):
			patch(m,"beast",e.at,1.5,2.,{"icon":6,"source":e.id,"pulses":0})
			for f in within(e.at,1.5,true): freeze_action(f,2.,"sleep")
	if d.has("detonate"):
		for e in owned(m):
			var contacts := within(e.at,d.r)
			burst(m,e.at,d.r,power(m)*2.2,"术击",1.)
			devices.erase(e)
			if not contacts.is_empty() and b.potential.active: b.potential.event("blast",m,contacts[0],{"kind":"otter","victims":contacts,"n":contacts.size()},{},e)
		m["rebuild"] = b.clock+3.
	if d.has("devour"):
		var pets := owned(m)
		for i in int(d.devour):
			if pets.size()<=1: break
			devices.erase(pets.pop_back())
			if pets[0].tier<6:
				pets[0].tier += 1
				if b.potential.active: b.potential.event("switch",m,{},{"kind":"upgrade"},{},pets[0])
			pets[0].hp = minf(pets[0].max_hp,pets[0].hp+pets[0].max_hp*.2)


const LiveField := preload("res://battle/live_field.gd")

func temporary_post(m: Dictionary) -> void:
	var point := landing(m,1.5)
	var posts := owned(m,"platform")
	var cap := int(m.kit.get("tower",2))
	posts.sort_custom(func(x,y): return point.distance_squared_to(x.at)<point.distance_squared_to(y.at))
	if m.parts<=0: return
	if posts.size()>=cap or (not posts.is_empty() and point.distance_to(posts[0].at)<unit_size):
		for e in posts:
			if e.level>=2: continue
			m.parts -= 1
			e.level += 1
			e.max_hp += m.hp_max*.2
			e.hp = minf(e.hp+m.hp_max*.2,e.max_hp)
			b._fx("ring",e.at,e.at,ink(m),unit_size,.2)
			break
		return
	for i in 12:
		if (not b.level.has("solids") or LiveField.temporary_room(b,point)) and b._launch_room(point,Vector2.ZERO) and not b.level.posts.any(func(e): return e.distance_to(point)<unit_size):
			var slot: int = b.level.posts.size()
			b.level.posts.append(point)
			if b.level.has("solids"): LiveField.sync_posts(b.level)
			extra_posts[slot] = m._serial
			m.parts -= 1
			patch(m,"platform",point,.7,FAR,{"post":slot,"hp":m.hp_max,"max_hp":m.hp_max,"level":1,"icon":15})
			return
		point = safe_position(position(m)+Vector2.from_angle(i*.52)*unit_size*2.,position(m))


func pet_action(m: Dictionary, e: Dictionary, d: Dictionary, now: float, dt: float) -> void:
	var near := within(e.at,.7 if d.has("paintKill") else e.radius,true)
	if e.has("point_slow"):
		for unit in within(e.at,e.radius):
			apply(unit,"snare",maxf(.05,dt*1.2),e.point_slow)
	if d.has("scout") and m.get("rank",1)>=2:
		for f in within(e.at,d.scout): apply(f,"reveal",.08)
	if now<e.disabled and not d.has("scout"): return
	if not near.is_empty() and not e.ranged and e.get("hidden_t",0.)<=now:
		var first: Dictionary = near[0]
		if d.has("petWall") and near.size()>1:
			var second: Dictionary = near[1]
			apply(second,"pet_contact",.25)
			second["pet_serial"]=m._serial
			if not boss(second):
				second["meet_t"] = now+.22
				if not e.get_or_add("met",{}).has(second.id):
					e.met[second.id] = true
					apply(second,"held",.6)
			if b.potential.active: b.potential.event("contactPet",m,second,{},{},e)
		apply(first,"pet_contact",.25)
		first["pet_serial"] = m._serial
		if b.potential.active: b.potential.event("contactPet",m,first,{},{},e)
		if not boss(first) and not e.has("point_slow"):
			first["meet_t"] = now+.22
			if not e.get("met",{}).has(first.id):
				e.get_or_add("met",{})[first.id] = true
				apply(first,"held",.6)
		if now>=e.next_hurt:
			e.next_hurt = now+1.
			var protection := float(e.get("def",float(m.def)*.5))+float(e.get("def_bonus",0.))
			if d.has("scout"): protection *= d.get("petPower",100.)*.01
			if m.move.has("monster"): protection = float(m.def) if in_field(m,e.at,d) else 0.
			var damage := maxf(1.,float(first.get("attack",5.))-protection)
			if b.potential.active:
				var incoming := {"kind":"pet","val":damage,"arts":false}
				b.potential.event("deathPrep",m,first,incoming,{},e)
				damage = incoming.val
			if e.get("shell",false):
				damage *= .7
				e["shell"] = false
			e.hp -= damage/(2.1 if d.has("petWall") else 1.)
			if e.hp<=0.: e["fallen"] = true
			if b.potential.active: b.potential.event("petHurt",m,first,{"val":damage},{},e)
			if e.hp<=0.: return
			b._fx("hit",e.at,e.at,ink(m),16.,.14)
	if d.has("dragon") and now>=e.aura_at:
		e.aura_at += .5
		for f in near: strike(m,f,power(m)*.2,"术击",e.at)
	if d.has("waterClone") and now>=e.aura_at and not e.ranged:
		e.aura_at = now+2.
		for f in near:
			move_enemy(f,e.at,.5,true)
			freeze_action(f,.5)
	if d.has("cannon") or d.has("engineer"):
		for t: Dictionary in b.teams:
			if t.highland or t.members.is_empty() or e.at.distance_to(t.at)>unit_size*.65: continue
			if stamp(e.assists,"ball"+str(t.id),.45):
				e.count += 1
				if e.count%int(d.get("cannon",5))==0:
					var leader: Dictionary = t.members[0]
					e.get_or_add("gun_queue",[]).append([leader._serial,leader.generation])
		if e.count<int(d.get("cannon",5)): return
	if e.get("sleeping",false) or now<e.disabled or now<e.beat or d.has("petWall") or e.dmg<=0.: return
	var range_ := 3. if e.ranged or d.has("turret") else 1.
	var candidates := within(e.at,range_,range_<2.)
	if d.has("paintKill"):
		candidates = near.duplicate()
		if d.has("turret"):
			candidates.clear()
			for foe in b.foes:
				if eligible(m,foe,d) and in_field(m,foe.at,d): candidates.append(foe)
	if candidates.is_empty() and d.has("collaborate"):
		for other in owned(m):
			if other.id==e.id: continue
			candidates = within(other.at,3.)
			if not candidates.is_empty(): break
	if candidates.is_empty():
		e.beat = now+.12
		return
	candidates.sort_custom(func(x,y): return weight(x)>weight(y) if d.has("petHalt") else b._threat_distance(x)<b._threat_distance(y))
	if b.potential.active and d.has("servants"): b.potential.event("focus",m,candidates[0],{"kind":"pet","list":candidates},{},e)
	var f: Dictionary = candidates[0]
	if e.has("pet_target"):
		var chosen := enemy(e.pet_target)
		if candidates.has(chosen): f = chosen
		e.erase("pet_target")
	if m.name=="风丸":
		for alt in candidates:
			if alt.id!=m.get("last_enemy",-1) and not m.meet.has(alt.id):
				f = alt
				break
	if d.has("cannon") or d.has("engineer"):
		e.count -= int(d.get("cannon",5))
		e.hp -= e.max_hp*.1
		if not e.get("gun_queue",[]).is_empty():
			var order: Array = e.gun_queue.pop_front()
			var gunner := actor(order[0])
			if b.potential.active and present(gunner) and gunner.generation==order[1]:
				b.potential.event("pulse",m,f,{"kind":"cannon"},gunner,e)
	e.beat = now+e.step*100./float(d.get("petSpeed",100.))
	var base: float = float(e.copy_atk) if e.copy_atk>0. else power(m)*e.dmg*.01
	var raw: float = base*(1.+e.tier*.1)*float(d.get("petPower",100))*.01+e.get("atk_bonus",0.)
	var tag := "术击" if e.arts else "速射"
	if d.has("monster"):
		tag = "真击"
		raw *= lerpf(2.2,1.,phase(m))
	if d.has("aligned"): raw *= 1.8 if line_of(m,e.at,axis(m),f.at,{"line":3}) else 1.4
	if d.has("collaborate"): raw = power(m)*.8+e.get("atk_bonus",0.)
	if b.potential.active:
		var packet := {"val":raw,"kind":tag}
		b.potential.event("pet",m,f,packet,{},e)
		raw = packet.val
	if d.has("oath"):
		strike(m,f,raw,"真击",e.at)
		var count := 1
		for other in within(f.at,1.5,true):
			if count>=3: break
			if is_same(other,f) or not blocked(other): continue
			strike(m,other,raw,"真击",e.at)
			count += 1
	elif d.has("petR"): burst(m,f.at,d.petR,raw,tag)
	else: strike(m,f,raw,tag,e.at)
	b._fx("bolt",e.at,f.at,ink(m),6.,.2)
	if d.has("petPush"): move_enemy(f,e.at,d.petPush)
	if d.has("petHalt"): f.halt_until = now+d.petHalt
	if d.has("collaborate"): apply(f,"vulnArts",2.,d.collaborate)
	if d.has("pack"): strike(m,f,power(m)*.3,"术击",e.at)
	if d.has("waterClone") and e.ranged: freeze_action(f,1.,"bind")
	if f.hp<=0.:
		e["kills"] = int(e.get("kills",0))+1
		if b.potential.active: b.potential.event("exec",m,f,{"kind":"pet","val":raw},{},e)
	note("summonHit",m,raw)


func place_spawn(m: Dictionary, d: Dictionary) -> void:
	var point := landing(m)
	if m.get("waiting_device",false): place_pet(m,point,m.kit,2)
	if m.get("cherry_time",FAR)<=b.clock and owned(m).is_empty():
		var pt: Vector2 = m.cherry_at
		if b.potential.active: b.potential.event("switch",m,{},{"kind":"rebuild"})
		place_pet(m,m.get("cherry_at",pt),m.kit,1)
		m.erase("cherry_time")
	if m.get("lens_stock",0)>0 and owned(m).size()<2:
		if not place_pet(m,point,m.kit,2).is_empty(): m.lens_stock = 0
	if d.has("servants") or d.has("paintKill"): return
	if d.has("pets") and m.get("rebuild",FAR)<=b.clock:
		var cap := int(m.kit.pets)
		if d.has("pack") or m.name=="伺夜": cap = 3
		for i in cap-owned(m).size(): place_pet(m,landing(m,1.,i),m.kit,cap)
		m.rebuild = FAR
	if d.has("tide") and stamp(m,"tide_return",8.): patch(m,"tide",point,2.,5.,{"icon":4})
	if d.has("snow") and stamp(m,"snow_at",3.):
		for f in targets(m,position(m),axis(m),d):
			if not flying(f): snow(m,f.at)
	if d.has("mobile") and active(m) and owned(m,"mobile").is_empty() and stamp(m,"next_shield",8.):
		patch(m,"mobile",landing(m,1.,0,true),1.,8.,{"icon":15})


func advance_devices(dt: float) -> void:
	var now := float(b.clock)
	for e in devices.duplicate():
		if not devices.has(e): continue
		var m := actor(e.owner)
		if not present(m) or e.until<=now+EPS or e.get("hp",1.)<=0.:
			if e.kind=="pet" and present(m):
				if m.name=="渡桥":
					m["cherry_at"]=e.at
					m["cherry_time"]=now+10.
				var d := profile(m)
				if m.move.has("monster"): m.rebuild = minf(m.rebuild,now+5.)
				if d.has("petRespawn"): m.rebuild = minf(m.rebuild,now+d.petRespawn)
				if d.has("splitPet") and roll(25.): place_pet(m,landing(m),d,6)
			if e.kind=="platform": remove_post(e.post)
			devices.erase(e)
			if b.potential.active and present(m): b.potential.event("petDie" if e.kind=="pet" else "broken",m,{},{"kind":e.kind,"expired":e.until<=now+EPS},{},e)
			continue
		var d := profile(m)
		if e.kind=="pet":
			if e.hp<=0.: continue
			pet_action(m,e,d,now,dt)
			continue
		var area := within(e.at,e.radius,e.kind in ["mine","beacon","snow","mire","blaze","garden","tower","beast"])
		match e.kind:
			"electric":
				if now+EPS>=e.beat:
					e.beat += .6
					electric(m,e)
			"mine":
				if now<e.ready: continue
				if e.config.has("chess") and not e.get("live_move",false) and not e.has("force") and not owned(m,"mine").any(func(other): return link_cels(e,other)): continue
				if e.get("force",FAR)<=now or (not area.is_empty() and not e.config.has("arm")):
					detonate(m,e,{} if area.is_empty() else area[0])
			"mire":
				for f in area:
					apply(f,"snare",.15,40.)
					apply(f,"reduceArmor",.15,20.)
			"blaze":
				for f in area:
					if stamp(f,"fire_"+str(e.owner),1.): strike(m,f,power(m)*.65,"术击",e.at)
			"cage":
				for f in area: freeze_action(f,.15,"bind")
			"beacon","sun":
				e["held_target"] = -1 if area.is_empty() else area.front().id
				if not area.is_empty():
					area[0]["meet_t"] = now+.2
					apply(area[0],"held",.12)
			"tower":
				if not e.has("caught") and not area.is_empty():
					for target in area:
						if boss(target) or target.get("unstoppable",false): continue
						e["caught"] = target.id
						e["release"] = now+e.hold
						var left := minf(e.hold,e.until-now)
						freeze_action(target,left,"held")
						target["tower_owner"]=m._serial
						break
			"garden":
				if d.has("impactHeal"):
					for f in area:
						if not flying(f) and not f.has("grain_"+str(m._serial)): f["grain_"+str(m._serial)] = f.at
			"beast":
				if e.beat<=now+EPS and e.pulses<2:
					if not e.get("linger",false) and not owned(m).any(func(v):return v.id==e.source and v.hp>0.): continue
					e.beat += 1.
					e.pulses += 1
					for f in area: strike(m,f,power(m)*(1.5 if status(f,"sleep") else 1.),"术击",e.at)
			"snow":
				for f in area:
					if not e.touched.has(f.id):
						e.touched[f.id] = true
						strike(m,f,power(m)*.75,"术击",e.at)
					if e.depth>=5: freeze_action(f,.5,"freeze")
					if active(m):
						apply(f,"cold",2.)
						if stamp(f,"snow_"+str(m._serial),1.): strike(m,f,power(m)*.2,"术击",e.at)
			"drone","repair":
				if e.beat<=now+EPS:
					e.beat += 1.
					for u in living():
						if position(u).distance_to(e.at)<e.radius*unit_size: heal(m,u,power(m)*float(e.get("heal",20))*.01,false)
			"platform":
				if e.beat<=now+EPS:
					e.beat += 1.
					for f in area: e.hp -= f.get("attack",5.)
					if active(m):
						e.hp = minf(e.max_hp,e.hp+power(m)*.2)
						for t in b.teams:
							if t.highland and t.post_id==e.post and not t.members.is_empty():
								grant(t.members[0],1.)
								if b.potential.active: b.potential.event("pulse",m,{},{"kind":"repair"},t.members[0],e)
	if not devices.is_empty():
		for m in living():
			if not profile(m).has("seed") or not active(m): continue
			var key := "grain_"+str(m._serial)
			for f: Dictionary in b.foes:
				if not f.has(key) or boss(f) or flying(f) or not real_foe(f) or m.window_hits.has(f.id): continue
				if f.at.distance_to(f[key])>3.*unit_size:
					m.window_hits[f.id] = true
					f.at = f[key]
					b._fx("ring",f.at,f.at,ink(m),unit_size,.35)


func remove_post(index: int) -> void:
	if not extra_posts.has(index) or index>=b.level.posts.size(): return
	for t: Dictionary in b.teams:
		if not t.highland or t.members.is_empty(): continue
		if t.post_id==index:
			var u: Dictionary = t.members.front()
			if b.potential.active: b.potential.leave(u,true)
			t.members.pop_front()
			b.program.leave(u)
			b.Operators.prepare(u)
			u.erase("post_id")
			u.erase("facing")
			b.pending.append(u)
			b._clear_meeting(t)
			if b.selected_team==t.id:
				for other in b.teams:
					if other.members.is_empty(): continue
					b.selected_team = other.id
					if not other.highland: break
			if b.inspect_team==t.id: b.inspect_team = -1
		elif t.post_id>index:
			t.post_id -= 1
			t.members[0].post_id = t.post_id
	b.level.posts.remove_at(index)
	if b.level.has("solids"): LiveField.sync_posts(b.level)
	extra_posts.erase(index)
	var remaining := {}
	for k in extra_posts: remaining[k-1 if k>index else k] = extra_posts[k]
	extra_posts = remaining
	for obj in devices:
		if obj.kind=="platform" and obj.post>index: obj.post -= 1
		if obj.has("berth"):
			if obj.berth==index: obj.until = b.clock
			elif obj.berth>index: obj.berth -= 1
	b._refresh_controls()


func draw_wall(w: Dictionary) -> void:
	var normal: Vector2 = w.axis
	var along := normal.orthogonal()
	var t := float(b.clock)
	var start: Vector2 = w.at
	var step := unit_size*.38
	for side in [-1.,1.]:
		var last := start
		for j in range(1,82):
			var anchor_at := start+along*step*float(side)*j
			if not Geometry2D.is_point_in_polygon(anchor_at,b.rim): break
			var tip := anchor_at+normal*unit_size*(.16+.12*sin(7.*t+j*1.8+float(side)))
			b.draw_line(last,anchor_at,Color(1.,.25,.1,.4),.15*unit_size,true)
			b.draw_line(last,anchor_at,Color(1.,.72,.23,.94),.055*unit_size,true)
			b.draw_colored_polygon(PackedVector2Array([last,tip,anchor_at]),Color(1.,.36,.12,.55))
			last = anchor_at


func draw_units() -> void:
	if not enabled: return
	for w: Dictionary in walls: draw_wall(w)
	if devices.is_empty(): return
	if unit_texture==null: unit_texture = load(UNITS)
	if unit_texture==null: return
	var source_size := unit_texture.get_size()*.25
	for obj in devices:
		if not obj.has("icon"): continue
		var scale := maxf(32./b.zoom,unit_size*(.71 if obj.kind=="mine" else (1.0 if obj.kind=="pet" else .84)))
		var p: Vector2 = obj.at
		if obj.kind=="platform":
			p += Vector2(.34,.22)*unit_size
			scale = unit_size*.55
		elif obj.kind=="drone":
			p.y -= unit_size*.68+sin(b.clock*4.+obj.id)*3.
		elif obj.kind=="pet":
			if obj.has("berth"): p.y -= unit_size*.2
			p.y -= sin(b.clock*4.+obj.id)*2.
			scale *= 1.+.09*float(obj.tier)
			if obj.get("beat",0.)>b.clock+.79: p.y -= 2.
		var tint := Color.WHITE if obj.get("ready",0.)<=b.clock else Color(.65,.7,.8,.68)
		var src := Vector2i(int(obj.icon)%4,int(obj.icon)/4)
		b.draw_texture_rect_region(unit_texture,Rect2(p-Vector2.ONE*scale*.5,Vector2.ONE*scale),Rect2(Vector2(src)*source_size,source_size),tint)
		if obj.kind in ["pet","platform"] and obj.hp<obj.max_hp:
			var span := Vector2(scale*.62,3.)
			var corner := p+Vector2(-span.x*.5,scale*.42)
			b.draw_rect(Rect2(corner,span),Color("#18262d"))
			b.draw_rect(Rect2(corner,Vector2(span.x*obj.hp/obj.max_hp,span.y)),Color("#70daba"))


func electric(m: Dictionary, e: Dictionary) -> void:
	var objects: Array = b.level.posts.duplicate()
	objects.append(position(m))
	var touched := {}
	for i in 4:
		var dir: Vector2 = e.axis.rotated(i*PI*.5)
		var start: Vector2 = e.at
		var length: float = e.radius*unit_size
		var bounce := length
		for point: Vector2 in objects:
			var v := point-start
			var depth := dir.dot(v)
			if depth>.2*unit_size and depth<bounce and absf(dir.cross(v))<unit_size*.48:
				bounce = depth
		for j in (2 if bounce<length else 1):
			var tip := start+dir*(bounce if j==0 else length-bounce)
			b._fx("line",start,tip,ink(m),5.,.2)
			for f in b.foes:
				if not real_foe(f) or touched.has(f.id): continue
				if Geometry2D.get_closest_point_to_segment(f.at,start,tip).distance_to(f.at)>unit_size*.48: continue
				touched[f.id] = true
				strike(m,f,power(m)*e.dmg*.01,"术击",start)
				if b.potential.active: b.potential.event("pulse",m,f,{"kind":"current"},{},e)
				if roll(10.): apply(f,"tremble",1.)
			start = tip
			dir = -dir


func ram_device(m: Dictionary, e: Dictionary) -> void:
	var forward: Vector2 = e.get("axis",axis(m))
	var from: Vector2 = e.at
	var end: Vector2 = from
	for i in range(1,121):
		var point := from+forward*unit_size*.1*i
		if not b._launch_room(point,Vector2.ZERO): break
		end = point
		if b.level.posts.any(func(loc): return loc.distance_to(point)<=unit_size*.5): break
		if not within(point,.48,true).is_empty(): break
	e.at = end
	b._fx("bolt",from,end,ink(m),unit_size*.45,.25)
	burst(m,end,1.5,power(m)*1.8,"速射")
	for rival in within(end,1.5):
		apply(rival,"ram_weak",3.,35.)


func ground_for_device(m: Dictionary, wanted: Vector2, others: Array) -> Vector2:
	var center := position(m)
	var f := axis(m)
	var best := Vector2.INF
	var gap := INF
	# Search in actor space before accepting a tile. A second summon cannot
	# use the distant gate which is only a heading hint for walking pets.
	if not in_field(m,wanted,m.kit): wanted=center+f.rotated(.8 if not others.is_empty() else 0.)*unit_size
	for i in 361:
		var distance := .66+float(i/30)*.31
		var point: Vector2 = wanted if i==0 else center+f.rotated((i%30)*TAU/30.)*distance*unit_size
		var ds := point.distance_squared_to(wanted)
		if ds>=gap or not in_field(m,point,m.kit) or not safe_position(point,center).is_equal_approx(point): continue
		if b.level.posts.any(func(v):return point.distance_to(v)<unit_size*.58): continue
		if others.any(func(v):return point.distance_to(v.at)<unit_size*.74): continue
		if not b._launch_room(point,Vector2.ZERO) or not within(point,.41).is_empty(): continue
		best = point
		gap = ds
		if is_zero_approx(ds): break
	return best
