extends RefCounted
const Factions := preload("res://battle/potential/factions.gd")
## A handler belongs to one combatant. No combat clock, trigger or stack
## is stored on the source roster or account. The actor, enemy, patient
## and device in each event have distinct identities.
var b
var p
var m: Dictionary
var rank := 1
var index := -1
var tier := 0
var clause := 0
var watched := {}
var local := {}
var war := {}
var shots := {}
var per_cast := {}
var casts := 0
var arrivals := 0
var active_end := -1.
var last_hurt := -999.
var last_physical := -999.
var last_strike := -999.
var last_enemy := -1
var last_patient := -1
var a: Dictionary
var u: Dictionary
var f: Dictionary
var o: Dictionary
var x: Dictionary
var now := 0.
var dt := 0.
var raw := 0.
var tag := ""
var arts := false
var direct := false
var contact := false
var killed := false
var skill := false
var high := false
var same := false
var cell := 60.
var at := Vector2.ZERO
var origin := Vector2.ZERO
var face := Vector2.UP
var event := ""
var serial := -1
var alive := false
var shot_count := 0
var hit_count := 0
var last_flash := -99.
var coverage := {}
var recording := false
var evidence := false
var proof := {}
var old_state := 0
var priorities := {}


func init(board, member: Dictionary, number: int) -> void:
	b = board
	p = board.program
	m = member
	rank = clampi(member.get("rank",1),1,4)
	index = number
	serial = m._serial
	cell = p.unit_size


func entering() -> void:
	alive = true
	last_hurt = b.clock
	last_strike = b.clock
	last_physical = b.clock
	last_enemy = -1
	last_patient = -1
	active_end = -1.
	arrivals += 1
	casts = 0
	hit_count = 0
	shot_count = 0
	local.clear()
	shots.clear()
	per_cast.clear()
	priorities.clear()


func enter_event(key: String, caster: Dictionary, target: Dictionary, pt: Dictionary, obj: Dictionary, box: Dictionary) -> void:
	event = key
	a = caster
	u = pt
	f = target
	o = obj
	x = box
	now = b.clock
	same = is_same(m,a)
	dt = float(x.get("dt",0.))
	raw = float(x.get("val",0.))
	tag = str(x.get("kind",""))
	arts = bool(x.get("arts",false))
	direct = bool(x.get("direct",key=="heal"))
	contact = bool(x.get("contact",key in ["touch","body"] or tag in ["直击","强力击"]))
	killed = bool(x.get("killed",false))
	skill = m.get("field_active",false) or m.get("active_until",0.)>now or key in ["cast","finish"] and same
	if skill and same and m.get("live",{}).has("field") and (key in ["aim","shot","volley"] or box.get("basic",false)):
		skill = false
	high = m.has("post_id")
	origin = p.position(m)
	face = p.axis(m)
	at = f.get("at",x.get("at",o.get("at",origin)))
	if same:
		if key=="cast":
			per_cast.clear()
			casts += 1
			active_end = maxf(now,m.get("active_until",now))
		if key=="shot":
			shots.clear()
			shot_count += 1
		if key=="hit": hit_count += 1
	run(key)
	if same:
		match key:
			"hurt":
				last_hurt = now
				if not arts: last_physical = now
			"hit":
				last_strike = now
				last_enemy = int(f.get("id",-1))
			"heal": last_patient = int(u.get("_serial",-1))
			"finish": active_end = -1.
	a = {}
	u = {}
	f = {}
	o = {}
	x = {}


func run(_key: String) -> void:
	pass


## Only the isolated test harness requests state comparisons. No snapshots,
## expression parsing, fixture code or test data run during normal play.
func state_digest() -> int:
	return hash([m,a,u,f,x,o,local,war,per_cast,shots,b.roster,b.foes,b.teams,b.recovering,b.hits_log.size(),b.dp,b.fever.remaining,b.fever.points,
		p.devices,p.tasks,p.reserve_bonus,b.command_saved,b.potential.jobs,b.potential.shields,b.potential.bonuses,b.potential.successors,b.potential.volleys,b.potential.vanguards,b.potential.echoes])


func fired(quiet := false) -> void:
	if evidence and old_state!=state_digest(): proof[clause] = int(proof.get(clause,0))+1
	if recording: coverage[clause] = int(coverage.get(clause,0))+1
	if not alive or quiet or event=="aura" or now-last_flash<.65 or m.get("hp",0.)<=0.: return
	last_flash = now
	b.potential.feedback(m,tier,origin)


func key_of(id: Variant) -> String:
	if id is Dictionary: return ("a"+str(id._serial)) if id.has("_serial") else "e"+str(id.get("id",-1))
	return str(id)


func name_key(suffix: Variant = "") -> String:
	return str(tier)+"/"+key_of(suffix)


func once(suffix: Variant = "") -> bool:
	var k := name_key(suffix)
	if local.has(k): return false
	local[k] = true
	return true


func battle(suffix: Variant = "") -> bool:
	var k := name_key(suffix)
	if war.has(k): return false
	war[k] = true
	return true


func single(suffix: Variant = "") -> bool:
	var k := name_key(suffix)
	if per_cast.has(k): return false
	per_cast[k] = true
	return true


func round_once(suffix: Variant = "") -> bool:
	var k := name_key(suffix)
	if shots.has(k): return false
	shots[k] = true
	return true


func delay(t: float, suffix: Variant = "") -> bool:
	var k := "cd"+name_key(suffix)
	if now+.00001<float(local.get(k,-1.)): return false
	local[k] = now+t
	return true


func period(t: float, suffix: Variant = "") -> bool:
	var k := "pulse"+name_key(suffix)
	var next := float(local.get(k,m.get("since",0.)+t))
	if next>now+.00001: return false
	local[k] = maxf(next+t,now+.001)
	return true


func over(t: float, condition: bool, suffix: Variant = "") -> bool:
	var k := "acc"+name_key(suffix)
	var seconds := float(local.get(k,0.))+dt if condition else 0.
	local[k] = seconds
	if seconds+.00001<t: return false
	local[k] = 0.
	return true


func every(n: int, suffix: Variant = "") -> bool:
	var k := "@"+name_key(suffix)
	var value := int(local.get(k,0))+1
	local[k] = value%n
	return value>=n


func inc(k: String, limit := 99999, count := 1) -> int:
	local[k] = clampi(int(local.get(k,0))+count,0,limit)
	return local[k]


func val(k: String) -> int:
	return int(local.get(k,0))


func take(k: String, count := 1) -> bool:
	if val(k)<count: return false
	local[k] = val(k)-count
	return true


func put(k: String, count := 1) -> void:
	local[k] = count


func keep(k: String, value: Variant) -> void:
	local[k] = value


func getv(k: String, fallback: Variant = 0):
	return local.get(k,fallback)


func flag(k: String, seconds := 99999., extra: Variant = true) -> void:
	local["."+k] = now+seconds
	local["!"+k] = extra


func has(k: String) -> bool:
	return float(local.get("."+k,-1.))>now


func use(k: String) -> bool:
	if not has(k): return false
	local.erase("."+k)
	return true


func mark(v: Dictionary, k := "mark", seconds := 99999.) -> void:
	if v.is_empty(): return
	flag(k+":"+key_of(v),seconds,v.get("generation",-1))
	local["last:"+k] = int(v.get("_serial",v.get("id",-1)))


func marked(v: Dictionary, k := "mark") -> bool:
	var label := k+":"+key_of(v)
	return not v.is_empty() and has(label) and local.get("!"+label,-1)==v.get("generation",-1)


func eat(v: Dictionary, k := "mark") -> bool:
	return marked(v,k) and use(k+":"+key_of(v))


func unique(v: Dictionary, k := "mark", seconds := 99999.) -> void:
	if v.is_empty(): return
	var old := int(local.get("last:"+k,-1))
	if old>=0: use(k+":"+("a" if v.has("_serial") else "e")+str(old))
	mark(v,k,seconds)


func roll(percent: float) -> bool:
	return p.roll(percent)


func nfoe() -> int:
	return int(f.get("id",-1))


func grounded() -> bool:
	return not f.is_empty() and not p.flying(f)


func physical() -> bool:
	return not arts and tag not in ["元素","真击","流失"]


func normal() -> bool:
	return not skill or tag in ["直击","速射","术击"] and bool(x.get("basic",false))


func modval(key: String, fallback := 0.) -> float:
	return float(m.get(key,fallback))


func injured(v: Dictionary) -> bool:
	return not v.is_empty() and v.hp>0. and v.hp<v.hp_max-.001


func hp(v: Dictionary = {}) -> float:
	return p.ratio(m if v.is_empty() else v)


func group(v: Dictionary) -> int:
	var squad: Dictionary = p.team(v)
	if not squad.is_empty() and not squad.highland: return squad.id
	if v.has("post_id"): return b._link_id(v)
	var distance := INF
	var which := -1
	for entry: Dictionary in b.teams:
		if entry.highland or entry.members.is_empty(): continue
		var ds: float = entry.at.distance_squared_to(p.position(v))
		if ds<distance:
			distance = ds
			which = entry.id
	return which


func linked(v: Dictionary) -> bool:
	return not v.is_empty() and (is_same(v,m) or group(v)==group(m) and group(m)>=0)


func role(v: Dictionary, job: String) -> bool:
	return v.get("class","")==job or v.get("branch","")==job or v.get("name","")==job


func pos(v: Dictionary) -> Vector2:
	if v.has("_serial"): return p.position(v)
	return v.get("at",origin)


func range_to(v: Dictionary, other: Dictionary = {}) -> float:
	if v.is_empty(): return INF
	return pos(v).distance_to(origin if other.is_empty() else pos(other))/cell


func near(v: Dictionary, distance: float, other: Dictionary = {}) -> bool:
	return range_to(v,other)<=distance+.0001


func condition(v: Dictionary, k: String) -> bool:
	if v.is_empty(): return false
	if k in ["halt","stun","guard","down","mist","sunder","ice"]: return v.get(k+"_until",0.)>now
	if k=="hurt": return injured(v)
	if k=="flying": return p.flying(v)
	if k=="elite": return p.heavy(v) or v.get("elite",false)
	if k=="boss": return p.boss(v)
	if k=="hidden": return v.get("hidden",false) or p.status(v,"hidden")
	if k=="ranged": return p.shooter(v)
	if k=="ground": return not p.flying(v)
	if k=="active": return v.get("active_until",0.)>now
	if k=="blocked": return p.blocked(v)
	if k=="engaged": return p.engaged(v)>0
	if k=="shield": return v.get("shield",0.)+v.get("aegis",0.)>0.
	return p.status(v,k)


func valid(v: Dictionary) -> bool:
	return p.present(v) if v.has("_serial") else p.real_foe(v)


func view(v: Dictionary, active_view := false, owner: Dictionary = {}) -> bool:
	if v.is_empty(): return false
	var person := m if owner.is_empty() else owner
	var d: Dictionary = person.get("template",{}) if active_view else person.get("kit",{})
	if not person.has("kit") and not v.has("_serial"):
		return b.Operators._contains(b,person,pos(person),p.axis(person),v,active_view)
	if active_view and not person.has("kit"): d = {"_skill":true}
	return p.line_of(person,pos(person),p.axis(person),pos(v),d,v.get("radius",0.) if p.boss(v) else 0.)


func count_hits() -> int:
	return int(x.get("n",1))


func strong() -> bool:
	return skill or tag in ["双发","强力击","强力法术"] or x.get("boosted",false)


func pet_trial() -> bool:
	return not o.is_empty() and o.get("kind","")=="pet"
