extends "res://battle/operators/window.gd"
## Cleanly close a timed action, interrupt or ammunition cycle. Damage seen
## during a finisher cannot re-enter the finisher via a kill trigger.

func last_strike(m: Dictionary, d: Dictionary, p: Vector2, f: Vector2, closed: bool) -> void:
	if d.has("final"):
		var center: Vector2 = m.fixed_origin if d.has("fixed") else p
		var pct: float = d.final+m.echo_count*d.get("echo",0)+clampi(floori(minf(b.clock,m.active_until)-m.activated+EPS),0,5)*d.get("accumulate",0)
		if d.has("finalFan") and m.erase("keep_edge"): pct = minf(300.,pct+20.)
		var list := within(center,d.get("radius",2.))
		if d.has("finalFan"): list = targets(m,p,f,{"fan":d.finalFan,"angle":120.,"ground":true})
		for foe in list:
			if d.get("aura","")=="fear" and not blocked(foe): continue
			if d.has("finalStun"): freeze_action(foe,d.finalStun)
			strike(m,foe,power(m)*pct*.01,"术击" if d.has("arts") else "速射",center)
			if d.has("lastPull"):
				var was: Vector2 = foe.at
				move_enemy(foe,center,d.lastPull,true)
				if b.potential.active: b.potential.displaced(m,foe,was,d.lastPull,true)
		b._fx("ring",center,center,ink(m),unit_size*d.get("radius",2.),.42)
	if d.has("vortex"):
		for u in within(m.site,d.r,true):
			var was: Vector2 = u.at
			move_enemy(u,p,d.lastPull,true)
			if b.potential.active: b.potential.displaced(m,u,was,d.lastPull,true)
	if d.has("finalHit"):
		for id in m.window_hits:
			var u := enemy(id)
			if not u.is_empty(): strike(m,u,power(m)*d.finalHit*.01,"速射",p)
	if d.has("finalHeal"):
		for v in allies(m,p,f,d):
			heal(m,v,power(m)*d.finalHeal*.01)
			if v.get("kit",{}).has("mana"): v.mana_left = minf(v.kit.mana+v.get("mana_bonus",0.),v.mana_left+3.)
	if d.has("throw"):
		for i in int(m.coins):
			var list := targets(m,p,f,{"line":2})
			if list.is_empty(): break
			var u: Dictionary = pick(list)
			pending_hit(m,p,u,{"dmg":d["throw"],"fire":true,"push":.3,"retarget":true,"line":2},.09*i)
		m.coins = 0
	if d.has("dump") and closed:
		for i in int(m.ammo_left):
			var list := targets(m,p,f,d)
			if list.is_empty(): break
			pending_hit(m,p,pick(list),d,.07*i)
	if d.has("mark"):
		for mark in m.marks:
			burst_marker(m,mark.point,d)
	if d.has("play"): m.pieces = mini(7,m.pieces+m.ammo_left)
	if d.has("shatter"):
		for u in b.foes:
			if not real_foe(u) or u.get("freeze_t",-1.)<b.clock-.1 or not in_field(m,u.at,d): continue
			u.freeze_t = 0.
			u.stun_until = 0.
			strike(m,u,power(m)*d.shatter*.01,"术击",p)
	if d.has("projectiles"):
		for bullet in b.enemy_offense.shots.duplicate():
			if b.clock<bullet.start: continue
			var spot: Vector2 = bullet.position(clampf((b.clock-bullet.start)/bullet.duration,0.,1.))
			if spot.distance_to(p)<=unit_size*3.:
				b.enemy_offense.shots.erase(bullet)
				b._fx("ring",spot,spot,ink(m),16.,.18)


func burst_marker(m: Dictionary, at: Vector2, d: Dictionary) -> void:
	b._fx("ring",at,at,ink(m),unit_size,.23)
	for target in within(at,1.):
		var pct: float = d.center if at.distance_to(target.at)<=unit_size*.4 else d.mark
		strike(m,target,power(m)*pct*.01,"速射",at)


func finish(m: Dictionary, closed := false) -> void:
	if not m.get("field_active",false) or m.get("finishing",false): return
	m["finishing"] = true
	var p := position(m)
	var f := axis(m)
	var d: Dictionary = m.live
	if present(m): last_strike(m,d,p,f,closed)
	if b.potential.active: b.potential.event("finish",m,{},{"early":closed,"val":b.clock-m.activated,"kills":m.window_kills})
	m.field_active = false
	if d.has("markHit"): m.window_hits.clear()
	m.active_until = b.clock
	m.casting = false
	m.tracks.clear()
	if d.has("defer") and m.balance>0.:
		m.get_or_add("debts",[]).append({"left":m.balance,"rate":m.balance*.25})
		m.balance = 0.
	if d.has("rest"):
		var rest := float(d.rest)
		if d.has("overdrive"): rest = maxf(0.,b.clock-m.activated-.5*m.duration)
		m.rest_until = b.clock+rest
	if d.has("cellBoost"):
		m["cell_bank"] = mini(2 if m.get("two_cells",false) else 1,m.get("cell_bank",0)+1)
		attach_cell(m,5.,6.)
	if d.has("returnEnd"): recall(d.returnEnd,m)
	if d.has("qi"): m.ki = maxi(0,m.ki-1)
	if d.has("monster"):
		for unit in owned(m):
			if unit.get("kills",0)==unit.get("started_kills",0): unit.hp = maxf(0.,unit.hp-unit.max_hp*.5)
	if d.has("spreadLand"):
		for place in owned(m,"territory"): devices.erase(place)
	if d.has("splitPet"):
		for reserve in owned(m).slice(int(d.servants)): devices.erase(reserve)
	if d.has("prism"):
		for relay in owned(m,"prism"): devices.erase(relay)
	if d.has("repair") and m.get("rank",1)==1:
		m.tool_parts = mini(3,m.tool_parts+1)
		fit_personal_tool(m)
	if d.has("deviceEnd"): give_device(m)
	if d.has("resupply"):
		for i in int(d.resupply): plant(m,landing(m,1.,i),m.template)
	if m.name=="响石" and m.has("bell_start"):
		m.shield=minf(m.shield,m.bell_start)
		m.erase("bell_start")
	if d.has("fadeShield"): m["fade_rate"] = m.shield*.25
	if d.has("hideEnd") and m.window_kills>0: apply(m,"hidden",FAR)
	if d.has("capHP"): max_life(m,m.normal_hp,true)
	if d.has("barriers"): m.barriers = 0
	if d.has("convert"): m["shield_until"] = b.clock+4.
	if d.has("turret") and d.has("paintKill"):
		var moved := []
		for pet in owned(m):
			var point := ground_for_device(m,position(m),moved)
			if point!=Vector2.INF: pet.at = point
			pet.ranged = false
			moved.append(pet)
	if d.has("wall"):
		for w in walls.duplicate():
			if w.owner==m._serial: walls.erase(w)
	if d.has("petRest"):
		for e in owned(m): e.disabled = b.clock+d.petRest
	if d.has("petWall"):
		for e in owned(m):
			m["cherry_time"]=b.clock+10.
			m["cherry_at"]=e.at
			if m.get("rank",1)<2: patch(m,"debris",e.at,.5,10.1,{"icon":6})
			devices.erase(e)
			if b.potential.active: b.potential.event("petDie",m,{},{"kind":"pet","expired":false},{},e)
	for e in devices.duplicate():
		if e.owner!=m._serial: continue
		if e.kind in ["wolf","flag","relay"] or e.get("temporary",false):
			devices.erase(e)
			if b.potential.active: b.potential.event("petDie" if e.kind=="pet" else "broken",m,{},{"kind":e.kind,"expired":true},{},e)
	for target in b.foes:
		if d.has("spread") and target.get("burn_owner",-1)==m._serial:
			target.erase("burn_owner")
			target["weaken_t"] = 0.
			target["vulnArts_t"] = 0.
		if d.has("cleanEnd") or d.has("spread") or d.has("duelDot"): target.get("bleeds",{}).erase(m._serial)
	m.erase("stand")
	m.erase("air_target")
	m.erase("glide_target")
	m.erase("fixed_axis")
	m.erase("banner_at")
	m.erase("chorus_id")
	m.erase("partner_id")
	m.erase("twin_id")
	m.erase("point")
	m.erase("loading")
	m.acceleration = 0.
	m.overcharged = false
	m.blade_charge = float(m.get("held_blade",0.))
	m.erase("held_blade")
	m.boost_hits = 0.
	m.stolen_speed = 0.
	m.stolen_def = 0.
	m.ammo_left = 0
	if d.has("plates"): m.plates=0
	m.finishing = false
	note("finish",m,b.clock-m.activated,"manual" if closed else "automatic")
	m.live = {}
	field_step = 0.
	if m.get("sacrifice_mode",false):
		m["sacrifice_mode"] = false
		if present(m): b._harm_member(team(m),m,m.hp_max*5.,false,{"exit":true})
		return
	if d.has("refund") and m.window_kills>0: m.refund += int(d.refund)
	if m.refund>0:
		var lock: float = m.rest_until
		m.rest_until = b.clock
		grant(m,m.refund)
		m.rest_until = lock
	if d.has("toggle") and m.activation=="自动": m["auto_after"] = b.clock+1.
	if m.casts>=d.get("uses",999999) or m.deploy_casts>=d.get("deployUses",999999):
		m.charge = 0.
		m.carry = 0.


func close(m: Dictionary, direction := Vector2.ZERO) -> bool:
	if not closeable(m) or m.get("sacrifice_mode",false): return false
	var d: Dictionary = m.live
	if d.has("offer"):
		m["sacrifice_mode"] = true
		m.active_until = b.clock+d.offer
		d["hits"] = 4
		auras()
		return true
	if d.has("equip"):
		var fee := 2 if d.has("shape") else 3
		if m.eq<fee or m.extended: return false
		m.eq -= fee
		m.extended = true
		if b.potential.active: b.potential.event("cost",m,{},{"kind":"equip","val":fee})
		if d.has("shape"): volley(m,position(m),axis(m),{"line":2,"n":3,"dmg":160,"mixed":45*m.stock_used})
		else:
			m.active_until += 3.
			return true
	if d.has("wave"):
		if b.clock>=m.wave_time: return false
		m.wave_facing = axis(m) if direction==Vector2.ZERO else direction.normalized()
		m.turned = true
		return true
	finish(m,true)
	return true


func consume(m: Dictionary, d: Dictionary, bill := -1) -> void:
	if not active(m) or not d.has("ammo"): return
	if bill<0 and (d.has("purify") or d.has("jumpStore") or d.has("eruption")): return
	var n := mini(m.ammo_left,bill if bill>=0 else int(d.get("consume",1)))
	if n>0 and not roll(maxf(mod(m,"saver"),float(d.get("saver",0.)))):
		m.ammo_left -= n
		m.ammo_spent += n
		note("round",m,n)
		if b.potential.active: b.potential.event("round",m,{},{"val":n,"left":m.ammo_left})
		for other in living():
			var cfg := profile(other)
			if is_same(other,m) or not cfg.has("radio"): continue
			heal(other,other,other.hp_max*.02,false)
			if roll(cfg.radio) and stamp(other,"radio_"+str(m._serial),1.):
				var foes := targets(m,position(m),axis(m),d)
				if not foes.is_empty(): burst(other,foes[0].at,1.,power(other)*.8,"速射")
	if m.ammo_left<=0: finish(m)
