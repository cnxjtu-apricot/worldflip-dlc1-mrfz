extends ScrollContainer
## One touch owner for cards, inspect buttons, recruitment and swaps. A pull
## can start on a button without opening a dossier or spending a voucher.
const DEAD_ZONE := 12.
var pointer := -1
var origin := Vector2.ZERO
var offset := 0
var dragged := false
var target: Button

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var simulated := event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION
	if not simulated and not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	var inside := Rect2(Vector2.ZERO,size).has_point(at)
	if simulated:
		# The emulated press arrives before the first native touch. All other
		# buttons outside the list still use the normal Godot GUI input path.
		if pointer >= 0 or (inside and event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
		return
	if pointer < 0:
		if not inside or not event is InputEventScreenTouch or not event.pressed or event.canceled: return
		pointer = event.index
		origin = at
		offset = scroll_vertical
		dragged = false
		target = _button_at(event.position)
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event.index != pointer:
		if event is InputEventScreenTouch and event.pressed: target = null
		return
	if event is InputEventScreenTouch and event.canceled:
		_cancel()
		return
	if at.distance_to(origin) > DEAD_ZONE: dragged = true
	if dragged: scroll_vertical = offset + roundi(origin.y-at.y)
	if event is InputEventScreenTouch and not event.pressed:
		var button := target
		_cancel()
		if not dragged and inside and is_instance_valid(button) and button == _button_at(event.position):
			button.pressed.emit()

func _button_at(point: Vector2) -> Button:
	for button: Button in find_children("*","Button",true,false):
		if button.disabled or not button.is_visible_in_tree() or button.mouse_filter == MOUSE_FILTER_IGNORE: continue
		var local := button.get_global_transform_with_canvas().affine_inverse()*point
		if Rect2(Vector2.ZERO,button.size).has_point(local): return button
	return null

func _cancel() -> void:
	pointer = -1
	target = null

func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_cancel()
