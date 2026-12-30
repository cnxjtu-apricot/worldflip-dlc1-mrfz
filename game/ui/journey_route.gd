extends Control

signal entered(id: String)
signal previewed
signal manifest_requested
signal home_requested
signal abort_requested

const Run := preload("res://route.gd")
const Maps := preload("res://battle/maps.gd")
const Surface := preload("res://battle/field_surface.gd")
const Blades := preload("res://battle/host_paddles.gd")
const MISSION := preload("res://assets/interface/journey_second/mission.png")
const STOPS := preload("res://assets/interface/journey_second/waypoints.png")
const ART := preload("res://assets/interface/journey_second/range.png")
const ARROW := preload("res://assets/interface/journey_second/arrows.png")
const LANDMARKS := preload("res://assets/interface/journey_review/nodes.png")
const TABS := ["normal","urgent","event","shop","rest","end","boss"]
const INK_EFFECT := preload("res://ui/route_ink.gdshader")
const Plate := preload("res://ui/ship_plate.gd")
const Marks := preload("res://ui/interface_marks.gd")
const FIELD_INSET := Rect2(48,213,444,577)
const PRIMARY := Rect2(34,1115,472,108)
const CARRY := Rect2(25,1187,448,86)
const LEAVE := Rect2(24,0,215,75)
const ABORT := Rect2(487,1187,219,86)
const ACTIONS := {"normal":"进入作战","urgent":"进入作战","end":"进入作战","event":"前往","rest":"休整","shop":"进入行商"}

var journey: Dictionary
var nodes: Array
var reachable: Array
var selected: Dictionary
var floor_name: String
var keys := {}
var panel: Control
var shade: Button
var active_tab: Button
var controls: Array[Button] = []
var enemy_count := 0
var wave_count := 0
var expanded_waves := false
var _motion: Tween
var _node_inks := {}
# Retain the source textures for the lifetime of their CanvasItem draw list.
var _stock: Array[Texture2D] = []
var _items: Array=[]
var _entering := false

var preview_ground: Texture2D
var preview_hardware: Array[Dictionary] = []
var preview_field := Rect2()
var preview_transform := Transform2D.IDENTITY
var preview_hinges := PackedVector2Array()
var commit_button: Button
var preview_map: Dictionary
var inset: TextureRect
var ink_layer: Control

func setup(run: Dictionary, graph: Array, options: Array, name_of_floor: String) -> void:
	journey = run
	nodes = graph
	reachable = options
	floor_name = name_of_floor
	for item: Dictionary in nodes:
		if item.id in reachable:
			selected = item
			break

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for item: Dictionary in nodes:
		if item.id not in reachable:
			continue
		var title := _title(item)
		if title != item.title: title += " " + str(item.title)
		var key := _action("查看" + title,Rect2(_point(item)-Vector2.ONE*_extent(item)*.5,Vector2.ONE*_extent(item)),inspect.bind(item))
		key.name = "Node_"+item.id
		keys[item.id] = key
		controls.append(key)
	var carry := _action("携行干员与藏品",CARRY,func(): manifest_requested.emit())
	carry.name = "Manifest"
	carry.text = "编队 %d/%d    ·    藏品 %d" % [Run.field_team(journey).size(),Run.carry_limit(journey),journey.relics.size()]
	_imprint(carry,"operators")
	var leave := _action("保存并暂离",LEAVE,func(): home_requested.emit())
	leave.text = leave.accessibility_name
	_imprint(leave,"back")
	var abort := _action("结束调查",ABORT,func(): abort_requested.emit())
	abort.text = abort.accessibility_name
	abort.add_theme_font_size_override("font_size",27)
	Plate.imprint(abort,Plate.INK)
	controls.append_array([carry,leave,abort])
	shade = _action("收起详情",Rect2(0,0,720,1280),close_panel)
	shade.name = "Shade"
	shade.focus_mode = Control.FOCUS_NONE
	for mode in ["normal","focus","hover","pressed"]:
		shade.add_theme_stylebox_override(mode,Plate.style(Color(0,0,0,.6),Color.TRANSPARENT))
	shade.hide()
	panel = Control.new()
	panel.size = Vector2(540,1280)
	panel.name = "Encounter"
	panel.position.x = 180
	add_child(panel)
	panel.hide()
	panel.draw.connect(_encounter)
	commit_button = _action("",PRIMARY,commit)
	commit_button.name = "EnterNode"
	Plate.imprint(commit_button,Plate.INK)
	commit_button.add_theme_font_size_override("font_size",41)
	for state in ["normal","hover","focus","pressed"]:
		var skin := StyleBoxEmpty.new()
		skin.content_margin_right = 61
		commit_button.add_theme_stylebox_override(state,skin)
	commit_button.add_theme_color_override("font_hover_color",Color.WHITE)
	commit_button.hide()
	# Only tint the dark ink on a reachable badge. Preserve the cutout,
	# backing and handwritten title as a single illustrated landmark.
	for item: Dictionary in nodes:
		var i := TABS.find(_mark(item))
		var image := AtlasTexture.new()
		image.atlas = LANDMARKS
		image.region = Rect2(32+(i%4)*434,28+(i/4)*432,410,402)
		image.filter_clip = true
		var symbol := TextureRect.new()
		symbol.texture = image
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.mouse_filter = MOUSE_FILTER_IGNORE
		var effect := ShaderMaterial.new()
		effect.shader = INK_EFFECT
		symbol.material = effect
		add_child(symbol)
		move_child(symbol,0)
		_node_inks[item.id] = symbol
	if not journey.visited.is_empty():
		for item: Dictionary in nodes:
			if item.id != journey.visited.back(): continue
			for next: Dictionary in nodes:
				if next.id in item.next and next.id in reachable: _direction(item,next)
	_update_badges()

func _update_badges() -> void:
	for item: Dictionary in nodes:
		var key: Button = keys.get(item.id)
		var active := key != null
		var passed: bool = item.id in journey.visited
		var hot := active and (key.has_focus() or key.is_hovered())
		var ink := Plate.RUST if active else (Plate.CLOTH if passed else Plate.PEN)
		var badge: TextureRect = _node_inks[item.id]
		badge.size = Vector2.ONE*(_extent(item) - (0 if active else 19) + (7 if hot else 0))
		badge.position = _point(item) - badge.size*.5
		badge.material.set_shader_parameter("ink",ink)
		badge.modulate.a = .65 if passed else 1.

func _imprint(button: Button, icon: String) -> void:
	Plate.imprint(button,Plate.INK)
	button.icon = Marks.art(icon)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width",39)
	button.add_theme_font_size_override("font_size",25)
	button.add_theme_color_override("icon_normal_color",Plate.INK)
	for state in ["hover","focus","pressed"]:
		button.add_theme_color_override("icon_" + state + "_color",Plate.RUST)

func _action(title: String, rect: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	button.accessibility_name = title
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,empty)
	button.pressed.connect(callback)
	button.mouse_entered.connect(queue_redraw)
	button.mouse_exited.connect(queue_redraw)
	button.focus_entered.connect(queue_redraw)
	button.focus_exited.connect(queue_redraw)
	add_child(button)
	return button

func inspect(item: Dictionary, instant := false) -> void:
	if item.get("id","") not in reachable or item not in nodes: return
	selected = item
	if _motion: _motion.kill()
	_update_preview()
	shade.show()
	panel.show()
	for key in controls: key.focus_mode = Control.FOCUS_NONE
	commit_button.accessibility_name = ACTIONS[item.kind]
	commit_button.text = ACTIONS[item.kind]
	commit_button.show()
	panel.queue_redraw()
	queue_redraw()
	if not active_tab:
		active_tab = _action("返回路线",Rect2(441,15,82,71),close_panel)
		active_tab.name = "BackToRoute"
		active_tab.reparent(panel,false)
	_slide(1. if instant else 0.)
	if not instant:
		previewed.emit()
		_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_motion.tween_method(_slide,0.,1.,.24)

func _slide(ratio: float) -> void:
	shade.modulate.a = ratio
	panel.position.x = roundf(720.-540.*ratio)
	commit_button.position = panel.position + PRIMARY.position

func close_panel() -> void:
	if not panel.visible: return
	if _motion: _motion.kill()
	shade.hide()
	panel.hide()
	commit_button.hide()
	for key in controls: key.focus_mode = Control.FOCUS_ALL
	if is_instance_valid(keys.get(selected.id)): keys[selected.id].grab_focus()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and panel.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_panel()

func _update_preview() -> void:
	if inset:
		inset.hide()
		ink_layer.hide()

	preview_hardware.clear()
	preview_ground = null
	preview_map = {}
	threats.clear()
	_stock.clear()
	if selected.kind=="shop":
		_stock.append(preload("res://assets/interface/open_voucher.png"))
		_items=Run.stock(journey,selected)
		for id in _items.slice(1):
			_stock.append(Run.relic_texture(int(Run.relic(id).icon)))
	enemy_count = 0
	wave_count = 0
	if selected.is_empty() or selected.kind not in ["normal","urgent","end"]:
		return
	var map := Maps.layout(int(selected.map_index),int(selected.get("board_variant",0)))
	preview_map = map
	preview_ground = Maps.Biome.ground(map)
	var px := minf(FIELD_INSET.size.x/Maps.PAINT_RECT.size.x,FIELD_INSET.size.y/Maps.PAINT_RECT.size.y)
	var extent := Maps.PAINT_RECT.size*px
	preview_field = Rect2(FIELD_INSET.get_center()-extent*.5,extent)
	var scale_factor := px * float(map.zoom)
	var origin := preview_field.position-Maps.PAINT_RECT.position*px
	preview_transform = Transform2D(0,Vector2.ONE*scale_factor,0,origin)
	preview_hinges = map.hinges
	for item: Dictionary in map.hardware:
		var p: Vector2 = origin+item.a*scale_factor
		var q: Vector2 = origin+item.b*scale_factor
		preview_hardware.append({"a":p,"b":q,"type":item.type,"radius":item.radius*scale_factor})
	_wave_preview()
	if DisplayServer.get_name()=="headless" or not panel:
		return
	if not inset:
		inset = TextureRect.new()
		inset.name = "FieldEtching"
		inset.mouse_filter = MOUSE_FILTER_IGNORE
		panel.add_child(inset)
		ink_layer = Control.new()
		ink_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ink_layer.mouse_filter = MOUSE_FILTER_IGNORE
		ink_layer.draw.connect(_sketch)
		panel.add_child(ink_layer)
	Surface.prepare(inset,preview_map,px)
	inset.material.set_shader_parameter("paper_ink",false)
	inset.show_behind_parent = false
	inset.position = preview_field.position
	inset.size = preview_field.size
	inset.show()
	ink_layer.show()
	ink_layer.queue_redraw()

func _sketch() -> void:
	if preview_map.is_empty(): return
	preload("res://battle/field_hardware.gd").preview(ink_layer,preview_map,preview_transform)
	ink_layer.draw_set_transform_matrix(preview_transform)
	preload("res://battle/highland.gd").draw(ink_layer,preview_map)
	Maps.SkyRail.preview(ink_layer,preview_map,preview_transform)
	for side in 2:
		Blades.draw_blade(ink_layer,preview_transform,side,preview_hinges[side],0,Blades.WORLD_SCALE*2.0,0)

func commit() -> void:
	if not _entering and panel.visible and not selected.is_empty() and selected.id in reachable:
		_entering = true
		entered.emit(str(selected.id))

func _extent(item: Dictionary) -> float:
	return {4:182.,5:164.,6:142.}.get(int(item.get("layers",4)),182.)

func _point(node: Dictionary) -> Vector2:
	if node.has("layers"):
		var width:=int(node.width)
		var x:=360.+(int(node.row)-(width-1)*.5)*(216. if width==3 else 326.)+int(node.shift)
		return Vector2(x,lerpf(1054.,252.,float(node.column)/(int(node.layers)-1)))
	# The short investigation keeps its exact graph and save IDs. Columns
	# advance vertically, alternate forks are spread across the valley.
	match int(node.column):
		0: return Vector2(220,1028)
		1: return Vector2(360+(int(node.row)-1)*(220 if journey.floor>=3 else 150),769)
		2: return Vector2(360+(int(node.row)-1)*220,520)
		_: return Vector2(360,272)

func _draw() -> void:
	draw_texture_rect(ART,Rect2(0,0,720,1280),false)
	draw_string(Plate.display_face(),Vector2(248,53),Run.depth_label(int(journey.floor))+"  "+floor_name,HORIZONTAL_ALIGNMENT_CENTER,430,39,Plate.INK)
	_stat("hope","%d"%journey.hope,81)
	_stat("integrity",Run.integrity(journey),276)
	_stat("ingots","%d"%journey.ingots,534)
	for traced in [false,true]:
		for item: Dictionary in nodes:
			if (item.id in journey.visited) != traced: continue
			for next: Dictionary in nodes:
				if next.id in item.next: _trail(item,next)
	_update_badges()

func _stat(icon: String, value: String, x: float) -> void:
	Marks.paint(self,icon,Rect2(x,85,48,48),Plate.PEN)
	draw_string(Plate.display_face(),Vector2(x+61,125),value,HORIZONTAL_ALIGNMENT_LEFT,-1,28 if value.length()>5 else 37,Plate.PEN)

func _path(item: Dictionary, next: Dictionary) -> Curve2D:
	var path := Curve2D.new()
	var bend:=absf(_point(item).y-_point(next).y)*.45
	path.add_point(_point(item),Vector2.ZERO,Vector2.UP*bend)
	path.add_point(_point(next),Vector2.DOWN*bend)
	return path

func _trail(item: Dictionary, next: Dictionary) -> void:
	var path := _path(item,next)
	if item.id in journey.visited and next.id in journey.visited:
		draw_polyline(path.get_baked_points(),Plate.CLOTH,4.,true)
		return
	var current: bool = item.id in journey.visited and next.id in reachable
	var ink := Plate.RUST if current else Color(Plate.CLOTH,.82)
	var length := path.get_baked_length()
	for offset in range(0,ceili(length),24):
		var dash := PackedVector2Array()
		for i in [0.,5.,10.,15.]:
			dash.append(path.sample_baked(minf(length,offset+i)))
		if current: draw_polyline(dash,Color(Plate.INK,.7),6.,true)
		draw_polyline(dash,ink,4. if current else 3.,true)

func _direction(item: Dictionary, next: Dictionary) -> void:
	# Only the branches the player can choose now carry direction markers.
	var path := _path(item,next)
	var pose := path.sample_baked_with_rotation(path.get_baked_length()*.47)
	var arrow := TextureRect.new()
	arrow.texture = ARROW
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.mouse_filter = MOUSE_FILTER_IGNORE
	arrow.size = Vector2(33,33)
	arrow.pivot_offset = arrow.size*.5
	arrow.position = pose.origin-arrow.pivot_offset
	arrow.rotation = pose.get_rotation()+PI/2.
	var effect := ShaderMaterial.new()
	effect.shader = INK_EFFECT
	effect.set_shader_parameter("ink",Plate.RUST)
	arrow.material = effect
	add_child(arrow)
	move_child(arrow,0)

func _mark(item: Dictionary) -> String:
	return "boss" if item.boss else str(item.kind)

func _title(item: Dictionary) -> String:
	return "首领作战" if item.boss else Run.TYPES[item.kind]

var threats: Array[Dictionary] = []

func _wave_preview() -> void:
	var counts := {}
	var plan := Maps.schedule(int(selected.get("floor",1)),selected.get("boss",false),preview_map,expanded_waves,selected.get("variant","")=="urgent")
	enemy_count = plan.size()
	wave_count = 0
	threats.clear()
	for foe in plan:
		wave_count = maxi(wave_count,foe.wave)
		counts[foe.kind] = counts.get(foe.kind,0) + 1
	for role in ["crawler","thrower","runner","heavy"]:
		if not counts.has(role): continue
		var enemy := Maps.enemy(preview_map.world,role)
		var entry := {"name":enemy.name,"count":counts[role]}
		if DisplayServer.get_name()!="headless":
			var art: Texture2D = load(Maps.ROOT+enemy.source_id+".png")
			var pixels := art.get_image()
			if pixels.is_compressed(): pixels.decompress()
			var frame := pixels.get_region(Rect2i(0,0,112,112)).get_used_rect()
			entry["image"] = art
			entry["crop"] = Rect2(frame)
		threats.append(entry)

func _line(text: String, y: float, px: int, ink:=Plate.PEN, x:=36., width:=468.) -> void:
	var fit := floori(px*width/maxf(1.,Plate.display_face().get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x))
	panel.draw_string(Plate.display_face(),Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER,width,mini(px,fit),ink)

# All coordinates in the print are optical bounds on a single physical
# dossier. Extend only its blank paper stock when displaying a story stop.
func _print_band(y: float, end: float, src_y: float, src_end: float) -> void:
	panel.draw_texture_rect_region(MISSION,Rect2(0,y,540,end-y),Rect2(0,src_y,MISSION.get_width(),src_end-src_y))


func _cover() -> void:
	_print_band(0,88,0,139)
	if selected.kind!="normal":
		# The engraved blades belong to ordinary combat; reprint just this
		# title-strip portion with the matching live mark for other nodes.
		panel.draw_texture_rect_region(MISSION,Rect2(43,25,64,49),Rect2(192,40,101,76))
		Marks.paint(panel,_mark(selected),Rect2(48,24,48,46),Plate.PEN)
	var heading := Run.depth_label(int(journey.floor))+"  "+floor_name if preview_map.is_empty() else _title(selected)
	_line(heading,62,35,Plate.PEN,126,306)
	_print_band(88,195,139,293)
	_line(selected.title,160 if preview_map.is_empty() else 144,51)


func _waypoint() -> void:
	var kind: String=selected.kind
	var slot: int=["shop","rest","event"].find(kind)
	_print_band(195,805,380,1195)
	_print_band(805,1106,181,262)
	_print_band(1106,1280,1662,MISSION.get_height())
	var width := STOPS.get_width()/3.
	var art := Rect2(width*slot+5.,0,width-10.,STOPS.get_height())
	var mount := Rect2(40,221,460,559)
	var scale_ratio := maxf(mount.size.x/art.size.x,mount.size.y/art.size.y)
	var crop := Rect2(Vector2.ZERO,mount.size/scale_ratio)
	crop.position=art.get_center()-crop.size*.5
	panel.draw_texture_rect_region(STOPS,mount,crop)
	if kind=="shop":
		Marks.paint(panel,"ingots",Rect2(193,835,66,52),Plate.PEN)
		_line("%d"%journey.ingots,879,43,Plate.PEN,275,91)
		for i in _items.size():
			var id: String=_items[i]
			var price:=Run.price(journey,id,_items)
			var item := _stock[i]
			var area := Rect2(40+117*i,912,105,105)
			var ratio := minf(area.size.x/item.get_width(),area.size.y/item.get_height())
			var dims := item.get_size()*ratio
			panel.draw_texture_rect(item,Rect2(area.get_center()-dims*.5,dims),false,Color(1,1,1,.4 if id in journey.relics else 1.))
			if id in journey.relics:
				_line("已持有",1057,23,Plate.PENCIL,area.position.x,area.size.x)
			else:
				Marks.paint(panel,"ingots",Rect2(area.position.x+14,1030,36,27),Plate.PEN)
				_line("%d"%price,1057,28,Plate.RUST if journey.ingots<price else Plate.PEN,area.position.x+50,46)
	elif kind=="rest":
		var repair := mini(2,int(journey.cap)-int(journey.goal))
		Marks.paint(panel,"integrity",Rect2(99,873,69,64),Plate.CLOTH)
		Marks.paint(panel,"hope",Rect2(364,873,69,64),Plate.CLOTH)
		_line("维修核心",985,31,Plate.PEN,37,196)
		_line("整理名册",985,31,Plate.PEN,304,196)
		_line("或",954,27,Plate.PENCIL,225,90)
		_line("目标生命 +%d"%repair if repair>0 else "目标生命已满",1039,25,Plate.CLOTH,34,197)
		_line("希望 +2",1039,25,Plate.CLOTH,301,197)
	else:
		var event: Array=Run.EVENTS[int(journey.floor)-1]
		_line(event[1],909,34,Plate.CLOTH)
		var line := ""
		var y := 973.
		for character: String in event[2]:
			if Plate.body_face().get_string_size(line+character,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x>425.:
				panel.draw_string(Plate.body_face(),Vector2(60,y),line,HORIZONTAL_ALIGNMENT_LEFT,430,24,Plate.PEN)
				line=""
				y+=37.
			line+=character
		panel.draw_string(Plate.body_face(),Vector2(60,y),line,HORIZONTAL_ALIGNMENT_LEFT,430,24,Plate.PEN)


func _encounter() -> void:
	if selected.is_empty(): return
	_cover()
	if preview_map.is_empty():
		_waypoint()
		return
	var tactic: String = preview_map.tactic
	if selected.boss: tactic = "%s · %d 秒内击败首领"%[selected.boss_name,preload("res://battle/boss_battle.gd").LIMIT]
	_line(tactic,183,27,Plate.RUST)
	_print_band(195,805,380,1195)
	_print_band(805,969,1195,1432)
	_line("入口 %d"%preview_map.gates.size(),858,32,Plate.PEN,130,121)
	_line("中继 %d"%preview_map.goals.size(),858,32,Plate.PEN,382,118)
	_line("敌情   %d 波  ·  共 %d 小兵"%[wave_count,enemy_count],943,27)
	_print_band(969,1106,1432,1662)
	_print_band(1106,1280,1662,MISSION.get_height())
	var span := 480./maxi(1,threats.size())
	for i in threats.size():
		var enemy: Dictionary=threats[i]
		var x := 30.+i*span
		if threats.size()!=4:
			panel.draw_texture_rect_region(MISSION,Rect2(x,969,span,137),Rect2(45,1432,181,230))
		if enemy.has("image") and enemy.crop.has_area():
			var region: Rect2=enemy.crop
			var dims := region.size * (55./maxf(region.size.x,region.size.y))
			panel.draw_texture_rect_region(enemy.image,Rect2(Vector2(x+span*.5,1006)-dims*.5,dims),region)
		_line(enemy.name,1052,20,Plate.PENCIL,x+4,span-8)
		_line("× %d"%enemy.count,1076,22,Plate.PEN,x,span)
