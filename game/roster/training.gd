extends RefCounted
## Permanent, identity-scoped growth. The public catalogue remains immutable.
## Temporary IS promotions are applied later, only to a battle copy.
const LEVEL_CAPS := [10,20,30]
const SKILL_CAPS := [3,5,7]
const ELITE_COSTS := [60,180]
const SKILL_COSTS := [16,32,64,100,150,220]
const MAX_RECORDS := 2147483647
const BASE := {"level":1,"elite":0,"skill":1}

static func _int(value: Variant, minimum: int, maximum: int) -> int:
	if value is float and not is_finite(value): return minimum
	return clampi(int(value),minimum,maximum) if value is int or value is float else minimum

static func identity(op: Dictionary) -> String:
	return str(op.get("ownership_id",op.get("id","")))

static func eligible(profile: Dictionary, op: Dictionary) -> bool:
	if identity(op).is_empty() or op.get("special",false): return false
	if op.get("founder",false): return true
	var owned: Variant=profile.get("gacha_owned")
	return owned is Dictionary and _int(owned.get(identity(op)),0,MAX_RECORDS)>0

static func records(profile: Dictionary) -> int:
	return _int(profile.get("drill_records"),0,MAX_RECORDS)

static func earn(profile: Dictionary, points: int) -> int:
	if points<=0: return 0
	var start:=records(profile)
	profile.drill_records=mini(MAX_RECORDS,start+points)
	return profile.drill_records-start

static func report(profile: Dictionary, outcome: Dictionary, kind: String) -> int:
	if not outcome.get("win",false) or outcome.get("practice",false) or outcome.get("drill",false): return 0
	return earn(profile,{"normal":35,"urgent":60,"end":90}.get(kind,0))

static func progress(profile: Dictionary, op: Dictionary) -> Dictionary:
	var table: Variant=profile.get("training")
	if not table is Dictionary or not eligible(profile,op): return BASE.duplicate()
	var item: Variant=table.get(identity(op))
	if not item is Dictionary: return BASE.duplicate()
	var elite:=_int(item.get("elite"),0,2)
	var level:=_int(item.get("level"),maxi(1,10*elite),LEVEL_CAPS[elite])
	return {"level":level,"elite":elite,"skill":_int(item.get("skill"),1,SKILL_CAPS[elite])}

static func next_price(level: int) -> int:
	return 6+2*(level-1)+maxi(0,level-10)*2

# Every upgrade, including "to cap", is priced again at commit time. A stale
# order cannot spend beyond a level boundary or consume a second promotion.
static func quote(profile: Dictionary, op: Dictionary, track: String, amount:=1) -> Dictionary:
	var start:=progress(profile,op)
	var after:=start.duplicate()
	var cost:=0
	if amount>0 and eligible(profile,op):
		match track:
			"level":
				var goal:=mini(int(start.level)+mini(amount,10),LEVEL_CAPS[start.elite])
				for current in range(start.level,goal):
					cost+=next_price(current)
					after.level+=1
			"elite":
				if start.elite<2 and start.level==LEVEL_CAPS[start.elite]:
					cost=ELITE_COSTS[start.elite]
					after.elite+=1
			"skill":
				if start.skill<SKILL_CAPS[start.elite]:
					cost=SKILL_COSTS[start.skill-1]
					after.skill+=1
	return {"cost":cost,"start":start,"after":after,"ok":cost>0 and records(profile)>=cost}

static func purchase(profile: Dictionary, op: Dictionary, track: String, steps: int, quoted: Dictionary) -> bool:
	var current:=quote(profile,op,track,steps)
	if not current.ok or current!=quoted: return false
	if not profile.get("training") is Dictionary: profile.training={}
	profile.training[identity(op)]=current.after
	profile.drill_records=records(profile)-current.cost
	return true

static func stats(op: Dictionary, state: Dictionary) -> Dictionary:
	var level:=int(state.level)-1
	var elite:=int(state.elite)
	var skill:=int(state.skill)-1
	return {"hp":roundi(float(op.hp)*(1.+level*.014+elite*.11)),
		"atk":roundi(float(op.atk)*(1.+level*.011+elite*.09)),
		"def":roundi(float(op.def)*(1.+level*.012+elite*.12)),
		"res":mini(90,int(op.res)+elite*3),
		"gain":skill*5,"burst":skill*6}

static func apply(profile: Dictionary, op: Dictionary) -> Dictionary:
	var row:=op.duplicate()
	if row.has("_training") or not op.has("hp") or not op.has("atk"): return row
	var state:=progress(profile,op)
	if state==BASE: return row
	var scaled:=stats(row,state)
	for attr in ["hp","atk","def","res"]: row[attr]=scaled[attr]
	row["_training"]=state
	row["_drill_sp"]=1.+scaled.gain*.01
	row["_drill_output"]=1.+scaled.burst*.01
	return row

# The side battle uses the source attack interval (a contact-only attack
# has a zero minimum interval on the pinball table). Rescale the clock,
# keep the distinction between different operators and damage types.
static func patrol_stats(op: Dictionary, state: Dictionary, rank: int) -> Dictionary:
	var base:=stats(op,state)
	var level:=int(state.level)-1
	var elite:=int(state.elite)
	var potential:=clampi(rank-1,0,3)
	var speed: float=op.get("patrol_interval",op.get("interval",1.))
	if speed<=0.: speed=1.1
	var pace: float=(.47+speed*.39)/(1.+level*.006+elite*.07+potential*.025)
	var power:=roundi((base.atk+3.)*(1.+level*.011+elite*.16+potential*.04))
	var life:=roundi((base.hp+62.)*(1.+.09*elite+potential*.045))
	var cycle: float=clampf(6.+float(op.get("sp_cost",18))*.12,6.,11.)/(1.+base.gain*.01)
	var factor: float=1.72*(1.+base.burst*.01)
	var dps: float=float(power)/pace+float(power)*factor/cycle
	return {"life":life,"power":power,"armor":base.def,"res":base.res,"pace":pace,
		"burst":factor,"cycle":cycle,"level":state.level,"elite":elite,"skill":state.skill,
		"arts":op.get("class","") in ["术师","辅助","医疗"] or op.get("attack_module","") in ["arts","slow_cast","arts_cast"],
		"rating":roundi(dps*9.+life*.54+base.def*4.+base.res*1.4)}
