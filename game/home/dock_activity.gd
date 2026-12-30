extends Node2D
## The truck, canopy, radio mast and field console stay on one footprint.

const Rover := preload("res://home/field_rover.gd")
const ORIGIN := Vector2(106, 615)
const VEHICLE_SCALE := 0.98
const FRAME_SECONDS := 1.0 / 60.0
const DEPLOY_FRAMES := 84
const DEPLOY_SECONDS := DEPLOY_FRAMES * FRAME_SECONDS
const UNPACK_SOUND := preload("res://home/art/rig_deploy.wav")
const PACK_SOUND := preload("res://home/art/rig_stow.wav")

var elapsed := 0.0
var frame := -1
var deployment := 0.0
var deployed := true
var drive_sound: AudioStreamPlayer


func _ready() -> void:
	drive_sound = AudioStreamPlayer.new()
	drive_sound.bus = &"Effects"
	drive_sound.volume_db = -8.5
	add_child(drive_sound)
	visibility_changed.connect(_sync_visibility)
	_sync_visibility()


func _sync_visibility() -> void:
	set_process(is_visible_in_tree())
	if not is_visible_in_tree() and is_instance_valid(drive_sound):
		drive_sound.stop()


func toggle_site() -> void:
	deployed = not deployed
	if is_instance_valid(drive_sound) and is_visible_in_tree():
		drive_sound.stream = UNPACK_SOUND if deployed else PACK_SOUND
		var travelled := deployment if deployed else 1.0-deployment
		if travelled < 1.0:
			drive_sound.play(travelled*DEPLOY_SECONDS)


func facility_anchor(id: String) -> Vector2:
	return ORIGIN + VEHICLE_SCALE * Rover.facility_anchor(id)


func facility_outline(id: String) -> PackedVector2Array:
	var transform := Transform2D(0,Vector2.ONE*VEHICLE_SCALE,0,ORIGIN)
	return transform * Rover.facility_outline(id)


func _process(delta: float) -> void:
	elapsed += delta
	deployment = move_toward(deployment, 1.0 if deployed else 0.0, delta / DEPLOY_SECONDS)
	var next_frame := floori(elapsed / FRAME_SECONDS)
	if next_frame != frame:
		frame = next_frame
		queue_redraw()


func _draw() -> void:
	var clock := maxf(frame, 0) * FRAME_SECONDS
	# Motes trace the stargate air current independently of the rover machinery.
	for i in 17:
		var t := fposmod(clock / (5.2 + i * 0.29) + i * 0.721, 1.0)
		var x := 26.0 + fposmod(i * 163.5, 877.0) + 12 * sin(t * TAU + i)
		var y := 276.0 + fposmod(i * 113.0, 835.0) - 68 * t
		var strength := pow(sin(PI * t), 2.0) * (0.45 + 0.16 * sin(clock * 1.6 + i))
		draw_rect(Rect2(x, y, 2.5, 3), Color(0.71,0.90,1.0,strength))
	var truck := Transform2D(0, Vector2.ONE * VEHICLE_SCALE, 0, ORIGIN)
	draw_set_transform_matrix(truck)
	var pose := roundf(deployment * DEPLOY_FRAMES) / DEPLOY_FRAMES
	Rover.draw_rover(self, pose, clock, true)
	if pose >= 0.96:
		var at := Rover.lens(pose)
		var phase := clock * 0.88
		var end := at + Vector2(175 * cos(phase), -30 + 17 * sin(phase))
		var spread := (end - at).normalized().orthogonal() * 9.0
		draw_polygon(PackedVector2Array([at, end - spread, end + spread]), PackedColorArray([
			Color(1.0,0.78,0.38,0.38 * deployment), Color(1,0.74,0.35,0), Color(1,0.74,0.35,0)]))
	draw_set_transform_matrix(Transform2D.IDENTITY)
