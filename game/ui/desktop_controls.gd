extends Node
## Remapping stays in the draft until the saved profile has been committed.
const Art := preload("res://ui/folio_art.gd")
const Paper := preload("res://ui/ship_plate.gd")
const Mixer := preload("res://ui/audio_settings.gd")
const ROWS := [
	["左右弹板",[KEY_A,KEY_D]],["冲刺",[KEY_SPACE]],["切换小队",[KEY_1,KEY_2,KEY_3,KEY_4]],
	["手动技能",[KEY_Q,KEY_W,KEY_E]],["部署栏",[KEY_TAB]],["暂停",[KEY_ESCAPE]]
]
const KEYNAMES := {KEY_SPACE:"Space",KEY_TAB:"Tab",KEY_ESCAPE:"Esc",KEY_LEFT:"左",KEY_RIGHT:"右",KEY_UP:"上",KEY_DOWN:"下"}
static var current := {}
var app: Control
var bindings := {}
var waiting := 0
var caps := {}
var volume := {}
var silent := false
var power: Button

static func normalize(value: Variant) -> Dictionary:
	var result := {}
	for row in ROWS:
		for key in row[1]:
			result[str(key)] = key
	if not value is Dictionary: return result
	var used := []
	for id in result:
		var code: Variant = value.get(id)
		if not (code is int or code is float) or not _allowed(int(code)) or int(code) in used:
			return result
		used.append(int(code))
	for id in result: result[id]=int(value[id])
	return result

static func _allowed(code: int) -> bool:
	return code in KEYNAMES or (code>=KEY_A and code<=KEY_Z) or (code>=KEY_0 and code<=KEY_9) or (code>=KEY_F1 and code<=KEY_F12)

static func activate(profile: Dictionary) -> void:
	current.clear()
	var options := normalize(profile.get("keyboard"))
	for key in options: current[options[key]]=int(key)

static func translate(code: int) -> int:
	return code if current.is_empty() else int(current.get(code,KEY_NONE))

static func keycap(action: int) -> String:
	var code: Variant=current.find_key(action)
	if code==null: code=action
	return str(KEYNAMES.get(code,OS.get_keycode_string(int(code))))

static func mix_for(profile: Dictionary, combat: bool) -> void:
	Mixer.mix_for(profile, combat)

func setup(host: Control) -> void:
	app=host
	bindings=normalize(app.profile.get("keyboard"))
	silent=bool(app.profile.get("muted",false))
	var printed := preload("res://ui/printed_screen.gd")
	printed.draw(app,"keyboard")
	printed.title(app,"基地设置",app.home)
	power=printed.command(app,"Mute","",Rect2(457,99,212,75),_toggle,29,Paper.CLOTH)
	power.name="Mute"
	var keys := ["base_volume", "battle_volume", "music_volume", "sfx_volume"]
	for i in keys.size():
		var area := Rect2(262 + (i % 2)*212, 189 + (i / 2)*91, 182, 87)
		volume[keys[i]] = Mixer.slider(app, keys[i], area, false)
	volume.base_volume.value_changed.connect(func(v: float): Mixer.set_gain(&"Master", int(v), silent))
	app.caption("战斗按键",Rect2(225,388,271,84),42)
	printed.command(app,"ResetKeys","重置",Rect2(507,392,166,70),_reset,33,Paper.PEN,53)
	# Printed key centres on the 720×1280 canvas. All keys keep at least a 70px hit area.
	var centers := [[437,536],[527],[417,492,566,641],[431,525,620],[523],[482]]
	var heights := [520,618,715,809,908,1008]
	var widths := [95,276,72,90,263,181]
	for i in ROWS.size():
		var y: int=heights[i]
		app.caption(ROWS[i][0],Rect2(222,y-37,165,75),33)
		for j in centers[i].size():
			var id: int=ROWS[i][1][j]
			var width: int=widths[i]
			var key:=printed.command(app,"Bind_"+str(id),"",Rect2(centers[i][j]-width*.5,y-36,width,72),_select.bind(id),37,Paper.PEN)
			key.focus_mode=Control.FOCUS_NONE
			key.accessibility_name=ROWS[i][0]+str(j+1)
			caps[id]=key
	printed.command(app,"SaveKeyboard","保存设置",Rect2(66,1083,588,117),_commit,53,Paper.INK,133)
	_refresh()

func _toggle() -> void:
	silent=not silent
	Mixer.set_gain(&"Master", int(volume.base_volume.value), silent)
	_refresh()

func _reset() -> void:
	bindings=normalize({})
	waiting=0
	_refresh()

func _select(key: int) -> void:
	waiting=key if waiting!=key else 0
	_refresh()

func _refresh() -> void:
	power.text="已静音" if silent else "声音开启"
	power.accessibility_name=power.text
	for id in caps:
		var b: Button=caps[id]
		var code: int=bindings[str(id)]
		b.text="…" if waiting==id else str(KEYNAMES.get(code,OS.get_keycode_string(code)))
		b.add_theme_font_size_override("font_size",mini(40,int((b.size.x-5.)/maxf(1.,b.text.length()*.7))))
		b.accessibility_description="等待输入" if waiting==id else b.text
		for state in ["normal","hover","pressed"]:
			var tone := Paper.RUST if waiting==id or state!="normal" else Paper.PEN
			b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",tone)

func _input(event: InputEvent) -> void:
	if not waiting or not app.screen.is_ancestor_of(self) or not event is InputEventKey: return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return
	var code: int=event.keycode
	if not _allowed(code): return
	# Swap occupied bindings so a key never launches two actions at once.
	var old: int=bindings[str(waiting)]
	var other: Variant=bindings.find_key(code)
	if other!=null: bindings[other]=old
	bindings[str(waiting)]=code
	waiting=0
	_refresh()

func _commit() -> void:
	var previous: Dictionary=app.wallet_before()
	app.profile.keyboard=bindings.duplicate()
	app.profile.muted=silent
	for key in volume: app.profile[key]=int(volume[key].value)
	if not app.commit_wallet(previous):
		mix_for(app.profile, false)
		return
	activate(app.profile)
	app.home()
