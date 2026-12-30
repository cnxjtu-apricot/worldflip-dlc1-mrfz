extends RefCounted
## Patrol counts cleared bosses separately from the zero-based current map.
## Existing saves record the highest map reached, so its zero-based index is
## exactly the number of preceding bosses the player has already cleared.
const LIMIT:=400
const SECOND_SUPPORT:=40
const BASE_RATE:=200
const PER_CLEAR:=2
const SECONDS:=13.

# Station number, ordinary boss HP. A new player gets a short opening stretch.
# Successive upgrades and more frequent reinforcements carry later bands.
# The final thirty maps are deliberately steep, and remain playable.
const BANDS: Array[Vector2i]=[
	Vector2i(1,412), Vector2i(10,552), Vector2i(19,687),
	Vector2i(25,950), Vector2i(30,1530), Vector2i(40,1610),
	Vector2i(80,1900), Vector2i(120,2470), Vector2i(160,3190),
	Vector2i(200,4100), Vector2i(250,5330), Vector2i(300,6980),
	Vector2i(340,8330), Vector2i(360,9120), Vector2i(368,9650), Vector2i(369,10540),
	Vector2i(370,14600), Vector2i(380,17400), Vector2i(390,20200),
	Vector2i(400,24700)
]

static func value(v: Variant) -> int:
	return clampi(int(v),0,LIMIT) if v is int or (v is float and is_finite(v)) else 0

static func highest(account: Dictionary) -> int:
	var ledger: Variant=account.get("patrol_rewards")
	if not ledger is Dictionary: return 0
	if ledger.has("cleared"): return value(ledger.cleared)
	return maxi(value(ledger.get("sector")),value(ledger.get("best")))

static func rate(account: Dictionary) -> int:
	return BASE_RATE+PER_CLEAR*highest(account)

static func boss_health(stage: int) -> int:
	var n:=clampi(stage,1,LIMIT)
	for i in range(1,BANDS.size()):
		var end:=BANDS[i]
		if n>end.x: continue
		var start:=BANDS[i-1]
		var hp:=lerpf(start.y,end.y,float(n-start.x)/float(end.x-start.x))
		var test:=1.
		if n%100==0: test=1.10
		elif n%50==0: test=1.09
		elif n%25==0: test=1.08
		elif n%10==0: test=1.05
		elif n%5==0: test=1.025
		return roundi(hp*test)
	return BANDS.back().y

static func enemy(stage: int) -> Dictionary:
	var n:=clampi(stage,1,LIMIT)-1
	var opening:=mini(70,n)
	var late:=maxi(0,n-70)
	return {"hp":boss_health(n+1),
		"pack":1.+opening*.004+late*.0033,
		"strike":1.+opening*.013+late*.005,
		"armor":4+mini(13,n/27),
		"res":8+mini(22,n/17),
		"light_armor":mini(6,n/56),
		"pursuit":23+mini(39,n/9)}
