extends "res://battle/potential/context.gd"
## Target queries always resolve to live instances on the current board.
func prior(k := "mark") -> Dictionary:
	var found: Dictionary = p.enemy(int(local.get("last:"+k,-1)))
	return found if marked(found,k) else {}


func ward(k := "mark") -> Dictionary:
	var found: Dictionary = p.actor(int(local.get("last:"+k,-1)))
	return found if p.present(found) and marked(found,k) else {}


func select(list: Array, mode := "first", ref := Vector2.INF) -> Dictionary:
	if list.is_empty(): return {}
	if mode=="random": return p.pick(list)
	if mode=="first": return list[0]
	var center := origin if ref==Vector2.INF else ref
	var best := INF
	var answer := {}
	for v: Dictionary in list:
		var score := pos(v).distance_squared_to(center)
		match mode:
			"far": score = -score
			"low": score = hp(v)
			"high": score = -hp(v)
			"wounded": score = v.hp-v.hp_max
			"most": score = -v.hp
			"least": score = v.hp
			"small": score = v.hp_max
			"tank": score = -v.hp_max
			"atk": score = -float(v.get("atk",v.get("attack",0.)))
			"def": score = -float(v.get("def",v.get("armor",0.)))
			"res": score = -float(v.get("res",0.))
			"sp": score = float(v.get("charge",1.))
			"full": score = -float(v.get("charge",1.))
			"heavy": score = -float(p.weight(v))
			"light": score = float(p.weight(v))
			"latest": score = -float(v.get("order",0))
			"oldest": score = float(v.get("order",0))
			"exit": score = b._threat_distance(v)
			"rear": score = (pos(v)-center).dot(face)
			"front": score = -(pos(v)-center).dot(face)
		if not is_finite(score): score = pos(v).distance_squared_to(center)
		if score>=best: continue
		best = score
		answer = v
	return answer


func around(center: Dictionary, radius: float, filter := "", omit: Dictionary = {}) -> Array:
	var list := []
	var start := pos(center)
	for v: Dictionary in b.foes:
		if not p.real_foe(v) or is_same(v,omit) or start.distance_to(pos(v))>radius*cell+.001: continue
		if filter!="" and not matches(v,filter): continue
		list.append(v)
	return list


func matches(v: Dictionary, filter: String) -> bool:
	for token in filter.split(" ",false):
		var negate := token.begins_with("!")
		var code := token.trim_prefix("!")
		var passable := false
		match code:
			"team": passable = linked(v)
			"other": passable = not is_same(v,m)
			"range": passable = view(v,skill)
			"base": passable = view(v)
			"heal": passable = can_heal(v) and injured(v)
			"charge": passable = p.ready_for_sp(v)
			"post": passable = v.has("post_id")
			"lead": passable = not p.team(v).is_empty() and is_same(p.team(v).members[0],v)
			"melee": passable = v.get("attack_module","")=="contact"
			"back": passable = (pos(v)-origin).dot(face)<0.
			"front": passable = (pos(v)-origin).dot(face)>=0.
			"abyss": passable = v.get("name","") in p.HUNTERS
			"mujica": passable = v.get("name","") in p.MUJICA
			"laterano": passable = Factions.matches(v,"laterano")
			"horse": passable = Factions.matches(v,"kazimierz") or v.get("name","") in p.HORSES
			"school": passable = v.get("name","") in p.STUDENTS
			"minos": passable = v.get("name","") in p.MINOS
			_:
				if code.begins_with("@"): passable = marked(v,code.trim_prefix("@"))
				else: passable = role(v,code) or condition(v,code) or Factions.matches(v,code)
		if negate==passable: return false
	return true


func can_heal(v: Dictionary) -> bool:
	return p.present(v) and p.can_receive(v)


func party(filter := "", radius := 999., center: Dictionary = {}, omit: Dictionary = {}) -> Array:
	var list := []
	for v: Dictionary in p.living():
		if is_same(v,omit) or radius<900. and not near(v,radius,center): continue
		if filter!="" and not matches(v,filter): continue
		list.append(v)
	return list


func ally(filter := "other", mode := "near", radius := 999., center: Dictionary = {}, omit: Dictionary = {}) -> Dictionary:
	return select(party(filter,radius,center,omit),mode,pos(center))


func patient(radius := 999., center: Dictionary = {}, omit: Dictionary = {}, filter := "") -> Dictionary:
	return ally("heal "+filter,"low",radius,center,omit)


func partner(filter := "", mode := "near") -> Dictionary:
	return ally("team other "+filter,mode)


func lack(filter := "", center: Dictionary = {}, radius := 999.) -> Dictionary:
	return ally("charge other "+filter,"sp",radius,center)


func foes(filter := "range", omit: Dictionary = {}) -> Array:
	var list := []
	for v: Dictionary in b.foes:
		if not p.real_foe(v) or is_same(v,omit): continue
		if filter!="" and not matches(v,filter): continue
		list.append(v)
	return list


func target(filter := "range", mode := "near", omit: Dictionary = {}) -> Dictionary:
	return select(foes(filter,omit),mode)


func close_to(center: Dictionary, radius := 1., filter := "", mode := "near") -> Dictionary:
	return select(around(center,radius,filter,center),mode,pos(center))


func ahead(length: float, width := 1., offset: Dictionary = {}, filter := "", mode := "near") -> Dictionary:
	var line := []
	for v: Dictionary in foes(filter,offset):
		var dif := (pos(v)-pos(offset))/cell
		var along := dif.dot(face)
		if along>=-.01 and along<=length+.01 and absf(dif.cross(face))<=width*.5+.01: line.append(v)
	return select(line,mode,pos(offset))


func alone(v: Dictionary, radius := 1.) -> bool:
	return not v.is_empty() and close_to(v,radius).is_empty()


func pet(kind := "pet", mode := "near") -> Dictionary:
	return select(p.owned(m,kind),mode)


func pets(kind := "pet") -> Array:
	return p.owned(m,kind)


func team() -> Dictionary:
	return p.team(m)


func teammate() -> bool:
	return not same and linked(a)


func injured_allies() -> Array:
	return party("heal range")


func injured_other() -> Dictionary:
	return ally("heal range other","low")


func line_hits() -> Array:
	return x.get("victims",[])


func far_hit() -> Dictionary:
	return select(line_hits(),"far")


func has_target(v: Dictionary) -> bool:
	return not v.is_empty() and valid(v)


func distance(v: Dictionary, other: Dictionary = {}) -> float:
	return range_to(v,other)
