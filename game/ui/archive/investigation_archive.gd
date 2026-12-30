extends Control

signal return_requested

const Run := preload("res://route.gd")
const Plate := preload("res://ui/ship_plate.gd")
const INK := Plate.PEN
const SILVER := Plate.PENCIL
const TEAL := Plate.CLOTH
const RUST := Plate.RUST

var voyage: Dictionary
var roster: Array

func setup(current_run: Dictionary, current_roster: Array) -> void:
	voyage = current_run
	roster = current_roster

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	Plate.document(self)
	var win := bool(voyage.result.get("win",false))
	var reason := str(voyage.result.get("reason","调查结束"))
	var outcome := "调查完成" if win else ("先遣队撤离" if reason == "主动撤离" else "调查失利")
	_label("行动归档",Rect2(62,122,305,70),43,INK)
	var amount := _label("星导石  +%d" % Run.payout(voyage),Rect2(365,128,287,59),25,TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	preload("res://ui/star_stone.gd").before_amount(amount)
	Plate.rule(self,Vector2(61,201),597,Plate.PEN,3)
	var art: Texture2D = load("res://assets/story/rift.webp" if win else "res://home/art/labyrinth_causeway.webp")
	Plate.photograph(self,art,Rect2(80,240,558,276))
	Plate.settle(self)
	_label(outcome,Rect2(62,552,323,73),47,TEAL if win else RUST)
	_label(reason,Rect2(359,561,292,61),22,INK,HORIZONTAL_ALIGNMENT_RIGHT)
	var stats := [
		["抵达深度",Run.depth_label(int(voyage.floor))],
		["目标生命","%d/%d" % [int(voyage.goal),int(voyage.cap)]],
		["击倒",str(int(voyage.kills))],
		["漏过",str(int(voyage.leaks))]
	]
	Plate.rule(self,Vector2(62,652),594)
	for i in stats.size():
		var x := 61+i*150
		_label(stats[i][0],Rect2(x,665,145,41),22,SILVER,HORIZONTAL_ALIGNMENT_CENTER)
		_label(stats[i][1],Rect2(x,710,145,60),33,INK,HORIZONTAL_ALIGNMENT_CENTER)
	Plate.rule(self,Vector2(62,786),594)
	var names_by_id := {}
	for op: Dictionary in roster:
		names_by_id[op.id] = op.name
	var member_names: Array[String] = []
	for id: String in voyage.team:
		member_names.append(str(names_by_id.get(id,id)))
	var relic_names: Array[String] = []
	for id: String in voyage.relics:
		relic_names.append(str(Run.relic(id).get("name",id)))
	_inventory(64,"携行干员",member_names)
	_inventory(375,"藏品",relic_names)
	var button := Button.new()
	button.name = "ReturnToPort"
	button.text = "归档并返回工作台"
	button.accessibility_name = button.text
	button.add_theme_font_size_override("font_size",28)
	Plate.stamp(button)
	button.pressed.connect(func(): return_requested.emit())
	_put(button,Rect2(147,1063,426,98))

func _inventory(x: int,title: String,names: Array[String]) -> void:
	_label("%s    %d" % [title,names.size()],Rect2(x,808,279,46),26,TEAL)
	var list := preload("res://ui/operator_scroll.gd").new()
	list.name="ArchiveRelics" if title=="藏品" else "ArchiveMembers"
	list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_put(list,Rect2(x,867,280,174))
	var lines: Array[String] = []
	var line := ""
	for entry in names:
		var combined := entry if line.is_empty() else line + "  " + entry
		if Plate.body_face().get_string_size(combined,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x > 256 and not line.is_empty():
			lines.append(line)
			line = entry
		else:
			line = combined
	lines.append(line)
	var body := Label.new()
	body.text="\n".join(lines)
	body.mouse_filter=MOUSE_FILTER_IGNORE
	body.add_theme_font_size_override("font_size",22)
	body.add_theme_color_override("font_color",INK)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	list.add_child(body)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_constant_override("line_spacing",5)

func _label(value: String, rect: Rect2, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var caption := Label.new()
	caption.text = value
	caption.clip_text = true
	caption.horizontal_alignment = align
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size",font_size)
	if font_size>=27: caption.add_theme_font_override("font",Plate.display_face())
	caption.add_theme_color_override("font_color",color)
	_put(caption,rect)
	return caption

func _put(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	add_child(node)

