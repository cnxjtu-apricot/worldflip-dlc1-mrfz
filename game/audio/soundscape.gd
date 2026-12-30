extends Node
## Lives alongside main.screen. A page change can release the old scene
## immediately, while its music continues seamlessly into the next page.
const Biome := preload("res://battle/biome.gd")
const Effects := preload("res://audio/effects.gd")
const AMBIENT := ["road", "desk", "patrol", "route", "beacon", "archive", "market"]
const FADE := .8
const MUSIC_TRIM := -7.
var fx: Effects
var decks: Array[AudioStreamPlayer] = []
var current := ""
var focus := 0
var gain := [0., 0.]
var initial := [0., 0.]
var elapsed := FADE
var duck := 0.
var hold := 0.
var board: Control
var charged := {}
var beacon: Control
var suspended := false
var enabled := DisplayServer.get_name() != "headless" or OS.get_cmdline_user_args().has("--check-audio")


func _ready() -> void:
	if not enabled:
		set_process(false)
		return
	fx = Effects.new()
	add_child(fx)
	for i in 2:
		var deck := AudioStreamPlayer.new()
		deck.bus = &"Music"
		add_child(deck)
		decks.append(deck)


static func page_track(page: String) -> String:
	match page:
		"patrol": return "patrol"
		"gacha": return "beacon"
		"shop", "merchandise", "investment": return "market"
		"gallery", "academy", "catalog", "testing_party", "try_select", "practice_map", \
		"team_plans", "tactics", "trial_report", "practice_result":
			return "archive"
		"region", "briefing", "starter", "module", "map", "manifest", "voucher", "abort", \
		"event", "rest", "reward", "promotion", "report_retry", "end", "journey", "destination", \
		"correspondence", "travel_log", "route_choice", "letters", "ending_letter", "expedition", \
		"expedition_gear", "travel_retry", "travel_report", "travel_stats", "forward_plan", \
		"long_party", "long_select":
			return "route"
	return "desk"


func visit(page: String) -> void:
	if is_instance_valid(board):
		board.cued.disconnect(cue)
		if fx: fx.clear(page != "battle")
	board = null
	charged.clear()
	beacon = null
	if page == "battle":
		hold = 0.
		if fx: fx.clear()
	elif page != "home":
		select(page_track(page))


func follow(field: Control) -> void:
	board = field
	charged.clear()
	board.cued.connect(cue)
	select(Biome.NAMES[Biome.WORLDS.find(board.level.world)])
	cue("boss" if not board.boss.is_empty() else "wave")


func select(track: String) -> void:
	if track == current: return
	current = track
	if not enabled: return
	var path := "res://audio/music/%s.ogg" % track
	# Reversing a transition resumes the still-playing deck. A third request
	# displaces the quieter one and cannot leave an orphaned fade tween.
	var slot := 0 if gain[0] <= gain[1] else 1
	for i in decks.size():
		if decks[i].stream != null and decks[i].stream.resource_path == path:
			slot = i
			break
	var player := decks[slot]
	if player.stream == null or player.stream.resource_path != path:
		player.stream = load(path)
		player.volume_db = -80.
		player.play()
		player.stream_paused = suspended
		gain[slot] = 0.
	initial = gain.duplicate()
	focus = slot
	elapsed = 0.


func cue(id: String, pan := 0., trim := 0., pitch := 1.) -> void:
	if not enabled or suspended or AudioServer.is_bus_mute(0): return
	var result := id == "win" or id == "loss"
	if AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music" if result else &"Effects")): return
	if not fx.play(id, pan, trim, pitch): return
	if result: hold = 2.6
	elif id in ["boss", "fever", "breach"]: hold = maxf(hold, .65)


func _duck_target() -> float:
	if is_instance_valid(board):
		if board.paused: return -14.
		if board.skill_show.busy(): return -7.
		if board.drawer_open: return -4.
	if is_instance_valid(beacon) and beacon._mode in ["signal", "movie", "bag"]: return -8.
	return 0.


func _listen_for_skills() -> void:
	# Only rising edges for manual skills on the selected team. Keep this
	# bookkeeping out of combat state so simulations and saves stay identical.
	if board.assist or board.accelerated or board.ended or board.paused: return
	if board.selected_team < 0 or board.selected_team >= board.teams.size(): return
	var team: Dictionary = board.teams[board.selected_team]
	if team.recover > 0.: return
	for member: Dictionary in team.members:
		if member.get("skill_kind", "none") == "none" or board._auto_skill(member): continue
		var full: bool = member.charge >= 1.
		if full and not charged.get(member._serial, true):
			board.cue("ready", team.at)
		charged[member._serial] = full


func _process(delta: float) -> void:
	if suspended or current.is_empty(): return
	if is_instance_valid(board): _listen_for_skills()
	hold = maxf(0., hold - delta)
	var target := _duck_target()
	if hold > 0.: target = minf(target, -13. if hold > .7 else -5.)
	duck = move_toward(duck, target, delta * (85. if target < duck else 13.))
	elapsed = minf(FADE, elapsed + delta)
	var t := smoothstep(0., FADE, elapsed)
	for i in decks.size():
		var player := decks[i]
		if player.stream == null: continue
		if i != focus and elapsed >= FADE:
			player.stop()
			player.stream = null
			gain[i] = 0.
			continue
		gain[i] = sqrt(lerpf(initial[i] * initial[i], 1. if i == focus else 0., t))
		player.volume_db = MUSIC_TRIM + duck + linear_to_db(maxf(.0001, gain[i]))


func suspend(value: bool) -> void:
	suspended = value
	if value and fx: fx.clear()
	for deck in decks:
		if deck.stream != null: deck.stream_paused = value
