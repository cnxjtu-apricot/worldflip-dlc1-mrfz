extends Control

signal embark_requested
signal journey_requested
signal back_requested

const Run := preload("res://route.gd")
const Marks := preload("res://ui/interface_marks.gd")
const Plate := preload("res://ui/ship_plate.gd")
const REGION := preload("res://assets/interface/journey_second/region.png")
# The printed tags stay in the illustration. Type and hit regions are live.
const STOPS := [
	Rect2(234,1006,235,54), Rect2(436,804,230,49), Rect2(194,642,220,48),
	Rect2(436,471,226,48), Rect2(273,277,217,47)
]
const HITS := [
	Rect2(38,864,443,211), Rect2(423,723,268,143), Rect2(51,547,394,150),
	Rect2(396,347,277,175), Rect2(159,162,341,169)
]

var floors: Array
var bosses: Dictionary
var current := 0
var inspected := 0
var continuing := false
var card_title: Label
var state_label: Label
var terrain: Label
var background: Texture2D
var legends: Array[Label] = []
var stations: Array[Button] = []
var embark: Button

func setup(names: Array, boss_names: Dictionary, floor_number: int, resume: bool) -> void:
	floors = names
	bosses = boss_names
	current = clampi(floor_number - 1, 0, floors.size() - 1)
	inspected = current
	continuing = resume

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	background = REGION
	var back := _hit("返回",Rect2(24,23,73,77),func(): back_requested.emit())
	back.name = "RegionBack"
	Plate.return_key(back)
	_label("摇曳的迷宫",Rect2(108,22,345,76),49,Plate.PEN)
	for i in floors.size():
		var title := "%s  %s" % [Run.depth_label(i+1),floors[i]]
		legends.append(_label(title,STOPS[i],26,Plate.PEN))
		var station := _hit(title,HITS[i],_inspect.bind(i))
		station.name = "Depth%d"%(i+1)
		stations.append(station)
	state_label = _label("",Rect2(336,1122,345,46),21,Plate.INK)
	terrain = _label("",Rect2(24,1187,318,63),26,Plate.INK)
	embark = _hit("",Rect2(346,1164,349,82),func(): embark_requested.emit())
	embark.name = "Embark"
	embark.add_theme_font_size_override("font_size",32)
	Plate.imprint(embark,Plate.INK)
	for state in ["normal","hover","focus","pressed"]:
		var pad:=StyleBoxEmpty.new()
		pad.content_margin_right=61
		embark.add_theme_stylebox_override(state,pad)
	embark.add_theme_color_override("font_hover_color",Color.WHITE)
	var journey := _hit("远征手册",Rect2(39,1134,280,64),func(): journey_requested.emit())
	journey.name = "OpenJourney"
	journey.text = "远征手册"
	journey.icon = Marks.art("event")
	journey.add_theme_constant_override("icon_max_width",45)
	journey.add_theme_color_override("icon_normal_color",Plate.INK)
	journey.add_theme_font_size_override("font_size",29)
	Plate.imprint(journey,Plate.INK)
	_inspect(current)

func _label(value: String, rect: Rect2, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_font_override("font",Plate.display_face() if font_size >= 30 else Plate.body_face())
	label.add_theme_color_override("font_color",ink)
	label.position = rect.position
	label.size = rect.size
	add_child(label)
	return label

func _hit(title: String, rect: Rect2, activate: Callable) -> Button:
	var button := Button.new()
	button.accessibility_name = title
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.position = rect.position
	button.size = rect.size
	var empty := StyleBoxEmpty.new()
	for state in ["normal","pressed","hover","focus"]:
		button.add_theme_stylebox_override(state,empty)
	button.pressed.connect(activate)
	button.mouse_entered.connect(queue_redraw)
	button.mouse_exited.connect(queue_redraw)
	button.focus_entered.connect(queue_redraw)
	button.focus_exited.connect(queue_redraw)
	add_child(button)
	return button

func _inspect(index: int) -> void:
	inspected = index
	card_title = legends[index]
	for i in legends.size():
		var ink := Plate.RUST if i==index else (Plate.CLOTH if i<=current else Plate.PEN)
		legends[i].add_theme_color_override("font_color",ink)
		legends[i].add_theme_font_size_override("font_size",27 if i==index else 25)
	var depth := Run.depth_label(index+1)
	state_label.text = ("当前深度  " + depth) if index==current else depth + ("  已通过" if index<current else "  未抵达")
	if bosses.has(index+1):
		state_label.text=("当前  " if index==current else ("已通过  " if index<current else "未抵达  "))+"·  "+str(bosses[index+1])
	var measured := Plate.body_face().get_string_size(state_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
	state_label.add_theme_font_size_override("font_size",mini(22,floori(324.*22./maxf(1.,measured))))
	terrain.text = " / ".join(Run.MAPS[index])
	embark.text = "继续调查" if continuing else "从入口出发"
	if index != current:
		var origin := Run.depth_label(current+1)
		embark.text = "继续调查  " + origin if continuing else "从 " + origin + " 出发"
	var caption_width := Plate.display_face().get_string_size(embark.text,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x
	embark.add_theme_font_size_override("font_size",mini(34,floori(231.*34./maxf(1.,caption_width))))
	embark.accessibility_name = embark.text
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(background,Rect2(0,0,720,1280),false)
	for i in stations.size():
		var hot := stations[i].is_hovered() or stations[i].has_focus()
		if i==current:
			Marks.paint(self,"end",Rect2(STOPS[i].position-Vector2(36,38),Vector2(38,38)),Plate.RUST)
		if hot:
			legends[i].self_modulate = Color(1.14,.8,.7)
		else:
			legends[i].self_modulate = Color.WHITE
