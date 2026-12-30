extends RefCounted
## Each defeat rolls once. The caller credits kill()'s return and saves the
## wallet with this stream. Away credits never advance the patrol's RNG.
const Selector := preload("res://roster/selector.gd")
const Mastery := preload("res://roster/mastery.gd")
const NORMAL_PERCENT := 12
const BOSS_PERCENT := 28
const NORMAL_AMOUNT := 6
const BOSS_MIN := 8
const BOSS_MAX := 12
const R3_UNITS_PER_STONE := 3600 * 1000000

var _ledger: Dictionary
var _dice := RandomNumberGenerator.new()


static func members(roster: Array, profile: Dictionary) -> Array[Dictionary]:
	var team: Array[Dictionary] = []
	var seen := {}
	for row: Dictionary in roster:
		var id := Mastery.identity(row)
		if id != row.id or seen.has(id) or not Selector.linked(profile,row): continue
		seen[id] = true
		team.append(row)
	return team


static func migrate(profile: Dictionary) -> int:
	# Settle R3's earned balance just once, rounding the last fraction up.
	# Saving the whole profile commits the deletion and the credit together.
	var previous: Variant = profile.get("patrol_rewards")
	if not previous is Dictionary or not previous.has("units"): return 0
	var units: Variant = previous.units
	previous.erase("units")
	previous.erase("hits")
	if not (units is int or units is float) or int(units)<=0: return 0
	var pending := 1 + (int(units)-1) / R3_UNITS_PER_STONE
	profile.gacha_credits = int(profile.get("gacha_credits",0)) + pending
	return pending


func setup(profile: Dictionary, seed_value := 0) -> void:
	migrate(profile)
	var saved: Variant = profile.get("patrol_rewards")
	_ledger = saved if saved is Dictionary else {}
	profile.patrol_rewards = _ledger
	var prior_seed: Variant = _ledger.get("seed")
	if prior_seed is int or prior_seed is float:
		_ledger.seed = int(prior_seed)
	else:
		_ledger.seed = seed_value if seed_value != 0 else _dice.randi()
	_dice.seed = _ledger.seed
	# The signed 64-bit state must survive JSON's floating-point number parser.
	var cursor: Variant = _ledger.get("drop_state")
	if not (cursor is String and cursor.is_valid_int()): _ledger.drop_state = str(_dice.state)


func kill(boss := false) -> int:
	# Another patrol instance may have advanced this account's stream.
	_dice.state = _ledger.drop_state.to_int()
	var chance := BOSS_PERCENT if boss else NORMAL_PERCENT
	var amount := 0
	if _dice.randi_range(1,100) <= chance:
		amount = _dice.randi_range(BOSS_MIN,BOSS_MAX) if boss else NORMAL_AMOUNT
	# Save misses too so recalling cannot rewind a dry streak.
	_ledger.drop_state = str(_dice.state)
	return amount
