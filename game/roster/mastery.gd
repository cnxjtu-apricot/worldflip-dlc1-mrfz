extends RefCounted
## An identity owns its training; a form owns the three meanings of that rank.
const Training := preload("res://roster/training.gd")
const SUPPORT := [1,3,6]
const PUBLIC := [3,8,15]


static func identity(op: Dictionary) -> String:
	return str(op.get("ownership_id",op.get("id","")))


static func wins(profile: Dictionary, op: Dictionary) -> int:
	var records = profile.get("field_service",{})
	if not records is Dictionary: return 0
	var count = records.get(identity(op),0)
	return clampi(int(count),0,15) if count is float or count is int else 0


static func levels(op: Dictionary) -> Array:
	return SUPPORT if op.get("founder",false) or op.get("special",false) else PUBLIC


static func progress(profile: Dictionary, op: Dictionary, quantity := -1) -> Dictionary:
	var qty := quantity
	var key := identity(op)
	if op.get("founder",false) or op.get("special",false): qty = 1
	if qty<0:
		var owned = profile.get("gacha_owned",{})
		var count = owned.get(key,0) if owned is Dictionary else 0
		qty = maxi(0,int(count)) if count is float or count is int else 0
	var tally := wins(profile,op)
	var rank := mini(4,qty)
	var goal := 0
	for milestone: int in levels(op):
		if rank>=4: break
		if tally>=milestone:
			if qty>0: rank += 1
		elif qty>0:
			goal = milestone
			break
	return {"rank":rank,"copies":qty,"wins":tally,"next":goal}


static func credited(profile: Dictionary, result: Dictionary, roster: Array, allowed: Array) -> Array:
	var gained := []
	if not result.get("win",false) or result.get("practice",false) or result.get("drill",false): return gained
	if not profile.get("field_service",{}) is Dictionary: profile["field_service"] = {}
	var service: Dictionary = profile.get_or_add("field_service",{})
	var seen := {}
	for id in result.get("deployed",[]):
		if id not in allowed: continue
		var pos := roster.find_custom(func(r): return r.id==id)
		if pos<0: continue
		var op: Dictionary = roster[pos]
		var key := identity(op)
		if seen.has(key): continue
		seen[key] = true
		var before := progress(profile,op)
		if before.rank==0 or before.rank>=4: continue
		service[key] = mini(before.wins+1,15)
		var after := progress(profile,op)
		if after.rank<=before.rank: continue
		var upgrade: Dictionary = op.duplicates[int(after.rank)-2]
		gained.append({"id":id,"name":op.get("short_name",op.name),"title":upgrade.title,"rank":after.rank})
	return gained


static func equipped(profile: Dictionary, op: Dictionary, full := false) -> Dictionary:
	var row := Training.apply(profile,op)
	row["rank"] = 4 if full else maxi(1,int(progress(profile,op).rank))
	return row
