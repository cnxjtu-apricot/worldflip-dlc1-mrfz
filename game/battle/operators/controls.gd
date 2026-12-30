extends "res://battle/operators/salvo.gd"
## Resolve hit -> shield -> lethal prevention -> response in this order.
## Scripted blood prices, panic falls and hostile impacts are separate causes.

func defend(m: Dictionary, d: Dictionary, physical: bool) -> float:
	var def := float(d.get("def",100.))
	if not physical:
		var res := float(m.res)+float(d.get("res",0.))+mod(m,"res")
		if d.get("closed",false) and not active(m) and not d.has("liberate"): res += 10.
		return minf(90.,b.loadout.defend(b,m,false,res))
	if d.get("closed",false) and not active(m) and not d.has("liberate"): def *= 1.5
	if d.has("cook") and d.has("heal") and b.clock<m.activated+d.cook: def *= 1.5
	if d.has("suit"): def += minf(5.,floorf((b.clock-m.since)*.25))*d.suit
	if d.has("solo") and m.get("neighbors",0)==0: def *= d.solo*.01
	if d.has("crowdDef") and engaged(m)>=2: def *= d.crowdDef*.01
	if d.has("crowd"): def += clampi(engaged(m)-1,0,3)*d.crowd
	if d.has("momentum") and status(m,"moment"): def += m.moment*d.momentum
	if d.has("halfDef") and ratio(m)<.5: def += d.halfDef
	if d.has("plates"): def += m.plates*d.plateDef
	if d.has("firstDef") and not m.get("first_physical",false): def += d.firstDef
	if d.has("dormant") and m.doll_until>b.clock: def += 5.
	if m.get("cover_until",0.)>b.clock: def += 10.
	if m.get("cry_until",0.)>b.clock and m["class"]=="先锋": def += 30.
	def += mod(m,"def")+power_of(m,"gadget")
	return b.loadout.defend(b,m,true,m.def*def*.01)+mod(m,"defFlat")+power_of(m,"medic_def")+m.get("stolen_def",0.)


func redirect(m: Dictionary, raw: float, d: Dictionary) -> float:
	var share := float(d.get("splitPet",0.))
	if share<=0.: return raw
	var pets := owned(m)
	if pets.is_empty(): return raw
	pets.sort_custom(func(x,y): return x.hp<y.hp)
	var lost := minf(pets[0].hp,raw*share*.01)
	pets[0].hp -= lost
	if pets[0].hp<=0.: pets[0]["fallen"] = true
	return raw-lost


func action_dodge(m: Dictionary, foe: Dictionary, d: Dictionary, arts := false) -> void:
	var p := position(m)
	b._fx("ring",p,p,ink(m),unit_size*.5,.22)
	if d.has("swiftDodge"): apply(m,"haste",5.,d.swiftDodge)
	if d.has("dodgeHeal"): heal(m,m,m.hp_max*d.dodgeHeal*.01,false)
	if d.has("riposte"): m["riposte"] = true
	if d.has("counter") and stamp(m,"counter_at",.6):
		var list := within(p,1.,true)
		if not list.is_empty(): strike(m,list.front(),power(m)*d.counter*.01,"直击",p)
	note("dodge",m)
	if b.potential.active: b.potential.event("dodge",m,foe,{"arts":arts})


func incoming(m: Dictionary, raw: float, arts: bool, foe: Dictionary, avoidable := true, receipt := {}) -> float:
	if not enabled: return b.Operators.Talents.incoming(b,m,raw,arts,foe,avoidable,receipt)
	var d := profile(m)
	var p := position(m)
	var personal := m.has("kit")
	var chance := float(d.get("evade" if arts else "dodge",0.))
	var ratio_damage := 1.
	if not foe.is_empty():
		ratio_damage *= 1.-maxf(mod(foe,"attack"),power_of(foe,"weaken"))*.01
		chance = maxf(chance,mod(foe,"blind"))
		if d.has("outsideDodge") and p.distance_to(foe.at)>unit_size*2.: chance = maxf(chance,d.outsideDodge)
		if d.has("focusGuard") and engaged(m)>0 and not m.meet.has(foe.id): ratio_damage *= .75
		if mod(m,"abyss")>0. and foe.get("sea",false): ratio_damage *= .85
	if m.get("move",{}).has("intercept") and avoidable:
		var offer := {"kind":"intercept","go":true,"val":raw}
		if b.potential.active: b.potential.event("switch",m,foe,offer)
		if offer.go and m.get("charge",0.)>=1. and not active(m) and b.program.invoke(m,false): return 0.
	if d.has("decoy") and status(m,"decoy"):
		m.decoy_t = 0.
		for obj in owned(m,"decoy"):
			if b.potential.active: b.potential.event("petHurt",m,foe,{"val":raw},{},obj)
			devices.erase(obj)
		return 0.
	if d.has("skulk") and b.clock-m.since>=d.skulk: chance = maxf(chance,30.)
	chance = maxf(chance,mod(m,"evade" if arts else "dodge"))
	if not arts: chance = maxf(chance,power_of(m,"dodge_buff"))
	if b.potential.active: chance = maxf(chance,b.potential.attempt(m,"evade" if arts else "dodge"))
	if avoidable and roll(chance):
		action_dodge(m,foe,d,arts)
		return 0.
	receipt["connected"]=true
	if d.has("preHeal"): heal(m,m,m.hp_max*(.03 if ratio(m)<.5 else .02),false)
	if not arts and status(m,"gadget_shield"):
		for item in devices:
			if item.kind!="gear" or item.get("holder",-1)!=m._serial or item.get("used",false) or item.until<=b.clock: continue
			item["used"] = true
			if b.potential.active: b.potential.event("block",actor(item.owner),foe,{"broke":true,"val":raw,"arts":false},m,item)
			refresh_gear(m)
			return 0.
		m.gadget_shield_t = 0.
	if status(m,"invulnerable"):
		receipt["connected"]=false
		return 0.
	if m.get("barriers",0)>0:
		m.barriers -= 1
		if b.potential.active: b.potential.event("block",m,foe,{"kind":"barrier","broke":true,"val":raw,"arts":arts},m)
		if not d.has("barriers"): heal(m,m,m.hp_max*.1,false)
		b._fx("ring",p,p,ink(m),unit_size*.72,.25)
		return 0.
	ratio_damage *= 1.-mod(m,"guard")*.01
	if not arts: ratio_damage *= 1.-mod(m,"physical")*.01
	if d.has("split") and ratio(m)<=.5: ratio_damage *= .8
	if d.has("incoming"): ratio_damage *= d.incoming*.01
	if d.has("ranger") and m.get("near",0)>=3: ratio_damage *= .85
	if d.has("stove") and engaged(m)>0: ratio_damage *= .8
	if d.has("candle"): ratio_damage *= .84 if m.get("elite_near",false) else .92
	if m.has("bubble_guard"):
		var bubble: Array = m.bubble_guard
		m.erase("bubble_guard")
		if b.potential.active: b.potential.event("block",actor(bubble[0]),foe,{"kind":"bubble","val":raw*bubble[1]*.01,"transfer":bubble.size()>3,"arts":arts,"broke":true},m)
		ratio_damage *= 1.-bubble[1]*.01
		if bubble[2]>0. and real_foe(foe) and not boss(foe):
			var owner := actor(bubble[0])
			freeze_action(foe,1.,"lift")
			strike(owner,foe,power(owner)*.7,"术击",p)
	var amount: float
	if not personal:
		var old_guard: float = m.get("shield",0.)+m.get("arts_shield",0.)
		amount = b.Operators.Talents.incoming(b,m,raw*ratio_damage,arts,foe,avoidable,receipt)
		if m.get("shield",0.)+m.get("arts_shield",0.)<old_guard: m["last_incoming"]=b.clock
		if not arts: amount = maxf(0.,amount-mod(m,"defFlat")-m.def*mod(m,"def")*.01)
		else: amount = maxf(0.,amount-raw*mod(m,"res")*.01)
	else:
		var defense := defend(m,d,not arts)
		amount = maxf(1.,raw*(1.-defense*.01) if arts else raw-defense)*ratio_damage
		if not arts: m["first_physical"] = true
		if d.has("glass") and m.glass_at<=b.clock:
			if amount<=m.hp_max*d.glass*.01: return 0.
			m.glass_at = b.clock+4.
			burst(m,p,1.5,power(m),"术击",.5)
		amount = redirect(m,amount,d)
		if arts and m.get("arts_shield",0.)>0.:
			var used := minf(amount,m.arts_shield)
			m.arts_shield -= used
			amount -= used
		if m.shield>0.:
			m["last_incoming"] = b.clock
			var used := minf(amount,m.shield)
			m.shield -= used
			amount -= used
		if d.has("plates"):
			m.plates -= 1
			if b.potential.active: b.potential.event("block",m,foe,{"kind":"plate","broke":m.plates<=0,"val":amount},m)
			if d.has("plateCorrode"):
				for x in within(p,1.,true): element(m,x,"corrosion",power(m)*.25)
			if m.plates<=0: b.program.finish(m)
		if d.has("echo"): m.echo_count = mini(5,m.echo_count+1)
		if d.has("guardShot") and stamp(m,"counter_at",d.cycle): m["counter_due"] = true
		if d.has("retaliate") and stamp(m,"counter_at",2.):
			var factor := 1.8 if m.get("strain",0.)>0. else 1.
			for target in within(p,1.):
				strike(m,target,power(m)*1.4*factor,"术击",p)
				element(m,target,"necro",power(m)*.25)
		if real_foe(foe):
			if d.has("reflect"): strike(m,foe,m.def*d.reflect*.01,"速射",p)
			if d.has("thorn"): apply(foe,"weaken",5.,d.thorn)
			if d.has("duelDot"): poison(m,foe,d,amount)
		if d.has("battery") and amount>0.: m["lost_focus"] = true
		if d.has("convertMad"):
			m["converting_mad"]=true
			suffer_element(m,"strain",amount*.15,foe,"mad")
			m.erase("converting_mad")
			amount *= .7
		if d.has("obsession") and m.get("obsessed",false):
			m.held_damage += amount
			m.last_incoming = b.clock
			if m.held_damage<=m.hp_max*2.: return 0.
			amount = m.hp_max*2.
	if amount>0. and status(m,"first_guard"):
		var prevented := minf(amount,m.first_guard)
		amount -= prevented
		m.first_guard_t = 0.
		var source := actor(m.get("first_guard_owner",-1))
		if b.potential.active and present(source):
			b.potential.event("block",source,foe,{"kind":"lasting","val":prevented,"complete":amount<=EPS,"arts":arts},m)
	if amount>0.:
		m["hurt_once"] = true
		m["last_incoming"] = b.clock
		var share := maxf(mod(m,"defer"),float(d.get("defer",0.)))
		if share>0.:
			var delay := amount*share*.01
			if d.has("defer"): m.balance += delay
			else: m.get_or_add("debts",[]).append({"left":delay,"rate":delay/3.})
			amount -= delay
		if real_foe(foe) and m.get("mod",{}).has("briar_id"):
			var owner := actor(m.mod.briar_id)
			var damage := strike(owner,foe,power(owner)*.3,"术击",p)
			heal(owner,m,damage*.5)
		if status(m,"charm") and stamp(m,"charm_ready",1.): heal(m,m,m.charm,false)
		for u in living():
			if profile(u).has("spreadLand") and real_foe(foe) and not flying(foe) and on_land(u,p) and stamp(u,"spread_ready",.5):
				burst(u,foe.at,1.,power(u)*.6,"速射")
				patch(u,"territory",foe.at,1.,u.active_until-b.clock)
	return maxf(0.,amount)


func rescue(m: Dictionary, previous: float, foe: Dictionary) -> void:
	if m.hp<=0. or m.hp>m.hp_max*.5 or previous<=m.hp_max*.5: return
	var owner := actor(m.rescue_mark)
	m.erase("rescue_mark")
	if owner.is_empty(): return
	heal(owner,m,power(owner)*1.2,false)
	apply(m,"low",4.)
	if b.potential.active: b.potential.event("supply",owner,foe,{"kind":"rescue"},m)


func lethal(m: Dictionary, damage: float, enemy_hit: bool) -> float:
	if not enabled or damage<=0.: return damage
	var d := profile(m)
	var next: float = m.hp-damage
	if d.has("revive") and not m.get("revived",false) and next<m.hp_max*.25:
		m["revived"] = true
		m.hp = maxf(m.hp,m.hp_max*.5)
		apply(m,"revive_lock",1.)
		return maxf(0.,m.hp-m.hp_max*.5)
	if status(m,"revive_lock"): return minf(damage,maxf(0.,m.hp-m.hp_max*.5))
	if next>0.: return damage
	if enemy_hit and (status(m,"invulnerable") or d.has("immortal") or m.get("sacrifice_mode",false)): return maxf(0.,m.hp-1.)
	if m.get("mod",{}).has("protect_id") and enemy_hit:
		var u := actor(m.mod.protect_id)
		if not u.get("used_protect",false) and present(u) and active(u):
			u["used_protect"] = true
			apply(m,"invulnerable",3.)
			return maxf(0.,m.hp-1.)
	if m.get("mod",{}).has("cover_id") and enemy_hit:
		var u := actor(m.mod.cover_id)
		if present(u) and u.get("sacrifice_mode",false):
			u.hp = maxf(1.,u.hp-damage)
			return 0.
	if m.get("mod",{}).has("dream_id") and not m.get("asleep",false) and enemy_hit:
		m["asleep"] = true
		return maxf(0.,m.hp-1.)
	if (m.get("on_loan",false) or (mod(m,"concert")>0. and enemy_hit)) and b.fever.remaining>0.:
		m["on_loan"] = true
		return maxf(0.,m.hp-1.)
	if (d.has("puppet") or d.has("decoy")) and not m.get("used_puppet",false) and enemy_hit:
		var was_active := active(m)
		m["used_puppet"] = true
		if active(m): b.program.finish(m)
		m.doll_until = b.clock+float(d.get("puppet",6.))
		m.hp = m.hp_max
		if b.potential.active: b.potential.event("switch",m,{},{"kind":"doll","skill":was_active})
		apply(m,"invulnerable",.2)
		b._fx("ring",position(m),position(m),ink(m),unit_size,.38)
		if d.has("persona"): b.program.invoke(m,false,true)
		return 0.
	if d.has("obsession") and not m.get("obsessed",false) and enemy_hit:
		m["obsessed"] = true
		m["held_damage"] = 0.
		m["last_incoming"] = b.clock
		return maxf(0.,m.hp-1.)
	if (d.has("duelist") or d.has("transform")) and enemy_hit:
		b.program.finish(m)
		return maxf(0.,m.hp-1.)
	return damage


func before_damage(f: Dictionary, m: Dictionary, amount: float, kind: String, accurate := false) -> float:
	if not accurate and kind not in ["真击","元素"] and f.get("evasion",0.)>0. and not status(f,"exposed") and not profile(m).has("accurate") and mod(m,"accurate")==0. and not status(f,"bind") and not status(f,"freeze") and roll(f.evasion):
		var miss := {"kind":"evade","val":amount}
		if b.potential.active: b.potential.event("escape",m,f,miss)
		if not miss.get("accurate",false):
			note("evaded",m,amount)
			b._fx("hit",f.at,f.at,Color("#c1feff"),18.,.28,"闪避")
			return 0.
	if status(f,"sleep") and not m.get("dream_contact",false) and profile(m).get("pick","")!="sleep" and not profile(m).has("beast") and not profile(m).has("dream"): return 0.
	if status(f,"mercy") and f.mercy_id==m.get("_serial",-1):
		if active(m) and profile(m).has("cast"): return float(f.hp)
		return 0.
	if amount+EPS>=f.hp and f.hp>0. and not boss(f) and m.get("name","")=="矩" and kind!="真击" and b.potential.active:
		var pending := {"kind":"mercy","val":amount}
		b.potential.event("exec",m,f,pending)
		amount=pending.val
	if amount+EPS>=f.hp and f.hp>0. and not boss(f) and kind!="真击" and m.get("kit",{}).has("mercy") and not status(f,"mercy"):
		if m.name!="嵯峨" or (not active(m) and kind=="直击"):
			f["mercy_id"] = m._serial
			apply(f,"mercy",m.kit.mercy)
			f["locked"] = {}
			return maxf(0.,f.hp-1.)
	return amount


func chorus_attack(f: Dictionary, m: Dictionary) -> void:
	var owner := m if m.get("kit",{}).has("requiem") else actor(m.get("mod",{}).get("chorus_id",-1))
	if owner.is_empty() or not present(owner): return
	if not active(owner) and (not is_same(m,owner) or b.clock-owner.since>6.): return
	if not is_same(m,owner) and (not in_field(owner,position(m),profile(owner)) or owner.get("chorus_id",-1)!=m._serial): return
	var shot: Dictionary = b.potential.volleys.get(m._serial,{})
	var cadence: int = int(shot.get("id",-1))
	if cadence<0:
		# Rank one without any unlocked potentials still uses the same
		# four-note rule. Delayed volleys share the shooter's attack clock.
		cadence = int(m.get("attacks",roundi(m.get("next_basic",b.clock)*1000.)))
	var key := "singer:"+str(m._serial)
	var note_id := Vector2i(m.get("generation",0),cadence)
	if f.get(key,Vector2i(-1,-1))==note_id: return
	f[key]=note_id
	var threshold := clampf(float(f.hp_max)*.075,4.,26.)
	element(owner,f,"necro",threshold*.25)


func after_damage(f: Dictionary, m: Dictionary, amount: float, arts: bool, kind: String) -> void:
	if f.hp<=0.:
		on_kill(m,f,kind)
		return
	if amount<=0.: return
	if (m.get("kit",{}).has("requiem") or m.get("mod",{}).has("chorus_id")) and kind not in ["元素","引燃"] and not b.potential.inside:
		chorus_attack(f,m)
		if f.hp<=0.: return
	if not quake_running and status(f,"aftershock"):
		var giver := actor(f.get("quake_source",-1))
		if not present(giver) or giver.generation!=f.get("quake_generation",-1):
			f["aftershock_t"] = 0.
		elif not (is_same(giver,m) and active(giver)) and roll(f.get("quake_chance",15.)):
			detonate_quake(giver,f)
			if f.hp<=0.: return
	if kind in ["直击","速射","术击","双发","强力法术"] and m.get("mod",{}).has("glory_owner"):
		var owner := actor(m.mod.glory_owner)
		if present(owner) and active(owner): strike(owner,f,power(owner)*.1,"真击",position(owner))
	if status(f,"remote") and f.bomb_owner!=m.get("_serial",-1):
		var u := actor(f.bomb_owner)
		f.remote_t = 0.
		if present(u):
			if b.potential.active: b.potential.event("blast",u,f,{"kind":"remote"},m)
			strike(u,f,power(u)*f.remote*.01,"速射",position(u))
	if not arts or source_override>=0: return
	for u in living():
		var d := profile(u)
		if not d.has("conduit") or u.tracks.size()!=2 or not f.id in u.tracks: continue
		var other := enemy(u.tracks[0] if u.tracks[1]==f.id else u.tracks[1])
		if other.is_empty() or not in_field(u,other.at,d) or not in_field(u,f.at,d): continue
		source_override = u._serial
		b._fx("line",f.at,other.at,ink(u),4.,.22)
		strike(u,other,amount*d.conduit*.01,"真击",f.at)
		source_override = -1


func on_kill(m: Dictionary, f: Dictionary, kind: String) -> void:
	if f.get("death_processed",false): return
	f["death_processed"] = true
	if f.has("asleep_since"): wake_dream(f)
	if m.get("trial_operator",false) and present(m):
		var d := profile(m)
		if status(f,"mercy") and f.mercy_id!=m.get("_serial",-1): grant(m,actor(f.mercy_id).kit.get("mercy",1.))
		if d.has("bounty"): b.gain_cost(d.bounty)
		if d.has("glory"): m.blade_charge = maxf(0.,m.blade_charge-10.)
		if d.has("killShield"): shield(m,m.hp_max*d.killShield*.01)
		if active(m) and m.has("kit"): m.window_kills += 1
		if d.has("shard") and not m.get("shattering",false):
			m["shattering"] = true
			m.glass_at = b.clock
			burst(m,position(m),1.5,power(m),"术击",.5)
			m.shattering = false
		if d.has("coins") and active(m): b.program.earn_coin(m,int(d.coins))
		if d.has("ink"): m.ink_stacks = mini(10,m.ink_stacks+1)
		if d.has("killFeed") and kind=="直击" and not active(m) and not m.get("kill_fed",false):
			m["kill_fed"] = true
			grant(recipient(m,true),d.killFeed)
		if d.has("hideKill"): apply(m,"hidden",d.hideKill)
		if d.has("refundKills"): m.refund = mini(m.refund+1,d.refundKills)
		if d.has("reprise") and active(m) and not m.get("reprised",false):
			m["reprised"] = true
			heal(m,m,m.hp_max*d.reprise*.01,false)
			b.program.opening(m,d)
		if d.has("paintKill") and not flying(f) and in_field(m,f.at,d):
			place_pet(m,f.at,{"petDmg":35,"petLife":4.,"petHP":30,"petArts":true,"turret":d.has("turret")},2 if m.get("rank",1)>=2 else 1)
	for ally in living():
		var d := profile(ally)
		if d.get("aura","")=="color" and not (heavy(f) or boss(f) or f.get("elite",false)) and in_field(ally,f.at,d):
			ally["color_kills"] = mini(4,ally.get("color_kills",0)+1)
		if d.has("servants") and in_field(ally,f.at,d):
			var pets := owned(ally)
			var limit: int = int(d.servants)+(2 if d.has("splitPet") else 0)
			if pets.size()<limit: place_pet(ally,f.at,{"petDmg":50,"petArts":true},limit)
			else:
				pets.sort_custom(func(x,y): return f.at.distance_to(x.at)<f.at.distance_to(y.at))
				var pet: Dictionary = pets[0]
				if pet.tier<6:
					pet.tier += 1
					pet.max_hp += ally.normal_hp*.05
					pet.hp += ally.normal_hp*.05
					if b.potential.active: b.potential.event("switch",ally,f,{"kind":"upgrade"},{},pet)
		if not d.has("onDeath"): continue
		if position(ally).distance_to(f.at)<=unit_size*float(d.get("deathR",1.5)):
			var amount := heal(ally,ally,ally.hp_max*d.onDeath*.01,false)
			if amount>0. and b.potential.active: b.potential.event("return",ally,f,{"kind":"kill","val":amount})
	if f.has("burn_owner") and status(f,"vulnArts"):
		var u := actor(f.burn_owner)
		var d := profile(u)
		if d.has("spread") and present(u):
			for neighbor in within(f.at,1.):
				if not real_foe(neighbor): continue
				neighbor["burn_owner"] = u._serial
				apply(neighbor,"vulnArts",3.,20.)
				apply(neighbor,"weaken",3.,15.)
				poison(u,neighbor,d,0.)
				strike(u,neighbor,power(u)*d.spread*.01,"术击",f.at)
