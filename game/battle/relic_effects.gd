extends RefCounted
## One loadout per real encounter. Read the source modifiers once, leaving
## the port roster and all other game modes untouched.
const Library := preload("res://assets/prts/catalogue.gd")
# Same def_divisor as the operator card generator.
const DEFENSE_DIVISOR:=24.
var squad := {}
var jobs := {}
var periods := []
var prices := []
var lucky := -1
var dearest := -1
var bonus_life := 0
var crowns := 0
var regalia := 0
var cap := 0
var initial := 0
var surge := false
var dice := RandomNumberGenerator.new()

func _add(bucket: Dictionary, spec: Dictionary, multiplier := 1) -> void:
	for key in spec:
		if key=="period":
			periods.append(spec.period)
		elif key not in ["job","pair"]:
			bucket[key]=bucket.get(key,0)+spec[key]*multiplier

func _init(picked: Array, ids: Array, seed_value: int, context: Dictionary={}, life:=0) -> void:
	cap=int(context.get("cap",life))
	initial=life
	if ids.is_empty(): return
	var counts := {}
	var highest := -1
	for op in picked:
		if not op is Dictionary: continue
		var job: String = op.get("class","")
		if not job.is_empty(): counts[job]=int(counts.get(job,0))+1
		var cost := int(op.get("cost",0))
		if cost>highest:
			highest=cost
			dearest=prices.size()
		prices.append(cost)
	var seen := {}
	for id in ids:
		if seen.has(id) or not Library.LOOKUP.has(id): continue
		seen[id]=true
		var item: Dictionary=Library.ALL[Library.LOOKUP[id]]
		if item.name.contains("国王") or item.name.contains("诸王"): crowns+=1
		if item.name.contains("魔王"): regalia+=1
		var effect: Dictionary=item.effect
		if effect.has("pair"):
			var count := int(counts.get(effect.pair[0],0))+int(counts.get(effect.pair[1],0))
			for job in effect.pair: _add(jobs.get_or_add(job,{}),effect,count)
		elif effect.has("job"):
			_add(jobs.get_or_add(effect.job,{}),effect)
		else:
			_add(squad,effect)
	bonus_life=squad.get("temp",0)
	var altar:=int(squad.get("altar",0))*int(context.get("altar",0))
	_add(squad,{"atk":altar,"def":altar,
		"hp":int(squad.get("urgent_hp",0))*int(context.get("urgent_hp",0)),
		"haste":int(squad.get("urgent_haste",0))*int(context.get("urgent_haste",0))})
	if int(context.get("shield",0))>0 and squad.has("shield_hp"): squad.hp+=squad.shield_hp
	if life==cap and squad.has("full_hp"): squad.hp+=200 if regalia>=3 else squad.full_hp
	if squad.has("diversity"): squad.atk=squad.get("atk",0)+squad.diversity*counts.size()
	# Local seed only. Reopening a battle must not reroll a bonus or consume
	# the enemy/spawn random stream.
	dice.seed=hash([seed_value,"prts"])
	if squad.has("lucky") and not prices.is_empty(): lucky=dice.randi_range(0,prices.size()-1)
	if squad.has("shuffle"):
		for i in range(prices.size()-1,0,-1):
			var j:=dice.randi_range(0,i)
			var original: int=prices[i]
			prices[i]=prices[j]
			prices[j]=original

func _stat(role: Dictionary, stat: String) -> float:
	return float(squad.get(stat,0))+float(role.get(stat,0))

func apply(op: Dictionary, ranged: bool) -> void:
	if squad.is_empty() and jobs.is_empty() and periods.is_empty(): return
	var job: Dictionary=jobs.get(op.get("class",""),{})
	var index: int=op._serial
	var extra := float(squad.get("lucky",0)) if lucky==index else 0.
	var rare := float(squad.get("dearest",0)) if dearest==index else 0.
	var atk := _stat(job,"atk")+float(squad.get("ranged" if ranged else "melee",0))+extra+rare
	var armor := _stat(job,"def")+rare
	if op.has("atk"): op.atk*=1.+.01*atk
	if op.has("def"): op.def*=1.+.01*armor
	if op.has("res"): op.res+=int(_stat(job,"res"))
	var hp_scale:=1.+.01*(_stat(job,"hp")+extra)
	op.hp_max*=hp_scale
	if initial==cap and squad.has("full_hp"): op["_cap_ratio"]=maxf(.01,1.-(2. if regalia>=3 else .8)/hp_scale)
	if ranged: op["_relic_post"]=true
	if op.has("cost"): op.cost=maxi(0,int(prices[index])+int(_stat(job,"cost")))
	op["_relic_haste"]=_stat(job,"haste")
	op["_relic_spell"]=1.+float(job.get("arts_out",0))*.01
	op["_relic_rejoin"]=1.-float(job.get("redeploy",0))*.01
	if int(op.get("sp_cost",0))>0:
		var sp:=int(_stat(job,"sp"))
		if job.has("discount_sp"): op.sp_cost=maxi(1,roundi(op.sp_cost*(1.-job.discount_sp*.01)))
		if sp>0:
			var capacity:=maxi(1,int(op.get("move",{}).get("stock",1)))
			op.initial_sp=mini(op.sp_cost*capacity,int(op.initial_sp)+sp)
		var rate := _stat(job,"regen_sp")
		if op.get("recovery","")=="自回": rate+=float(squad.get("passive_sp",0.))
		if rate>0.: op["_relic_rate"]=rate

func lose_cap(roster: Array) -> void:
	for op in roster:
		if not op.has("_cap_ratio"): continue
		for key in ["hp_max","normal_hp","hp"]:
			if op.has(key): op[key]*=op._cap_ratio
		op.erase("_cap_ratio")


func deployed(op: Dictionary, clock: float) -> void:
	if squad.is_empty() and periods.is_empty(): return
	op["_relic_start"]=clock
	op["_relic_layers"]=int(squad.get("layers",0))
	op["_king_tick"]=2.
	for prop in ["_relic_burst","_relic_pair","_relic_trio","_relic_recovery","_withdrawn","_afflicted","_last_block"]:
		op.erase(prop)
	if squad.has("wood") and not op.has("_relic_post"):
		op.shield=float(op.get("shield",0.))+op.hp_max*squad.wood*.01
	if not periods.is_empty() and op.get("recovery","") in ["攻回","受击"]:
		op["_relic_pulse"]=periods.duplicate()

func advance(board, op: Dictionary, dt: float) -> void:
	if op.hp<=0.: return
	if squad.has("last_sp") and mini(board.life,initial)==1:
		op._king_tick=float(op.get("_king_tick",2.))-dt
		if op._king_tick<=.000001:
			op._king_tick+=2.
			board.program.grant(op,squad.last_sp)
			if squad.has("last_regen"): recover(board,op,op.hp_max*.01*squad.last_regen)
	if squad.has("last_block") and mini(board.life,initial)==1 and not op.has("_relic_post"):
		_intercept(board,op)
	if squad.has("recover_atk"):
		var disabled:=false
		for status in ["stun_t","freeze_t","sleep_t","bind_t","cold_t","silence_t","rest_until"]:
			if float(op.get(status,0.))>board.clock: disabled=true
		if disabled: op["_afflicted"]=true
		elif op.erase("_afflicted"):
			op["_relic_recovery"]=board.clock+15.
			board.program.apply(op,"resilient",15.)
	if squad.has("patience") and float(op.get("active_until",0.))>board.clock:
		op["_withdrawn"]=op.active_until
	if squad.has("regen") or squad.has("flat_regen"):
		var gain: float=(op.hp_max*.01*squad.get("regen",0)+squad.get("flat_regen",0))*dt
		recover(board,op,gain)
	if op.has("_relic_rate"):
		board.program.grant(op,op._relic_rate*dt)
	if op.has("_relic_pulse"):
		for i in periods.size():
			op._relic_pulse[i]-=dt
			if op._relic_pulse[i]<=.000001:
				op._relic_pulse[i]+=periods[i]
				board.program.grant(op,1.)

func enemy(foe: Dictionary) -> void:
	if squad.is_empty(): return
	if squad.has("enemy_hp"):
		foe.hp*=maxf(.01,1.-.01*squad.enemy_hp)
		foe.hp_max=foe.hp
	if squad.has("enemy_def") and foe.has("armor"): foe.armor*=maxf(.01,1.-.01*squad.enemy_def)
	if squad.has("enemy_atk"):
		var scale:=maxf(.01,1.-.01*squad.enemy_atk)
		if foe.get("is_boss",false): foe["_relic_atk"]=scale
		elif foe.has("attack"): foe.attack*=scale
	if squad.has("enemy_speed") and foe.has("speed"):
		foe["_relic_speed"]=maxf(.01,1.-.01*squad.enemy_speed)
		foe.speed*=foe._relic_speed

func damage(source: Dictionary, tag: String, arts: bool, pierce: bool) -> float:
	if tag=="元素": return 1.+.01*squad.get("element",0.)
	if tag=="真击" or pierce: return 1.+.01*squad.get("pure",0.)
	if arts: return (1.+.01*squad.get("arts",0.))*source.get("_relic_spell",1.)
	return 1.+.01*squad.get("physical",0.)

func haste(op: Dictionary, ingots: int, life: int, clock: float) -> float:
	var bonus: float=op.get("_relic_haste",0)+squad.get("coins_haste",0)*(ingots/5)
	if mini(life,initial if initial>0 else life)==1: bonus+=squad.get("last_haste",0)
	if mini(life,initial)==cap: bonus+=squad.get("full_haste",0)
	if op.get("_relic_trio",0.)>clock: bonus+=squad.get("three_block",0)
	if squad.has("opening_haste") and op.has("_relic_start") and clock<op._relic_start+10.: bonus+=squad.opening_haste
	return bonus*.01


func cast(op: Dictionary, now: float) -> void:
	if squad.has("skill_burst"): op["_relic_burst"]=now+1.
	if squad.has("patience"): op["_withdrawn"]=maxf(now,float(op.get("active_until",0.)))


func contact(board, op: Dictionary) -> void:
	if not squad.has("two_block") and not squad.has("three_block"): return
	var n: int=board.program.engaged(op)
	if n>=2 and squad.has("two_block"): op["_relic_pair"]=board.clock+30.
	if n>=3 and squad.has("three_block"): op["_relic_trio"]=board.clock+30.


# Pinball bodies move through contacts. Two extra block slots catch other
# nearby ground targets for the same half-second window as a body block.
func _intercept(board, op: Dictionary) -> void:
	if op.get("_last_block",0.)>board.clock: return
	op["_last_block"]=board.clock+.50
	var free:=int(squad.last_block)
	var at: Vector2=board.program.position(op)
	for enemy in board.program.within(at,1.1,true):
		if enemy.get("is_boss",false) or board.program.blocked(enemy): continue
		board.program.meet_actor(op,enemy)
		enemy["halt_until"]=maxf(enemy.get("halt_until",0.),board.clock+.50)
		free-=1
		if free<=0: break


func power(board, op: Dictionary) -> float:
	var bonus:=0.
	if mini(board.life,initial)==1 and squad.has("last_atk"): bonus+=150. if crowns>=3 else 50.
	if op.get("_relic_burst",0.)>board.clock: bonus+=squad.skill_burst
	if op.get("_relic_recovery",0.)>board.clock: bonus+=squad.recover_atk
	if op.get("_relic_pair",0.)>board.clock: bonus+=squad.two_block
	if squad.has("duel") and board.program.engaged(op)==1: bonus+=squad.duel
	if squad.has("patience"):
		var since:=float(op.get("_withdrawn",op.get("_relic_start",0.)))
		bonus+=clampf(board.clock-since,0.,squad.patience)
	if squad.has("company"):
		var from: Vector2=board.program.position(op)
		for other in board.program.living():
			if not is_same(op,other) and from.distance_to(board.program.position(other))<=board.program.unit_size*4.:
				bonus+=squad.company
	return 1.+bonus*.01


func defend(board, op: Dictionary, physical: bool, base: float) -> float:
	var extended: bool=squad.has("entrench") and board.clock-float(op.get("_relic_start",0.))>=squad.entrench
	var full:=mini(board.life,initial)==cap
	if not physical: return base+(30. if extended else 0.)+(int(squad.get("full_res",0)) if full else 0)
	var percent:=int(squad.get("full_def",0)) if full else 0
	if op.get("_relic_pair",0.)>board.clock: percent+=int(squad.get("two_block",0))
	return base*(1.+percent*.01)+(roundi(300./DEFENSE_DIVISOR) if extended else 0.)


func prevent(board, op: Dictionary, arts: bool, context: Dictionary) -> bool:
	if not context.has("terrain") and not context.get("unavoidable",false):
		var chance:=int(squad.get("arts_dodge" if arts else "phys_dodge",0))
		if op.get("_relic_trio",0.)>board.clock: chance+=50
		if chance>0 and dice.randf()*100.<chance:
			if board.potential.active: board.potential.event("dodge",op,context.get("foe",{}),{"arts":arts})
			return true
	if op.get("_relic_layers",0)>0:
		op._relic_layers-=1
		return true
	return false


func care(amount: float) -> float:
	return amount*(1.+.01*squad.get("care",0))


func recover(board, op: Dictionary, raw: float) -> void:
	if op.hp<=0.: return
	var amount:=care(raw)
	var room:=maxf(0.,op.hp_max-op.hp)
	op.hp+=minf(amount,room)
	overflow(board,op,amount-room)


func overflow(board, op: Dictionary, excess: float) -> void:
	if not squad.has("overflow") or excess<=0. or surge: return
	surge=true
	var at: Vector2=board.program.position(op)
	for foe in board.program.within(at,1.5):
		board._damage(foe,excess,op,int(op.get("group",0)),board.Operators.ARTS,"术击",at,false)
	surge=false
