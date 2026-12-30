extends RefCounted
## Edit the same three one-to-one bindings consumed by the battle.
const Map := preload("res://battle/touch_map.gd")
const Paper := preload("res://ui/ship_plate.gd")
const NAMES := {"dash":"冲刺","lpaddle":"左板","rpaddle":"右板"}

static func populate(app) -> void:
	var value := Map.normalize(app.profile.get("touch"))
	const Mixer := preload("res://ui/audio_settings.gd")
	var sound := "已静音" if app.profile.get("muted",false) else "声音开启"
	app.action(sound,Rect2(63,248,156,93),app.toggle_sound,Paper.GOLD).name = "Mute"
	Mixer.slider(app, "music_volume", Rect2(316,222,239,72), true)
	Mixer.slider(app, "sfx_volume", Rect2(316,298,239,72), true)
	Paper.rule(app.screen,Vector2(61,378),598)
	app.caption("战斗触控",Rect2(62,402,200,75),31)
	for i in 2:
		var mode: String = ["original","split"][i]
		var next := value.duplicate()
		next.mode = mode
		var key: Button = app.action(["原作联动","分区操作"][i],Rect2(288+187*i,402,179,75),app.change_controls.bind(next))
		key.name = "TouchMode_" + mode
		Paper.imprint(key,Paper.CLOTH,mode == value.mode)
	if value.mode == "split":
		_regions(app,value)
	else:
		app.caption("按住战场",Rect2(80,540,223,74),29,Paper.CLOTH)
		app.caption("同时抬起两块弹板",Rect2(330,540,340,74),27)
		Paper.rule(app.screen,Vector2(80,635),554)
		app.caption("空中轻点",Rect2(80,658,223,74),29,Paper.CLOTH)
		app.caption("地面队伍冲刺",Rect2(330,658,340,74),27)
		app.caption("点按坡道入口可引导队伍上桥",Rect2(80,748,565,64),24,Paper.PENCIL)
	Paper.rule(app.screen,Vector2(61,853),598)
	app.caption("手动技能",Rect2(62,879,200,64),31)
	app.caption("长按预览   ·   回中或下滑取消",Rect2(296,879,367,64),23,Paper.CLOTH)
	for i in 3:
		app.caption(Map.GESTURES[i],Rect2(60+200*i,962,199,60),32,Paper.RUST,true)
		app.caption("第 %d 位" % (i+1),Rect2(60+200*i,1023,199,46),24,Paper.PEN,true)
	app.caption("也可直接点按已就绪的干员头像",Rect2(61,1107,598,53),23,Paper.PENCIL,true)

static func _regions(app,value: Dictionary) -> void:
	for i in Map.REGIONS.size():
		var region: String = Map.REGIONS[i]
		var y := 498 + 77*i
		app.caption(Map.TITLES[region],Rect2(64,y,170,71),25)
		for j in Map.ACTIONS.size():
			var action: String = Map.ACTIONS[j]
			var key: Button = app.action(NAMES[action],Rect2(251+138*j,y,128,71),
				app.change_controls.bind(Map.swap(value,region,action)))
			key.name = "Bind_" + region + "_" + action
			key.accessibility_name = Map.TITLES[region] + "  " + NAMES[action]
			Paper.imprint(key,Paper.PENCIL,value[region] == action)
	app.caption("上下分界",Rect2(64,749,170,75),25)
	var reading: Label = app.caption("%d%%" % roundi(value.split*100),Rect2(552,749,102,75),26,Paper.RUST,true)
	var slider := HSlider.new()
	slider.name = "TouchSplit"
	slider.accessibility_name = "上方区域高度"
	slider.min_value = 50
	slider.max_value = 82
	slider.step = 1
	slider.scrollable = false
	slider.value = roundi(value.split*100)
	slider.modulate = Paper.CLOTH
	app.place(slider,Rect2(250,749,284,75))
	slider.value_changed.connect(func(percent: float):
		reading.text = "%d%%" % int(percent)
		value.split = percent / 100.
		app.profile.touch = value
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): app.save())
	slider.drag_ended.connect(func(changed: bool):
		if changed: app.save())
