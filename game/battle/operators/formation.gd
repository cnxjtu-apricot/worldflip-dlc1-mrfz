extends RefCounted
## One director per field. Persistent records refer to actors by slot serial,
## not by a mutable party index, face name, or owning character ID.
const EPS := 0.00001
const FAR := 1000000.0
const Capacity := preload("res://battle/potential/capacity.gd")
const POST := preload("res://battle/post_range.gd")
const HUNTERS := ["斯卡蒂","幽灵鲨","归溟幽灵鲨","安哲拉","歌蕾蒂娅","乌尔比安"]
const LATERANO := ["能天使","新约能天使","空弦","送葬人","圣约送葬人","隐现","蕾缪安","信仰搅拌机","菲亚梅塔","安德切尔","公证所"]
const MUJICA := ["三角初华","丰川祥子","祐天寺若麦","若叶睦","八幡海铃"]
const HORSES := ["临光","耀骑士临光","野鬃","鞭刃","焰尾","瑕光","塑心","玛恩纳","流星","白金","远牙","砾","正义骑士号"]
const STUDENTS := ["凛冬","真理","古米","烈夏","早露","苦艾"]
const MINOS := ["帕拉斯","火神","断罪者","铸铁"]
var b
var devices: Array[Dictionary] = []
var tasks: Array[Dictionary] = []
var quake_running := false
var walls: Array[Dictionary] = []
var markers: Array[Dictionary] = []
var reserve_bonus := 0.
var previous_deploy := ""
var event_serial := 0
var deploy_serial := 0
var sequence := 0
var enabled := false
var field_step := 0.
var unit_size := 64.
var log_events: Array[Dictionary] = []
var measure := false
var source_override := -1

func reset(board) -> void:
	b = board
	devices.clear()
	tasks.clear()
	walls.clear()
	markers.clear()
	log_events.clear()
	reserve_bonus = 0.
	previous_deploy = ""
	event_serial = 0
	deploy_serial = 0
	sequence = 0
	source_override = -1
	field_step = 0.
	unit_size = b.Operators.cell(b)
	enabled = b.roster.any(func(m): return m.has("kit"))


func note(kind: String, m: Dictionary, value := 0., extra: String = "") -> void:
	if measure:
		log_events.push_back({"at":b.clock,"op":m.get("id",""),"event":kind,"value":value,"extra":extra})
		if log_events.size()>2400: log_events.pop_front()


func uid() -> int:
	event_serial += 1
	return event_serial


func active(m: Dictionary) -> bool:
	return m.get("field_active",false) and b.clock+EPS<m.get("active_until",0.)


func profile(m: Dictionary) -> Dictionary:
	return m.get("live",{}) if active(m) else m.get("kit",{})


func ink(m: Dictionary) -> Color:
	return m.get("tone",Color("#98dfef"))


func real_foe(foe: Dictionary) -> bool:
	return not foe.is_empty() and foe.get("hp",0.)>0. and not foe.get("leaked",false)


func boss(foe: Dictionary) -> bool:
	return foe.get("is_boss",false) or foe.get("kind","")=="boss"


func heavy(foe: Dictionary) -> bool:
	return boss(foe) or foe.get("kind","") in ["heavy","elite","captain","guard"] or foe.get("elite",false)


func weight(foe: Dictionary) -> int:
	var base := int(foe.get("weight",6 if boss(foe) else (3 if heavy(foe) else 1)))
	if status(foe,"lighter") or mod(foe,"lightened")>0.: base = maxi(0,base-1)
	return base


func flying(foe: Dictionary) -> bool:
	return foe.get("flying",false) or foe.get("lift_t",0.)>b.clock


func shooter(foe: Dictionary) -> bool:
	return foe.get("ranged",false) or foe.get("range",0.)>unit_size*1.6 or foe.get("kind","") in ["caster","shooter","archer","drone","boss"]


func ratio(m: Dictionary) -> float:
	return float(m.get("hp",0.))/maxf(1.,float(m.get("hp_max",1.)))


func living() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for t: Dictionary in b.teams:
		for m: Dictionary in t.members:
			if m.hp>0.: list.append(m)
	return list


func actor(serial: int) -> Dictionary:
	if serial>=0 and serial<b.roster.size():
		var m: Dictionary = b.roster[serial]
		if m.get("_serial",-1)==serial: return m
	return {}


func enemy(id: int) -> Dictionary:
	for foe: Dictionary in b.foes:
		if foe.id==id and real_foe(foe): return foe
	return {}


func team(m: Dictionary) -> Dictionary:
	var i := int(m.get("group",-1))
	if i>=0 and i<b.teams.size() and b.teams[i].members.has(m): return b.teams[i]
	for t: Dictionary in b.teams:
		if t.members.has(m):
			m["group"] = t.id
			return t
	return {}


func present(m: Dictionary) -> bool:
	return not m.is_empty() and m.get("hp",0.)>0. and not team(m).is_empty()


func position(m: Dictionary) -> Vector2:
	if m.has("stand"): return m.stand
	var t := team(m)
	if not t.is_empty(): return b._body(t,t.members.find(m))
	return m.get("last_pos",Vector2.ZERO)


func axis(m: Dictionary) -> Vector2:
	if m.has("fixed_axis") and active(m): return m.fixed_axis
	var t := team(m)
	return t.get("facing",m.get("aim",Vector2.UP))


func blocked(foe: Dictionary) -> bool:
	return foe.get("meet_t",0.)>b.clock or foe.get("held_t",0.)>b.clock


func engaged(m: Dictionary) -> int:
	var n := 0
	var marks: Dictionary = m.get("meet",{})
	for id in marks:
		if marks[id]>b.clock and not enemy(id).is_empty(): n += 1
	return n


func ready_for_sp(m: Dictionary) -> bool:
	return m.get("trial_operator",false) and m.get("sp_cost",0)>0 and not m.get("casting",false) and m.get("rest_until",0.)<=b.clock and m.get("active_until",0.)<=b.clock and m.charge<1. and (not m.has("kit") or (m.casts<m.move.get("uses",999999) and m.deploy_casts<m.move.get("deployUses",999999)))


func recipient(m: Dictionary, local := false) -> Dictionary:
	var best := {}
	var score := 10.
	for u: Dictionary in living():
		if is_same(m,u) or not ready_for_sp(u): continue
		var same: bool = b._link_id(u)==b._link_id(m) and b._link_id(m)>=0
		if local and not same: continue
		var value := float(u.charge)+(0. if same else 2.)
		if value<score:
			best = u
			score = value
	return best


func grant(m: Dictionary, amount: float) -> void:
	if m.is_empty() or amount<=0. or not m.get("trial_operator",false): return
	var before := float(m.charge)
	b.Operators.gain(m,amount,b.clock)
	if before<m.charge:
		note("sp",m,amount)
		if b.potential.active: b.potential.event("sp",m,{},{"val":minf(amount,(m.charge-before)*m.sp_cost)})


func give(m: Dictionary, amount: float) -> void:
	var u := recipient(m)
	if u.is_empty(): return
	grant(u,amount)
	b._fx("line",position(m),position(u),ink(m),4.,.22)


func roll(chance: float) -> bool:
	return chance>=100. or (chance>0. and b.rng.randf()*100.<chance)


func pick(list: Array):
	return list[b.rng.randi_range(0,list.size()-1)]


func stamp(o: Dictionary, key: String, span: float) -> bool:
	if o.get(key,-1.)>b.clock+EPS: return false
	o[key] = b.clock+span
	return true


func status(o: Dictionary, key: String) -> bool:
	return o.get(key+"_t",0.)>b.clock


func apply(o: Dictionary, key: String, seconds: float, value: float = 1.) -> void:
	if seconds<=0.: return
	if o.has("_serial") and key in ["stun","sleep","silence","freeze","lift"] and profile(o).has("immune"): return
	if o.has("_serial") and key in ["freeze","stun","cold","sleep","bind"] and (mod(o,"resilience")>0. or status(o,"resilient")):
		seconds *= .5
		o[key+"_resisted_until"]=maxf(o.get(key+"_resisted_until",-1.),b.clock+seconds)
		if key in ["stun","freeze"] and b.potential.active: b.potential.event("resource",o,{},{"kind":"resist","val":seconds,"status":key})
	if status(o,key) and is_equal_approx(o.get(key,0.),value):
		o[key+"_t"] = maxf(o[key+"_t"],b.clock+seconds)
	elif not status(o,key) or o.get(key,0.)<value:
		o[key] = value
		o[key+"_t"] = b.clock+seconds


func power_of(o: Dictionary, key: String) -> float:
	var amount := float(o.get(key,0.)) if status(o,key) else 0.
	if key=="weaken" and status(o,"ram_weak"): amount = maxf(amount,float(o.ram_weak)*clampf((o.ram_weak_t-b.clock)/3.,0.,1.))
	return amount


func mod(o: Dictionary, key: String) -> float:
	var current := float(o.get("mod",{}).get(key,0.))
	# A limited-use buff can disappear between two strikes of one physics
	# tick. Keep it separate from the slowly refreshed aura snapshot.
	if o.has("_serial") and b.potential.active and not b.potential.bonuses.is_empty():
		for part in b.potential.bonuses:
			if part.uses>0 and part.k==key and part.recipient==o._serial and part.until>b.clock and key not in ["evade","dodge"]:
				current = maxf(current,part.value)
	return current


func add(o: Dictionary, key: String, value: float) -> void:
	var stats: Dictionary = o.get_or_add("mod",{})
	stats[key] = maxf(float(stats.get(key,0.)),value)


func within(p: Vector2, r: float, ground := false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var reach := unit_size*r
	for f: Dictionary in b.foes:
		if not real_foe(f) or (ground and flying(f)): continue
		if p.distance_to(f.at)<=reach+(float(f.get("radius",0.)) if boss(f) else 0.)+EPS: result.append(f)
	return result


func safe_position(p: Vector2, start: Vector2) -> Vector2:
	var aim := p
	for k in 11:
		if Geometry2D.is_point_in_polygon(aim,b.rim) and aim.y<b.level.paddle_center.y-98.: return aim
		aim = aim.lerp(start,.25)
	return start


func line_of(m: Dictionary, p: Vector2, f: Vector2, point: Vector2, d: Dictionary, extra := 0.) -> bool:
	if d.has("global"): return true
	var offset := (point-p)/unit_size
	var radius := extra/unit_size
	var x := offset.dot(f)
	var y := absf(f.cross(offset))
	if d.has("radius"): return offset.length()<=float(d.radius)+radius+EPS
	if d.has("fan"):
		return offset.length()<=float(d.fan)+radius+EPS and x>=-radius and y<=maxf(x,0.)*tan(deg_to_rad(float(d.get("angle",90))*.5))+radius+EPS
	if d.has("cross"): return minf(absf(x),y)<=.5+radius and maxf(absf(x),y)<=float(d.cross)+radius+EPS
	if d.has("squadReach") and not m.has("post_id"):
		return x>=-.01-radius and x<=float(d.squadReach)+float(d.get("extend",0.))+radius+EPS and y<=1.5+radius+EPS
	if d.has("line") and not d.has("markTarget"):
		return x>=-.01-radius and x<=float(d.line)+radius+EPS and y<=float(d.get("width",1.))*.5+radius+EPS
	if d.has("offset"):
		return x>=-radius and x<=float(d.offset)+radius and y<=1.5+radius
	var skill: bool = d.get("_skill",false) and not m.get("skill_mask",[]).is_empty()
	if m.has("post_id"):
		if d.has("extend"):
			# Only abilities that extend the source mask gain additional cells.
			return POST.contains(b,m.expanded,p,point,extra,false) or (skill and POST.contains(b,m,p,point,extra,true))
		return POST.contains(b,m,p,point,extra,skill)
	var mask: Array = m.get("skill_mask",[]) if skill else m.get("range_mask",[])
	if d.has("extend"): mask = m.expanded.range_mask+mask if skill else m.expanded.range_mask
	if mask.is_empty(): return x>=-radius and x<=3.+radius and y<=1.5+radius
	for c: Array in mask:
		if maxf(absf(x-c[0]),0.)<=.5+radius and absf(y-absf(c[1]))<=.5+radius: return true
	return false


func in_field(m: Dictionary, point: Vector2, d: Dictionary = {}) -> bool:
	return line_of(m,position(m),axis(m),point,d)


func score(m: Dictionary, f: Dictionary, p: Vector2, d: Dictionary) -> float:
	var normal: float = b._threat_distance(f)
	if status(f,"focus") or status(f,"wanted"): normal -= 50000.
	if (d.get("air",false) or m.name=="预备干员-狙击(卫戍协议)") and flying(f): normal -= 40000.
	if d.has("sand") and near_device(m,f.at,1.): normal -= 30000.
	if d.has("bombMark") and near_device(m,f.at,.5): normal -= 90000.
	match str(d.get("pick","")):
		"near": return p.distance_squared_to(f.at)
		"far": return -p.distance_squared_to(f.at)
		"hp": return -float(f.hp)+normal*.000001
		"low": return float(f.hp)+normal*.000001
		"armor": return -float(f.armor)+normal*.000001
		"weak": return float(f.armor)+normal*.000001
		"heavy": return -weight(f)*100000.+normal
		"warm": return normal+(100000. if status(f,"freeze") else 0.)
		"archer": return normal-(100000. if shooter(f) else 0.)
		"mine": return normal-(100000. if status(f,"mined") else 0.)
		"sleep": return normal-(100000. if status(f,"sleep") else 0.)
		"stun": return normal-(100000. if f.get("stun_until",0.)>b.clock else 0.)
		"nerve": return normal+(100000. if status(f,"nerve_burst") else 0.)
		"elite": return normal-(100000. if heavy(f) else 0.)
	if d.has("fresh") and b.clock-m.since<=d.fresh and not m.struck.has(f.id): normal -= 30000.
	if d.get("pick")=="free" and blocked(f): normal += 30000.
	return normal


func eligible(m: Dictionary, f: Dictionary, d: Dictionary) -> bool:
	if not real_foe(f): return false
	if d.get("ground",false) and flying(f): return false
	if d.has("aerial") and not flying(f) and not d.get("_skill",false): return false
	if d.has("elite") and not heavy(f): return false
	if d.has("below") and ratio(f)>float(d.below)*.01: return false
	if d.has("above") and ratio(f)<float(d.above)*.01: return false
	if d.has("blocked") and not blocked(f): return false
	if d.has("skipBound") and status(f,"bind"): return false
	if d.has("unique") and m.get("struck",{}).get(f.id,-999.)+d.unique>b.clock: return false
	if status(f,"sleep") and not m.get("dream_contact",false) and d.get("pick")!="sleep" and not d.has("dream") and not d.has("beast"): return false
	if f.get("mercy_id",-1)==m.get("_serial",-2) and status(f,"mercy") and (not d.get("_skill",false) or m.name=="矩"): return false
	if f.get("hidden",false) and not d.has("detect") and not d.has("reveal") and not status(f,"reveal") and not b.potential.scout(f):
		if not d.has("scout") or not b.program.owned(m).any(func(lens): return lens.at.distance_to(f.at)<=unit_size*d.scout): return false
	return true


func targets(m: Dictionary, p: Vector2, f: Vector2, d: Dictionary) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for foe: Dictionary in b.foes:
		if not eligible(m,foe,d): continue
		var extra := float(foe.get("radius",0.)) if boss(foe) else 0.
		if not line_of(m,p,f,foe.at,d,extra) and not (m.get("reach_next",false) and line_of(m,p,f,foe.at-f*unit_size,d,extra)):
			if not (d.has("sand") and near_device(m,foe.at,1.)) and not (d.has("warrant") and status(foe,"wanted")) and not (d.has("baseCamp") and near_device(m,foe.at,2.)): continue
		options.append(foe)
	options.sort_custom(func(a,c): return score(m,a,p,d)<score(m,c,p,d))
	if d.get("pick")=="random" and options.size()>1: options.push_front(options.pop_at(b.rng.randi_range(0,options.size()-1)))
	if b.potential.active: b.potential.choose(m,options)
	return options


func is_guarded(center: Vector2, point: Vector2) -> bool:
	var delta := (point-center).abs()
	return maxf(delta.x,delta.y)<=1.5*unit_size+EPS


func near_device(m: Dictionary, point: Vector2, r: float) -> bool:
	for e in devices:
		if e.owner==m._serial and e.at.distance_to(point)<=r*unit_size: return true
	return false


func allies(m: Dictionary, p: Vector2, f: Vector2, d: Dictionary, include_self := true) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for u in living():
		if not include_self and is_same(m,u): continue
		if line_of(m,p,f,position(u),d): result.append(u)
	return result


func choose_vials(m: Dictionary) -> void:
	var units := living()
	units.sort_custom(func(left,right):
		var first := Capacity.count(left)
		var second := Capacity.count(right)
		if first==second: return left.get("order",0)>right.get("order",0)
		return first<second)
	m["vial_carriers"] = []
	m["exposure"] = {}
	for v in units.slice(0,3): m.vial_carriers.append([v._serial,v.generation])
	place_vials(m)


func place_vials(m: Dictionary) -> void:
	m["vials"] = []
	for choice in m.get("vial_carriers",[]):
		var v := actor(choice[0])
		if present(v) and v.generation==choice[1]: m.vials.append(position(v))


func in_vials(m: Dictionary, point: Vector2) -> bool:
	var vertices: Array = m.get("vials",[])
	if vertices.is_empty(): return false
	if vertices.size()==1: return point.distance_to(vertices[0])<=unit_size+EPS
	if vertices.size()==2: return Geometry2D.get_closest_point_to_segment(point,vertices[0],vertices[1]).distance_to(point)<=unit_size+EPS
	if Geometry2D.is_point_in_polygon(point,PackedVector2Array(vertices)): return true
	var a: Vector2 = vertices[0]
	if absf((a-Vector2(vertices[1])).cross(a-Vector2(vertices[2])))>=unit_size*unit_size*.05: return false
	for i in 3:
		if Geometry2D.get_closest_point_to_segment(point,vertices[i],vertices[(i+1)%3]).distance_to(point)<=unit_size+EPS: return true
	return false


func can_receive(v: Dictionary, sender: Dictionary = {}, direct := true) -> bool:
	if v.is_empty() or v.hp<=0. or v.get("prostrate",false): return false
	if is_same(v,sender): return true
	if v.get("unhealable",false) or v.get("obsessed",false) or status(v,"heal_block"): return false
	return not direct or not profile(v).get("private",false)


func meet_actor(m: Dictionary, foe: Dictionary) -> void:
	var contacts: Dictionary = m.get_or_add("meet",{})
	foe["met_before"] = blocked(foe)
	var ledger: Array = foe.get_or_add("first_met",[])
	if contacts.get(foe.id,0.)<=b.clock: ledger.erase(m._serial)
	if not ledger.has(m._serial): ledger.append(m._serial)
	contacts[foe.id] = b.clock+.5
	foe["meet_t"] = b.clock+.5
	foe["contact_owner"] = m._serial
	if not b.relics.is_empty(): b.loadout.contact(b,m)


func twin_target(m: Dictionary) -> Dictionary:
	var options := allies(m,position(m),axis(m),m.kit,false)
	options.sort_custom(func(x,y):return x.hp>y.hp)
	return {} if options.is_empty() else options[0]


func airborne(member: Dictionary) -> bool:
	if member.is_empty(): return false
	var d := profile(member)
	return d.has("fly") or status(member,"airborne") or (d.has("aerial") and not active(member))
