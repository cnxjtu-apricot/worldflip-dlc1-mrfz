extends Node
## Real-time limits are independent of hit stops, slow motion, and board RNG.
## Entries are trim (dB), minimum gap (ms), voice priority, pitch variation.
const CUES := {
	"tap": [-17., 65, 1, .03], "page": [-14., 180, 1, .04],
	"cards": [-12., 180, 1, .03], "tune": [-13., 320, 2, 0.],
	"paper_fold": [-13., 220, 1, .02], "reel": [-14., 400, 1, 0.],
	"coin": [-14., 180, 2, .02], "cancel": [-14., 160, 1, 0.],
	"drawer": [-14., 90, 2, .01], "deploy": [-8., 95, 3, .03],
	"withdraw": [-11., 120, 3, .02], "ready": [-16., 650, 1, 0.],
	"dash": [-11., 100, 2, .055], "rail": [-18., 100, 0, .08],
	"wall": [-15., 95, 0, .09], "post": [-16., 115, 0, .055],
	"drain": [-8., 220, 3, .02], "power": [-10., 160, 2, .025],
	"fever": [-9., 1000, 4, 0.], "combo": [-17., 420, 1, 0.],
	"arrow": [-17., 105, 0, .09], "arts": [-16., 160, 0, .05],
	"heal": [-16., 540, 1, .02], "guard": [-15., 460, 1, .025],
	"enemy": [-20., 190, 0, .08], "alert": [-16., 800, 2, 0.],
	"breach": [-8., 380, 4, 0.], "wave": [-13., 1200, 2, 0.],
	"boss": [-8., 1500, 4, 0.], "charge": [-12., 540, 3, .01],
	"blast": [-11., 350, 3, .04],
	"vines": [-11., 350, 2, .04], "wheel": [-11., 350, 2, .04],
	"cable": [-11., 450, 2, .025], "gate": [-12., 600, 2, 0.],
	"roller": [-12., 650, 2, .01], "bell": [-14., 400, 2, 0.],
	"ice": [-12., 300, 2, .035], "rift": [-12., 450, 2, .025],
	"arc": [-13., 440, 2, .03], "slab": [-14., 750, 2, .035],
	"win": [-9., 1200, 5, 0.], "loss": [-9., 1200, 5, 0.],
}
const CAPACITY := 12
var voices: Array[AudioStreamPlayer2D] = []
var priority := PackedInt32Array()
var samples := {}
var cooldown := {}
var dice := RandomNumberGenerator.new()
var next_light := 0


func _ready() -> void:
	priority.resize(CAPACITY)
	for i in CAPACITY:
		var voice := AudioStreamPlayer2D.new()
		# Horizontal placement follows the portrait court, with no falloff.
		voice.attenuation = 0.
		voice.panning_strength = .7
		voice.max_distance = 3200.
		add_child(voice)
		voices.append(voice)


func clear(keep_result := false) -> void:
	for i in voices.size():
		if not keep_result or priority[i] < 5:
			voices[i].stop()
	cooldown.clear()
	next_light = 0


func _slot(rank: int) -> int:
	var result := -1
	for i in voices.size():
		if not voices[i].playing: return i
		if priority[i] < rank:
			result = i
			rank = priority[i]
	return result


func play(id: String, pan := 0., trim := 0., pitch := 1.) -> bool:
	var spec: Array = CUES[id]
	var now := Time.get_ticks_msec()
	var rank: int = spec[2]
	if now < cooldown.get(id, 0) or (rank == 0 and now < next_light): return false
	var slot := _slot(rank)
	if slot < 0: return false
	if not samples.has(id):
		samples[id] = load("res://audio/sfx/%s.wav" % id)
	var player := voices[slot]
	player.bus = &"Music" if rank == 5 else &"Effects"
	player.stream = samples[id]
	player.volume_db = spec[0] + trim
	player.pitch_scale = pitch * (1. + dice.randf_range(-spec[3], spec[3]))
	player.position = Vector2(360 + clampf(pan, -1., 1.) * 300, 640)
	priority[slot] = rank
	cooldown[id] = now + spec[1]
	if rank == 0: next_light = now + 50
	player.play()
	return true
