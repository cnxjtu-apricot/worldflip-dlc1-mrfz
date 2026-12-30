extends "res://battle/operators/controls.gd"
## Snapshot only the small set of persistent keys. A new deployment cannot
## inherit a previous occupant's trap, buff, facing, mark or delayed attack.

static func prepare(m: Dictionary) -> void:
	if m.has("_baseline"):
		for key in m.keys():
			if key not in m._baseline and key not in ["_baseline","entered","generation","quick_return","casts","mana_left","mana_since","first_rejoin","extra_retreat","_paid","potentials","rank","visits","ability_stamp","lucky_total"]:
				m.erase(key)
	else: m["_baseline"] = m.keys()
	m["mod"] = {}
	m["field_active"] = false
	m["group"] = -1
	m["generation"] = int(m.get("generation",0))+1
	m["casts"] = int(m.get("casts",0))
	m["since"] = 0.
	m["activated"] = -FAR
	m["last_incoming"] = -FAR
	m["last_hit"] = -FAR
	m["last_pos"] = Vector2.ZERO
	m["meet"] = {}
	m["tone"] = Color(str(m.get("palette","#93d8ed")))
	if not m.has("kit"): return
	var c: Dictionary = m.kit
	var a: Dictionary = m.move
	m["template"] = c.duplicate()
	m.template.merge(a,true)
	m.template["_skill"] = true
	if a.has("next") and a.has("r") and c.has("layers"): m.template["n"] = 99
	if a.has("heal") and not a.has("n") and m.attack_module!="heal": m.template["n"] = 1
	if a.has("dualCare"): m.template.erase("heal")
	if a.has("cast") and not a.has("r") and not a.has("chain"):
		m.template.erase("r")
		m.template.erase("chain")
	if a.has("conduit"): m.template["track"] = true
	if a.has("field") or a.has("pulse") or a.has("chant"):
		if not a.has("chain") and not a.has("brand") and not c.has("brand"): m.template.erase("chain")
		if not a.has("r"): m.template.erase("r")
	if a.has("equip") and m.get("eq",0)==0: m["eq"] = c.get("forge",2)
	m["live"] = {}
	m["expanded"] = {"range_mask":m.range_mask.duplicate(),"skill_mask":m.skill_mask}
	if a.has("extend"):
		var far := {}
		for cell: Array in m.range_mask:
			var y := int(cell[1])
			far[y] = maxi(int(cell[0]),int(far.get(y,-999)))
		for y in far:
			for x in int(a.extend): m.expanded.range_mask.append([far[y]+x+1,y])
	for key in ["stolen_speed","stolen_atk","stolen_def","stolen_hp","blade_charge","balance","arts_shield","held_damage","doll_until","glass_at","boost_hits","carry","fee_sp","overcharge","acceleration"]:
		m[key] = 0.
	for key in ["deploy_casts","beats","attacks","valid_hits","swing_count","strikes","bank","echo_count","plates","pierce_stacks","aid_left","ammo_left","layers","lucky_count","selected_count","ink_stacks","analysed","near","neighbors","window_kills","refund","feed_count","boost_count","coins","ki"]:
		m[key] = 0
	for key in ["stacks","struck","blasted","window_hits","nerve_ids","entered_ids","steals"]:
		m[key] = {}
	for key in ["used_protect","joined","blind_proof","elite_near","overcharged","used_puppet","obsessed","extended"]:
		m[key] = false
	m["tracks"] = []
	m["pieces"] = int(c.get("chess",0))
	m["rebuild"] = FAR
	m["barriers"] = 1 if c.has("layers") else 0
	m.erase("lens_stock")
	m.erase("rest_attack")
	m.erase("hold_fire")
	m["eq"] = int(c.get("forge",0))
	m["clips"] = int(c.get("clip",0))
	m["contracts"] = int(c.get("contract",0))
	m["mana_left"] = float(m.get("mana_left",c.get("mana",0)))
	m["stock_limit"] = int(a.get("stock",1))
	m["carry"] = maxf(0.,m.charge-1.)
	m.charge = minf(1.,m.charge)
	if a.has("uses") and m.casts>=a.uses: m.charge = 0.


func deploy(m: Dictionary) -> void:
	var t := team(m)
	if t.is_empty(): return
	deploy_serial += 1
	m["order"] = deploy_serial
	m.group = t.id
	m.since = b.clock
	m.last_incoming = b.clock
	m.last_pos = position(m)
	m["first_life"] = not m.get("entered",false)
	if m.get("kit",{}).has("repair"):
		m.erase("loaned_tool")
		m["tool_end"] = b.clock+8.
		m["tool_parts"] = 0
	if b.potential.active: b.potential.event("deploy",m)
	if m.has("kit"):
		m.entered = true
		var d: Dictionary = m.kit
		var p := position(m)
		var f := axis(m)
		if m.has("post_id"): m.expanded["facing"] = m.get("facing",f)
		m["battery_at"] = b.clock+float(d.get("battery",d.get("snipers",FAR)))
		m["next_layer"] = b.clock+float(d.get("layers",FAR))
		m["next_loss"] = b.clock+1.
		m["next_bill"] = b.clock+3.
		m["last_cycle"] = b.clock
		m["casting"] = false
		m["feedback_at"] = b.clock+float(d.get("feedback",FAR)) if m.first_life else FAR
		m["tide_return"] = b.clock+8.
		m["arrow_left"] = 0
		m["parts"] = 3 if d.has("tower") else 0
		m["bomb_at"] = b.clock+float(d.get("bomb",FAR))
		m.erase("posted")
		m.erase("confessed")
		m.erase("fusing")
		if d.has("lucky"): m["lucky_count"]=int(m.get("lucky_total",0))
		if d.has("escort"): m["escort_end"]=b.clock+5.
		if d.has("mana") and m.has("mana_since"): m.mana_left = minf(d.mana+m.get("mana_bonus",0.),m.mana_left+floorf(b.clock-m.mana_since))
		if d.has("arrivalShield"): shield(m,m.hp_max*d.arrivalShield*.01)
		if d.has("dazed"): m.rest_until = b.clock+d.dazed
		if d.has("arrivalHeal"):
			for u in living(): heal(m,u,power(m)*d.arrivalHeal*.01)
		if d.has("decoy"):
			apply(m,"decoy",d.decoy)
			patch(m,"decoy",p,.48,d.decoy,{"icon":9,"hp":1.,"max_hp":1.,"hologram":true})
		if d.has("flash"): flash(m,p,f,d.flash)
		if m.first_life:
			if d.has("medicBoost"):
				for u in living():
					if u["class"]=="医疗" and not is_same(u,m):
						apply(u,"medic",5.,d.medicBoost)
						apply(u,"medic_def",5.,2.)
			if d.has("firstGuard"):
				for u in living():
					if is_guarded(p,position(u)):
						apply(u,"first_guard",3.,d.firstGuard)
						u["first_guard_owner"]=m._serial
			if d.has("dog"):
				var nearest := within(p,2.)
				nearest.sort_custom(func(x,y): return p.distance_squared_to(x.at)<p.distance_squared_to(y.at))
				if not nearest.is_empty():
					m["entry_slash"]=true
					volley(m,p,p.direction_to(nearest.front().at),{"hits":d.dog,"dmg":50,"arts":true,"gap":.08},nearest.front())
					m.erase("entry_slash")
			if d.has("dawn"):
				burst(m,p,1.,power(m)*d.dawn*.01,"真击",.7,true)
				if previous_deploy in HORSES: burst(m,p,1.,power(m)*.4,"真击",0.,true)
		if d.has("cellBoost"):
			m["cell_bank"] = 2 if m.get("two_cells",false) else 1
			attach_cell(m,d.cellBoost,6.)
		deploy_device(m,d)
		if m.recovery=="部署" or (m.first_life and m.move.has("free")): b.program.invoke(m,false,true)
		note("deploy",m)
	if m["class"] in ["术师","辅助"]:
		for mate in living():
			if mate.get("cell_bank",0)>0: attach_cell(mate,8.5 if active(mate) else 5.,6.)
	previous_deploy = m.name
	field_step = 0.


func attach_cell(m: Dictionary, boost: float, span: float) -> void:
	var duo: bool = m.get("two_cells",false)
	var range_ := position(m)
	var holders := living().filter(func(u): return not is_same(u,m) and u["class"] in ["术师","辅助"])
	var count := 0
	for upper in [false,true]:
		if upper and not duo: continue
		var slot := "cell_post" if upper else "cell_owner"
		var leader := actor(m.get(slot,-1))
		if not holders.has(leader) or not status(leader,"cell") or leader.get("cell_source",-1)!=m._serial: continue
		count += 1
		leader["cell"] = boost*(2. if duo else 1.)
	var swap: bool = m.erase("swap_cell")
	if m.get("cell_bank",0)<=0 and not swap: return
	for upper in [false,true]:
		if upper and not duo: continue
		var slot := "cell_post" if upper else "cell_owner"
		var old := actor(m.get(slot,-1))
		var attached: bool = holders.has(old) and status(old,"cell") and old.get("cell_source",-1)==m._serial
		if attached and not swap: continue
		var candidates := holders.filter(func(v):return v.has("post_id")==upper and not status(v,"cell") and (not swap or (range_.distance_to(position(v))<=unit_size and not is_same(v,old))))
		if candidates.is_empty(): continue
		var leader: Dictionary = candidates.front()
		for v in candidates:
			if v.group==m.group:
				leader = v
				break
		if attached: old["cell_t"] = b.clock
		else: count += 1
		m[slot] = leader._serial
		leader["cell_source"] = m._serial
		leader["cell"] = boost*(2. if duo else 1.)
		leader["cell_t"] = b.clock+span
		m.cell_bank = maxi(0,m.get("cell_bank",0)-1)
		if swap or m.cell_bank==0: break
	m["cell_bank"] = mini(int(m.get("cell_bank",0)),(2 if duo else 1)-count)


func flash(m: Dictionary, p: Vector2, f: Vector2, seconds: float) -> void:
	var list := targets(m,p,f,m.kit)
	if list.is_empty(): return
	var at: Vector2 = list[0].at
	if b.potential.active: b.potential.event("blast",m,list[0],{"at":at,"kind":"flash"})
	b._fx("ring",at,at,Color.WHITE,unit_size,.18)
	for foe in within(at,1.): freeze_action(foe,seconds)


func leave(m: Dictionary) -> void:
	if not enabled: return
	m.erase("rescue_mark")
	if m.get("move",{}).has("rescueMark"):
		for patient in b.roster:
			if patient.get("rescue_mark",-1)==m._serial: patient.erase("rescue_mark")
	if m.get("kit",{}).has("shockMine"):
		var simulated := {"id":uid(),"owner":m._serial,"kind":"mine","at":position(m),"radius":1.,"config":m.kit}
		devices.append(simulated)
		detonate(m,simulated)
	m["mana_since"] = b.clock
	m["field_active"] = false
	m["active_until"] = 0.
	m["casting"] = false
	m.erase("stand")
	m.erase("point")
	m.erase("commission")
	m.erase("fixed_axis")
	for obj in devices.duplicate():
		if obj.kind=="gear" and obj.get("holder",-1)==m._serial: obj["used"] = true
		if obj.owner!=m._serial: continue
		if obj.kind=="platform": remove_post(obj.post)
		devices.erase(obj)
		if obj.kind=="gear": refresh_gear(actor(obj.get("holder",-1)))
	for item in tasks.duplicate():
		if item.serial==m._serial: tasks.erase(item)
	for w in walls.duplicate():
		if w.owner==m._serial: walls.erase(w)
	for foe: Dictionary in b.foes:
		if foe.get("burn_owner",-1)==m._serial: foe.erase("burn_owner")
		if foe.get("taunt_serial",-1)==m._serial: foe.erase("taunt_serial")
	field_step = 0.
	note("leave",m)


func chargeable(m: Dictionary) -> bool:
	return m.sp_cost>0 and not active(m) and not m.casting and m.rest_until<=b.clock and not (m.move.has("uses") and m.casts>=m.move.uses) and not (m.move.has("deployUses") and m.deploy_casts>=m.move.deployUses)


func travel(m: Dictionary, group: Dictionary, _dt: float) -> void:
	if m.recovery!="自回": return
	var moving: float = float(group.travel)/b.Operators.SP_DISTANCE
	if moving<=0.: return
	if active(m) and m.move.has("fee"):
		m.fee_sp += moving
		return
	if not chargeable(m): return
	var rate := float(m.kit.get("charge",100.))+mod(m,"charge")
	if m.kit.has("fastStart") and m.first_life and b.clock-m.since<8.: rate += m.kit.fastStart
	if m.kit.has("frontSP") and m.casts<2:
		var distance: float = m.get("heart_steps",0.)+moving
		var earned := floori((distance+EPS)*.5)
		m["heart_steps"]=distance-earned*2.
		if earned>0: grant(m,earned)
	if m.kit.has("rageSP"): rate *= 1.+minf(1.,(1.-ratio(m))/.7)*.5
	if m.kit.has("duel") and engaged(m)==0: return
	if b.potential.active and b.potential.hooks.has("movement"):
		var change := {"val":moving*rate*.01,"walk":moving*b.Operators.SP_DISTANCE}
		b.potential.event("movement",m,{},change)
		grant(m,change.val)
	else: grant(m,moving*rate*.01)


func pick_site(m: Dictionary, d: Dictionary) -> Vector2:
	var p := position(m)
	if d.has("mine") and m.name in b.program.ROAD:
		var proposal: Vector2 = m.point if m.has("point") else landing(m)
		return b.program.mine_site(m,proposal)
	if m.has("point"): return safe_position(m.point,p)
	if d.has("offset"): return safe_position(p+axis(m)*unit_size*d.offset,p)
	if d.has("charges"):
		var nearest := FAR
		var hit_at := Vector2.INF
		for post: Vector2 in b.level.posts:
			var ray := post-p
			if ray.length()>unit_size+.001 or ray.dot(axis(m))<0. or absf(ray.cross(axis(m)))>.65*unit_size: continue
			var dest := post+axis(m)*unit_size
			if not safe_position(dest,p).is_equal_approx(dest): continue
			if ray.length()<nearest:
				nearest = ray.length()
				hit_at = dest
		return hit_at
	if d.has("anchor") or d.has("dash"):
		var extent: float = d.get("anchor",d.get("dash",0))
		var at := p
		for i in range(1,ceili(extent*8.)+1):
			var next := p+axis(m)*unit_size*float(i)/8.
			if not safe_position(next,p).is_equal_approx(next): break
			at = next
			if d.has("anchor") and not within(at,.55,true).is_empty(): break
		return at
	var list := targets(m,p,axis(m),d)
	if not list.is_empty(): return list[0].at
	return landing(m)


func pact_target(m: Dictionary, d: Dictionary) -> Dictionary:
	if d.has("doses") or d.has("partner"): return nearby_ally(m,2. if d.has("doses") else 4.,str(d.get("partner","")),true)
	var list := allies(m,position(m),axis(m),d,false)
	return {} if list.is_empty() else pick(list)


func closeable(m: Dictionary) -> bool:
	return m.get("field_active",false) and (m.move.has("toggle") or m.move.has("cancel") or (m.move.has("finalFan") and m.get("rank",1)>=4) or (m.get("relay_cut",false) and b.clock-m.activated<m.duration*.5) or m.move.has("ammo") or m.move.has("plates") or m.move.has("equip") or (m.move.has("wave") and not m.get("turned",false)))


func legal(m: Dictionary, d: Dictionary, manual := true) -> bool:
	if not present(m) or m.casting or active(m) or m.get("asleep",false): return false
	if m.rest_until>b.clock and not d.has("cleanseSelf"): return false
	if d.has("uses") and m.casts>=d.uses: return false
	if d.has("deployUses") and m.deploy_casts>=d.deployUses: return false
	if d.has("needAlly") and recipient(m,true).is_empty(): return false
	if d.has("pact") and (d.has("partner") or d.has("doses")) and pact_target(m,d).is_empty(): return false
	if d.has("arm") and m.get("ore_stock",0)>=(4 if m.get("rank",1)>=2 else 2) and owned(m,"mine").size()>=(3 if m.get("rank",1)>=2 else 2): return false
	if (d.has("charges") or d.has("mine")) and pick_site(m,d)==Vector2.INF: return false
	if d.has("equip") and m.eq<d.equip: return false
	if d.has("chant") and m.mana_left<d.chant: return false
	if (d.has("detonate") or d.has("monster")) and owned(m).is_empty(): return false
	if d.has("qi") and targets(m,position(m),axis(m),d).is_empty(): return false
	if d.has("detonate") and not manual and not owned(m).any(func(x): return not within(x.at,d.r).is_empty()): return false
	if d.has("intercept") and not manual: return false
	if d.has("next") and not manual: return false
	if d.has("rescueMark") and not allies(m,position(m),axis(m),d).any(func(v):return not v.has("rescue_mark")): return false
	if d.has("topCare") and triage(m,position(m),axis(m),d,true).is_empty(): return false
	if d.has("instantHeal") and triage(m,position(m),axis(m),d,true).is_empty(): return false
	if d.has("cast") or d.has("duelStrike") or d.has("field") and not d.has("offset"):
		if d.has("dp") or d.has("sp") or d.has("mine"): return true
		return not targets(m,position(m),axis(m),d).is_empty()
	if manual: return true
	if d.has("offset") and d.has("r"):
		# The impact circle extends beyond its approach strip. The same
		# world point drives station placement, launch and damaging ticks.
		for foe: Dictionary in within(pick_site(m,d),d.r,d.get("ground",false)):
			if eligible(m,foe,d): return true
	if d.has("twins"):
		var mate := twin_target(m)
		if present(mate) and not within(position(mate),1.).is_empty(): return true
	if d.has("turrets"):
		var placement := d.duplicate()
		placement.erase("blocked")
		placement["ground"] = true
		return not targets(m,position(m),axis(m),placement).is_empty()
	if d.has("permanent") or d.has("mine") or d.has("plates") or d.has("dp") or d.has("dpFlow") or d.has("sp") or d.has("feed") or d.has("flag"): return true
	if d.has("heal") or d.has("hot") or d.has("song") or d.has("drone") or d.has("shield") or d.has("regen"):
		for u in living():
			if ratio(u)<.85 or (d.has("shield") and ratio(u)<1.): return true
		if d.has("heal") and not d.has("dmg"): return false
	if d.has("aura") or d.has("summon") or d.has("fire") or d.has("fixed"): return not b.foes.is_empty()
	if m.attack_module=="contact" and not d.has("line") and not d.has("radius"): return not within(position(m),1.5).is_empty()
	return not targets(m,position(m),axis(m),d).is_empty()


func recall(seconds: float, sponsor := {}) -> void:
	if b.recovering.is_empty(): reserve_bonus = maxf(reserve_bonus,seconds)
	else:
		var last: Dictionary = b.recovering.back()
		var earlier: bool = last.ready_at>b.clock
		last.ready_at = maxf(b.clock,last.ready_at-seconds)
		if earlier and last.ready_at<=b.clock and b.potential.active and not sponsor.is_empty():
			b.potential.event("rejoin",sponsor,{},{"val":seconds},last.member)
		b.recovering.sort_custom(func(x,y): return x.ready_at<y.ready_at)


func partner_mark(m: Dictionary, before := -1) -> void:
	var at := position(m)
	var best := {}
	for u in living():
		if is_same(u,m) or u._serial==before or u.sp_cost<=0 or position(u).distance_to(at)>unit_size*3.: continue
		if best.is_empty() or best.charge<u.charge: best = u
	m["bearer"] = best.get("_serial",-1)
	if not best.is_empty():
		b._fx("line",at,position(best),ink(m),4.,.3)
		if b.potential.active: b.potential.event("resource",m,{},{"kind":"partner","transfer":before>=0},best)


func notify_skill(m: Dictionary) -> void:
	if m.has("marked_magic"):
		if b.potential.active: b.potential.event("supply",actor(m.get("magic_source",-1)),{},{"kind":"magic"},m)
		apply(m,"boostMagic",5.,m.marked_magic)
		m.erase("marked_magic")
	for u in living():
		if is_same(m,u): continue
		var d := profile(u)
		if d.has("passMark") and u.get("bearer",-1)==m._serial:
			apply(m,"buff",3.,10.)
			apply(u,"buff",3.,10.)
			partner_mark(u,m._serial)
			if d.has("transfer"):
				u["refund"] = u.get("refund",0)+1
				var list := triage(u,position(u),axis(u),d)
				if not list.is_empty(): heal(u,list.front(),power(u)*d.transfer*.01)
		if d.has("paralyze") and u.get("links",0)<3 and position(m).distance_to(position(u))<=unit_size*3.:
			u["links"] = u.get("links",0)+1
			for foe in within(position(u),3.): element(u,foe,"paralysis",d.paralyze)


func init_live(m: Dictionary) -> float:
	m.live = m.template.duplicate()
	var d: Dictionary = m.live
	m.casts += 1
	b.credit(m,"skills")
	m.deploy_casts += 1
	m["activated"] = b.clock
	if d.has("increment"):
		m.same_hits=0
		m.last_enemy=-1
	if d.has("immune"):
		for state in ["stun","sleep","silence","freeze","lift"]: m.erase(state+"_t")
	if d.has("arrows") and m.deploy_casts==1: m.arrow_left = int(d.arrows)
	if d.has("raise"): m.parts += int(d.raise)
	m["fixed_origin"] = position(m)
	m["bearing"] = axis(m)
	m["tracks"] = []
	m["hot_list"] = []
	m["marks"] = []
	m["links"] = 0
	m["stock_used"] = 1
	if d.has("drainNow"): m.next_loss = b.clock+1.
	if d.get("aura","")=="color": m["color_kills"]=0
	m["turned"] = false
	m["acceleration"] = 0.
	m["accumulated"] = 0
	m["ammo_left"] = int(d.get("ammo",0))
	m["aid_left"] = int(d.get("aid",0))
	if d.has("firstAid"): m["critical_list"] = {}
	m["plates"] = int(d.get("plates",0))
	m["echo_count"] = 0
	m["window_kills"] = 0
	m["window_hits"] = {}
	m.erase("swing_anchor")
	m.erase("swing_aim")
	m["entered_ids"] = {}
	m["extended"] = false
	m["valid_hits"] = 0
	m["swing_count"] = 0
	m["beats"] = 0
	m["stacks"] = {}
	m["refund"] = 0
	m["next_skill"] = b.clock
	m["next_second"] = b.clock+1.
	m["next_fee"] = b.clock+float(d.get("fee",FAR))
	m["next_cost"] = b.clock+float(d.get("secondDP",FAR))
	m["care_at"] = b.clock+float(d.get("tick",1.))
	m["share_at"] = b.clock+float(d.get("shareHP",FAR))
	m["feed_at"] = b.clock+float(d.get("feed",FAR))
	m["feed_count"] = 0
	m["ammo_spent"] = 0
	m["fee_sp"] = 0.
	if d.has("equip"): m.eq -= int(d.equip)
	var seconds := float(m.duration)
	if d.has("secondHits") and m.deploy_casts>=2:
		d["hits"] = d.secondHits
		d["line"] = 2
		seconds += 3.
	if d.has("ammo") or d.has("permanent") or d.has("toggle") or d.has("plates") or d.has("aid"): seconds = FAR
	if m.deploy_casts>=2:
		if d.has("second"):
			d["dmg"] = d.second
			seconds = FAR
		if d.has("secondDP"): seconds = FAR
	var units := int(floorf(m.carry+EPS))+1
	m.overcharged = units>=2 and (d.has("recover") or d.has("boostBurn") or d.has("broad"))
	if d.has("shape") or m.overcharged: m.stock_used = units
	if d.has("shape"): seconds *= (1.+d.shape*.01*units)
	if d.has("boostBurn") and m.overcharged: d["n"]=3
	if m.name in ["万顷","嘉辛塔"]: d["stop"]=true
	if d.has("broad") and m.overcharged:
		d["n"] = d.broad
		seconds += 3.
	if d.has("dice"):
		match b.rng.randi_range(0,2):
			0: d["diceSlow"] = 30
			1: d["speed"] = 125
			2: d["dodge"] = 40
	if d.has("guardShot"): d["dmg"] = d.guardShot
	if d.has("secondDP") or d.has("second"): m.overcharged = false
	if d.has("barriers"): m.barriers = int(d.barriers)
	if d.has("fixed") or d.has("lockFace") or d.has("belt") or d.has("chant"): m["fixed_axis"] = m.bearing
	if m.name in ["承曦格雷伊","锡人","波卜","旅骨","Miss.Christine"]:
		# Stationary fields with an interval start on the first whole tick.
		d["lead"] = d.tick
		m.erase("bonus_tick")
	if d.has("initial") or d.has("mark") or d.has("lead") or d.has("anchor") or d.has("chant"): m.next_skill += float(d.get("lead",d.get("tick",1.)))
	if d.has("barrage"): m.next_skill = b.clock
	if m.name in ["响石","八幡海铃"]: m.next_skill=b.clock+1.
	if d.has("rotate"): m["rotation"]=0
	if d.has("pay") or d.has("contract"): m.contracts += int(d.get("pay",1))
	if d.has("pay"): seconds = minf(seconds,float(m.contracts))
	if d.has("coins"): b.program.earn_coin(m,int(d.coins))
	if d.has("hideEnd"): m["hidden_t"] = 0.
	if d.has("seed"):
		var key := "grain_"+str(m._serial)
		for rival in b.foes: rival.erase(key)
	if d.has("duelist"): m.erase("duel_retry")
	m["site"] = m.fixed_origin if d.has("smoke") else pick_site(m,d)
	if d.has("potion"):
		for u in living():
			if not is_same(m,u) and position(u).distance_to(m.site)<=unit_size*1.5:
				seconds += 1.
				break
	if d.has("instantHeal"): d["heal"] = d.instantHeal
	return maxf(0.,seconds)
