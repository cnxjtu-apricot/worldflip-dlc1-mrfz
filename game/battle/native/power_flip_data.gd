extends RefCounted
## Native timing markers sampled at the project's 60 Hz presentation timebase.
## The legacy rules retain their migration budgets.
const LEVEL_NAMES = ["", "one", "two", "three"]
const SWORD_FRAMES = [0,70,90,110]
const SWORD_HITS = [0,3,4,5]
const SWORD_HIT_DAMAGE = [0.0,3.25,4.75,6.3]
const BEAM_FRAMES = [0,20,25,35]
const BEAM_MAIN_HITS = [0,3,4,4]
const BEAM_MAIN_HIT_DAMAGE = [0.0,5.5/3.0,2.5,3.75]
const FIST_FINISH = [0,18,20,24]
const FIST_BLOWS = [0,3,4,6]
const FIST_BUDGET = [0.0,3.0,5.0,8.0]
const FIST_BLOW_DAMAGE = [0.0,1.0,1.5,10.0/6.0]
const FIST_FINISH_DAMAGE = [0.0,4.5,10.0,17.0]
const FIST_FINISH_RADIUS = [0.0,85.0,95.0,110.0]
const FIST_BLOW_RADIUS = 10.0
const FIST_RECOIL_SPEED = 840.0
const SPECIAL_BUDGET = [0.0,2.0,4.0,7.0]
const SPECIAL_BLAST_DAMAGE = [0.0,1.0,5.0/3.0,4.0]
const SPECIAL_FINISH_DAMAGE = [0.0,4.0,6.0,9.0]
const SUPPORT_ATTACK = [0.0,0.3,0.4,0.5]
const SUPPORT_DURATION = [0.0,2.5,3.0,4.0]
const SUPPORT_MOVEMENT = [0.0,1.0,1.5,2.5]
const RANGE_SCALE = 1.5

static func duration(kind: String, level: int) -> float:
	return float(SWORD_FRAMES[level] if kind == "sword" else BEAM_FRAMES[level])/60.0

static func sword_radius(level: int) -> float:
	return (45.0+20.0*level)*RANGE_SCALE

static func shape_scale(effect: Dictionary) -> float:
	return float(effect.get("shape_scale",1.0))

static func sword_reach(effect: Dictionary) -> float:
	return sword_radius(int(effect.level))*float(effect.get("buff_pf",{}).get("sword_radius",1.0))*shape_scale(effect)

static func beam_reach(effect: Dictionary) -> float:
	return 1000.0*RANGE_SCALE*shape_scale(effect)

static func support_covers(effect: Dictionary, target: Vector2, target_radius: float) -> bool:
	var factor := shape_scale(effect)
	return int(effect.level)==3 and (factor>=1.0 or target.distance_to(effect.pos)<=720.0*factor+target_radius)

static func rays(level: int, direction: Vector2) -> Array:
	var result: Array = [{"direction":direction,"width":18.0+12.0*level,"weight":1.0,
		"hits":BEAM_MAIN_HITS[level],"damage":BEAM_MAIN_HIT_DAMAGE[level],
		"branch":"one" if level == 1 else ("two_medium" if level == 2 else "three_large")}]
	if level >= 2:
		for sign in [-1,1]:
			result.append({"direction":direction.rotated(sign*PI/12.0),"width":22.0 if level == 2 else 30.0,"weight":0.35,
				"hits":2 if level == 2 else 3,"damage":0.75 if level == 2 else 4.0/3.0,
				"branch":"two_small" if level == 2 else "three_medium"})
	if level == 3:
		for sign in [-1,1]:
			result.append({"direction":direction.rotated(sign*PI/6.0),"width":18.0,"weight":0.2,
				"hits":2,"damage":0.75,"branch":"three_small"})
	for ray in result: ray.width *= RANGE_SCALE
	return result

static func fist_schedule(level: int) -> Array:
	var result: Array = []
	for i in FIST_BLOWS[level]: result.append(i*2.0/60.0)
	result.append(FIST_FINISH[level]/60.0)
	return result

static func fist_base_damage(level: int, modern: bool) -> float:
	if not modern: return FIST_BUDGET[level]
	return FIST_BLOW_DAMAGE[level]*FIST_BLOWS[level]+FIST_FINISH_DAMAGE[level]

static func special_radius(level: int) -> float:
	return [0.0,65.0,90.0,120.0][level]

static func special_schedule(level: int) -> Array:
	return [0.0,0.12,0.3] if level == 1 else [0.0,0.10,0.20,0.4]

static func special_weight(level: int, tick: int, modern: bool) -> float:
	var count = 2 if level == 1 else 3
	if modern: return SPECIAL_FINISH_DAMAGE[level] if tick == count else SPECIAL_BLAST_DAMAGE[level]
	var small = [0.0,1.0,1.7,4.0][level]
	var final = [0.0,4.0,6.0,8.0][level]
	return SPECIAL_BUDGET[level]*(final if tick == count else small)/(small*count+final)

static func base_damage(kind: String, level: int, modern: bool) -> float:
	match kind:
		"fist": return fist_base_damage(level,modern)
		"support": return 4.0 if level == 3 else 0.0
		"special":
			if not modern: return SPECIAL_BUDGET[level]
			return SPECIAL_BLAST_DAMAGE[level]*(2 if level == 1 else 3)+SPECIAL_FINISH_DAMAGE[level]
		"sword":
			if modern: return SWORD_HIT_DAMAGE[level]*SWORD_HITS[level]
		"beam":
			if modern: return BEAM_MAIN_HIT_DAMAGE[level]*BEAM_MAIN_HITS[level]
	return [0.0,2.0,4.0,7.0][level]
