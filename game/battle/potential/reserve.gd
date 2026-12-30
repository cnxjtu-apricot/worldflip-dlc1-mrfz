extends "res://battle/potential/path.gd"
## Support and contract operators. Flight, cast and deployment have different
## lifetimes. Locks are handed off at the foe's windup, before a volley exists.
func flight() -> int:
	return int(team().get("flight_serial",0))


func redirect_aim(protect: Dictionary, physical_only := true, in_progress := false) -> bool:
	if not p.present(protect) or is_same(protect,m) or not linked(protect) or not has_target(f): return false
	var is_spell: bool = f.get("ranged",false) and (f.get("move","") in ["orb","orbit","summon","ring"] or f.get("action","") in ["dark_thunder","curse_bullets"])
	if physical_only and is_spell: return false
	var squad := team()
	if squad.is_empty() or squad.recover>0.: return false
	var change := {"point":origin,"velocity":Vector2.ZERO if high else squad.vel,"target_team":squad.id,"highland":high,"serial":serial}
	change["redirect"] = guard_token()
	if in_progress:
		var current: Dictionary=f.locked
		if current.get("whiff",false): change["whiff"]=true
		var until: float=current.get("at",now+f.windup)
		f.locked=b.EnemyOffense.plan(f,change,now,b.world_bounds)
		f.locked.at=until
		f.locked.hp=current.get("hp",f.hp)
	else:
		if x.get("target",{}).get("whiff",false): change["whiff"]=true
		x["target"]=change
	return true


func guard_token() -> String:
	return "%d/%d/%d"%[serial,arrivals,casts]


func parried() -> bool:
	return x.get("redirect","")==guard_token()


func rookie_lock() -> void:
	var recipient: Dictionary=p.actor(f.get("locked",{}).get("serial",-1))
	redirect_aim(recipient,true,true)


func prepared_team() -> void:
	var party_ := party("other team").filter(func(v):return v.get("sp_cost",0)>0)
	if party_.is_empty() or not party_.all(func(v):return v.charge>=1.): return
	flag("full_reserve")


func spend_reserve() -> void:
	if a.get("sp_cost",0)<=0: return
	use("full_reserve")
	if p.ready_for_sp(a): sp(a,2.)
	else: unique(a,"wait")


func give_pending() -> void:
	var client := ward("wait")
	if not client.is_empty() and p.ready_for_sp(client):
		eat(client,"wait")
		sp(client,2.)


func split_bow() -> void:
	var next := target("range ground","exit",f)
	if has_target(next): x["ground_shift"]=next.id


func perfect_care() -> void:
	var old_id := int(getv("last_full",-1))
	if old_id>=0 and old_id!=u._serial and raw>0.: heal(u,30.)
	keep("last_full",u._serial if hp(u)>=.99999 else -1)


func spare_health() -> void:
	var amount := minf(power()*.4,x.spill)
	if amount<=0.: return
	mark(u,"spare",3.)
	keep("spare:"+key_of(u),amount)


func record_entrance() -> void:
	if m.charge<1.: return
	var within := foes("range")
	if within.is_empty(): flag("open")
	elif use("open"): unique(within[0],"found")


func rookie_intercept(current: bool) -> void:
	if not marked(f,"rookie") or val("turn")==flight()+1: return
	var client: Dictionary=p.actor(f.get("locked",{}).get("serial",-1)) if current else a
	if redirect_aim(client,false,current): put("turn",flight()+1)


func first_line() -> void:
	mark(f,"rookie",.3)
	rookie_intercept(true)


func parry_echo() -> void:
	if not has_target(f): return
	immediate(f,m.def*.6)


func skill_recipient(v: Dictionary, rank_: float) -> void:
	if v.is_empty(): return
	if v.has("kit"):
		v["cut_cycle"]=maxf(float(v.get("cut_cycle",0.)),1.-rank_)
	else: v.next_basic=lerpf(now,v.next_basic,rank_)


func two_strikes() -> void:
	var key := "contact:"+key_of(f)
	if per_cast.has(key): flag("spare_blade")
	per_cast[key]=true


func arm_scope() -> void:
	var selected: Array=x.get("selected",line_hits())
	if selected.size()>1 and line_hits().has(selected[1]): unique(selected[1],"feather",1.)


func inherit_cast() -> void:
	for v in party("other 术师 @chant"):
		mark(v,"glow",2.)


func transfer_care() -> void:
	# Automatic triage already excludes full targets. Redistribute the
	# unused amount only on single-patient casts, never add a third patient.
	var recipient := patient(999.,{},u,"range")
	if recipient.is_empty(): return
	var given := restore(recipient,x.spill)
	if given<=.00001 or recipient.get("sp_cost",0)<=0: return
	care_spark(recipient)


func care_spark(who: Dictionary) -> void:
	var k := "therapy_"+str(serial)
	if now+.00001<float(who.get(k,0.)): return
	if rank>=3 and who.charge>=1.: mark(who,"reclaim",2.)
	else: sp(who)
	who[k]=now+2.


func supply_next() -> void:
	if u.get("sp_cost",0)<=0 or now+.00001<float(u.get("therapy_"+str(serial),0.)): return
	if u.charge>=1.: mark(u,"reclaim",2.)


func pay_cast() -> void:
	if p.ready_for_sp(a): sp(a)
	else: mark(a,"debt")


func pay_later() -> void:
	for v in party("@debt charge"):
		if eat(v,"debt"): sp(v)


func triage_again() -> void:
	var list: Array=x.get("list",[])
	if list.is_empty(): return
	var stale := list.front() as Dictionary
	if injured(stale) and can_heal(stale) and int(getv("last_cured",-1))!=stale._serial: return
	if not injured(stale) or not can_heal(stale): list.erase(stale)
	var eligible := party("heal range")
	for v in eligible:
		if not list.has(v): list.append(v)
	list.sort_custom(func(i,j):return hp(i)<hp(j))


func share_spark() -> void:
	if not p.present(u) or u.get("sp_cost",0)<=0: return
	care_spark(u)


func relay_spare() -> void:
	if u.is_empty() or absf((1.-u.charge)*u.sp_cost-1.)>.001: return
	sp(ally("team other charge","sp",999.,{},u))


func relay_signal() -> void:
	if not use("signal"): return
	b.potential.vanguards[group(m)]={"id":serial,"until":now+3.}


func challenge_duel() -> void:
	if has("inherit"):
		unique(f,"challenged",float(local[".inherit"])-now)
		use("inherit")
	elif single("challenge"): unique(f,"challenged",2.)
	if not marked(f,"challenged"): return
	var contacts := foes("").filter(func(v):return m.meet.get(v.id,-1.)>now and not is_same(f,v))
	if contacts.is_empty(): halt(f,.3)


func inherit_challenge() -> void:
	var remaining: float=local[".challenged:"+key_of(f)]-now
	if remaining>0.: flag("inherit",remaining)


func shield_wall() -> void:
	var count: int = per_cast.get("number",0)
	if count>=3 or not single(f): return
	per_cast["number"]=count+1
	halt(f,.4)
	mark(f,"wall",.4)


func share_raw(percentage: float) -> void:
	if raw<=0. or x.get("terrain",false): return
	var part := raw*percentage*.01
	x.val -= part
	b._harm_member(team(),m,part,true,{"foe":f},false)


func watch_bird() -> void:
	var rival := prior("sparrow")
	if not has_target(rival): return
	if not view(rival,skill): mark(rival,"back")
	elif eat(rival,"back"): mark(rival,"again",2.)


func singing() -> void:
	var old: int=per_cast.get("singer",-1)
	var count: int=per_cast.get("notes",0)
	if old!=f.id and not use("carry"): count=0
	count+=1
	per_cast["singer"]=f.id
	per_cast["notes"]=count
	if count==3 and single(f):
		halt(f,.4)
		if rank>=3: flag("choral")


func keep_chant() -> void:
	if per_cast.get("singer",-1)==f.id and single("carry"): flag("carry")


func leave_medic() -> void:
	if not per_cast.get("served",false): return
	unique(ally("other 医疗","near",2.),"senior",2.)


func reserve_stall() -> void:
	mark(f,"slow",.4)
	var next := select(foes("range !halt",f).filter(func(v):return p.eligible(m,v,p.profile(m))),"exit")
	put("second_aim",next.get("id",-1))


func move_stall() -> void:
	if x.list.is_empty(): return
	var next: Dictionary=p.enemy(val("second_aim") if local.has("second_aim") else -1)
	if has_target(next) and x.list.has(next) and not condition(next,"halt"):
		focus(next)
		return
	if marked(x.list[0],"slow") and condition(x.list[0],"halt"): focus(aim_for("!halt","exit"))


func relay_stop() -> void:
	if not condition(f,"halt") or not marked(f,"slow") or marked(f,"continued"): return
	halt(f,.5)
	mark(f,"continued",maxf(.5,f.halt_until-now))
	if skill:
		var pair_: Array = per_cast.get_or_add("relay",[])
		if not pair_.has(f.id) and pair_.size()<2: pair_.append(f.id)


func double_relay() -> void:
	var ids: Array = per_cast.get("relay",[])
	if ids.size()!=2 or not single("relay_done"): return
	var targets_ := []
	for id in ids:
		var foe: Dictionary = p.enemy(id)
		if has_target(foe) and view(foe,true) and p.eligible(m,foe,m.live): targets_.append(foe)
	if not targets_.is_empty(): x["focus_targets"]=targets_


func rear_guard() -> void:
	if is_same(a,ally("team other","low")) and single("retreat"):
		share_raw(30.)
		per_cast["relieved"]=true


func front_charge() -> void:
	var meter: float = getv("tip",0.)+raw
	var amount := floori((meter+.00001)/2.)
	keep("tip",meter-amount*2.)
	if amount>0: bonus(amount)


func skewer() -> void:
	var targets_: Array = x.shot.get("selected",[])
	if targets_.size()>=2 and is_same(select(targets_,"def"),f): x["pen"]=30.


func pursue_lone() -> void:
	var alive_ := line_hits().filter(func(v):return p.real_foe(v) and view(v,true))
	if alive_.size()==1:
		ph(alive_[0],35.)
		after(.10,"ph",alive_[0],35.)


func indomitable() -> void:
	if hp()<=0.: return
	if m.hp-raw<=1. and single("resolve"):
		unique(f,"defy")
		flag("edge_ready")


func pierce_again() -> void:
	if marked(f,"defy"): x["pen"]=30.


func guard_shield() -> void:
	var client := ally("other","low",1.)
	if client.is_empty(): return
	var list: Array=b.potential.shields
	for old in list:
		if old.owner==serial and old.recipient==client._serial and old.kind=="inversion":
			old.amount=2.
			old.n=1
			return
	shield(client,2.,99999.,"inversion",1)


func mark_slow() -> void:
	for foe in around(m,1.):
		if m.window_hits.has(foe.id): aura(foe,"fatigue",100.*(1.-1./1.15))


func sniper_wait() -> void:
	if has("quiet") or now-last_strike<2.: return
	flag("quiet")
	bonus(1.)


func third_assignment() -> void:
	if count_hits()<3 or not single("combo"): return
	unique(select(line_hits(),"exit"),"near_exit",1.)


func fellow_arrow() -> void:
	var next := close_to(f)
	if not has_target(next): return
	p.strike(a,next,float(a.get("atk",power()))*.5,"速射",pos(a))


func overlap() -> void:
	if not has("impact"):
		keep("impact_at",x.at)
		flag("impact")
		return
	if not round_once("wave"): return
	var pt: Vector2 = getv("impact_at")
	if pt.distance_to(x.at)>2.4*cell: return
	var center := {"at":pt.lerp(x.at,.5)}
	b.potential.later(m,tier,.5,"zone",center,40.,"ar",0.,1,"",.5)


func chant_team() -> void:
	tag_each(party("术师"),"tempo",2.)


func tactical_favor() -> void:
	var ally_ := ward("hurt")
	if ally_.is_empty() or not x.list.has(ally_): return
	favor(ally_)
	eat(ally_,"hurt")


func accumulated_slash() -> void:
	if use("cut_stop"): halt(f,.4)
	if cycle_target("combo",3): flag("cut_stop")


func sear_route() -> void:
	if rank>=3 and marked(f,"combust"): return
	x["chose_ember"]=true
	explosive_marks(f,"ember")
	

func missed_cast() -> void:
	if not has_target(f) or not view(f,skill) or x.target.has("lure") or f.get("unavoidable",false): return
	if roll(10.): x.target["whiff"]=true


func sync_chain() -> void:
	var ids: Dictionary=per_cast.get_or_add("stalls",{})
	ids[f.id]=true
	if ids.size()<3 or not single("third"): return
	var closest := select(foes("").filter(func(v):return ids.has(v.id) and condition(v,"halt")),"exit")
	if not closest.is_empty(): halt(closest,closest.halt_until-now+.5)


func pull_first() -> void:
	var list:=around(m,1.)
	if list.size()==1 and x.list.has(list[0]):
		focus(list[0],2.)
		unique(list[0],"pulled",.35)


func lonely_pull() -> void:
	if not marked(f,"pulled") or raw<=.001: return
	halt(f,.5)
	mark(f,"side",.5)


func explosive_marks(v: Dictionary, route: String) -> void:
	var k := route+":"+key_of(v)
	var amount:=inc(k,3)
	if amount<3: return
	put(k,0)
	if route=="ember":
		mark(v,"combust",2.)
		for i in 2:
			after(float(i+1),"pure",v,30.,"",0.,1,"burn:"+str(i)+":"+key_of(v))
	elif route=="eclipse":
		put("ember:"+key_of(v),0)
		v["marker"]=0
		pure_hit(v,80.)


func iterate_marker() -> void:
	if not condition(f,"nerve_burst"): p.add_note(m,f)
	elif marked(f,"combust"): explosive_marks(f,"eclipse")
	else: explosive_marks(f,"ember")


func relay_markers() -> void:
	if not single("link"): return
	for enemy in line_hits(): mark(enemy,"route")
	flag("route_next")


func sword_marks() -> void:
	for opponent in line_hits():
		for other in line_hits():
			if is_same(other,opponent): continue
			mark(opponent,"linked",1.)
			keep("twin:"+key_of(opponent),other.id)
			break


func sword_link() -> void:
	var rival: Dictionary=p.enemy(getv("twin:"+key_of(f),-1))
	if not has_target(rival) or not eat(rival,"linked") or not near(rival,2.): return
	ph(rival,30.)


func shelter_allies() -> void:
	if per_cast.get("covered",false): return
	for opponent in line_hits():
		var client: Dictionary = p.actor(opponent.get("locked",{}).get("serial",-1))
		if client.is_empty() or not linked(client) or is_same(client,m): continue
		f=opponent
		if redirect_aim(client,true,true):
			per_cast["covered"]=true
			return


func transfer_slam() -> void:
	var v:=ally("other team 重装")
	if not v.is_empty(): unique(v,"slam")


func echo_blast(wide: bool) -> void:
	var targets_ := foes("")
	for target_ in targets_:
		if near(target_,1.)==wide: continue
		if wide and not p.line_of(m,m.get("swing_anchor",origin),m.get("swing_aim",face),target_.at,m.template,target_.get("radius",0.) if p.boss(target_) else 0.): continue
		ar(target_,100.)
		status(target_,"stun",1.)


func mark_blocker() -> void:
	if m.meet.get(f.id,-1.)<=now: return
	mark(f,"bulwark",m.meet[f.id]-now)
