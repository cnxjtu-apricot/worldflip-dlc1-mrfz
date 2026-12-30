extends RefCounted
## Only opening the app or returning from a real pause redeems absence.
## Whole-stone credits and the outstanding milliseconds share one save.
const Progress:=preload("res://home/patrol_progress.gd")
const PER_HOUR := Progress.BASE_RATE
const HOUR_MS:=3600000
const STEP_MS := 3600000/PER_HOUR

static func now() -> int:
	return floori(Time.get_unix_time_from_system()*1000.)

static func _number(value: Variant, fallback: int) -> int:
	if value is int or (value is float and is_finite(value)):
		return int(value)
	return fallback

# A hard kill can bypass both pause and close. This 16-byte marker is bound
# to the exact committed wallet timestamp. Never rewrite the wallet per tick.
const MARKER := "user://pinball_test.active"
const PULSE_MS := 4000

static func pulse(account: Dictionary, at: int) -> void:
	var file:=FileAccess.open(MARKER,FileAccess.WRITE)
	if not file: return
	file.store_64(_number(account.get("offline_seen_ms"),0))
	file.store_64(at)
	file.close()

static func recover(account: Dictionary, at: int) -> void:
	if not FileAccess.file_exists(MARKER): return
	var file:=FileAccess.open(MARKER,FileAccess.READ)
	if not file or file.get_length()!=16: return
	var base:=file.get_64()
	var active:=file.get_64()
	file.close()
	if base<=0 or base!=_number(account.get("offline_seen_ms"),0) or active<base or active>at: return
	# In the absence of a clean close, exclude the last incomplete interval.
	# Do not move the account clock into the future on an immediate reboot.
	mark(account,mini(at,active+PULSE_MS))

static func settle(account: Dictionary, at: int) -> int:
	var last:=_number(account.get("offline_seen_ms"),0)
	var left:=clampi(_number(account.get("offline_carry_ms"),0),0,STEP_MS-1)
	# Without a timestamp (new player or migration) there is no prior interval.
	var span:=maxi(0,at-last) if last>0 else 0
	# Keep the R6 field in base-rate milliseconds. The extra remainder
	# stores fractions smaller than one base millisecond. A rate change
	# never revalues the part of a stone that was already earned.
	var rate:=Progress.rate(account)
	var carry:=clampi(_number(account.get("offline_remainder"),0),0,PER_HOUR-1)
	var units: int=(span%HOUR_MS)*rate+left*PER_HOUR+carry
	var gained: int=(span/HOUR_MS)*rate+units/HOUR_MS
	account.offline_seen_ms=maxi(at,last)
	account.offline_carry_ms=(units%HOUR_MS)/PER_HOUR
	account.offline_remainder=units%PER_HOUR
	account.gacha_credits=int(account.gacha_credits)+gained
	return gained

static func mark(account: Dictionary, at: int) -> void:
	# Returning the device clock to an earlier date must not replay a span.
	account.offline_seen_ms=maxi(at,_number(account.get("offline_seen_ms"),0))
