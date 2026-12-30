extends Node2D
## The same bag actor appears inside the glass and expands into its opening pose.
## Time is local to this shot and advanced by the caller, including during skip.

const Bag = preload("res://gacha/bag_model.gd")
const Glass = preload("res://gacha/parcel_glass.gdshader")
const DURATION := 0.34
const IMPACT := 0.18
const FOOT := Vector2(360, 825)
const MATCH_POINT := Vector2(360, 640)
const RIMS := [Color("#b7b6ee"), Color("#ffc983"), Color("#d5e4ff")]

var counter
var wallet_label: Label
var shell: Array[ColorRect] = []
var orb: Sprite2D
var feet_shadow: Polygon2D
var ambient := 0.0


func setup(rarity: int, wallet: int) -> void:
	counter = Bag.new()
	counter.animating = true
	add_child(counter)
	counter.set_tier(rarity)
	var points := PackedVector2Array()
	for i in 48:
		points.append(Vector2.from_angle(TAU * float(i) / 48.0))
	feet_shadow = Polygon2D.new()
	feet_shadow.polygon = points
	feet_shadow.position = FOOT + Vector2(0, 1)
	feet_shadow.color = Color(0.08, 0.08, 0.105, 0.30)
	add_child(feet_shadow)
	orb = Sprite2D.new()
	orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(orb)
	for direction in [-1.0, 1.0]:
		var dome := ColorRect.new()
		dome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dome.material = ShaderMaterial.new()
		dome.material.shader = Glass
		dome.material.set_shader_parameter("side", direction)
		dome.material.set_shader_parameter("rim_color", RIMS[clampi(rarity-4,0,2)])
		add_child(dome)
		shell.append(dome)
	# Keep one balance on the bag actor through the handoff. Its rigid backing
	# covers the legacy ticket artwork even during the incoming glass shot.
	var plate := ColorRect.new()
	plate.name = "SignalBalance"
	plate.color = PlateStyle.DEEP
	plate.size = Vector2(720,100)
	plate.scale = Vector2.ONE/Bag.LOGICAL_SCALE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter.add_child(plate)
	_caption(plate,"信标寻访",Rect2(21,0,166,100),34,PlateStyle.INK)
	preload("res://ui/star_stone.gd").place(plate,Rect2(196,31,38,38))
	_caption(plate,"星导石",Rect2(242,0,81,100),22,PlateStyle.CYAN)
	wallet_label = _caption(plate,str(wallet),Rect2(318,0,134,100),24,PlateStyle.CYAN)
	wallet_label.name = "CreditBalance"
	wallet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

const PlateStyle := preload("res://ui/ship_plate.gd")

func _caption(parent: Control, value: String, area: Rect2, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = area.position
	label.size = area.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",PlateStyle.display_face() if size_px>30 else PlateStyle.body_face())
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label


func sample(seconds: float, from_board: bool, spin: Texture2D) -> void:
	var fall := clampf(seconds / IMPACT, 0, 1)
	var after_impact := clampf((seconds - IMPACT) / (DURATION - IMPACT), 0, 1)
	ambient = smoothstep(0.06, 0.78, fall)
	counter.modulate.a = ambient
	var incoming_y := MATCH_POINT.y if from_board else -85.0
	var center := Vector2(360, lerpf(incoming_y, FOOT.y - 105.0, fall * (0.39 + 0.61 * fall)))
	var bounce := sin(clampf(after_impact / 0.52,0,1) * PI)
	center.y -= 9.0 * bounce
	var radius := lerpf(39.0,105.0,smoothstep(0.04,0.92,fall))
	var glass := smoothstep(0.18,0.80,fall)
	var open := smoothstep(0.0, 0.83, after_impact)
	var full_size := smoothstep(0.06, 1.0, after_impact)
	var body := lerpf(radius*1.45 / 685.0, 1.0, full_size)
	var little_foot := center.y + 245.0 * (radius*1.45 / 685.0)
	var foot_y := lerpf(little_foot,FOOT.y,full_size)
	counter.set_delivery(FOOT.y-foot_y,glass,body)
	feet_shadow.scale = Vector2(lerpf(35,103,fall),lerpf(5,12,fall))
	feet_shadow.modulate.a = ambient * (1.0 - full_size)
	orb.texture = spin
	orb.position = center
	orb.scale = Vector2.ONE * (3.3 * radius / 39.0)
	orb.modulate.a = 1.0 - glass
	for i in shell.size():
		var direction := -1.0 if i == 0 else 1.0
		var pane := shell[i]
		pane.size = Vector2.ONE * radius * 2.0
		pane.pivot_offset = Vector2.ONE * radius
		var split := Vector2(direction * 158.0 * open, (34.0 * open - 28.0 * sin(open * PI)))
		pane.position = center + split - pane.pivot_offset
		pane.rotation = direction * open * 0.73
		pane.modulate.a = glass * (1.0 - smoothstep(0.30,1.0,open))
		pane.material.set_shader_parameter("time_sec",seconds)
