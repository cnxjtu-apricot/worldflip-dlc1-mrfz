extends RefCounted
## Collision response and presentation for the battlefield, independent of the HUD.

const Sprites := preload("res://battle/field_sprites.gd")
const Maps := preload("res://battle/maps.gd")
const AUDIO := "res://battle/native/impact/se_"
# The host uses different samples and independent cooldowns for heavy and light hits.
const CUES := {
	"ranged":{"priority":0, "stop":0.0, "sound":"enemy_damage_normal", "volume":-26.0},
	"direct":{"priority":1, "stop":0.018, "sound":"enemy_damage_normal", "volume":-22.0},
	"hurt":{"priority":1, "stop":0.014, "sound":"player_damage", "volume":-23.0},
	"skill":{"priority":2, "stop":0.021, "sound":"short_sharp_claw", "volume":-24.0},
	"pf":{"priority":3, "stop":0.031, "sound":"strong_slash_stroke", "volume":-20.0},
	"kill":{"priority":3, "stop":0.029, "sound":"short_sharp_claw", "volume":-20.0},
	"lost":{"priority":4, "stop":0.037, "sound":"player_damage", "volume":-18.0},
	"break":{"priority":4, "stop":0.039, "sound":"big_spark_claw", "volume":-19.0},
	"down":{"priority":5, "stop":0.046, "sound":"big_spark_claw", "volume":-17.0},
	"final":{"priority":6, "stop":0.055, "sound":"heavy_aura_critical", "volume":-16.0}
}
const RECOIL_TIME := 0.16
const FADE_TIME := 0.18
# As in expedition/impact_shift.gdshader, the shift vanishes at the edges.
# Its 240px quad is rendered after the board and before any HUD or input nodes.
const SHIFT_CODE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 displacement;
void fragment() {
	float radius = length((UV - 0.5) * 240.0);
	float weight = 1.0 - smoothstep(24.0, 108.0, radius);
	vec2 screen_span = SCREEN_PIXEL_SIZE / fwidth(UV);
	vec2 delta = displacement * weight * screen_span / 240.0;
	vec2 safe_edge = smoothstep(vec2(0.0), SCREEN_PIXEL_SIZE * 5.0, min(SCREEN_UV, 1.0 - SCREEN_UV));
	COLOR = texture(scene, SCREEN_UV - delta * safe_edge);
}
"""
static var shift_shader: Shader
var shift: ColorRect
var voices: Array[AudioStreamPlayer] = []
var clips := {}
var departed: Array[Dictionary] = []
var victory := {}
var settled_at := 0.0
var simulating := false
var stop_remaining := 0.0
var last_stop := -1.0
var next_stop := 0.0
var next_light := 0.0
var next_heavy := 0.0
var heavy_priority := 0
var audio_cue := ""
var shift_time := -1.0
var shift_priority := 0
var shift_axis := Vector2.ZERO
var shift_center := Vector2.ZERO


func attach(board: Control) -> void:
	if DisplayServer.get_name() == "headless": return
	if shift_shader == null:
		shift_shader = Shader.new()
		shift_shader.code = SHIFT_CODE
	shift = ColorRect.new()
	shift.name = "FieldImpact"
	shift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shift.size = Vector2(240,240)
	shift.material = ShaderMaterial.new()
	shift.material.shader = shift_shader
	shift.hide()
	board.add_child(shift)
	for cue: Dictionary in CUES.values():
		if not clips.has(cue.sound):
			clips[cue.sound] = load(AUDIO+cue.sound+".mp3")
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		board.add_child(voice)
		voices.append(voice)


func reset() -> void:
	departed.clear()
	victory = {}
	simulating = false
	last_stop = -1.0
	next_stop = 0.0
	next_light = 0.0
	next_heavy = 0.0
	heavy_priority = 0
	cancel_motion()
	for voice in voices: voice.stop()


func cancel_motion() -> void:
	stop_remaining = 0.0
	shift_time = -1.0
	audio_cue = ""
	if shift: shift.hide()


func spend(seconds: float) -> float:
	# Consume the pause from the frame budget, never from the fixed simulation
	# step. A frame with 4ms of pause left still contributes its remaining time.
	var held := minf(stop_remaining,seconds)
	stop_remaining -= held
	return seconds - held


func _accent(board, reaction: String, point: Vector2, axis: Vector2) -> void:
	if simulating or board.accelerated or board.paused: return
	var cue: Dictionary = CUES[reaction]
	var now: float = board.clock
	var priority: int = cue.priority
	if audio_cue.is_empty() or priority > CUES[audio_cue].priority:
		audio_cue = reaction
	if board.drawer_open or board._skill_previewing(): return
	# All hits within one physics tick share the strongest pause. During the
	# following lockout, hits still play their local recoil and damage flashes.
	if cue.stop > 0.0 and (now >= next_stop or now == last_stop):
		stop_remaining = maxf(stop_remaining,cue.stop)
		last_stop = now
		next_stop = maxf(next_stop,now + (0.32 if priority >= 3 else 0.21))
	if priority < 3 or (now - shift_time < 0.19 and priority <= shift_priority): return
	shift_time = now
	shift_priority = priority
	shift_axis = axis
	shift_center = point * board.zoom


func present(board) -> void:
	if board.paused or board.accelerated:
		cancel_motion()
		for voice in voices:
			if voice.playing: voice.stop()
		return
	var now: float = board.clock
	if shift:
		var age := now - shift_time
		var span := 0.10 if shift_priority == 3 else 0.14
		shift.visible = age < span and not board.drawer_open and not board._skill_previewing()
		if shift.visible:
			var displacement := shift_axis * cos(age * 75.0) * pow(1.0-age/span,2.0)
			displacement *= 2.0 if shift_priority == 3 else 3.0
			shift.position = (shift_center - shift.size * 0.5).round()
			shift.material.set_shader_parameter("displacement",displacement)
	if audio_cue.is_empty(): return
	var cue: Dictionary = CUES[audio_cue]
	audio_cue = ""
	var heavy: bool = cue.priority >= 3
	if heavy:
		if now < next_heavy and cue.priority <= heavy_priority: return
		next_heavy = now + 0.19
		heavy_priority = cue.priority
		next_light = maxf(next_light,now + 0.075)
	else:
		if now < next_light: return
		next_light = now + 0.098
	if voices.is_empty(): return
	var voice := voices[1 if heavy else 0]
	voice.stream = clips[cue.sound]
	voice.volume_db = cue.volume
	voice.play()


func receive(board, target: Dictionary, reaction: String, point: Vector2, axis: Vector2, previous_hp: float) -> void:
	var priority: int = CUES[reaction].priority
	var now: float = board.clock
	var heavy := priority >= 3
	if axis.is_zero_approx(): axis = Vector2.UP
	axis = axis.normalized()
	var age: float = now - target.get("impact_time",-1.0)
	if age > (0.11 if heavy else 0.064) or priority > target.get("impact_priority",-1):
		target.impact_time = now
		target.impact_priority = priority
		target.impact_force = axis * (7.0 if heavy else (2.8 if priority == 0 else 4.5))
		if target.has("flash"):
			target.flash = 0.19 if heavy else (0.09 if priority == 0 else 0.14)
	# Preserve consecutive losses as a single, short receding portion of the bar.
	target.impact_hp = maxf(previous_hp,health_tail(target,now))
	target.impact_hp_time = now
	_accent(board,reaction,point,axis)
	if reaction in ["kill","final"] and not board.accelerated and target.has("source_id"):
		if departed.size() >= 8: departed.pop_front()
		departed.append({"at":target.at,"axis":axis,"start":now,"foe":target})


static func health_tail(body: Dictionary, now: float) -> float:
	var age: float = now - body.get("impact_hp_time",-1.0)
	if age > 0.32: return 0.0
	return lerpf(body.impact_hp,body.hp,smoothstep(0.07,0.32,age))


static func recoil(body: Dictionary, now: float, zoom: float) -> Vector2:
	var age: float = now - body.get("impact_time",-1.0)
	if age >= RECOIL_TIME: return Vector2.ZERO
	var decay := 1.0 - age / RECOIL_TIME
	return body.impact_force * (cos(age*56.0)*decay*decay/zoom)


func advance(now: float) -> void:
	while not departed.is_empty() and now - departed[0].start >= FADE_TIME:
		departed.pop_front()


func hold_victory(board, result: Dictionary) -> bool:
	if simulating or board.accelerated or not result.win or departed.is_empty(): return false
	if board.clock - departed.back().start > board.Step + .00001: return false
	# Seal the score on the actual kill tick. During the short fade only the
	# visual clock advances, without an extra attack, leak, or recovery tick.
	settled_at = board.clock
	victory = result
	return true


func finish_frame(board, delta: float) -> void:
	if victory.is_empty(): return
	if not board.paused:
		board.clock += spend(minf(delta,0.075))
		advance(board.clock)
	present(board)
	if departed.is_empty() or board.accelerated:
		var result := victory
		victory = {}
		board.clock = settled_at
		board.finished.emit(result)
	else:
		board.queue_redraw()


func draw_departing(board) -> void:
	# The enemy has already left collision and targeting. Only its last sprite
	# travels on, losing opacity as it clears the impact point.
	for item in departed:
		var foe: Dictionary = item.foe
		var sheet: Texture2D = board._texture(Maps.ROOT + str(foe.source_id) + ".png")
		if not sheet: continue
		var art := Sprites.prepare(board,sheet)
		var area: Rect2 = art.get("walk_area",Rect2(24,24,64,64))
		var clip: Rect2 = foe.get("impact_frame",Rect2(0,0,112,112))
		var phase: float = clampf((board.clock-item.start)/FADE_TIME,0.0,1.0)
		var scale_by := Sprites.enemy_scale(foe,area,board.zoom)
		var span := Vector2(1.0/board.DrawerScale.x if board.drawer_open else 1.0,1.0)*scale_by
		var center: Vector2 = item.at+(item.axis*(4.0+phase*16.0)+Vector2.UP*sin(phase*PI)*8.0)/board.zoom
		var rect := Rect2((center-area.get_center()*span).round(),clip.size*span)
		if phase < 0.21:
			board.draw_texture_rect_region(sheet,rect,clip)
			board.draw_texture_rect_region(art.mask,rect,clip,Color(1.0,0.95,0.80,0.86*(1.0-phase/0.21)))
		else:
			_scatter(board,sheet,rect,clip,area,(phase-0.21)/0.79)


static func _scatter(board, sheet: Texture2D, rect: Rect2, clip: Rect2, area: Rect2, t: float) -> void:
	# Separate actual sprite pixels along staggered seams. No particles, new
	# silhouettes or draws outside the animation frame, even at the sheet edge.
	var scale := rect.size/clip.size
	var y := 0.0
	for row in 4:
		var bottom := clip.size.y if row==3 else roundf(area.position.y+area.size.y*(row+1)*0.25)
		var stagger := 0.063 if row%2 else -0.041
		var x := 0.0
		for col in 4:
			var right := clip.size.x if col==3 else roundf(area.position.x+area.size.x*((col+1)*0.25+stagger))
			var source := Rect2(clip.position+Vector2(x,y),Vector2(right-x,bottom-y))
			var spin := (row*7+col*3)%9
			var axis := Vector2(col-1.5,row-1.5).normalized().rotated((spin-4)*0.085)
			var kick: Vector2 = (axis*(10.0+spin)+Vector2.DOWN*(t*8.0))*t/board.zoom
			var start := (Vector2(x,y)*scale).round()
			var size := (Vector2(right,bottom)*scale).round()-start
			var destination := Rect2(rect.position+start+kick.round(),size)
			board.draw_texture_rect_region(sheet,destination,source,Color(1.0,0.94,0.84,1.0-t))
			x = right
		y = bottom


# A swept contact is already confirmed by the battle loop. Recover its normal at
# entry, not at the end of the step (by then the ball can be past the tangent).
static func contact_normal(start: Vector2, finish: Vector2, center: Vector2, radius: float, velocity: Vector2) -> Vector2:
	var offset := start - center
	var travel := start.direction_to(finish)
	var gap := offset.length_squared() - radius * radius
	if gap > 0.0 and not travel.is_zero_approx():
		var approach := -offset.dot(travel)
		offset += travel * maxf(0.0,approach - sqrt(maxf(0.0,approach*approach-gap)))
	return -velocity.normalized() if offset.is_zero_approx() else offset.normalized()


static func rebound(incoming: Vector2, normal: Vector2) -> Vector2:
	# expedition/squad_ball.gd uses 98% restitution on enemy contact.
	if incoming.dot(normal) >= 0.0: return incoming
	return incoming.bounce(normal) * 0.98
