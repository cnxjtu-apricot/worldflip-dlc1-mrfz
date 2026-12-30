extends "res://battle/operators/formation.gd"
## Temporary auras are rebuilt from the living field. A retreat or change of
## position cannot leave a modified permanent roster value behind.

func max_life(m: Dictionary, value: float, cap := false) -> void:
	if value<=0. or is_equal_approx(value,float(m.hp_max)): return
	var fraction := ratio(m)
	m.hp_max = value
	if m.hp>0.: m.hp = clampf(m.hp if cap else fraction*value,1.,value)


func circle(m: Dictionary, d: Dictionary, at: Vector2, point: Vector2) -> bool:
	if d.get("zone",0)>0: return at.distance_to(point)<=unit_size*float(d.zone)
	return line_of(m,at,axis(m),point,d)


func auras() -> void:
	var list := living()
	for u in list: u["mod"] = {}
	for foe: Dictionary in b.foes: foe["mod"] = {}
	for m in list:
		if not m.has("kit"): continue
		var d := profile(m)
		var p := position(m)
		var a: String = d.get("aura","")
		var field_center: Vector2 = m.get("banner_at",p)
		m["neighbors"] = 0
		m["joined"] = false
		m["elite_near"] = false
		m["blind_proof"] = false
		m["near"] = 0
		var nearest := {}
		var rank := -FAR
		var best := [{},{},{}]
		var grain := false
		for f: Dictionary in b.foes:
			if not real_foe(f): continue
			var dist: float = p.distance_to(f.at)/unit_size
			if dist<3.: m.near += 1
			var inside := circle(m,d,field_center,f.at)
			if d.has("weightHit") and (d.has("fly") or status(m,"lift")) and line_of(m,p,axis(m),f.at,d if d.has("fly") else {"radius":3.}): add(f,"lightened",1.)
			if inside and heavy(f): m.elite_near = true
			if inside and f.get("hidden",false): m.blind_proof = true
			if d.has("lock") and inside and not boss(f): f.stun_until = b.clock+.12
			if d.has("shatter") and inside and status(f,"freeze"):
				f.freeze_t = m.active_until
				f.stun_until = m.active_until
			if d.has("taunt") and dist<=d.taunt and not flying(f) and m.get("taunted",0)<int(d.get("n",99)):
				f["taunt_serial"] = m._serial
				m["taunted"] = int(m.get("taunted",0))+1
			if d.has("smoke") and f.at.distance_to(m.site)<=2.*unit_size and not flying(f): add(f,"blind",d.smoke)
			if d.has("flag") and f.at.distance_to(field_center)<=1.5*unit_size:
				f.halt_until = b.clock+.115
				add(f,"weak",d.flag)
			if d.has("seed") and in_patch(m,f.at,"garden"): grain = true
			if d.has("territory") and not flying(f) and on_land(m,f.at): add(f,"fatigue",15.)
			if not inside: continue
			match a:
				"calcify":
					add(f,"slow",d.slow)
					add(f,"arts",d.vulnArts)
				"foxfire":
					f.halt_until = b.clock+.12
					add(f,"weak",d.share)
				"frost":
					if status(f,"cold"): add(f,"weak",d.share*(2 if status(f,"freeze") else 1))
				"weaken":
					add(f,"armor",d.reduceArmor)
					add(f,"res",d.reduceRes)
				"banner": add(f,"fatigue",d.share)
				"blind":
					if not flying(f): add(f,"blind",d.share)
				"fear":
					add(f,"fatigue",d.share)
					add(f,"slow",d.share)
				"sync":
					add(f,"weak",d.share)
					add(f,"attack",d.share)
				"color":
					if not heavy(f) and not f.get("elite",false) and not boss(f):
						add(f,"weak",d.share*(1.+minf(4.,m.get("color_kills",0))*.5))
						add(f,"slow",50.)
			if d.has("water") and not flying(f): add(f,"slow",d.slow)
			if d.has("elementHaste"): add(f,"elementHaste",d.elementHaste)
		m["taunted"] = 0
		if d.has("briar"):
			var best_hp := 0.
			m["briar_id"] = -1
			for v in list:
				if is_same(m,v) or not in_field(m,position(v),d) or v.hp_max<best_hp: continue
				if v.hp_max==best_hp and m.briar_id>=0 and ratio(actor(m.briar_id))<=ratio(v): continue
				m.briar_id = v._serial
				best_hp = v.hp_max
		for u in list:
			var point := position(u)
			var near := p.distance_to(point)/unit_size
			var same := is_same(m,u)
			var inside := circle(m,d,field_center,point)
			if not same:
				if near<=(1.5 if a=="kings" else 1.): m.neighbors += 1
				if inside: m.joined = true
			if d.has("tide") and near_device(m,point,2.): inside = true
			if d.has("construct") and near_device(m,point,1.): add(u,"atk",d.construct)
			if d.has("mobile") and b.clock-m.since<d.mobile and near<=1.: add(u,"def",15.)
			if d.has("seed") and in_patch(m,point,"garden"):
				add(u,"guard",8.)
				add(u,"garden",1.)
			if d.has("chorus") and in_field(m,point,d) and u.get("_serial")==m.get("chorus_id",-1): u.mod["chorus_id"] = m._serial
			if d.has("others") and same: continue
			if d.has("fortify") and u["class"]=="重装": add(u,"hp",d.fortify)
			if d.has("abyss") and u.name in HUNTERS: add(u,"abyss",d.abyss)
			if d.has("escort") and inside and not same and u.attack_module!="contact" and b.clock<m.get("escort_end",m.since+5.): add(u,"low",1.)
			if d.has("briar") and u._serial==m.get("briar_id",-1):
				u.mod["briar_id"] = m._serial
				add(u,"taunt",1.)
			if d.has("glory") and u.name in HORSES and near<=3.:
				add(u,"glory",m.atk*.1)
				u.mod["glory_owner"] = m._serial
			if d.has("shareHP") and not same and inside: add(u,"hpFlat",m.hp_max*.8)
			if d.has("tidePulse") and inside: add(u,"inspire",m.atk*d.share*.01)
			if d.has("offer") and m.get("sacrifice_mode",false) and not same and near<=2.: u.mod["cover_id"] = m._serial
			if d.has("wake") and inside: u.mod["dream_id"] = m._serial
			if d.has("concert") and u.name in MUJICA: add(u,"concert",1.)
			match a:
				"rookies":
					if u.rarity==3: add(u,"atk",d.share)
				"hunters":
					if u.name in HUNTERS: add(u,"atk",d.share)
				"minos":
					if u.name in MINOS and ratio(u)>.8: add(u,"atk",d.share)
				"magic":
					if u["class"]=="术师": add(u,"atk",d.share)
				"doctors":
					if u["class"]=="医疗": add(u,"care",d.share)
				"casters":
					if u["class"]=="术师": add(u,"charge",d.share)
				"support":
					if u["class"]=="辅助": add(u,"atk",d.share)
				"supportSP":
					if u["class"]=="辅助": add(u,"charge",d.share)
				"flags":
					if u["class"]=="先锋": add(u,"regen",d.share)
				"knight":
					if u.recovery=="受击": add(u,"knight",1.)
				"ammunition":
					if not same and u["class"]=="狙击": add(u,"saver",d.share)
				"tanks":
					if u["class"]=="重装": add(u,"engaged",d.share)
				"lightCare":
					if int(u.cost)<=10: add(u,"careIn",d.share)
				"blockers":
					if u.branch in ["铁卫","不屈者","强攻手","本源铁卫","守护者","要塞"]:
						add(u,"haste",4.)
						add(u,"def",d.share)
			if not inside: continue
			match a:
				"kings": add(u,"physical",d.share)
				"melee":
					if not same and u.attack_module=="contact": add(u,"atk",d.share)
				"guard": add(u,"defFlat",m.def*d.share*.01)
				"resist": add(u,"res",d.share)
				"defense": add(u,"def",d.share)
				"resilience": add(u,"resilience",1.)
				"sanctuary":
					add(u,"evade",d.share)
					add(u,"res",u.res)
				"evasion": add(u,"dodge",d.share)
				"element": add(u,"element",d.share)
				"stealth": add(u,"hidden",1.)
				"inspire":
					if not same: add(u,"inspire",m.atk*d.share*.01)
				"rescue":
					if ratio(u)<.55: add(u,"guard",d.share)
				"forge":
					add(u,"def",d.share)
					add(u,"resilience",1.)
					if u.attack_module=="contact": add(u,"extra",1.)
				"story":
					if not same:
						add(u,"extra",1.)
						add(u,"defFlat",m.def*.5)
						add(u,"hpFlat",m.normal_hp*.2)
				"shelter":
					var high: float = d.get("rise",d.share)
					add(u,"guard",lerpf(d.share,high,clampf((1.-ratio(u))/.7,0.,1.)))
					if d.has("protect") and not m.get("used_protect",false): u.mod["protect_id"] = m._serial
				"wind":
					if axis(u).dot(axis(m))>.5: add(u,"haste",d.share)
				"tune": add(u,"tune",1.)
				"banner": add(u,"haste",d.share)
				"escrow": add(u,"defer",d.share)
				"grain":
					if grain:
						add(u,"atk",d.share)
						add(u,"haste",d.share)
				"persona":
					add(u,"evade",d.share)
					add(u,"dodge",d.share)
				"mentor","protector":
					if not same and u.attack_module=="contact":
						var key: float = -near if a=="mentor" else Capacity.count(u)
						if key>rank:
							nearest = u
							rank = key
				"best":
					if not same:
						for k in 3:
							var key: String = ["normal_hp","def","atk"][k]
							if u[key]>best[k].get(key,-1): best[k] = u
		if a in ["mentor","protector"]:
			if nearest.is_empty(): nearest = m
			add(nearest,"def",d.share)
			if a=="mentor":
				if ratio(nearest)>.8: add(nearest,"atk",30.)
				add(nearest,"extra",1.)
		if a=="best":
			for k in 3:
				if not best[k].is_empty(): add(best[k],["hp","def","atk"][k],d.share)
	if not tasks.is_empty(): music_aura(list)
	if b.potential.active: b.potential.apply_auras()
	for u in list:
		if not u.has("normal_hp"): continue
		var d := profile(u)
		var max_hp := float(u.normal_hp)*(.5 if u.skill_kind=="red_eyes" and b.clock<u.active_until else 1.)
		max_hp *= (float(d.get("hp",100.))+mod(u,"hp")+float(u.get("commission",0.)))*.01
		if u.get("sacrifice_mode",false): max_hp = u.normal_hp
		if u.get("half_life",false): max_hp *= .5
		max_life(u,max_hp+mod(u,"hpFlat")+float(u.get("stolen_hp",0.)))


func in_patch(m: Dictionary, p: Vector2, kind: String) -> bool:
	for obj in devices:
		if obj.owner==m._serial and obj.kind==kind and p.distance_to(obj.at)<=float(obj.radius)*unit_size: return true
	return false


func attack_bonus(m: Dictionary) -> float:
	var d := profile(m)
	var plus := mod(m,"atk")+power_of(m,"buff")+power_of(m,"medic")+power_of(m,"cell")+power_of(m,"infusion")
	if d.is_empty(): return 1.+plus*.01
	if d.has("solo") and m.get("neighbors",0)==0: plus += d.solo-100.
	if d.has("freeAtk") and engaged(m)==0: plus += d.freeAtk
	if d.has("misery"): plus += 30. if ratio(m)>.8 else (15. if ratio(m)>.5 else 0.)
	if d.has("suit"): plus += minf(5.,floorf((b.clock-m.since)*.25))*d.suit
	if d.has("crowd"): plus += clampi(engaged(m)-1,0,3)*d.crowd
	if d.has("ink"): plus += m.get("ink_stacks",0)*d.ink
	if d.has("candle"): plus += d.candle*(2 if m.elite_near else 1)
	if d.has("detect") and m.blind_proof: plus += d.detect
	if d.has("partnerAtk") and m.joined: plus += d.partnerAtk
	if d.has("mana") and m.get("mana_left",0)>0: plus += 20.
	if d.has("ki") or d.has("qi"): plus += m.get("ki",0)*3.
	if d.has("transpose") and m.bank>=3: plus += 10.
	if d.has("liberate") and active(m): plus += m.get("blade_charge",0.)*(2. if d.has("glory") else 1.)
	if d.has("ranger") and active(m): plus += 15. if m.near>=3 else 10.
	if d.get("aura","")=="kings": plus += mini(3,int(m.get("neighbors",0)))*5.
	plus += float(m.get("boost_hits",0.))
	plus += float(m.get("stolen_atk",0.))
	return (float(d.get("atk",100.))+plus)*.01


func power(m: Dictionary) -> float:
	return b.Operators._power(b,m)


func cycle(m: Dictionary, d: Dictionary, remote := true) -> float:
	var base := float(m.interval)
	if base<=0. and remote: base = float(m.get("natural_interval",1.2))
	if base<=0. and m.name in ["赤冬","火龙S黑角"]: base = 1.2
	if base<=0. and m.name in ["晓歌","乌有"]: base = 1.
	if base<=0. and m.name=="红隼": base = 1.05
	if base<=0. and m.name=="掠风": base = 1.3
	if base<=0. and m.name=="暮落" and not d.has("fire"): base = 1.6
	base = float(d.get("cycle",base))+float(d.get("plusCycle",0.))
	var haste: float = float(d.get("speed",100.))+power_of(m,"haste")+m.get("stolen_speed",0.)
	haste += float(m.get("analysed",0))+float(m.get("acceleration",0))
	if d.has("brief") and not m.get("hurt_once",false): haste += d.brief
	if d.has("decSpeed"): haste += d.decSpeed*(1.-phase(m))
	if d.has("berserk"): haste += minf(d.get("rageMax",70),floorf((1.-ratio(m))*10.)*d.berserk)
	if d.has("rageSP"): haste += minf(1.,(1.-ratio(m))/.7)*42.85
	if d.has("transpose") and m.bank<3: haste += 15.
	if d.has("momentum") and status(m,"moment"): haste += m.moment*d.momentum
	if d.has("cook") and d.has("heal"): base = float(d.cycle)
	return maxf(0.,base*100./maxf(20.,haste)/b.Operators.Talents.haste(b,m))


func phase(m: Dictionary) -> float:
	return clampf((b.clock-float(m.get("activated",b.clock)))/maxf(.01,float(m.active_until)-float(m.get("activated",0.))),0.,1.)


func shield(m: Dictionary, amount: float, limit := 1.) -> void:
	if amount<=0.: return
	if m.shield < m.hp_max * limit: b.cue("guard", position(m))
	m.shield = maxf(m.shield,minf(m.hp_max*limit,m.shield+amount))
	b._fx("ring",position(m),position(m),Color("#80d6ff"),unit_size*.53,.27)
	note("shield",m,amount)
	if b.potential.active: b.potential.event("shield",m,{},{"val":amount},m)


func heal(m: Dictionary, u: Dictionary, amount: float, direct := true, d: Dictionary = {}) -> float:
	if amount<=0. or not can_receive(u,m,direct): return 0.
	var own := is_same(u,m)
	if direct: amount *= (1.+mod(u,"careIn")*.01)*(1.+mod(m,"care")*.01)
	if direct and b.potential.active and b.potential.hooks.has("offer"):
		var request := {"val":amount}
		b.potential.event("offer",m,{},request,u)
		amount = request.val
	amount=b.loadout.care(amount)
	var actual := clampf(amount,0.,u.hp_max-u.hp)
	u.hp += actual
	if amount>actual: b.loadout.overflow(b,u,amount-actual)
	b.credit(m,"healing",actual)
	if b.potential.active: b.potential.therapy(m,u,actual,amount,direct)
	if own and d.has("surplus") and amount>actual: shield(u,amount-actual,d.surplus*.01)
	if actual<=EPS: return 0.
	if direct:
		var point := position(u)
		b._fx("heal",point,point,b.Operators.HEAL,28.,.26)
		if not own: b._fx("line",position(m),point,b.Operators.HEAL,3.,.2)
		if d.has("healSP") and stamp(u,"therapy_"+str(m._serial),d.get("careCD",1.)): grant(u,d.healSP)
		if d.has("careDodge"): apply(u,"dodge_buff",3.,d.careDodge)
		if d.has("careRes"): apply(u,"resilient",d.get("highRes",d.careRes) if ratio(u)>.75 else d.careRes)
		if d.has("magicShield"): u["arts_shield"] = power(m)*d.magicShield*.01
		if d.has("infusion"): apply(u,"infusion",3.,d.infusion)
		if d.has("veil"):
			apply(u,"hidden",d.veil)
			apply(u,"veil_heal",d.veil,power(m)*.2)
		if d.has("charm"):
			apply(u,"charm",6.,power(m)*d.charm*.01)
			u["charm_caster"]=m._serial
		if d.has("warmth"):
			var heat: Array = u.get_or_add("warmth",[])
			heat.append([b.clock+2.,actual*.1])
			if heat.size()>3: heat.pop_front()
		if d.has("seed"):
			if in_patch(m,point,"garden"):
				for obj in devices:
					if obj.kind=="garden" and point.distance_to(obj.at)<unit_size: obj.until = b.clock+6.
			else:
				devices.append({"id":uid(),"owner":m._serial,"at":point,"kind":"garden","radius":1.,"until":b.clock+6.})
	elif actual>1. and stamp(u,"green_at",.7):
		b._fx("heal",position(u),position(u),b.Operators.HEAL,16.,.18)
	note("heal",m,actual,str(u.id))
	return actual


func impaired(u: Dictionary) -> bool:
	return u.get("rest_until",0.)>b.clock or status(u,"freeze") or status(u,"sleep") or status(u,"stun")


func triage(m: Dictionary, p: Vector2, f: Vector2, d: Dictionary, preview := false) -> Array[Dictionary]:
	var patients: Array[Dictionary] = []
	for u: Dictionary in allies(m,p,f,d,not d.has("topCare")):
		if not can_receive(u,m): continue
		if d.has("wound") and ratio(u)>=float(d.wound)*.01: continue
		if u.hp>=u.hp_max and (not d.has("cleanse") or u.get("strain",0.)<=0.) and (not d.has("purify") or not impaired(u)): continue
		patients.append(u)
	patients.sort_custom(func(x,y):
		if (d.has("purify") or d.has("hot")) and impaired(x)!=impaired(y): return impaired(x)
		if d.has("cleanse") and x.get("strain",0.)!=y.get("strain",0.): return x.get("strain",0.)>y.get("strain",0.)
		if d.has("topCare"): return x.hp_max>y.hp_max
		return ratio(x)<ratio(y))
	if preview: return patients
	if d.has("lottery") and patients.size()>1: patients.push_front(patients.pop_at(b.rng.randi_range(0,patients.size()-1)))
	if b.potential.active and not patients.is_empty(): b.potential.event("supply",m,{},{"list":patients},patients[0])
	return patients


func emergency_triage(m: Dictionary, p: Vector2, f: Vector2, d: Dictionary) -> bool:
	var ignored: Dictionary = m.get_or_add("critical_list",{})
	for k in ignored.keys():
		var v := actor(k)
		if not present(v) or ratio(v)>=.2: ignored.erase(k)
	var list: Array = triage(m,p,f,d)
	for v in list:
		if ratio(v)>=.2 or ignored.has(v._serial): continue
		m.aid_left -= 1
		heal(m,v,power(m)*d.firstAid*.01,true,d)
		if ratio(v)<.2: ignored[v._serial] = true
		b.Operators._gesture(b,m,p.direction_to(position(v)))
		if b.potential.active: b.potential.event("pulse",m,{},{"kind":"care","n":1,"victims":[v]},v)
		return true
	return false


func care(m: Dictionary, p: Vector2, f: Vector2, d: Dictionary) -> int:
	var all := triage(m,p,f,d)
	if all.is_empty():
		if d.has("construct"):
			for node in b.program.owned(m):
				if node.hp>=node.max_hp or not in_field(m,node.at,d): continue
				var value := minf(node.max_hp-node.hp,power(m))
				node.hp += value
				b._fx("line",p,node.at,ink(m),3.,.23)
				b.Operators._gesture(b,m,p.direction_to(node.at))
				if b.potential.active: b.potential.event("pulse",m,{},{"kind":"construct","val":value,"victims":[]},{},node)
				return 1
		return 0
	var left := int(d.get("n",1))
	if m.erase("chain_up"): left+=1
	if m.erase("care_group"):
		d = d.merged({"heal":100.},true)
		left = all.size()
	var base := power(m)
	var emergency: bool = d.has("firstAid") and ratio(all[0])<.2 and not m.get("critical_list",{}).has(all[0]._serial)
	var healed: Array[Dictionary] = []
	if d.has("chainHeal"):
		# The caster's mask only constrains the first patient. Each link
		# measures from the last patient actually treated.
		var start: Dictionary = all[0]
		all.clear()
		for candidate in living():
			if is_same(candidate,start) or not can_receive(candidate,m) or candidate.hp>=candidate.hp_max: continue
			all.append(candidate)
		all.sort_custom(func(x,y):return ratio(x)<ratio(y))
		all.push_front(start)
	var chain := 1.
	var extras: Array[Dictionary] = []
	var used := false
	var maintain := false
	while left>0 and not all.is_empty():
		var bonus := 1.
		if d.has("chainHeal") and not healed.is_empty():
			var source: Dictionary=healed.back()
			var nearby := all.filter(func(v):return position(source).distance_to(position(v))<=unit_size*1.5)
			if nearby.is_empty(): break
			var step_ := {"kind":"jump","list":nearby,"more":0,"val":1.}
			if b.potential.active: b.potential.event("supply",m,{},step_,source)
			all.erase(nearby[0])
			all.push_front(nearby[0])
			bonus=step_.val
			left+=step_.more
		var u: Dictionary = all.pop_front()
		if d.has("chainHeal") and not healed.is_empty():
			if position(healed.back()).distance_to(position(u))>1.5*unit_size: continue
			b._fx("line",position(healed.back()),position(u),ink(m),4.,.23)
			if not maintain and not (d.has("construct") and healed.size()==1): chain *= d.chainHeal*.01
			maintain = bonus>1.
		var scale: float = d.get("heal",100)
		if d.has("careBonus") and ratio(u)<.7 and not (m.get("care_talent",false) and ratio(u)<.4): scale += d.careBonus
		if d.has("firstCare") and m.attacks==0: scale *= d.firstCare*.01
		if d.has("urgent") and ratio(u)<.5:
			scale = d.urgent
			if b.potential.active: b.potential.event("pulse",m,{},{"kind":"urgent","val":scale},u)
		if d.has("farHeal") and p.distance_to(position(u))>unit_size*(10. if m.has("post_id") else 2.5): scale *= d.farHeal*.01
		if d.has("purify") and impaired(u):
			for k in ["stun_t","freeze_t","sleep_t","rest_until"]: u[k] = 0.
			scale = d.purify
			used = true
		if emergency:
			scale = d.firstAid
			m.aid_left -= 1
		var same: bool = m.get("patient",-1)==u._serial
		if d.has("sameCare") and same: scale *= d.sameCare*.01
		m["patient"] = u._serial
		var amount := base*scale*.01*chain*bonus
		heal(m,u,amount,true,d)
		if emergency and ratio(u)<.2: m.get_or_add("critical_list",{})[u._serial] = true
		if d.has("cleanse"):
			var cleanse: float = base*d.cleanse*.01
			if d.has("landClean") and u.attack_module=="contact": cleanse *= 1.+d.landClean*.01
			if d.has("cleanCritical") and u.get("strain",0.)>u.hp_max*.5: cleanse *= d.cleanCritical
			if d.has("sameCare") and same: cleanse *= 1.5
			var prev: float = u.get("strain",0.)
			u["strain"] = maxf(0.,prev-cleanse)
			if b.potential.active: b.potential.event("resource",m,{},{"kind":"cleanse","val":cleanse,"before":prev},u)
		healed.append(u)
		if d.has("splashHeal"):
			var cap := 1 if d.has("rebound") else (2 if d.has("airCare") else 99)
			var count := 0
			for other in living():
				if other.hp>=other.hp_max or other==u or extras.has(other) or position(u).distance_to(position(other))>unit_size*d.r: continue
				heal(m,other,base*d.splashHeal*.01,true,d)
				extras.append(other)
				count += 1
				if count>=cap: break
			if count==0 and d.has("rebound"): heal(m,u,base*d.splashHeal*.01,true,d)
		if d.has("airCare") and healed.size()==1:
			all = all.filter(func(x): return airborne(x))
			if not all.is_empty() and b.potential.active: b.potential.event("supply",m,{},{"kind":"wings","list":all},all[0])
			left += 1
		left -= 1
	if d.has("repeatCare") and left>0:
		for i in left:
			var u := healed[i%healed.size()]
			heal(m,u,base*d.heal*.01,true,d)
	if d.has("extraHeal") and not all.is_empty() and roll(d.extraHeal): heal(m,all[0],base*.5,true,d)
	if d.has("construct") and not healed.is_empty():
		for obj in b.program.owned(m):
			if obj.hp>=obj.max_hp or position(healed.back()).distance_to(obj.at)>unit_size*1.5: continue
			var growth := minf(obj.max_hp-obj.hp,base*chain)
			obj.hp += growth
			b._fx("line",position(healed.back()),obj.at,ink(m),3.,.21)
			if b.potential.active: b.potential.event("pulse",m,{},{"kind":"construct","val":growth,"victims":healed},{},obj)
			break
	if used: b.program.consume(m,d,1)
	if not extras.is_empty() and not healed.is_empty() and b.potential.active: b.potential.event("pulse",m,{},{"kind":"splash","n":extras.size(),"victims":extras},healed.front())
	if not healed.is_empty():
		b.Operators._gesture(b,m,p.direction_to(position(healed[0])))
		if b.potential.active: b.potential.event("pulse",m,{},{"kind":"care","n":healed.size(),"victims":healed},healed[0])
	return healed.size()


func health_flow(dt: float) -> void:
	for u in living():
		var rate := mod(u,"regen")+mod(u,"garden")+mod(u,"abyss")
		if rate>0.: heal(u,u,rate*.01*dt*u.hp_max,false)
		if status(u,"veil_heal"): heal(u,u,u.veil_heal*dt,false)
		if status(u,"infusion"): u.hp = maxf(1.,u.hp-u.hp_max*dt*.01)
		if u.has("warmth"):
			for e: Array in u.warmth.duplicate():
				if e[0]<=b.clock: u.warmth.erase(e)
				else: heal(u,u,e[1]*dt,false)
		if u.has("debts"):
			for e: Dictionary in u.debts.duplicate():
				var portion := minf(e.left,e.rate*dt)
				e.left -= portion
				if e.left<EPS: u.debts.erase(e)
				if u.hp>0.: b._harm_member(team(u),u,portion,false,{"drain":true})
		if u.get("asleep",false):
			heal(u,u,u.hp_max*.2*dt,false)
			if ratio(u)>=.999 or not u.get("mod",{}).has("dream_id"): u.asleep = false


func support_tick(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2, dt: float) -> void:
	if d.has("perfume"):
		var rate := power(m)*float(d.perfume)*.01*dt
		for u in living(): heal(m,u,rate,false)
	if d.has("song") and not d.has("stop") and not d.has("randomCare"):
		var care_area := {"radius":2.} if d.has("feedback") else d
		for u in allies(m,p,f,care_area):
			var rate: float = power(m)*d.song*.01
			if d.has("shareHP"): rate = power(m)*.75
			elif d.has("mote") and status(u,"motes"): rate *= 1.5
			heal(m,u,rate*dt,false)
	if d.has("mote"): orbit_motes(m,p,d)
	if d.has("bubble") and stamp(m,"bubble_clock",float(m.interval)):
		for u in allies(m,p,f,d):
			if not u.has("bubble_guard"):
				u["bubble_guard"] = [m._serial,d.bubble,d.get("pop",0.)]
				shield(u,0.)
				b._fx("ring",position(u),position(u),ink(m),unit_size*.55,.28)
				break
	if d.has("battery") and b.clock>=m.battery_at:
		m.battery_at += d.battery
		for u in living():
			if u.recovery in ["攻回","受击"]: grant(u,1.)
	if d.has("snipers") and b.clock>=m.battery_at:
		m.battery_at += d.snipers
		for u in living():
			if u["class"]=="狙击" and u.recovery=="攻回": grant(u,1.)
	if active(m): support_beat(m,d,p,f,dt)


func support_beat(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2, dt: float) -> void:
	if d.has("shareHP") and b.clock+EPS>=m.share_at:
		m.share_at += d.shareHP
		var group := allies(m,p,f,d).filter(func(u): return can_receive(u,m,false))
		var sum := 0.
		var cap := 0.
		for u in group:
			sum += u.hp
			cap += u.hp_max
		for u in group: u.hp = maxf(1.,u.hp_max*sum/maxf(cap,1.))
		b._fx("ring",p,p,ink(m),unit_size*3.,.3)
	if d.has("dpFlow"): b.gain_cost(dt*d.dpFlow/maxf(1.,m.duration))
	if m.name in ["万顷","嘉辛塔"] and b.clock+EPS>=m.care_at:
		m.care_at+=1.
		care(m,p,f,d)
	if d.has("feed") and b.clock+EPS>=m.feed_at and m.feed_count<int(d.get("feedCap",99)):
		var target := recipient(m,true)
		if d.has("commission") and b.potential.active:
			var package := {"kind":"commission","target":target}
			b.potential.event("supply",m,{},package)
			target = package.target
		if d.has("feedCap") and target.is_empty() and b.potential.active:
			var teammates: Array = team(m).members.filter(func(v):return not is_same(v,m) and v.hp>0. and v.get("sp_cost",0)>0)
			if not teammates.is_empty() and teammates.all(func(v):return v.charge>=1. and not v.casting and v.active_until<=b.clock):
				b.potential.event("supply",m,{},{"kind":"full"})
		grant(target,1.)
		m.feed_at += d.feed
		m.feed_count += 1
	if d.has("secondDP") and m.casts>=2 and b.clock+EPS>=m.next_cost:
		b.gain_cost(1.)
		m.next_cost += d.secondDP
	if d.has("hot") and b.clock+EPS>=m.care_at and m.hot_left>0:
		m.care_at += d.tick
		m.hot_left -= 1
		for id in m.hot_list:
			var u := actor(id)
			if not present(u): continue
			if b.potential.active and d.has("careRes"):
				var route := {"kind":"treatment","target":u}
				b.potential.event("supply",m,{},route,u)
				u=route.target
			var share: float = d.get("urgent",d.hot) if ratio(u)<.5 else d.hot
			heal(m,u,power(m)*share*.01,true,d)
	if d.has("food") and b.clock+EPS>=m.care_at:
		m.care_at += 1.
		var friends := allies(m,p,f,d,false)
		friends.sort_custom(func(x,y): return p.distance_to(position(x))<p.distance_to(position(y)))
		for u in friends.slice(0,2): heal(m,u,power(m)*d.food*.01,true,d)





func orbit_motes(m: Dictionary, origin: Vector2, d: Dictionary) -> void:
	var orbs: Array = m.get_or_add("motes_orbit",[0.,0.,0.])
	var allies_ := living()
	for i in orbs.size():
		if orbs[i]>b.clock: continue
		var tip := origin+Vector2.from_angle(b.clock*1.94+i*TAU/3.)*unit_size*.81
		for unit in allies_:
			if is_same(unit,m) or tip.distance_to(position(unit))>unit_size*.54 or status(unit,"motes"): continue
			var pkt := {"kind":"mote","index":i,"val":float(d.mote)}
			if b.potential.active: b.potential.event("pulse",m,{},pkt,unit)
			orbs[i] = b.clock if active(m) else b.clock+pkt.val
			apply(unit,"motes",3.)
			b._fx("heal",tip,position(unit),ink(m),15.,.2)
			break


func on_land(m: Dictionary, point: Vector2) -> bool:
	return in_field(m,point,m.kit) or in_patch(m,point,"territory")


func music_aura(group_: Array, landing_note := 0) -> void:
	var amount := landing_note
	for flight in tasks:
		if flight.type!="note": continue
		var author := actor(flight.serial)
		if present(author) and author.generation==flight.generation and not enemy(flight.foe).is_empty():
			amount += 1
			if amount>=10: break
	for u in group_:
		if u.name not in MUJICA: continue
		var stats: Dictionary = u.get_or_add("mod",{})
		stats["musicPhys"] = mini(10,amount)*3.
		stats["musicMagic"] = mini(10,amount)*2.
