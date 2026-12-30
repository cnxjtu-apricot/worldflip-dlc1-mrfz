extends RefCounted

const Paper := preload("res://ui/ship_plate.gd")
const TITLES := {"base_volume":"基地", "battle_volume":"作战", "music_volume":"音乐", "sfx_volume":"音效"}

static func level(data: Dictionary, id: String) -> int:
	var raw: Variant = data.get(id, 100)
	return clampi(int(raw), 0, 100) if raw is int or raw is float else 100


static func set_gain(bus: StringName, amount: int, silent := false) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(.0001, amount * .01)))
	AudioServer.set_bus_mute(index, amount == 0 or silent)


static func mix_for(profile: Dictionary, combat: bool) -> void:
	set_gain(&"Master", level(profile, "battle_volume" if combat else "base_volume"), profile.get("muted", false) == true)
	set_gain(&"Music", level(profile, "music_volume"))
	set_gain(&"Effects", level(profile, "sfx_volume"))


static func slider(app, key: String, area: Rect2, mobile: bool) -> HSlider:
	var title: String = TITLES[key]
	var rail := HSlider.new()
	rail.name = key
	rail.accessibility_name = "基地与寻访音量" if key == "base_volume" else title + "音量"
	rail.value = level(app.profile, key)
	rail.scrollable = false
	for part in ["slider", "grabber_area", "grabber_area_highlight"]:
		var color: Color = {"slider":Color("#b99e79"), "grabber_area":Paper.CLOTH, "grabber_area_highlight":Paper.RUST}[part]
		var style := Paper.style(color, Color.TRANSPARENT)
		style.content_margin_top = 6.
		style.content_margin_bottom = 6.
		style.set_corner_radius_all(6)
		rail.add_theme_stylebox_override(part, style)
	rail.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	rail.add_theme_constant_override("center_grabber", 1)
	var label_box := Rect2(area.position, Vector2(90, 38))
	var number_box := Rect2(area.end.x-91, area.position.y, 91, 38)
	if mobile:
		label_box = Rect2(area.position.x-87, area.position.y, 80, area.size.y)
		number_box = Rect2(area.end.x+5, area.position.y, 99, area.size.y)
	else:
		area.position.y += 36
		area.size.y -= 36
	app.caption(title, label_box, 27, Paper.CLOTH, true)
	var number: Label = app.caption("%d%%" % rail.value, number_box, 26, Paper.RUST, true)
	app.place(rail, area)
	rail.value_changed.connect(func(v: float):
		number.text = "%d%%" % v
		if key == "music_volume": set_gain(&"Music", int(v))
		if key == "sfx_volume": set_gain(&"Effects", int(v))
	)
	rail.drag_ended.connect(func(changed: bool):
		if not changed: return
		if mobile:
			var before: Dictionary = app.wallet_before()
			app.profile[key] = int(rail.value)
			if not app.commit_wallet(before):
				rail.value = level(app.profile, key)
				mix_for(app.profile, false)
				return
		if key == "sfx_volume": app.sound.cue("ready", 0., 3.)
	)
	return rail
