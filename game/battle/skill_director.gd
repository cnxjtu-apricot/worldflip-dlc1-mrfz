extends RefCounted
## Cut-ins run on wall time. The battle clock stays frozen until the roster leaves.
const Banner := preload("res://battle/skill_banner.gd")
const DURATION := 0.75
const INTRO := preload("res://battle/native/skill_audio/se_electron_power_rise.mp3")
const CUES := {
	"silver_slash": preload("res://battle/native/impact/se_strong_slash_stroke.mp3"),
	"arc_burst": preload("res://battle/native/impact/se_big_spark_claw.mp3"),
	"water_push": preload("res://battle/native/skill_audio/se_single_tornado.mp3"),
	"swift_arts": preload("res://battle/native/skill_audio/se_shadow_wind_expansion.mp3"),
	"heal_boost": preload("res://battle/native/skill_audio/se_waftage_sparkle.mp3"),
	"command": preload("res://battle/native/skill_audio/se_enhancing_invincible.mp3"),
}
var overlay: Control
var voices: Array[AudioStreamPlayer] = []
var entries: Array[Dictionary] = []
var elapsed := 0.0
var hold_left := 0.0
var shade_left := 0.0
var casters: Array[Dictionary] = []
var opening_effects: Array[Dictionary] = []
var enabled := DisplayServer.get_name() != "headless"
var next_accent := 0.0


func attach(board: Control) -> void:
	overlay = Control.new()
	overlay.name = "SkillRoster"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	overlay.z_index = 16
	overlay.size = Vector2(720,1280)
	overlay.hide()
	overlay.draw.connect(_draw_banner)
	board.add_child(overlay)
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		board.add_child(voice)
		voices.append(voice)


func reset() -> void:
	entries.clear()
	clear_hold()
	elapsed = 0.0
	next_accent = 0.0
	if overlay: overlay.hide()
	for voice in voices:
		voice.stop()
		voice.stream_paused = false


func _draw_banner() -> void:
	if busy(): Banner.draw(overlay,entries,elapsed/DURATION)


func busy() -> bool:
	return not entries.is_empty()


func _sound(stream: AudioStream, slot: int, db: float) -> void:
	if voices.is_empty(): return
	var voice := voices[slot]
	voice.stream = stream
	voice.volume_db = db
	voice.play()


func accent(board, kind: String, opening: bool) -> void:
	if board.impact.simulating or board.accelerated or not enabled: return
	if board.clock < next_accent or not CUES.has(kind): return
	next_accent = board.clock + (0.35 if opening else 0.19)
	_sound(CUES[kind],1,-14.0 if opening else -22.0)


func stage(board, m: Dictionary, pos: Vector2, color: Color, release: Callable) -> bool:
	if not enabled or board.impact.simulating or board.accelerated: return false
	if not busy():
		elapsed = 0.0
		overlay.show()
		_sound(INTRO,0,-20.0)
	else:
		# Give late additions a readable hold without replaying the entrance.
		elapsed = minf(elapsed,DURATION*0.53)
	entries.append({"id":m.id,"skill":m.skill,"name":m.get("short_name",m.name),"color":color,
		"at":pos*board.zoom,"release":release,"member":m})
	overlay.queue_redraw()
	return true


func pause(value: bool) -> void:
	overlay.visible = busy() and not value
	for voice in voices: voice.stream_paused = value


func clear_hold() -> void:
	hold_left = 0.0
	shade_left = 0.0
	casters.clear()
	opening_effects.clear()


func track(effect: Dictionary) -> void:
	if hold_left > 0.0: opening_effects.append(effect)


func advance_release(delta: float) -> void:
	shade_left = maxf(0.0,shade_left-delta)
	if hold_left <= 0.0: return
	var step := minf(delta,hold_left)
	hold_left -= step
	for m in casters: m.pose_lead += step
	for fx in opening_effects:
		# Keep the cast origin and actual hit fixed through the first few cels.
		fx.start -= step
		fx.until -= step
	if hold_left <= 0.0:
		casters.clear()
		opening_effects.clear()


func shade(board, field: Transform2D) -> void:
	if shade_left <= 0.0: return
	var strength := smoothstep(0.0,0.37,shade_left)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)
	board.draw_rect(Banner.FIELD,Color(0.015,0.025,0.085,0.47*strength))
	board.draw_set_transform_matrix(field)


func advance(delta: float) -> void:
	elapsed += delta
	if elapsed < DURATION:
		overlay.queue_redraw()
		return
	finish(true)


func finish(present := false) -> void:
	if not busy(): return
	overlay.hide()
	var batch := entries
	entries = []
	if present:
		clear_hold()
		shade_left = 0.38
		hold_left = 0.17 if batch.any(func(e): return e.member.skill_kind in ["silver_slash","arc_burst","water_push"]) else 0.095
	for entry in batch:
		entry.member.casting = false
		if entry.member.hp > 0.0:
			if present: casters.append(entry.member)
			entry.release.call()
