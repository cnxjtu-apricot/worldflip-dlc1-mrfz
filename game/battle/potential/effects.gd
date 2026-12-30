extends "res://battle/potential/targets.gd"
## Bonus attacks share the battle damage path but cannot generate their own
## recurring triggers. Delayed work is cancelled on a new deployment.
func power() -> float:
	return p.power(m)


func sp(v: Dictionary, points := 1.) -> void:
	if v.is_empty() or not p.present(v) or v.get("sp_cost",0)<=0: return
	var old := float(v.charge)
	p.grant(v,points)
	if v.charge>old and not is_same(v,m): b._fx("line",origin,pos(v),Color("#7addff"),3.,.19)


func trickle(points := 1.) -> void:
	sp(m,points)


func dp(amount := 1.) -> void:
	b.gain_cost(amount)


func fever(points := 1) -> void:
	b._gain_fever(points)


func early(v: Dictionary, seconds: float) -> void:
	if not p.present(v): return
	if event in ["hit","volley","heal"] and is_same(a,v) and v.has("kit") and v.next_basic<=now+.0001:
		v["cut_seconds"] = float(v.get("cut_seconds",0.))+seconds
	v.next_basic = maxf(now,v.next_basic-seconds)


func return_first(seconds: float, mode := "first") -> void:
	if b.recovering.is_empty(): return
	var choice: Dictionary = b.recovering[0]
	if mode!="first":
		for w in b.recovering:
			if mode=="last" and w.ready_at>choice.ready_at or mode=="price" and w.member.cost>choice.member.cost or mode=="self" and is_same(w.member,m): choice = w
	choice.ready_at = maxf(now,choice.ready_at-seconds)
	b.recovering.sort_custom(func(left,right): return left.ready_at<right.ready_at)


func haste_return(seconds: float) -> void:
	x["rejoin"] = float(x.get("rejoin",0.))+seconds


func alter(factor: float) -> void:
	x.val *= factor*.01


func bonus(value: float) -> void:
	x.val += value


func lower(value: float) -> void:
	x.val = maxf(0.,float(x.val)-value)


func boost_hit(percent: float) -> void:
	x.val += power()*percent*.01


func dodge() -> void:
	x.val = 0.
	x["dodge"] = true


func prevent(remaining := 1.) -> void:
	x.val = maxf(0.,a.hp-remaining)
	x["prevent"] = true


func immediate(v: Dictionary, amount: float, spell := false, pure := false) -> float:
	if not p.real_foe(v) or amount<=0. or m.get("group",-1)<0: return 0.
	b._fx("bolt",origin,pos(v),p.ink(m),3.2,.15)
	return p.strike(m,v,amount,"真击" if pure else ("术击" if spell else "速射"),origin)


func ph(v: Dictionary, pct: float) -> float:
	return immediate(v,power()*pct*.01)


func ar(v: Dictionary, pct: float) -> float:
	return immediate(v,power()*pct*.01,true)


func pure_hit(v: Dictionary, pct: float) -> float:
	return immediate(v,power()*pct*.01,false,true)


func zone(center: Dictionary, radius: float, pct: float, damage_type := "ph", requirement := "", skip: Dictionary = {}) -> void:
	var point := pos(center)
	b._fx("ring",point,point,p.ink(m),radius*cell,.28)
	for v: Dictionary in around(center,radius,requirement,skip): immediate(v,power()*pct*.01,damage_type=="ar",damage_type=="pure")


func splash(radius: float, pct: float, damage_type := "ph") -> void:
	zone(f,radius,pct,damage_type)


func hit_all(list: Array, pct: float, damage_type := "ph", n := 99) -> void:
	for v: Dictionary in list.slice(0,n): immediate(v,power()*pct*.01,damage_type=="ar",damage_type=="pure")


func restore(v: Dictionary, amount: float, self_only := false) -> float:
	if amount<=0. or not p.present(v): return 0.
	if not self_only and not is_same(v,m) and not can_heal(v): return 0.
	var done := float(p.heal(m,v,amount,false))
	if done>.001:
		b._fx("heal",pos(v),pos(v),b.Operators.HEAL,26.,.21)
		if not is_same(v,m): b._fx("line",origin,pos(v),b.Operators.HEAL,2.8,.17)
	return done


func heal(v: Dictionary, pct: float) -> float:
	return restore(v,power()*pct*.01)


func life(v: Dictionary, pct: float) -> float:
	if v.is_empty(): return 0.
	return restore(v,v.hp_max*pct*.01)


func self_life(pct: float) -> void:
	life(m,pct)


func heal_all(list: Array, pct: float, by_hp := false, n := 99) -> void:
	for v: Dictionary in list.slice(0,n):
		if by_hp: life(v,pct)
		else: heal(v,pct)


func shield(v: Dictionary, amount: float, seconds := 99999., kind := "any", count := 9999) -> void:
	if amount<=0. or not p.present(v): return
	b.potential.shield(m,v,amount,seconds,kind,count)
	b._fx("ring",pos(v),pos(v),Color("#7de3ff"),cell*.57,.26)


func armor(v: Dictionary, pct: float, seconds := 99999., kind := "any", count := 9999) -> void:
	if v.is_empty(): return
	shield(v,v.hp_max*pct*.01,seconds,kind,count)


func guard(v: Dictionary, seconds := 99999., kind := "any", pct := 100., hits := 1) -> void:
	if p.present(v): b.potential.shield(m,v,99999.,seconds,kind,hits,pct)


func shield_all(list: Array, pct: float, seconds := 99999.) -> void:
	for v: Dictionary in list: armor(v,pct,seconds)


func buff(v: Dictionary, k: String, value: float, seconds: float, uses := 0) -> void:
	if p.present(v): b.potential.buff(m,v,k,value,seconds,uses)


func boon(k: String, value: float, seconds: float, uses := 0) -> void:
	buff(m,k,value,seconds,uses)


func boost(list: Array, k: String, value: float, seconds: float, uses := 0) -> void:
	for v: Dictionary in list: buff(v,k,value,seconds,uses)


func aura(v: Dictionary, k: String, value: float) -> void:
	if not v.is_empty(): p.add(v,k,value)


func share(list: Array, k: String, value: float) -> void:
	for v: Dictionary in list: aura(v,k,value)


func status(v: Dictionary, k: String, seconds: float, value := 1.) -> void:
	if not p.real_foe(v) or seconds<=0.: return
	match k:
		"halt","stun","down":
			if k=="stun" and p.boss(v): return
			v[k+"_until"] = maxf(v.get(k+"_until",0.),now+seconds)
		"bind","sleep","freeze","lift":
			p.freeze_action(v,seconds,k)
		"taunt":
			v["taunt_serial"] = serial
			v["taunt_until"] = now+seconds
		_: p.apply(v,k,seconds,value)


func slow(v: Dictionary, strength: float, seconds: float) -> void:
	status(v,"snare",seconds,strength)


func halt(v: Dictionary, seconds: float) -> void:
	status(v,"halt",seconds)


func stun(v: Dictionary, seconds: float) -> void:
	status(v,"stun",seconds)


func longer(v: Dictionary, k: String, seconds: float) -> void:
	if v.is_empty(): return
	var timer := k+("_until" if k in ["halt","stun","guard","down"] else "_t")
	if v.get(timer,0.)>=now: v[timer] = float(v.get(timer,now))+seconds


func inflict(list: Array, k: String, seconds: float, value := 1.) -> void:
	for v: Dictionary in list: status(v,k,seconds,value)


func element(v: Dictionary, k: String, pct: float) -> void:
	if p.real_foe(v): p.element(m,v,k,power()*pct*.01)


func push(v: Dictionary, steps: float, weight := 3) -> void:
	if not p.real_foe(v) or p.weight(v)>weight: return
	p.move_enemy(v,origin,absf(steps),steps<0.)


func cleanse(v: Dictionary, keys := "stun freeze sleep cold bind") -> void:
	if not p.present(v): return
	for k in keys.split(" ",false):
		v.erase(k+"_t")
		v.erase(k+"_until")
	if "stun" in keys: v.rest_until = minf(now,v.rest_until)


func ammo(amount := 1) -> void:
	if m.has("ammo_left") and m.get("move",{}).has("ammo"):
		m.ammo_left = mini(int(m.get("live",{}).get("ammo",m.move.ammo)),int(m.ammo_left)+amount)


func extend(seconds: float, limit := 999.) -> void:
	if not skill: return
	var k := name_key("length")
	var current := float(per_cast.get(k,0.))
	var extra := minf(seconds,limit-current)
	m.active_until += extra
	active_end = m.active_until
	per_cast[k] = current+extra


func ready(k: String, seconds := 99999.) -> void:
	flag(k,seconds)


func after(t: float, op: String, v: Dictionary, value: float, detail := "", span := 0., loops := 1, replace := "") -> void:
	if v.is_empty(): return
	b.potential.later(m,tier,t,op,v,value,detail,span,loops,replace)


func dot(v: Dictionary, ticks: int, pct: float, kind := "ar", step := 1., replace := "") -> void:
	after(step,kind,v,pct,"",step,ticks,replace)


func patch(v: Dictionary, radius: float, count: int, pct: float, k := "ar", gap := 1.) -> void:
	if v.is_empty(): return
	b.potential.later(m,tier,gap,"zone",v,pct,k,gap,count,"",radius)


func focus(v: Dictionary, priority := 1.) -> void:
	if p.real_foe(v) and x.get("list",[]).has(v) and float(x.get("priority",0.))<priority:
		x["target"] = v
		x["priority"] = priority
