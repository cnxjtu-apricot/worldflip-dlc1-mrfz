extends RefCounted
## Generates a receipt without changing the caller's save or playing any animation.

const PRICE_PER_DRAW := 100
const DEFAULT_CREDITS := 1500
const DEFAULT_SEED := 116503
# The lower band contains every eligible 1–4 star identity exactly once.
const LOW := 88
const FIVE := 6
const SIX := 6
const SOFT_AFTER := 50
const BOOST := 2
const GUARANTEE := SOFT_AFTER + (100-SIX)/BOOST
const FIRST_TEN := 10
const STANDARD := "常设"
const CLASSES := ["先锋","近卫","重装","狙击","术师","医疗","辅助","特种"]
const PRICES := [2,3,4,6,10,16]
const Training := preload("res://roster/mastery.gd")


static func number(value: Variant, limit:=99999999) -> int:
	if value is int or value is float: return clampi(int(value),0,limit)
	return 0


static func pity(profile: Dictionary) -> int:
	return number(profile.get("gacha_pity",0),GUARANTEE-1)


static func six_rate(misses: int) -> int:
	return mini(100,SIX+maxi(0,misses-SOFT_AFTER+1)*BOOST)


static func pool_key(channel: String) -> String:
	return STANDARD if channel.is_empty() else channel


# 0–9 count misses in the initial ten. 10 means this channel's one-time
# guarantee was satisfied, including when its very first draw was a 5 or 6.
static func first_ten(profile: Dictionary) -> Dictionary:
	var saved: Variant = profile.get("gacha_first_ten")
	var progress := {}
	if saved is Dictionary:
		for key in saved:
			if key == STANDARD or key in CLASSES:
				progress[key] = number(saved[key],FIRST_TEN)
	return progress


static func opening(profile: Dictionary, channel: String) -> int:
	return first_ten(profile).get(pool_key(channel),0)


# Exact integer weights. An opening guarantee converts only the low band
# to five stars. The six-star roll retains its full shared pity chance.
static func weights(misses: int, opening_due: bool) -> Dictionary:
	var six := six_rate(misses)
	var rest := 100-six
	return {4:0 if opening_due else LOW*rest,
		5:(LOW+FIVE if opening_due else FIVE)*rest,6:six*(LOW+FIVE)}


# For an older wallet the current holdings are its last trustworthy ledger.
# Only materialize the balance when the player next completes a transaction.
static func vouchers(profile: Dictionary, roster: Array) -> int:
	if profile.has("gacha_vouchers"): return number(profile.gacha_vouchers)
	var owned: Variant=profile.get("gacha_owned",{})
	var retro:=0
	if not owned is Dictionary: return 0
	for row: Dictionary in roster:
		if not can_recruit(row): continue
		var n:=number(owned.get(row.id,0))
		if n>0: retro+=n*2-1
	return mini(retro,99999999)


static func buckets_for(roster: Array, channel: String) -> Dictionary:
	var full: Dictionary={4:[],5:[],6:[]}
	var special: Dictionary={4:[],5:[],6:[]}
	for row in roster:
		if not can_recruit(row): continue
		var tier:=maxi(4,int(row.rarity))
		full[tier].append(row)
		if not channel.is_empty() and row.get("class","")==channel: special[tier].append(row)
	if not channel.is_empty():
		for tier in special:
			if not special[tier].is_empty(): full[tier]=special[tier]
	return full


static func _collect(owned: Dictionary, profile: Dictionary, row: Dictionary) -> Dictionary:
	var card:=row.duplicate(true)
	var id:=str(card.get("ownership_id",card.id))
	var copies:=number(owned.get(id,0))
	owned[id]=copies+1
	var old_rank:=Training.progress(profile,card,copies)
	var next_rank:=Training.progress(profile,card,copies+1)
	if next_rank.rank>old_rank.rank and next_rank.rank>1 and card.get("duplicates",[]).size()>=next_rank.rank-1:
		card["unlock"]=card.duplicates[next_rank.rank-2]
	card["new"]=copies==0
	card["copies"]=copies+1
	return card


static func exchange(roster: Array,profile: Dictionary,id: String) -> Dictionary:
	var index:=roster.find_custom(func(row):return can_recruit(row) and row.id==id)
	if index<0: return {"ok":false,"reason":"干员不在常设名录"}
	var choice: Dictionary=roster[index]
	var price:=int(PRICES[int(choice.rarity)-1])
	if Training.progress(profile,choice).rank>=4: return {"ok":false,"reason":"潜能已满"}
	var balance:=vouchers(profile,roster)
	if price>balance: return {"ok":false,"reason":"联络券不足"}
	var owned: Dictionary=profile.gacha_owned.duplicate(true) if profile.get("gacha_owned") is Dictionary else {}
	var card:=_collect(owned,profile,choice)
	return {"ok":true,"owned":owned,"price":price,"vouchers":balance-price,"card":card}



static func can_recruit(row: Variant) -> bool:
	if not row is Dictionary or row.get("founder",row.get("trial_operator",false)):
		return false
	if row.get("special",false) or row.get("ownership_id",row.get("id",""))!=row.get("id",""): return false
	return not str(row.get("id", "")).is_empty() and int(row.get("rarity", 0)) in [1,2,3,4,5,6]


static func draw(roster: Array, profile: Dictionary, count: int, channel: String="") -> Dictionary:
	if not channel.is_empty() and channel not in CLASSES: return {"ok":false,"reason":"未接通职业频道"}
	if count not in [1, 10]:
		return {"ok": false, "reason": "仅可招募 1 次或 10 次"}
	var available := int(profile.get("gacha_credits", DEFAULT_CREDITS))
	var cost := PRICE_PER_DRAW * count
	if available < cost:
		return {"ok": false, "reason": "星导石不足"}
	var buckets:=buckets_for(roster,channel)
	var misses:=pity(profile)
	var ledger:=first_ten(profile)
	var key:=pool_key(channel)
	var progress:=int(ledger.get(key,0))
	var earned:=0
	var tier_pool: Array[int] = []
	for rarity: int in [4,5,6]:
		if not buckets[rarity].is_empty():
			tier_pool.append(rarity)
	if tier_pool.is_empty():
		return {"ok": false, "reason": "没有可招募干员"}

	var serial := maxi(0, int(profile.get("gacha_serial", 0))) + 1
	var rng := RandomNumberGenerator.new()
	var seed := int(profile.get("gacha_seed", DEFAULT_SEED))
	rng.seed = hash([seed, serial, "recruitment"])
	var prior: Variant = profile.get("gacha_owned", {})
	var owned: Dictionary = prior.duplicate(true) if prior is Dictionary else {}
	var cards: Array[Dictionary] = []
	# Decoration uses its own stream: adding a cinematic never changes a drawn card.
	var presentation_rng := RandomNumberGenerator.new()
	presentation_rng.seed = hash([seed, serial, "rhodes presentation"])
	var featured := 0
	for index in count:
		var opening_due:=progress==FIRST_TEN-1 and (5 in tier_pool or 6 in tier_pool)
		var hard: bool=misses>=GUARANTEE-1 and 6 in tier_pool
		var tier := _roll_tier(tier_pool,rng,weights(misses,opening_due))
		if 6 in tier_pool: misses=0 if tier==6 else misses+1
		if progress<FIRST_TEN and (5 in tier_pool or 6 in tier_pool):
			progress=FIRST_TEN if tier>=5 else progress+1
			ledger[key]=progress
		var pool: Array = buckets[tier]
		var card:=_collect(owned,profile,pool[rng.randi_range(0,pool.size()-1)])
		earned+=1 if card.new else 2
		if hard: card["guaranteed"]=true
		if opening_due and tier==5: card["opening_guaranteed"]=true
		var movie_roll := presentation_rng.randf()
		var silver_start := 0.10 if tier == 5 else 0.0
		card["cinematic"] = movie_roll < 0.10
		# The missed-peg window follows the WF conditional interval, using the local pool's rates.
		var promotion_rate := (SIX + FIVE * 0.10)/100.
		var miss_rate := promotion_rate / (1.0-promotion_rate)
		card["bonus_miss"] = tier<6 and movie_roll>=silver_start and movie_roll<lerpf(silver_start,1.0,miss_rate)
		card["trace_index"] = presentation_rng.randi_range(0,65535)
		cards.append(card)
		if int(card.rarity) > int(cards[featured].rarity):
			featured = index
	var final_tier := int(cards[featured].rarity)
	return {
		"ok": true,
		"credits": available - cost,
		"owned": owned,
		"serial": serial,
		"pity":misses,"first_ten":ledger,"earned":earned,"channel":channel,
		"vouchers":vouchers(profile,roster)+earned,
		"cards": cards,
		"price": cost,
		"promotion": final_tier > 4,
		"featured": featured,
	}


static func _roll_tier(tiers: Array[int], rng: RandomNumberGenerator, odds: Dictionary) -> int:
	var total := 0
	for tier in tiers:
		total += odds[tier]
	if total==0: return tiers.back()
	var roll := rng.randi_range(1, total)
	for tier in tiers:
		roll -= odds[tier]
		if roll <= 0:
			return tier
	return tiers.back()
