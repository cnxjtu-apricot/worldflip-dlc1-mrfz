extends Control
## One owner for opening, boarding, desk interaction and the signal handoff.
signal seated
signal cue_requested(id: String)
signal selected(destination: String)
signal beacon_ready

const Entry := preload("res://gacha/beacon_entry.gd")
const Cabin := preload("res://home/cabin_view.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Folio := preload("res://ui/folio_art.gd")
const Badge := preload("res://roster/gallery_badge.gd")
const CHEVRON := preload("res://assets/interface/cabin_review/chevron.png")
const Objects := preload("res://home/desk_objects.gd")
const VIEW := Vector2(720,1280)
const HATCH := preload("res://home/hatch_view.gdshader")
const THROUGH := .55
const CROSSING_SECONDS := 2.20
const MAST_SECONDS := .56
const LOOK_SECONDS := .61
const SWIPE := 68.0
const DRAG_THRESHOLD := 17.0
const SHEET := {"investigation":"调查记录", "history":"行动记录", "orders":"委托",
	"notice":"通讯", "options":"设置", "town":"星见镇"}
enum Shot { OUTSIDE, PARKING, BOARDING, DESK, LOOKING, CABIN, USING, RECORDS, LEAVING, FOCUSING, FROM_MAST, HANDED_OFF }
enum Drag { NONE, HORIZONTAL, VERTICAL }

var shot := Shot.OUTSIDE
var crossing := 0.0
var focus := 0.0
var glance := 0.0
var exterior: Entry
var cabin := Cabin.new()
var inside := Control.new()
var aperture := ShaderMaterial.new()
var keys := Control.new()
var boarding := Button.new()
var paper := SubViewport.new()
var reports := Control.new()
var press_origin := Vector2.ZERO
var tracking := false
var drag := Drag.NONE
var last_pointer := Vector2.ZERO
var fingers: Dictionary[int,Vector2] = {}
var look_up := false
var activation_time := 0.0

class ObjectKey extends Button:
	var outline: PackedVector2Array
	func _has_point(point: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(point,outline)

func setup(first_shot: Shot, _deepest: int, _known: int, _total: int, credits: int,
		muted: bool, parked: Entry = null) -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	exterior = parked if parked else Entry.new()
	if not parked:
		exterior.sound_enabled = not muted
		if first_shot == Shot.OUTSIDE:
			exterior.begin_arrival()
		else:
			exterior.park(false,first_shot == Shot.FROM_MAST)
	exterior.name = "CampExterior"
	exterior.parked_again.connect(on_parked)
	add_child(exterior)
	make_paper(credits)
	add_child(cabin)
	cabin.prepare(paper.get_texture())
	aperture.shader = HATCH
	inside.name = "CabinCamera"
	inside.size = VIEW
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(inside)
	inside.draw.connect(draw_cabin)
	keys.name = "DeskObjects"
	keys.size = Objects.SIZE
	keys.scale = VIEW / Objects.SIZE
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(keys)
	for id: String in Objects.SHAPES:
		object_key(id)
	boarding.name = "BoardRover"
	boarding.size = VIEW
	boarding.accessibility_name = "进入基地车"
	boarding.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clear_button_style(boarding)
	boarding.pressed.connect(board)
	add_child(boarding)
	make_reports()
	focus = 1.0 if first_shot == Shot.FROM_MAST else 0.0
	crossing = 1.0 if first_shot == Shot.DESK else 0.0
	change_shot(first_shot)
	apply_camera()

func make_paper(credits: int) -> void:
	paper.name = "PrintedDesk"
	paper.size = Vector2i(Objects.SIZE)
	paper.disable_3d = true
	paper.gui_disable_input = true
	paper.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(paper)
	var picture := Sprite2D.new()
	picture.texture = Objects.PRINT
	picture.centered = false
	paper.add_child(picture)
	var typeface := SystemFont.new()
	typeface.font_names = PackedStringArray(["Arial","Microsoft YaHei UI","sans-serif"])
	typeface.font_weight = 750
	preload("res://ui/star_stone.gd").place(paper,Rect2(417,133,128,128))
	var balance := Label.new()
	balance.name = "Credits"
	balance.accessibility_name = "星导石"
	balance.position = Vector2(569,134)
	balance.size = Vector2(299,136)
	balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	balance.add_theme_font_override("font",typeface)
	balance.add_theme_color_override("font_color",Color("#28231c"))
	paper.add_child(balance)
	refresh_wallet(credits)


func refresh_wallet(credits: int) -> void:
	var balance := paper.get_node("Credits") as Label
	var typeface := balance.get_theme_font("font")
	balance.text = str(credits)
	var font_size := 99
	while typeface.get_string_size(balance.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>286.: font_size -= 1
	balance.add_theme_font_size_override("font_size",font_size)
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE


func clear_button_style(button: Button) -> void:
	for style in ["normal","pressed","hover","hover_pressed","focus","disabled"]:
		button.add_theme_stylebox_override(style,StyleBoxEmpty.new())

func object_key(id: String) -> void:
	var shape := Objects.outline(id)
	var rect := Objects.bounds(shape)
	var key := ObjectKey.new()
	key.name = id
	key.position = rect.position
	key.size = rect.size
	key.outline = Transform2D(0,-rect.position)*shape
	key.accessibility_name = Objects.TITLES[id]
	key.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clear_button_style(key)
	key.mouse_entered.connect(func(): cabin.desk.pointer = id)
	key.mouse_exited.connect(func():
		if cabin.desk.pointer == id: cabin.desk.pointer = "")
	key.focus_entered.connect(func():
		if not tracking: cabin.desk.keyboard = id)
	key.focus_exited.connect(func(): cabin.desk.keyboard = "")
	key.pressed.connect(choose.bind(id))
	keys.add_child(key)

func make_reports() -> void:
	reports.name = "FieldLog"
	reports.size = VIEW
	reports.hide()
	add_child(reports)
	var close := Button.new()
	close.size = VIEW
	close.accessibility_name = "合上记录"
	close.name = "CloseLog"
	clear_button_style(close)
	close.pressed.connect(close_reports)
	reports.add_child(close)
	# Fold down the same stock as the credit slip. Currency stays live and
	# the six independent buttons adopt the weight of the desk impressions.
	var slip := Control.new()
	slip.name = "Sheet"
	slip.position = Vector2(232,208)
	slip.size = Vector2(469,536)
	slip.rotation = .018
	reports.add_child(slip)
	var sheet := Rect2(-1,-3,468,539)
	Objects.Stock.place(slip,"map",Rect2(sheet.position+Vector2(5,9),sheet.size),Color("#271b18aa"))
	Objects.Stock.place(slip,"map",sheet,Color("#fff4df"))
	var icons := ["map","folder","letter","radio","gear","town"]
	var row := 0
	for id: String in SHEET:
		var key := Button.new()
		key.name = id
		key.text = SHEET[id]
		key.accessibility_name = key.text
		key.position = Vector2(12,4+86*row)
		key.size = Vector2(443,85)
		key.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		clear_button_style(key)
		key.add_theme_font_override("font",Plate.display_face())
		key.add_theme_font_size_override("font_size",38)
		for style in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
			key.add_theme_color_override(style,Plate.PEN if style=="font_color" else Plate.RUST)
		key.pressed.connect(open_report.bind(id))
		slip.add_child(key)
		Badge.icon(key,Folio.icon(icons[row]),Rect2(17,10,78,65))
		Badge.icon(key,CHEVRON,Rect2(393,28,18,30))
		if row>0: Plate.rule(slip,Vector2(24,4+86*row),413,Plate.RULE,1.6)
		row += 1

func open_report(id: String) -> void:
	if shot == Shot.RECORDS:
		change_shot(Shot.HANDED_OFF)
		selected.emit(id)

func close_reports() -> void:
	if shot == Shot.RECORDS:
		change_shot(Shot.DESK)

func board() -> void:
	if shot != Shot.OUTSIDE:
		return
	if exterior.drive_phase == Entry.DrivePhase.INACTIVE:
		change_shot(Shot.BOARDING)
	else:
		change_shot(Shot.PARKING)
		exterior.stop_drive()

func on_parked() -> void:
	if shot == Shot.PARKING:
		change_shot(Shot.BOARDING)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		match shot:
			Shot.DESK,Shot.CABIN,Shot.LOOKING: look(not look_up)
			Shot.RECORDS: close_reports()
			_: return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") and shot == Shot.OUTSIDE:
		board()
		get_viewport().set_input_as_handled()
		return
	if shot == Shot.CABIN and event is InputEventMouseButton and event.button_index in [
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_wheel(event)
		return
	# Godot sends a synthetic mouse press before the first touch. Keep it for
	# ordinary buttons (boarding, reports), but never let it start a second gesture.
	if shot in [Shot.DESK,Shot.CABIN]:
		if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
			get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
			_touch(event, get_global_transform_with_canvas().affine_inverse()*event.position)
			return
	if not fingers.is_empty(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled:
			clear_gesture()
			return
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
		if event.pressed:
			_begin_gesture(point)
		elif tracking:
			_end_gesture(point,false)
	elif event is InputEventMouseMotion and tracking:
		if move_gesture(get_global_transform_with_canvas().affine_inverse()*event.position):
			get_viewport().set_input_as_handled()

func _begin_gesture(point: Vector2) -> void:
	drag = Drag.NONE
	tracking = shot in [Shot.DESK,Shot.CABIN]
	press_origin = point
	last_pointer = point

func _end_gesture(point: Vector2, touch: bool) -> void:
	if move_gesture(point):
		get_viewport().set_input_as_handled()
	elif shot == Shot.CABIN:
		if cabin.companion.hit(cabin.lens,press_origin) and cabin.companion.hit(cabin.lens,point):
			cabin.companion.respond()
			get_viewport().set_input_as_handled()
	elif touch and shot == Shot.DESK:
		var id := _desk_at(point)
		if not id.is_empty() and id == _desk_at(press_origin): choose(id)
	clear_gesture()

func _desk_at(point: Vector2) -> String:
	for key: ObjectKey in keys.get_children():
		if key._has_point(point/keys.scale-key.position): return key.name
	return ""

func _touch(event: InputEvent, point: Vector2) -> void:
	var id: int = event.index
	if event is InputEventScreenTouch:
		if event.canceled:
			clear_gesture()
		elif event.pressed:
			fingers[id] = point
			if fingers.size() == 1:
				_begin_gesture(point)
				if shot == Shot.DESK: cabin.desk.pointer = _desk_at(point)
			else:
				# Both fingers must lift before a new tap or swipe can start.
				tracking = false
				cabin.desk.pointer = ""
		elif fingers.erase(id) and fingers.is_empty():
			cabin.desk.pointer = ""
			if tracking: _end_gesture(point,true)
			else: clear_gesture()
	elif fingers.has(id):
		var previous := fingers[id]
		fingers[id] = point
		if tracking:
			move_gesture(point)
		elif shot == Shot.CABIN and fingers.size() == 2:
			var ids := fingers.keys()
			var other := fingers[ids[1] if ids[0] == id else ids[0]]
			var ratio := maxf(4.,point.distance_to(other))/maxf(4.,previous.distance_to(other))
			cabin.zoom_by(ratio)

func _wheel(event: InputEventMouseButton) -> void:
	if event.canceled or not event.pressed: return
	if not Rect2(Vector2.ZERO,VIEW).has_point(make_input_local(event).position): return
	var amount := absf(event.factor) if event.factor != 0. else 1.
	var direction := amount if event.button_index == MOUSE_BUTTON_WHEEL_UP else -amount
	cabin.zoom_by(pow(1.12,direction))
	# Do not greet on release if the wheel took over an undecided tap.
	if tracking and drag == Drag.NONE: clear_gesture()
	get_viewport().set_input_as_handled()

func clear_gesture() -> void:
	if not fingers.is_empty(): cabin.desk.pointer = ""
	fingers.clear()
	tracking = false
	drag = Drag.NONE

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		clear_gesture()

func move_gesture(point: Vector2) -> bool:
	var motion := point-press_origin
	if drag == Drag.NONE:
		if motion.length() <= DRAG_THRESHOLD: return false
		# Lock the first deliberate direction, even if the finger doubles back.
		drag = Drag.HORIZONTAL if absf(motion.x) > absf(motion.y) else Drag.VERTICAL
		# Hide the actual key even when the swipe starts on the map or a badge.
		keys.visible = false
		cabin.desk.pointer = ""
		cabin.desk.keyboard = ""
	if drag == Drag.HORIZONTAL:
		if shot == Shot.CABIN:
			cabin.pan_by(point.x-last_pointer.x)
			last_pointer = point
	elif shot == Shot.DESK and motion.y >= SWIPE:
		look(true)
	elif shot == Shot.CABIN and motion.y <= -SWIPE:
		look(false)
	return true

func look(up: bool) -> void:
	look_up = up
	change_shot(Shot.LOOKING)

func choose(id: String) -> void:
	if shot != Shot.DESK or drag != Drag.NONE:
		return
	match id:
		"nav_operators": cue_requested.emit("cards")
		"radio", "nav_recruit": cue_requested.emit("tune")
		"depart": cue_requested.emit("paper_fold")
		"base": cue_requested.emit("tap")
		_: cue_requested.emit("page")
	cabin.desk.action = "nav_recruit" if id == "radio" else id
	activation_time = 0.0
	change_shot(Shot.USING)

func finish_action() -> void:
	var id := cabin.desk.action
	match id:
		"nav_recruit":
			change_shot(Shot.LEAVING)
		"reports":
			cabin.desk.action = ""
			cabin.desk.progress = 0
			change_shot(Shot.RECORDS)
			var slip := reports.get_node("Sheet") as Control
			slip.scale.y = .01
			create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(slip,"scale:y",1.0,.25)
		_:
			change_shot(Shot.HANDED_OFF)
			selected.emit(id)

func change_shot(next: Shot) -> void:
	clear_gesture()
	if next in [Shot.BOARDING, Shot.LEAVING]: cue_requested.emit("reel")
	if next == Shot.DESK:
		cabin.reset_pan()
		cabin.reset_zoom()
	shot = next
	keys.visible = shot == Shot.DESK
	reports.visible = shot == Shot.RECORDS
	if not keys.visible:
		cabin.desk.pointer = ""
		cabin.desk.keyboard = ""
	boarding.visible = shot == Shot.OUTSIDE
	boarding.disabled = not boarding.visible
	var outside := shot in [Shot.OUTSIDE,Shot.PARKING,Shot.FOCUSING,Shot.FROM_MAST]
	var transition := shot in [Shot.BOARDING,Shot.LEAVING]
	exterior.visible = outside or transition or shot == Shot.HANDED_OFF
	exterior.set_process(exterior.visible)
	cabin.set_active(not outside and shot != Shot.HANDED_OFF)
	inside.visible = not outside
	set_process(not outside or shot in [Shot.FROM_MAST,Shot.FOCUSING])

func _process(delta: float) -> void:
	match shot:
		Shot.DESK:
			if not tracking and not keys.visible: keys.visible = true
			cabin.desk.update_pose(delta)
			return
		Shot.RECORDS:
			cabin.desk.update_pose(delta)
			return
		Shot.USING:
			activation_time += delta
			cabin.desk.progress = minf(1.0,activation_time/Objects.DURATION[cabin.desk.action])
			cabin.desk.update_pose(delta)
			if cabin.desk.progress >= 1.0: finish_action()
			return
		Shot.LOOKING:
			glance = move_toward(glance,1.0 if look_up else 0.0,delta/LOOK_SECONDS)
			cabin.desk.update_pose(delta)
			if glance >= 1.0 or glance <= 0.0:
				change_shot(Shot.CABIN if look_up else Shot.DESK)
		Shot.CABIN:
			cabin.advance_zoom(delta)
			cabin.frame_view(1.,1.)
			return
		Shot.BOARDING:
			crossing = move_toward(crossing,1.0,delta/CROSSING_SECONDS)
			if crossing >= 1.0:
				change_shot(Shot.DESK)
				seated.emit()
		Shot.LEAVING:
			crossing = move_toward(crossing,0.0,delta/CROSSING_SECONDS)
			cabin.desk.progress = smoothstep(.59,1.0,crossing)
			if crossing < .59: cabin.desk.action = ""
			cabin.desk.update_pose(delta)
			if crossing <= 0.0:
				change_shot(Shot.FOCUSING)
		Shot.FOCUSING:
			focus = move_toward(focus,1.0,delta/MAST_SECONDS)
			if focus >= 1.0:
				apply_camera()
				change_shot(Shot.HANDED_OFF)
				beacon_ready.emit()
				return
		Shot.FROM_MAST:
			focus = move_toward(focus,0.0,delta/MAST_SECONDS)
			if focus <= 0.0: change_shot(Shot.BOARDING)
	apply_camera()

func apply_camera() -> void:
	exterior.aim_at_camp(smoothstep(0.0,THROUGH,crossing),smoothstep(0.0,1.0,focus))
	cabin.frame_view(crossing,smoothstep(0.0,1.0,glance))
	update_hatch()
	inside.queue_redraw()

# Leave the rendered cabin behind the real destination for the handoff.
# Its viewport is reused directly, with no screen readback or extra draw.
func land_on(destination: Control,id: String) -> void:
	if not is_instance_valid(destination) or destination == get_parent(): return
	if id=="base":
		var launch := preload("res://home/patrol_launch.gd").new()
		launch.name = "PatrolLaunch"
		destination.add_child(launch)
		launch.setup(self,destination.get_node("Patrol"))
		return
	var entering := destination.get_children()
	# Keep the live camera behind the new page without inheriting the book's
	# transform. Navigating away even mid-turn retires the old station.
	var host := destination.get_parent()
	reparent(host,false)
	host.move_child(self,destination.get_index())
	destination.tree_exiting.connect(queue_free,CONNECT_ONE_SHOT)
	exterior.hide()
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED
	var ease := destination.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for widget in entering:
		if widget is CanvasItem and widget.visible:
			if widget.name=="PrintedPage": continue
			var opacity: float = widget.modulate.a
			widget.modulate.a = .0
			ease.tween_property(widget,"modulate:a",opacity,.075 if id=="nav_operators" else .21)
	if id == "nav_operators":
		var index := 0
		for card: Button in destination.find_children("Pick_*","Button",true,false):
			if not card.visible: continue
			var delay := index*.024
			var origin := destination.get_global_transform()*Vector2(152+index*8,431+index*13)
			# A quick tap, page change or filter may replace all eight cards.
			# Bind to the card and move only the ink, never its touch target.
			var face := Control.new()
			face.size = card.size
			face.pivot_offset = .5*card.size
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var layers := card.get_children()
			card.add_child(face)
			for ink in layers: ink.reparent(face,false)
			face.modulate.a = 0.
			face.rotation = -.14+index*.047
			face.scale = Vector2.ONE*.68
			var flight := card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			flight.tween_property(face,"modulate:a",1.,.085).set_delay(delay)
			flight.tween_method(_fan_card.bind(weakref(face),origin),.0,1.,.34).set_delay(delay)
			flight.tween_property(face,"rotation",0.,.34).set_delay(delay)
			flight.tween_property(face,"scale",Vector2.ONE,.34).set_delay(delay)
			index += 1
		ease.tween_interval(.34+maxi(0,index-1)*.024)
	elif id == "nav_library":
		# Ease the newly opened book from the location of the spine.
		destination.pivot_offset = Vector2(520,413)
		destination.scale = Vector2.ONE*.66
		destination.rotation = -.056
		ease.tween_property(destination,"rotation",0.,.31)
		ease.tween_property(destination,"scale",Vector2.ONE,.31)
	ease.chain().tween_callback(queue_free)

func _fan_card(t: float,target: WeakRef,origin: Vector2) -> void:
	# GridContainer lays out the final slot only after land_on returns.
	var face := target.get_ref() as Control
	if not face or not face.is_inside_tree(): return
	var card := face.get_parent() as Button
	var start := card.get_global_transform().affine_inverse()*origin - face.pivot_offset
	face.position = start.lerp(Vector2.ZERO,t)

func take_beacon() -> Entry:
	exterior.parked_again.disconnect(on_parked)
	remove_child(exterior)
	return exterior

func update_hatch() -> void:
	if crossing <= .10 or crossing >= THROUGH:
		inside.material = null
		return
	var door := exterior.hatch_corners()
	var bounds := Rect2(door[0],Vector2.ZERO)
	var planes := PackedVector3Array()
	for i in 4:
		bounds = bounds.expand(door[i])
		var edge := door[(i+1)%4]-door[i]
		var inward := Vector2(-edge.y,edge.x).normalized()
		planes.append(Vector3(inward.x,inward.y,-inward.dot(door[i])))
	# Uniform framing in screen space. Reach 1:1 before the nearest jamb
	# leaves the screen, then let the cabin's perspective camera take over.
	var span := minf(1.,maxf(bounds.size.x/VIEW.x,bounds.size.y/VIEW.y))
	var centre := bounds.get_center().lerp(VIEW*.5,smoothstep(.35,.9,span))
	aperture.set_shader_parameter("planes",planes)
	aperture.set_shader_parameter("centre",centre/VIEW)
	aperture.set_shader_parameter("magnification",span*(1.+span*(1.-span)))
	aperture.set_shader_parameter("reveal",smoothstep(.10,.22,crossing))
	aperture.set_shader_parameter("penumbra",clampf(bounds.size.x*.084,2.,42.))
	inside.material = aperture

func draw_cabin() -> void:
	if crossing > .10:
		inside.draw_texture_rect(cabin.get_texture(),Rect2(Vector2.ZERO,VIEW),false)
