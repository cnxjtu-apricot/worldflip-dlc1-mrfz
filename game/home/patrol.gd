extends Control
## A self-contained side expedition. It reads permanent ownership but never
## writes to the party, roster, unfinished mission, or recruitment RNG.
const Progress:=preload("res://home/patrol_progress.gd")
const Training:=preload("res://roster/training.gd")
const Mastery:=preload("res://roster/mastery.gd")
const Academy:=preload("res://ui/academy.gd")
const Rewards := preload("res://home/patrol_rewards.gd")
const Unit := preload("res://home/patrol_unit.gd")
const Effects := preload("res://home/patrol_effects.gd")
const Display := preload("res://home/patrol_display.gd")
const MAPS := [
	["green","林海长桥",0],["amber","落日神殿",1],["frost","极光港湾",6],
	["green","山城外沿",3],["frost","潮汐码头",2],["amber","熔岩回廊",7],
	["green","樱林栈道",5],["amber","古代工坊",4],["frost","雪夜长街",9],
	["amber","余晖大道",8]]
const SOUNDS := [
	preload("res://battle/native/impact/se_enemy_damage_normal.mp3"),
	preload("res://battle/native/impact/se_short_sharp_claw.mp3"),
	preload("res://battle/native/impact/se_heavy_aura_critical.mp3"),
	preload("res://assets/beacon/native/audio/se_exactly_star.mp3")]
const SEATS := [Vector2(294,694),Vector2(319,806),Vector2(174,747),Vector2(73,681),Vector2(79,817)]
const LANES := [686.,749.,807.]
const STEP := 1./60.

class Fighter:
	var body := Unit.new()
	var op: Dictionary = {}
	var anchor := Vector2.ZERO
	var life := 1
	var cap := 1
	var cooldown := 0.
	var recoil := 0.
	var gauge := 0.
	var height := 90.
	var reach := 116.
	var pace := 1.
	var boss := false
	var kind := 0
	var fallen := 0.
	var resting := 0.
	var ranged := false
	var power:=0
	var guard:=0
	var armor:=0
	var res:=0
	var level:=1
	var rating:=0
	var cycle:=8.
	var burst:=1.7
	var arts:=false
	var exposed:=.0
	var is_support:=false
	var leave:=.0
	var fired:=false
	func chest() -> Vector2:
		return body.position-Vector2(0,height*.49)

class Action:
	var source: Fighter
	var target: Fighter
	var skill: bool
	var windup: float
	var flight := -1.
	var heal := false
	var at := Vector2.ZERO

var app: Control
var owned: Array[Dictionary]
var rewards := Rewards.new()
var display := Display.new()
var effects := Effects.new()
var world := Node2D.new()
var friends: Array[Fighter] = []
var foes: Array[Fighter] = []
var actions: Array[Action] = []
var dice := RandomNumberGenerator.new()
var _audio_dice := RandomNumberGenerator.new()
var clock := 0.
var travel := 0.
var kills := 0
var earned := 0
var wave := 0
var sector := 0
var boss: Fighter
var streak := 0
var streak_time := 0.
var _deck: Array[Dictionary] = []
var _carry := 0.
var _wait := -1.
var _rumble := 0.
var _special := .0
var _rush := .0
var _hitstop := .0
var _paused := false
var _closed := false
var _dirty := false
var _retry := .0
var _voice := 0.
var _last_tick := 0
var _channels: Array[AudioStreamPlayer] = []

func setup(host: Control) -> void:
	app=host
	clip_contents=true
	owned=Rewards.members(app.roster,app.profile)
	rewards.setup(app.profile)
	dice.seed=hash([int(app.profile.patrol_rewards.seed),int(app.profile.patrol_rewards.get("tally",0)),"squad"])
	var ledger: Dictionary=app.profile.patrol_rewards
	ledger.cleared=Progress.highest(app.profile)
	sector=mini(Progress.LIMIT-1,Progress.value(ledger.get("sector")))
	best=clampi(Progress.value(ledger.get("best")),sector,Progress.LIMIT-1)
	ledger.sector=sector
	ledger.best=best
	hold=ledger.get("hold",false)==true
	secured=ledger.get("secured",false)==true or ledger.cleared>sector
	ledger.erase("baseline")
	_refresh_leads()
	add_child(world)
	world.add_child(effects)
	effects.z_index=200
	display.setup(self)
	for i in 3:
		var audio:=AudioStreamPlayer.new()
		audio.bus = &"Effects"
		add_child(audio)
		_channels.append(audio)
	_refill()
	_team()
	_spawn()
	_last_tick=Time.get_ticks_usec()

func _sound(kind: int) -> void:
	if app.profile.get("muted",false) or DisplayServer.get_name()=="headless": return
	if kind<2 and clock<_voice: return
	var player:=_channels[mini(2,maxi(0,kind-1))]
	player.stream=SOUNDS[kind]
	# Repeated automatic hits recede on long watches. Drops and the
	# manually ordered volley keep their distinct confirmation sounds.
	player.volume_db=[-25.,-25.,-20.,-14.][kind]
	if kind<3: player.volume_db-=5.*smoothstep(9.,30.,clock)
	player.pitch_scale=1. if kind==3 else _audio_dice.randf_range(.93,1.11)
	player.play()
	_voice=clock+.23

func _refill() -> void:
	# A shuffled bag guarantees appearances even in a large collection.
	_deck.assign(owned)
	for i in range(_deck.size()-1,0,-1):
		var j:=dice.randi_range(0,i)
		var row:=_deck[i]
		_deck[i]=_deck[j]
		_deck[j]=row
	# Let permanent recruits be visible on the first departure.
	_deck.sort_custom(func(a,b):return not a.get("founder",false) and b.get("founder",false))

# Reserve operators have an individual recovery time. There is no account
# size term in damage, HP, the visual score or the reward formula.
var reserves: Array[Dictionary]=[]
var _ready_again: Dictionary={}
var guest: Fighter
var wing: Fighter
var _guest_rest:=0.
var _leads: Array[Dictionary]=[]

# Retain trained front-liners first. Leave at least one seat for rotation,
# including when every recruit is level 30. No account-wide stat multiplier.
func _refresh_leads() -> void:
	_leads.clear()
	var scores: Dictionary={}
	for op in owned:
		var state:=Training.progress(app.profile,op)
		if state.level<=1 and state.elite==0 and state.skill<=1: continue
		_leads.append(op)
		scores[op.id]=Training.patrol_stats(op,state,Mastery.progress(app.profile,op).rank).rating
	_leads.sort_custom(func(a,b):return scores[a.id]>scores[b.id])

var _guest_fired:=false
var support_calls:=0
var support_damage:=0
var drop_count:=0
var launching:=false
var review:=false
var _review_rating:=0
var records:=0
var rating:=0
var best:=0
var hold:=false
var secured:=false
var challenge_next:=false
var auto_lineup:=true
var bosses:=0
var retries:=0
var boss_time:=0.
var volley:=0.
var _expired:=false
var chases:=0
var _last_down: Array[float]=[]
var _next_pack:=false
var _pursuit:=false
var _chase_time:=0.
var _save_at:=0.
var _notice_until:=0.

func pinned() -> bool:
	return not _fixed().is_empty()

func _fixed(key:="crew") -> Array[Dictionary]:
	var lineup: Variant=app.profile.patrol_rewards.get(key)
	var members: Array[Dictionary]=[]
	if not lineup is Array or lineup.size()!=mini(SEATS.size(),owned.size()): return members
	for id in lineup:
		var index:=owned.find_custom(func(op):return op.id==id)
		if index<0 or owned[index] in members:
			members.clear()
			return members
		members.append(owned[index])
	return members

func open_crew(index:=-1) -> void:
	if launching or _closed or _paused or review or index>=friends.size(): return
	_flush()
	if _dirty: return
	var id: String=friends[index].op.id if index>=0 else ""
	_review_rating=rating
	Academy.open(app,self,id,true,index)

func resume_review() -> void:
	review=false
	display.trained(rating-_review_rating)
	_last_tick=Time.get_ticks_usec()
	display.sample(.0)

func saved_lineup() -> Array[Dictionary]:
	return _fixed("saved_crew")

func set_lineup(members: Array, locked: bool) -> bool:
	if not review or members.size()!=friends.size(): return false
	var keys: Array=[]
	for op in members:
		if op not in owned or op.id in keys: return false
		keys.append(op.id)
	var ledger: Dictionary=app.profile.patrol_rewards
	var was: Variant=ledger.get("crew")
	var backup: Variant=ledger.get("saved_crew")
	if locked:
		ledger.crew=keys
		ledger.saved_crew=keys.duplicate()
	else:
		# Remember a R5 pinned team, too. Rotation never overwrites this preset.
		if pinned(): ledger.saved_crew=was.duplicate()
		ledger.erase("crew")
	if not app.save():
		if was==null: ledger.erase("crew")
		else: ledger.crew=was
		if backup==null: ledger.erase("saved_crew")
		else: ledger.saved_crew=backup
		return false
	var prior: Array=friends.map(func(f):return f.op.id)
	auto_lineup=not locked
	if not locked or keys!=prior: _team(true)
	return true

# Holding clears regular packs without advancing or fighting another boss.
# Only a completed circuit (or a station cleared earlier) can go directly to
# a challenge. Switching back and forth never skips mandatory waves.
func can_challenge() -> bool:
	return wave!=5 and (secured or sector<best or wave==4)

func toggle_hold() -> void:
	if launching or _closed or _paused or review or _expired: return
	hold=not hold
	app.profile.patrol_rewards.hold=hold
	if hold:
		challenge_next=false
	elif can_challenge():
		challenge_next=true
	display.sample(0.)
	_flush()

func command_ready() -> bool:
	return not (launching or review or _closed or _paused or _expired) and volley>=1. and _wait<0. and foes.any(func(f):return f.life>0 and f.body.position.x<690.) and friends.any(func(f):return f.life>0)

func order_attack() -> void:
	if not command_ready(): return
	var issued:=false
	var count:=0
	for fighter in friends:
		if fighter.life<=0: continue
		var target:=_target(fighter)
		if not target: continue
		var charge:=fighter.gauge
		var remaining:=fighter.cooldown
		_start(fighter,target,true,not issued)
		actions.back().windup+=count*.075
		count+=1
		fighter.gauge=charge
		fighter.cooldown=maxf(.43,remaining)
		issued=true
	if not issued: return
	app.sound.cue("charge", 0., -2.)
	volley=0.
	display.sample(0.)

func _bench(seats: Array[Dictionary]) -> void:
	reserves.clear()
	for op in owned:
		if op not in seats: reserves.append(op)
	for i in range(reserves.size()-1,0,-1):
		var j:=dice.randi_range(0,i)
		var op:=reserves[i]
		reserves[i]=reserves[j]
		reserves[j]=op
	if clock==0.: _guest_rest=3.4

func _stats(f: Fighter) -> void:
	var p:=Training.progress(app.profile,f.op)
	var rank:=int(Mastery.progress(app.profile,f.op).rank)
	var s:=Training.patrol_stats(f.op,p,rank)
	f.power=s.power
	f.armor=s.armor
	f.res=s.res
	f.arts=s.arts
	f.burst=s.burst
	f.cycle=s.cycle
	f.pace=s.pace
	f.rating=s.rating
	f.level=s.level
	f.cap=s.life

func refresh_stats() -> void:
	_refresh_leads()
	rating=0
	for f in friends:
		var old:=float(f.life)/f.cap
		_stats(f)
		f.life=0 if old==0. else maxi(1,roundi(old*f.cap))
		rating+=f.rating
	display.team(friends)

func _support(dt: float) -> void:
	guest=_step_guest(guest,dt,0)
	if owned.size()>=Progress.SECOND_SUPPORT: wing=_step_guest(wing,dt,1)
	_guest_fired=guest!=null and guest.fired

func _step_guest(unit: Fighter, dt: float, line: int) -> Fighter:
	var y:=619. if line==0 else 848.
	if unit==null:
		if clock<_guest_rest or _wait>0. or reserves.is_empty(): return null
		if not foes.any(func(foe):return foe.life>0 and foe.body.position.x<=615.): return null
		var seat:=reserves.find_custom(func(op):return _ready_again.get(op.id,0.)<=clock and (not guest or guest.op.id!=op.id) and (not wing or wing.op.id!=op.id))
		if seat<0: return null
		var op: Dictionary=reserves.pop_at(seat)
		reserves.append(op)
		unit=Fighter.new()
		unit.op=op
		unit.is_support=true
		_stats(unit)
		unit.height=82.
		unit.ranged=op.deployment!="squad"
		world.add_child(unit.body)
		unit.body.operator(op,unit.height)
		unit.body.position=Vector2(-50,y)
		unit.body.z_index=1 if line==0 else 196
		unit.leave=clock+1.5
		_guest_rest=clock+.58
	var body:=unit.body
	if not unit.fired and _wait<0.:
		var victim:=_target(unit)
		if victim:
			var x:=192. if unit.ranged else clampf(victim.body.position.x-102.,270.,472.)
			var spot:=Vector2(x,y)
			body.position=body.position.move_toward(spot,dt*990.)
			if body.position.distance_to(spot)<6.:
				unit.fired=true
				_start(unit,victim,true,clock>_notice_until)
				support_calls+=1
				_ready_again[unit.op.id]=clock+150.
				unit.leave=clock+maxf(.82,unit.body._duration+.10)
			else: unit.leave=clock+.35
	elif not unit.fired: unit.leave=minf(clock,unit.leave)
	if clock>=unit.leave:
		var progress:=clampf((clock-unit.leave)/.22,0.,1.)
		body.position.x-=dt*375.
		body.modulate.a=1.-progress
		if progress>=1.:
			body.queue_free()
			return null
	body.tick(dt,not unit.fired)
	return unit

func _team(change:=false) -> void:
	var last_ids:=friends.map(func(f):return f.op.id)
	var states: Array=[]
	var shots: Array=[]
	if change:
		for act in actions:
			if act.source in foes and act.target in friends: shots.append([act,friends.find(act.target)])
		for old in friends:
			states.append([float(old.life)/old.cap,old.cooldown,old.gauge,old.fallen,old.resting])
	for old in friends: old.body.queue_free()
	for helper in [guest,wing]:
		if helper: helper.body.queue_free()
	guest=null
	wing=null
	_guest_fired=false
	actions.clear()
	friends.clear()
	var seats:=_fixed()
	auto_lineup=seats.is_empty()
	if auto_lineup:
		# Keep trained people in the rotation without excluding new arrivals.
		var graduates:=_leads.duplicate()
		for i in mini(SEATS.size(),owned.size()):
			var selected:=graduates.find_custom(func(card):return card.deployment=="squad") if i<2 else (0 if not graduates.is_empty() else -1)
			if selected>=0 and seats.size()<SEATS.size()-1:
				seats.append(graduates.pop_at(selected))
				continue
			if _deck.is_empty(): _refill()
			var j:=_deck.find_custom(func(card):return not seats.has(card) and (card.deployment=="squad")== (i<2))
			if j<0: j=_deck.find_custom(func(card):return not seats.has(card))
			if j<0:
				_refill()
				j=_deck.find_custom(func(card):return not seats.has(card))
			if j<0: break
			var picked:=_deck.pop_at(j) as Dictionary
			graduates.erase(picked)
			seats.append(picked)
		# With a small or heavily trained collection, the shuffled deck can
		# select the same people again. Guarantee a physical substitution.
		if owned.size()>seats.size() and not last_ids.is_empty() and seats.all(func(op):return op.id in last_ids):
			var replacement:=_deck.find_custom(func(card):return card.id not in last_ids)
			if replacement<0:
				_refill()
				replacement=_deck.find_custom(func(card):return card.id not in last_ids)
			if replacement>=0:
				var newcomer: Dictionary=_deck.pop_at(replacement)
				var seat:=seats.size()-1
				for index in range(seats.size()-1,-1,-1):
					if (seats[index].deployment=="squad")==(newcomer.deployment=="squad"):
						seat=index
						break
				seats[seat]=newcomer
	_bench(seats)
	rating=0
	for i in seats.size():
		var op:=seats[i]
		var f:=Fighter.new()
		f.op=op
		f.anchor=SEATS[i]
		f.height=96. if i<2 else 85.
		f.ranged=op.deployment!="squad" or i>=2
		f.reach=540. if f.ranged else 142.
		_stats(f)
		rating+=f.rating
		f.life=f.cap
		f.gauge=.73-.13*i
		f.cooldown=.39+.15*i
		if change:
			f.life=0 if states[i][0]<=0. else maxi(1,roundi(states[i][0]*f.cap))
			f.cooldown=states[i][1]
			f.gauge=states[i][2]
			f.fallen=states[i][3]
			f.resting=states[i][4]
		world.add_child(f.body)
		f.body.operator(op,f.height)
		f.body.position=f.anchor-Vector2(25 if sector==0 else 75,0)
		if f.life<=0: f.body.fall()
		friends.append(f)
	for item: Array in shots:
		var incoming: Action=item[0]
		incoming.target=friends[item[1]]
		actions.append(incoming)
	display.team(friends)

func _spawn() -> void:
	wave+=1
	_wait=-1.
	var theme: int=MAPS[sector%MAPS.size()][2]
	var elite:=wave==5
	_expired=false
	boss_time=Progress.SECONDS
	_last_down.clear()
	_pursuit=false
	_next_pack=false
	var curve:=Progress.enemy(sector+1)
	boss=null
	var number:=3 if elite else 4+wave
	for i in number:
		var f:=Fighter.new()
		f.boss=elite and i==0
		f.kind=3 if f.boss else (i+wave-1)%4
		f.ranged=f.kind==2
		var line: int=1 if f.boss else [0,2,1][i%3]
		var x:=504. if f.boss else (604. if f.ranged else 423.+i%3*29.)
		if elite and i>0: x=626.
		f.anchor=Vector2(x,LANES[line])
		f.height=186. if f.boss else [76.,71.,80.,91.][f.kind]
		f.cap=curve.hp if f.boss else roundi([52,42,51,68][f.kind]*curve.pack)
		f.arts=f.kind==2 or (f.boss and theme%2==1)
		f.power=roundi((31. if f.boss else [13.,12.,14.,17.][f.kind])*curve.strike)
		f.armor=curve.armor if f.boss else [1,0,1,4][f.kind]+curve.light_armor
		f.res=curve.res if f.boss else [0,5,15,0][f.kind]
		f.life=f.cap
		f.cooldown=.53+dice.randf_range(.0,.52)
		f.pace=1.8 if f.boss else 1.45+dice.randf_range(-.18,.3)
		world.add_child(f.body)
		f.body.monster(theme if f.boss else theme*4+f.kind,f.boss,f.height)
		var start:=573. if wave==1 and clock==0. else 788.
		f.body.position=Vector2(start+i*85.+floori(i/3.)*52.,f.anchor.y)
		if f.boss: boss=f
		foes.append(f)
	display.stage(sector,wave)

# A rapid break opens one pursuit pack before the next wave. Queue it
# outside _resolve so an AOE can never hit targets created by that hit.
func _chase() -> void:
	_next_pack=false
	_chase_time=clock+2.
	chases+=1
	var pursuit_hp:=int(Progress.enemy(sector+1).pursuit)
	var theme: int=MAPS[sector%MAPS.size()][2]
	for i in 5:
		var f:=Fighter.new()
		f.kind=i%2
		f.anchor=Vector2(415.+i%3*23.,LANES[i%3])
		f.height=65.+4.*(i%2)
		f.cap=pursuit_hp
		f.life=f.cap
		f.power=12
		f.pace=1.2
		f.cooldown=.54
		world.add_child(f.body)
		f.body.monster(theme*4+f.kind,false,f.height)
		f.body.position=Vector2(747.+i*48.,f.anchor.y)
		foes.append(f)

func _target(f: Fighter) -> Fighter:
	var friend:=not f.op.is_empty()
	var best: Fighter
	var best_d:=INF
	for other in (foes if friend else friends):
		if other.life<=0 or other.body.position.x>698.: continue
		var diff:=other.body.position-f.body.position
		var d:=absf(diff.x)*(.45 if f.ranged else 1.)+absf(diff.y)*.67
		if not friend and other.op.get("class","")=="重装": d-=92.
		if friend and f.op.get("class","")=="狙击" and other.boss: d-=160.
		if d<best_d:
			best=other
			best_d=d
	return best

func _start(f: Fighter,v: Fighter,skill: bool,announce:=true) -> void:
	var a:=Action.new()
	a.source=f
	a.target=v
	a.skill=skill
	if f.op.get("class","")=="医疗" and (skill or dice.randf()<.62):
		var patient: Fighter
		var low:=1.
		for ally in friends:
			if ally.life>0 and float(ally.life)/ally.cap<low:
				low=float(ally.life)/ally.cap
				patient=ally
		if patient:
			a.target=patient
			a.heal=true
	a.windup=f.body.attack(skill)
	f.cooldown=f.pace+dice.randf_range(-.05,.14)
	if skill:
		f.gauge=0.
		if not f.is_support: _special=.80
		if announce and clock>=_notice_until:
			display.skill(f.op,f.is_support)
			_notice_until=clock+1.25
		effects.add("charge",f.chest(),f.chest(),.32,162.,Effects.AMBER)
	actions.append(a)

func _shoot(a: Action) -> void:
	var f:=a.source
	var src:=f.chest()
	a.at=a.target.chest()
	if a.heal:
		a.flight=.20
		effects.add("charge",a.at,a.at,.36,122.,Effects.LIME)
		return
	var arc: String=f.op.get("skill_kind","")
	var kind: String
	if not f.ranged:
		kind="electric" if a.skill and arc=="arc_burst" else "slash"
		a.flight=.045
	elif a.skill:
		kind="spray" if arc=="water_push" else "line"
		a.flight=.12
	else:
		kind="shots"
		a.flight=clampf(src.distance_to(a.at)/1020.,.085,.39)
	effects.add(kind,src,a.at,maxf(.23,a.flight) if kind!="shots" else a.flight,158. if a.skill or f.boss else 89.,Effects.BLUE)
	if a.skill and arc=="double_shot":
		effects.add("shots",src+Vector2(0,-24),a.at,.18,88.)

func _mitigate(raw: int, target: Fighter, arts: bool) -> int:
	if arts: return maxi(1,roundi(raw*(1.-mini(target.res,90)*.01)))
	return maxi(ceili(raw*.12),raw-target.armor)

func _resolve(a: Action) -> void:
	var f:=a.source
	var v:=a.target
	if a.heal:
		if v.life<=0: return
		var amount:=mini(v.cap-v.life,roundi((f.power+8.)*(f.burst*1.7 if a.skill else 1.2)))
		v.life+=amount
		if amount<=0: return
		if a.skill: app.sound.cue("heal", v.chest().x / 360. - 1., -5.)
		_digit(v,"+"+str(amount),Effects.LIME,26)
		for x in [-22,12,24]:
			effects.add("heal",v.body.position+Vector2(x,0),v.chest()+Vector2(x,-50),.47,46.,Effects.LIME)
		return
	if f.op.is_empty():
		if v.life<=0: return
		_hurt(v,_mitigate(f.power,v,f.arts),false)
		return
	var power:=f.power+dice.randi_range(-1,3)
	var crit:=a.skill or dice.randf()<.12
	if crit: power=roundi(power*(f.burst if a.skill else 1.55))
	if a.skill:
		var job: String=f.op.get("class","")
		var radius:=214. if f.ranged else 246.
		if job=="术师": radius=306.
		if job=="先锋":
			for ally in friends: ally.gauge=minf(1.,ally.gauge+.08)
		if job=="重装":
			app.sound.cue("guard", f.chest().x / 360. - 1., -4.)
			for ally in friends: ally.guard=maxi(ally.guard,roundi(f.power*.8))
		effects.add("arts_burst",f.chest(),a.at,.36,114.,Effects.BLUE if f.ranged else Effects.AMBER)
		for unit in foes:
			if unit.life<=0 or unit.body.position.x>=740. or unit.chest().distance_to(a.at)>=radius: continue
			var extra:=8
			if job=="狙击" and unit==v: extra+=roundi(f.power*.85)
			if job=="近卫" and unit.boss: extra+=f.power
			if job=="特种": unit.cooldown+=.42
			if job=="辅助": unit.exposed=2.5
			var amount:=_mitigate(power+extra,unit,f.arts)
			if f.is_support: support_damage+=mini(unit.life,amount)
			_hurt(unit,amount,true)
		_rumble=maxf(_rumble,4.)
		_hitstop=.046
		_sound(2)
	elif v.life>0:
		_hurt(v,_mitigate(power,v,f.arts),crit)
		_sound(0 if f.ranged else 1)

func _digit(v: Fighter, value: String, tone: Color, extent: int) -> void:
	var at:=v.chest()+Vector2(dice.randf_range(-14,14),-v.height*.49)
	effects.add("digit",at,at+Vector2(dice.randf_range(-22.,22.),-58.),.53,extent,tone,value)

func _hurt(v: Fighter,amount: int,heavy: bool) -> void:
	if v.life<=0 or amount<=0: return
	var enemy:=v.op.is_empty()
	if v.guard>0:
		var resisted:=mini(v.guard,amount)
		v.guard-=resisted
		amount-=resisted
		if amount<=0: return
	if v.exposed>0.: amount=roundi(amount*1.24)
	var at:=v.chest()
	v.life=maxi(0,v.life-amount)
	v.body.hit()
	v.recoil=5. if v.boss else (17. if heavy else 8.)
	if enemy:
		_digit(v,str(amount),Effects.AMBER if heavy else Effects.WHITE,35 if heavy else 26)
	effects.add("hit",at,at,.17,124. if heavy else 74.)
	if v.life>0: return
	if not enemy:
		v.resting=2.2
		v.body.fall()
		return
	v.body.fall()
	effects.add("break",at,at,.31,196. if v.boss else 104.)
	kills+=1
	app.profile.patrol_rewards.tally=int(app.profile.patrol_rewards.get("tally",0))+1
	if v.boss:
		bosses+=1
		# Register the clear before any drop, recall, or transition can save.
		var ledger: Dictionary=app.profile.patrol_rewards
		ledger.cleared=maxi(Progress.highest(app.profile),sector+1)
		ledger.secured=true
		if sector==Progress.LIMIT-1:
			hold=true
			ledger.hold=true
	volley=minf(1.,volley+(.30 if v.boss else .102))
	records+=Training.earn(app.profile,12+mini(30,sector/3) if v.boss else 1)
	streak=streak+1 if streak_time>0 else 1
	streak_time=2.
	if wave<5 and not _pursuit:
		_last_down.append(clock)
		if _last_down.size()>4: _last_down.pop_front()
		if _last_down.size()==4 and clock-_last_down.front()<=.55:
			_pursuit=true
			_next_pack=true
	var amount_earned:=rewards.kill(v.boss)
	if amount_earned>0:
		drop_count+=1
		earned+=amount_earned
		app.profile.gacha_credits=int(app.profile.gacha_credits)+amount_earned
		effects.pickup(at,amount_earned)
		display.credit(amount_earned)
		_sound(3)
		_flush()
	elif clock>=_save_at or v.boss:
		_flush()
	if v.boss:
		_rumble=8.
		_hitstop=.13

func _attacks(dt: float) -> void:
	for i in range(actions.size()-1,-1,-1):
		var a:=actions[i]
		if a.flight<0:
			a.windup-=dt
			if a.windup>0: continue
			if a.source.life<=0:
				actions.remove_at(i)
				continue
			if a.target.life<=0:
				if a.skill: a.target=_target(a.source)
				if not a.skill or not a.target:
					actions.remove_at(i)
					continue
				a.heal=false
			_shoot(a)
		else:
			a.flight-=dt
			if a.flight>0: continue
			_resolve(a)
			actions.remove_at(i)

func _combatant(f: Fighter, dt: float, moving: bool) -> void:
	var hero:=not f.op.is_empty()
	if f.life<=0:
		f.fallen+=dt
		f.body.tick(dt,false)
		if hero and f.fallen>=f.resting:
			f.body.operator(f.op,f.height)
			f.body.position.x=-55.
			f.life=f.cap
			f.fallen=0.
		return
	f.recoil=move_toward(f.recoil,0.,dt*50.)
	f.cooldown-=dt
	f.exposed=maxf(0.,f.exposed-dt)
	if hero: f.gauge=minf(1.,f.gauge+dt/f.cycle)
	var other:=_target(f)
	var goal:=f.anchor
	var speed:=241.
	var ready:=false
	if other:
		var enemy_at:=other.body.position
		if not hero:
			speed=248. if f.boss else (334. if f.kind==1 else 215.)
			if moving: speed+=95.
			if not f.ranged: goal.x=maxf(goal.x,enemy_at.x+(150. if f.boss else 91.))
			ready=f.body.position.x<694. and f.body.position.x<=goal.x+10.
		elif not f.ranged:
			var gap:=158. if other.boss else 104.
			goal.x=clampf(enemy_at.x-gap,f.anchor.x-12.,487.)
			goal.y+=clampf(enemy_at.y-f.anchor.y,-9.,9.)
			ready=enemy_at.x-f.body.position.x<=gap+21.
		else:
			ready=enemy_at.x-f.body.position.x<f.reach
	elif not hero:
		speed=165.
	goal.x+=f.recoil*(-1 if hero else 1)
	var walk:=f.body.position.distance_to(goal)>5.
	f.body.position=f.body.position.move_toward(goal,dt*speed)
	f.body.z_index=clampi(roundi(f.body.position.y-650),1,195)
	f.body.tick(dt,walk or (hero and moving))
	if ready and f.cooldown<=0. and f.recoil<=2.:
		_start(f,other,hero and f.gauge>=1. and _special<=0.)

func _step(dt: float) -> void:
	effects.tick(dt)
	_rumble=move_toward(_rumble,0.,dt*26.)
	world.position=Vector2(sin(clock*144.),cos(clock*131.))*_rumble
	if _hitstop>0.:
		_hitstop-=dt
		return
	streak_time-=dt
	_special-=dt
	_attacks(dt)
	if _next_pack: _chase()
	var moving:=true
	var alive:=false
	for f in foes:
		if f.life<=0: continue
		alive=true
		if f.body.position.x<562.: moving=false
	_rush=move_toward(_rush,1. if moving else 0.,dt*5.5)
	travel+=dt*_rush*220.
	for f in friends: _combatant(f,dt,moving)
	for f in foes: _combatant(f,dt,moving)
	_support(dt)
	for i in range(foes.size()-1,-1,-1):
		if foes[i].fallen>.54:
			foes[i].body.queue_free()
			foes.remove_at(i)
	if wave==5 and boss and boss.life>0 and not _expired and boss.body.position.x<710.:
		boss_time=maxf(0.,boss_time-dt)
		if boss_time<=0.:
			_expired=true
			retries+=1
			hold=true
			app.profile.patrol_rewards.hold=true
			actions.clear()
			for unit in foes:
				if unit.life>0:
					unit.life=0
					unit.body.fall()
			display.victory(true)
			alive=false
	if alive: return
	if _wait<0:
		_wait=1.96 if wave==5 else (.58 if _pursuit else 1.36)
		if wave==5 and not _expired: display.victory()
	_wait-=dt
	if _wait>0: return
	if wave==5:
		if _expired:
			sector=maxi(0,sector-1)
		elif not hold and sector<Progress.LIMIT-1:
			sector+=1
		else:
			hold=true
			app.profile.patrol_rewards.hold=true
		secured=not _expired and hold or sector<best
		best=maxi(best,sector)
		challenge_next=false
		wave=0
		app.profile.patrol_rewards.sector=sector
		app.profile.patrol_rewards.best=best
		app.profile.patrol_rewards.secured=secured
		_team()
		_flush()
	elif hold and wave==4:
		# Complete a full farming circuit rather than continuing into a boss.
		secured=true
		app.profile.patrol_rewards.secured=true
		wave=0
		_team()
		_flush()
	elif not hold and challenge_next:
		wave=4
		challenge_next=false
	_spawn()

func _process(delta: float) -> void:
	if _closed or review or _paused or not is_visible_in_tree(): return
	if launching:
		_last_tick=Time.get_ticks_usec()
		return
	# Godot may clamp delta when the window is minimised. Account for slow
	# rendering without awarding closed-app or system-sleep time.
	var now:=Time.get_ticks_usec()
	var real_dt:=(now-_last_tick)*.000001
	_last_tick=now
	var frame_cap:=float(Engine.max_physics_steps_per_frame)/Engine.physics_ticks_per_second
	if delta>=frame_cap-.001 and real_dt>frame_cap+.002 and real_dt<3.:
		advance(real_dt)
	else:
		advance(delta)

func advance(delta: float) -> void:
	if launching or _paused or _closed or review: return
	# Fixed combat ticks keep the follow-through and the release of each
	# projectile aligned on both 30 Hz and high refresh displays.
	_carry+=delta
	while _carry+1e-10>=STEP:
		_carry-=STEP
		clock+=STEP
		_step(STEP)
	display.sample(delta)
	if _dirty and clock>=_retry: _flush()

func _flush() -> void:
	if _closed or not app or app.page!="patrol": return
	_save_at=clock+5.
	_dirty=not app.save()
	if _dirty:
		_retry=clock+3.
		app.visual_error="巡剿记录未保存，请检查可用空间。"
		app.failure.text=app.visual_error

func recall() -> void:
	if _closed: return
	_flush()
	if _dirty: return
	_closed=true
	app.desk_visited=true
	app.home()

func _unhandled_key_input(event: InputEvent) -> void:
	if not _closed and not review and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		recall()

func _notification(what: int) -> void:
	if not is_instance_valid(app) or _closed: return
	if what==NOTIFICATION_APPLICATION_PAUSED:
		_paused=true
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		_last_tick=Time.get_ticks_usec()
		_paused=false

