extends Control

const Run := preload("res://route.gd")
const Store := preload("res://store.gd")
const Away := preload("res://home/offline_credit.gd")
const Training := preload("res://roster/training.gd")
const PatrolDrops := preload("res://home/patrol_rewards.gd")
const Watch := preload("res://home/watch_station.gd")
const Beacon := preload("res://gacha/beacon_entry.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Marks := preload("res://ui/interface_marks.gd")
const Operators := preload("res://battle/trial_operators.gd")
const TouchMap := preload("res://battle/touch_map.gd")
const Desktop := preload("res://ui/desktop_controls.gd")
const Folio := preload("res://ui/expedition_folio.gd")
const BRIEFING := [
	["几公里以后","both","才开了几公里，森林就变成了海岸，接着又是沙漠。博士还在看地图。\n咦？前面好像有声音……"],
	["迷宫里的晚餐","chef","刚才还喊着准备战斗，转眼间，阿尔克就给我们盛起了汤。\n我还没念完扫描结果，博……博士，您已经吃上了！？"],
	["杂波里的回应","orbsignal","联络本岛的信标一直只有杂波。史黛拉小姐拿出了一颗星导石。\n好漂亮……诶，等下，信标有反应了！"],
	["限量款的杯面","smirk","终于接通本岛了！凯尔希医生已经向信标坐标投放了人事档案。\n博士还惦记着刚泡好的杯面。嗯……医生说，味道确实不错。"],
	["上车，一起出发！","askride_yes","莱特说，信号尽头的世界弹射器也许能送我们回家。公会的委托也在那儿！\n博士说：“求之不得！上车，出发！”"]
]
const RESET := Plate.DEEP
const PLATE := Plate.PANEL
const EDGE := Plate.EDGE
const INK := Plate.PEN
const ASH := Plate.PENCIL
const CYAN := Plate.CLOTH
const GOLD := Plate.GOLD
const RED := Plate.RUST
const DEPARTURE_ORDER := [
	"char_123_fang","char_124_kroos","char_278_orchid"

]

const Selector := preload("res://roster/selector.gd")
const Shortlist := preload("res://roster/shortlist.gd")
var opening_list := Shortlist.new()
var voucher_list := Shortlist.new()
var reserve_list := Shortlist.new()
var campaign:=preload("res://journey/campaign.gd").new()
var team_book := preload("res://roster/team_book.gd").new()
const Mastery := preload("res://roster/mastery.gd")
var roster: Array = []
var profile: Dictionary
var run: Dictionary
var screen: Control
var stage: Control
var page := ""
var sound := preload("res://audio/soundscape.gd").new()
var failure: Label
var initial_leader := ""
var initial_module := ""
var departure_order: Array = []
var opening_slot := 0
var enrollment := preload("res://ui/recruit_sheet.gd").new()
var starting_orders := {}
var landing_supply := false
var gacha: Control
var visual_error := ""
var smoke_mode := false
var desk_visited := false
var watch_bookmark := {}
var region_origin := Callable()
var briefing_origin := Callable()
var lesson: CanvasLayer
var page_back := Callable()
var last_mobile_back := -1000
var mobile := TouchMap.mobile()
var phone_trim: CanvasLayer
var _offline_gain:=0
var _carried_gain:=0
var _suspended:=false
var _next_pulse:=0

func _ready() -> void:
	if mobile:
		get_tree().quit_on_go_back = false
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		size = Vector2(720,1280)
		clip_contents = true
		phone_trim = preload("res://ui/phone_trim.gd").new()
		add_child(phone_trim)
		get_viewport().size_changed.connect(_fit_phone)
		_fit_phone()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	theme = make_theme()
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/roster.json"))
	if value is Array:
		roster = value
	profile = Store.read()
	Run.migrate_relics(profile)
	profile.get_or_add("gacha_credits", 1500)
	profile.get_or_add("gacha_owned", {})
	profile.get_or_add("gacha_serial", 0)
	profile.get_or_add("gacha_seed",randi())
	Desktop.activate(profile)
	add_child(sound)
	run = profile.run
	migrate_run_roster()
	if not smoke_mode:
		var at:=Away.now()
		Away.recover(profile,at)
		_apply_absence(at)
	home()

func _fit_phone() -> void:
	# Keep the physical playfield, touch regions and lesson on one canvas.
	var viewport := get_viewport()
	var safe := viewport.get_visible_rect()
	if OS.has_feature("android"):
		var physical := Rect2(DisplayServer.get_display_safe_area())
		var inset := safe.intersection(viewport.get_screen_transform().affine_inverse() * physical)
		if inset.has_area(): safe = inset
	if not safe.has_area(): return
	var factor := minf(safe.size.x / size.x,safe.size.y / size.y)
	viewport.canvas_transform = Transform2D(0,Vector2.ONE * factor,0,safe.get_center() - size * factor * .5)
	phone_trim.fit(viewport.canvas_transform * Rect2(Vector2.ZERO,size))
	if lesson != null: lesson.transform = viewport.canvas_transform

func _input(event: InputEvent) -> void:
	# Native gestures have already reached the child controls. Standard menu
	# buttons receive only the primary emulated mouse, never both streams.
	if page != "battle" and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()

func _real_account() -> Dictionary:
	if is_instance_valid(lesson) and lesson.kept.has("profile"):
		return lesson.kept.profile
	return profile


func _apply_absence(at: int) -> void:
	var account:=_real_account()
	var received:=Away.settle(account,at)
	var old:=PatrolDrops.migrate(account)
	_offline_gain+=received
	_carried_gain+=old
	# Keep the time cursor and the result atomic, including across forced exits.
	if not smoke_mode and not Store.save(account):
		visual_error="星导石尚未保存，请检查存储空间。"
		if is_instance_valid(failure): failure.text=visual_error
	elif not smoke_mode: _next_pulse=0
	if lesson!=null or not is_instance_valid(screen): return
	if page=="home":
		var station:=screen.get_node_or_null("WatchStation") as Watch
		if station: station.refresh_wallet(int(account.gacha_credits))
	elif page=="gacha" and is_instance_valid(gacha):
		gacha.refresh_wallet(int(account.gacha_credits))
	_report_absence()


func _report_absence() -> void:
	if lesson!=null or _offline_gain+_carried_gain==0 or not is_instance_valid(screen): return
	if page=="home":
		var station:=screen.get_node_or_null("WatchStation") as Watch
		if not station or station.shot!=Watch.Shot.DESK: return
	var notice:=Control.new()
	notice.name="AbsenceReceipt"
	notice.z_index=650
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var lines:=2 if _offline_gain>0 and _carried_gain>0 else 1
	var h:=38.+lines*51.
	place(notice,Rect2(139,175,442,h))
	Plate.Print.place(notice,"paper",Rect2(0,0,442,h))
	var y:=17
	const Badge:=preload("res://roster/gallery_badge.gd")
	const Print:=preload("res://ui/printed_screen.gd")
	for row in [["overnight",_offline_gain],["swords",_carried_gain]]:
		if row[1]<=0: continue
		var night: bool=row[0]=="overnight"
		var mark:=Badge.icon(notice,Badge.art(row[0]),Rect2(33,y+1,47,47))
		mark.accessibility_name="离线收益" if night else "上次巡剿结余"
		preload("res://ui/star_stone.gd").place(notice,Rect2(93,y+5,43,43))
		var amount:=Print.label(self,"+%d"%int(row[1]),Rect2(147,y,145 if night else 249,51),33,Plate.CLOTH,false,notice)
		amount.accessibility_name=mark.accessibility_name+" "+amount.text+" 星导石"
		if night:
			var hourly:=Away.Progress.rate(_real_account())
			var rate:=Print.label(self,"%d/h"%hourly,Rect2(288,y,123,51),27,Plate.PENCIL,true,notice)
			rate.accessibility_name="每小时 %d 星导石"%hourly
		y+=51
	_offline_gain=0
	_carried_gain=0
	var tween:=notice.create_tween()
	tween.tween_property(notice,"position:y",196.,.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.8)
	tween.tween_property(notice,"modulate:a",0.,.3)
	tween.tween_callback(notice.queue_free)


func _checkpoint(at: int) -> void:
	var account:=_real_account()
	Away.mark(account,at)
	if not smoke_mode:
		if not Store.save(account):
			visual_error="无法记录离线时间，请检查存储空间。"
			if is_instance_valid(failure): failure.text=visual_error
		else:
			# Invalidate even if the pause and the last save shared a millisecond.
			Away.pulse({},0)


func _process(_delta: float) -> void:
	if smoke_mode or _suspended: return
	var tick:=Time.get_ticks_msec()
	if tick<_next_pulse: return
	Away.pulse(_real_account(),Away.now())
	_next_pulse=tick+Away.PULSE_MS


func _notification(what: int) -> void:
	if not is_node_ready() or profile.is_empty(): return
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if not _suspended:
			_suspended=true
			sound.suspend(true)
			_checkpoint(Away.now())
	elif what==NOTIFICATION_APPLICATION_RESUMED and _suspended:
		_suspended=false
		sound.suspend(false)
		_apply_absence(Away.now())
	if not mobile: return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		mobile_back()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_fit_phone.call_deferred()

func mobile_back() -> void:
	# Android may deliver two callbacks for a single navigation gesture.
	var now := Time.get_ticks_msec()
	if now - last_mobile_back < 250: return
	last_mobile_back = now
	var filters=screen.find_child("PersonnelFilter",true,false) if is_instance_valid(screen) else null
	if filters and filters.visible:
		filters.cancel()
		return
	if lesson != null:
		lesson.finish()
	elif page == "battle":
		stage.handle_back()
	elif page == "home":
		var station := screen.get_node("WatchStation") as Watch
		match station.shot:
			Watch.Shot.RECORDS: station.close_reports()
			Watch.Shot.OUTSIDE: station.board()
			Watch.Shot.LOOKING, Watch.Shot.CABIN: station.look(false)
	elif page == "gacha":
		if gacha._rules: gacha._close_rules()
		elif gacha._mode in ["channel","directory","offer"]: gacha.close_book()
		elif gacha._mode in ["movie","bag","dossier"]: gacha._show_results()
		elif gacha._mode == "results": gacha._show_counter()
		elif gacha._mode == "counter" and not gacha._pending: gacha.back_requested.emit()
	elif page_back.is_valid():
		page_back.call()

func make_theme() -> Theme:
	var result := Theme.new()
	result.default_font = Plate.body_face()
	result.default_font_size = 24
	result.set_color("font_color","Label",Plate.INK)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		result.set_color(state,"Button",Plate.INK)
	result.set_color("font_disabled_color","Button",Plate.MUTED.darkened(0.32))
	result.set_stylebox("normal", "Button", box(PLATE, EDGE))
	result.set_stylebox("hover", "Button", box(Plate.LIFT,Plate.CYAN))
	result.set_stylebox("pressed", "Button", box(Plate.CLOTH,Plate.CYAN))
	result.set_stylebox("focus", "Button", box(Color.TRANSPARENT,Plate.CYAN))
	result.set_stylebox("disabled", "Button", box(Plate.DEEP,EDGE.darkened(0.45)))
	return result

func box(fill: Color, stroke: Color) -> StyleBox:
	return Plate.style(fill, stroke)

func place(widget: Control, rect: Rect2, parent: Control = null) -> void:
	widget.position = rect.position
	widget.size = rect.size
	(screen if parent == null else parent).add_child(widget)

func caption(value: String, rect: Rect2, sz: int = 23, ink: Color = INK, center: bool = false, parent: Control = null) -> Label:
	var widget := Label.new()
	widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	widget.text = value
	widget.add_theme_font_size_override("font_size",sz)
	if sz >= 27:
		widget.add_theme_font_override("font",Plate.display_face())
	widget.add_theme_color_override("font_color",ink)
	widget.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		widget.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(widget,rect,parent)
	return widget

func action(value: String, rect: Rect2, callback: Callable, accent := Color.TRANSPARENT, allowed := true, parent: Control = null) -> Button:
	var widget := Button.new()
	widget.text = value
	widget.clip_text = true
	widget.disabled = not allowed
	if accent == GOLD:
		Plate.stamp(widget)
	else:
		Plate.imprint(widget,RED if accent == RED else CYAN)
	widget.add_theme_font_size_override("font_size",28 if rect.size.y >= 80 else 24)
	widget.pressed.connect(sound.cue.bind("tap"))
	widget.pressed.connect(callback)
	place(widget,rect,parent)
	return widget

func picture(texture: Texture2D, rect: Rect2, parent: Control = null, tint := Color.WHITE) -> void:
	var graphic := TextureRect.new()
	graphic.texture = texture
	graphic.modulate = tint
	graphic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	graphic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	graphic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(graphic,rect,parent)

func begin_page(next: String) -> void:
	var opening := page != next and not (page=="home" and next=="catalog")
	page_back = Callable()
	page = next
	Desktop.mix_for(profile,next in ["battle","patrol"])
	sound.visit(next)
	if is_instance_valid(screen):
		var previous := screen.get_node_or_null("WatchStation") as Watch
		if previous: watch_bookmark = previous.cabin.companion.bookmark()
		screen.hide()
		screen.queue_free()
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	if lesson!=null: move_child(lesson,-1)
	if next not in ["home","patrol","academy","battle","map","region","gallery","gacha","end","shop","starter","voucher","catalog","investigation","orders","event","briefing"] and (next!="settings" or mobile):
		var paper := "record"
		var inset := paper_inset()
		var bounds := Rect2(6,-255,708,1521)
		if inset > 0:
			bounds = Rect2(6,12,708,1113)
		Plate.document(screen,paper,bounds)
		if opening:
			Plate.settle(screen)
	failure = caption(visual_error,Rect2(26,1235,666,40),20,Plate.INK,true)
	failure.z_index = 10

func paper_inset() -> int:
	if mobile and page == "settings": return 0
	return 168 if page in ["abort","bulletin"] else 0

func header(title: String, detail: String, back: Callable = Callable()) -> void:
	page_back = back
	var top := (73 if page == "catalog" else 121) + paper_inset()
	var left := 66 if page == "catalog" else 0
	if back.is_valid():
		var key := action("返回",Rect2(48+left,top,70,70),back)
		key.accessibility_name = "返回"
		Plate.return_key(key)
	caption(title,Rect2(127+left if back.is_valid() else 63,top-1,510,70),43)
	if not detail.is_empty():
		caption(detail,Rect2(60,top+75,600,44),23,ASH)
	Plate.rule(screen,Vector2(60+left,top+78 if detail.is_empty() else top+129),600-left,INK,3)

func info_row(y: float, name: String, detail: String, accent: Color = INK) -> void:
	caption(name,Rect2(64,y,594,53),31,accent)
	wrapped(detail,Rect2(65,y+58,586,36),24,ASH)

func wrapped(value: String, rect: Rect2, size_px: int, ink: Color, parent: Control = null) -> Label:
	var label := caption("",rect,size_px,ink,false,parent)
	label.add_theme_font_override("font",Plate.body_face())
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing",4)
	label.text = value
	return label

# Capture only once before mutating both expedition and permanent balances.
func wallet_before() -> Dictionary:
	var copy:=profile.duplicate(true)
	if not is_same(profile.get("run"),run): copy.run=run.duplicate(true)
	return copy


func commit_wallet(before: Dictionary) -> bool:
	if save(): return true
	profile=before
	run=profile.run
	return false


func commit_run(before: Dictionary) -> bool:
	if save(): return true
	run=before
	profile.run=run
	return false


func save() -> bool:
	if lesson!=null: return true
	profile.run = run
	var prev_depth: Variant=profile.get("deepest_floor")
	var prev_seen: Variant=profile.discovered_relics.duplicate() if profile.get("discovered_relics") is Array else null
	remember_exploration()
	if smoke_mode:
		return true
	var old_seen: Variant=profile.get("offline_seen_ms")
	if not _suspended: Away.mark(profile,Away.now())
	if Store.save(profile):
		_next_pulse=0
		if not visual_error.is_empty() and is_instance_valid(failure) and failure.text==visual_error: failure.text=""
		visual_error = ""
		return true
	if old_seen==null: profile.erase("offline_seen_ms")
	else: profile.offline_seen_ms=old_seen
	if prev_depth==null: profile.erase("deepest_floor")
	else: profile.deepest_floor=prev_depth
	if prev_seen==null: profile.erase("discovered_relics")
	else: profile.discovered_relics=prev_seen
	if page=="gacha":
		# The counter and voucher receipt have their own retry messages.
		visual_error=""
		if is_instance_valid(failure): failure.text=""
		return false
	visual_error = "无法保存调查，请检查存储空间和目录权限。"
	if is_instance_valid(failure):
		failure.text = visual_error
	return false

func home() -> void:
	show_watch(Watch.Shot.DESK if desk_visited else Watch.Shot.OUTSIDE)

func show_watch(first_shot: Watch.Shot, parked: Beacon = null) -> void:
	begin_page("home")
	sound.select("road" if first_shot == Watch.Shot.OUTSIDE else "desk")
	remember_exploration()
	var station := Watch.new()
	station.name = "WatchStation"
	place(station,Rect2(0,0,720,1280))
	station.seated.connect(func(): desk_visited = true)
	station.seated.connect(_report_absence)
	station.cue_requested.connect(_desk_cue)
	station.selected.connect(desk_destination)
	station.beacon_ready.connect(show_beacon_counter.bind(station), CONNECT_ONE_SHOT)
	station.setup(first_shot,int(profile.deepest_floor),curio_book.found(profile,run).size(),
		Run.RELICS.filter(curio_book.in_pool).size(),int(profile.gacha_credits),bool(profile.get("muted",false)),parked)
	station.cabin.companion.restore(watch_bookmark)
	if first_shot==Watch.Shot.DESK: _report_absence()

func _desk_cue(id: String) -> void:
	if page != "home": return
	if id == "reel": sound.select("desk")
	sound.cue(id)

func desk_destination(id: String) -> void:
	if page != "home":
		return
	var previous := screen.get_node_or_null("WatchStation") as Watch
	match id:
		"base": patrol()
		"nav_operators": gallery()
		"nav_library": catalog()
		"depart": region_from(home)
		"notice": bulletin()
		"investigation": investigation()
		"history": history()
		"options": settings()
		"town": town()
		"orders": orders()
	if previous and id in ["nav_operators","nav_library","depart","base"]:
		previous.land_on(screen,id)

func patrol() -> void:
	begin_page("patrol")
	var party := preload("res://home/patrol.gd").new()
	party.name="Patrol"
	place(party,Rect2(0,0,720,1280))
	page_back=party.recall
	party.setup(self)


func show_beacon_counter(station: Watch) -> void:
	open_gacha(back_from_camp,"返回工作台",station.take_beacon())

func back_from_camp() -> void:
	show_watch(Watch.Shot.FROM_MAST, gacha.take_parked_beacon())

func remember_exploration() -> void:
	var deepest := maxi(int(profile.get("deepest_floor",0)),int(run.get("floor",0)))
	for receipt in profile.history:
		deepest = maxi(deepest,int(receipt.get("floor",0)))
	profile.deepest_floor = deepest
	var known: Array = profile.get("discovered_relics",[])
	for id in run.get("relics",[]):
		if not known.has(id):
			known.append(id)
	profile.discovered_relics = known

func bulletin() -> void:
	begin_page("bulletin")
	header("通讯","",home)
	picture(preload("res://home/art/radio_dish.webp"),Rect2(75,395,185,206))
	caption("先遣队来讯",Rect2(285,418,370,60),38)
	caption("摇曳的迷宫",Rect2(287,486,370,43),25,ASH)
	if not profile.history.is_empty():
		var latest: Dictionary = profile.history[0]
		Plate.rule(screen,Vector2(65,625),590)
		caption(str(latest.reason) + "    " + Run.depth_label(int(latest.floor)),Rect2(64,654,370,60),26)
		action("查看行动记录",Rect2(446,649,202,72),history.bind(bulletin))
	action("调阅先遣队通讯",Rect2(158,837,404,94),read_briefing.bind(bulletin),GOLD)

func investigation() -> void:
	Folio.investigation(self)

func gallery(back := Callable(), operator_id := "", view_state := {}) -> void:
	begin_page("gallery")
	var script: Script = load("res://roster/gallery.gd")
	var gallery_view: Control = script.new()
	screen.add_child(gallery_view)
	gallery_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if view_state.get("debrief",false):
		gallery_view.back_requested.connect(reward_page)
		gallery_view.advance_requested.connect(back)
	else: gallery_view.back_requested.connect(back if back.is_valid() else home)
	page_back = gallery_view._go_back
	gallery_view.practice_requested.connect(operator_practice.bind(back))
	gallery_view.loan_requested.connect(_choose_loan)
	var source := roster
	if view_state.get("loan",false): source = _loan_candidates()
	if view_state.get("support_only",false) and not operator_id.is_empty():
		source = roster.filter(func(op): return op.id==operator_id and op.get("special",false) and run.get("loan","")==operator_id and operator_id in run.get("team",[]))
	gallery_view.profile = profile
	view_state=view_state.duplicate(true)
	if lesson==null and not view_state.get("loan",false) and not view_state.get("support_only",false) and not view_state.get("debrief",false) and (operator_id.is_empty() or not view_state.get("direct",true)):
		view_state["can_form"]=true
		gallery_view.team_requested.connect(_trial_from_directory.bind(back))
	if lesson==null:
		gallery_view.pin_requested.connect(_mark_record)
		if not view_state.get("debrief",false): gallery_view.train_requested.connect(_academy.bind(gallery_view))
	gallery_view.setup(source,port_roster().map(func(op): return op.id),operator_id,view_state)

func _trial_from_directory(state: Dictionary, back: Callable) -> void:
	if page=="gallery" and lesson==null:
		team_book.enter(self,gallery.bind(back,"",state),false)


func _trial_from_starter(book: bool) -> void:
	if page=="starter" and lesson==null:
		team_book.enter(self,starter_page,true,book)


func _academy(id: String, caller: Control) -> void:
	preload("res://ui/academy.gd").open(self,caller,id)

func _mark_record(id: String) -> void:
	if page!="gallery" or operator(id).is_empty() or lesson!=null: return
	var old=profile.get("pins",[])
	var marks: Array=old.duplicate() if old is Array else []
	if id in marks: marks.erase(id)
	else: marks.append(id)
	var had:=profile.has("pins")
	profile["pins"]=marks
	if not save():
		if had: profile.pins=old
		else: profile.erase("pins")


func orders(back := Callable()) -> void:
	Folio.orders(self,back)

func settings() -> void:
	begin_page("settings")
	if mobile:
		header("基地设置","",home)
		preload("res://ui/touch_settings.gd").populate(self)
		return
	var controls := Desktop.new()
	controls.name = "Keyboard"
	screen.add_child(controls)
	controls.setup(self)

func change_controls(mapping: Dictionary) -> void:
	var previous:=wallet_before()
	profile.touch = TouchMap.normalize(mapping)
	if not commit_wallet(previous): return
	settings()

func toggle_sound() -> void:
	var previous:=wallet_before()
	profile.muted = not bool(profile.get("muted",false))
	if not commit_wallet(previous): return
	settings()

func town() -> void:
	begin_page("town")
	header("星见镇","世界弹射器联络站",home)
	picture(preload("res://home/art/stargazer_town.png"),Rect2(65,301,590,574))
	var main_game := local_main_game()
	if not main_game.is_empty():
		action("进入 WF 主城",Rect2(152,920,416,99),launch_main_game.bind(main_game),GOLD)
	action("返回工作台",Rect2(164,1059,392,78),home,CYAN)

func local_main_game() -> String:
	if OS.has_feature("android"): return ""
	var base := ProjectSettings.globalize_path("res://") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	var releases := base.path_join("../../releases").simplify_path()
	if not DirAccess.dir_exists_absolute(releases):
		return ""
	var installed := DirAccess.get_directories_at(releases)
	installed.sort()
	installed.reverse()
	for version in installed:
		if "-" in version or not version.begins_with("v"):
			continue
		var binary := releases.path_join(version).path_join("WorldFlip_"+version+".exe")
		if FileAccess.file_exists(binary):
			return binary
	return ""

func launch_main_game(path: String) -> void:
	if not save():
		return
	if OS.create_process(path,PackedStringArray()) > 0:
		_checkpoint(Away.now())
		get_tree().quit()
	else:
		failure.text = "未能启动 WF 主城。"

func region_from(source: Callable) -> void:
	region_origin = source
	region()

func region() -> void:
	begin_page("region")
	var chart := preload("res://ui/coast_chart.gd").new()
	chart.setup(Run.FLOORS, Run.BOSSES, int(run.get("floor", 1)), not run.is_empty())
	chart.back_requested.connect(region_origin if region_origin.is_valid() else home)
	page_back = region_origin if region_origin.is_valid() else home
	chart.embark_requested.connect(embark)
	chart.journey_requested.connect(enter_journey)
	place(chart, Rect2(0, 0, 720, 1280))
	action("实战教学",Rect2(496,24,184,70),start_lesson,RED,true,chart).name = "StartDrill"

func enter_journey() -> void:
	if page!="region" or lesson!=null: return
	campaign.open(self,region)


func start_lesson() -> void:
	if lesson!=null or page!="region": return
	lesson = preload("res://ui/field_lesson.gd").new()
	lesson.transform = get_viewport().canvas_transform
	add_child(lesson)
	lesson.start(self)

func embark() -> void:
	if not run.is_empty():
		resume_run()
	elif profile.get("briefing_read",false):
		starter_page()
	else:
		briefing(0,false)

func read_briefing(source: Callable) -> void:
	briefing_origin = source
	briefing(0,true)

func briefing(index: int, replay: bool) -> void:
	begin_page("briefing")
	var line: Array = BRIEFING[index]
	var back := briefing_origin if briefing_origin.is_valid() else investigation
	Folio.journal(self,line,index,replay,back)

func finish_briefing(replay: bool) -> void:
	if replay:
		var back := briefing_origin if briefing_origin.is_valid() else investigation
		back.call()
	else:
		var previous:=wallet_before()
		profile.briefing_read = true
		if commit_wallet(previous): starter_page()

func starter_page() -> void:
	var fresh := departure_order.is_empty()
	prepare_departure()
	enrollment.show_opening(self,fresh)

func _opening_budget() -> int:
	return 6+int(landing_supply and not profile.history.is_empty())

func _opening_spent() -> int:
	var spent := 0
	for id in departure_order:
		spent += Run.hope_cost(int(operator(id).get("rarity",0)),false)
	return spent

func _valid_departure() -> bool:
	return can_depart(departure_order,_opening_budget())


func can_depart(ids: Array, allowance:=6) -> bool:
	if ids.size()!=3 or not (ids.front() is String) or not Operators.can_lead(operator(ids.front())): return false
	var owned := port_roster().map(func(op): return op.id)
	var spent:=0
	var loans := 0
	var identities := {}
	for id in ids:
		if not id is String: return false
		var op := operator(id)
		if op.is_empty() or identities.has(op.ownership_id): return false
		identities[op.ownership_id] = true
		if op.get("special",false): loans += 1
		elif not owned.has(id): return false
		spent+=Run.hope_cost(op.rarity,false)
	if loans>1: return false
	return spent<=allowance

func choose_opening_slot(slot: int) -> void:
	if page!="starter" or slot<0 or slot>=3: return
	opening_slot = slot
	enrollment.open_slot(slot)

func choose_opening_member(id: String) -> void:
	if page!="starter" or departure_order.size()!=3: return
	if not port_roster().any(func(v): return v.id==id): return
	var old: String = departure_order[opening_slot]
	departure_order[opening_slot] = id
	if not _valid_departure():
		departure_order[opening_slot] = old
		return
	initial_leader = departure_order.front()
	_trim_orders()
	enrollment.accept_slot(opening_slot)
	opening_slot = (opening_slot+1)%3
	starter_page()

func _trim_orders() -> void:
	if lesson!=null: return
	for key in starting_orders.keys():
		if key=="auto_start": continue
		var owner: String=starting_orders[key] if key=="first" else key
		if not owner in departure_order or owner==departure_order.front(): starting_orders.erase(key)


func prepare_departure() -> void:
	if not _valid_departure():
		departure_order = DEPARTURE_ORDER.duplicate()
		opening_slot = 0
	initial_leader = departure_order.front()
	_trim_orders()

func migrate_run_roster() -> void:
	if run.is_empty() or roster.is_empty(): return
	# Legacy saves keep their already recruited party. Only a new departure
	# uses the three starting positions. No old testing pool confers ownership.
	var unique := []
	var ownership := {}
	for id in run.team:
		if not id is String: continue
		var op := operator(id)
		if op.is_empty() or ownership.has(op.ownership_id): continue
		if op.get("special",false) and id!=run.get("loan",""): continue
		ownership[op.ownership_id] = id
		unique.append(id)
	if not run.get("loan","") in unique or not operator(run.get("loan","")).get("special",false): run.erase("loan")
	run.team = unique
	if run.team.is_empty(): run.team = DEPARTURE_ORDER.duplicate()
	var lead: int = run.team.find_custom(func(id): return Operators.can_lead(operator(id)))
	if lead>0: run.team.push_front(run.team.pop_at(lead))
	if lead<0:
		run.team.push_front(DEPARTURE_ORDER.front())
	_refresh_orders()
	var promoted: Array = run.get("promoted",[])
	run.promoted = run.team.filter(func(id): return id in promoted)
	run.pool = available_roster().map(func(op): return op.id)
	run.get_or_add("skill_modules",{})
	for id in run.skill_modules.keys():
		if not id in run.team: run.skill_modules.erase(id)
	if run.phase=="reward" and not run.has("drops"):
		run.drops = Run.drop_choices(run,Run.selected(run))

func module_page(id: String, starter: bool) -> void:
	begin_page("module")
	var op := operator(id)
	header("携行技能","本次调查携带一项技能，进阶保留所选技能。",starter_page if starter else voucher)
	var stand := preload("res://roster/operator_stand.gd").new()
	place(stand,Rect2(65,274,192,188))
	stand.setup(op,true)
	caption(op.name,Rect2(285,286,360,64),44)
	caption("%s    %s" % [op.get("class",""),op.get("branch","")],Rect2(286,354,360,47),25,CYAN)
	caption(op.get("basic_label",""),Rect2(286,408,354,42),22,ASH)
	for i in op.skill_modules.size():
		var module: Dictionary = op.skill_modules[i]
		var y: float = 481.0 + 216.0*i
		Plate.rule(screen,Vector2(64,y),590)
		caption(module.name,Rect2(66,y+12,397,54),31)
		wrapped(module.description,Rect2(66,y+72,418,113),22,ASH)
		action("携带",Rect2(500,y+64,148,70),select_module.bind(id,str(module.id),starter),RED)

func select_module(id: String, module_id: String, starter: bool) -> void:
	if starter:
		initial_leader = id
		initial_module = module_id
		starter_page()
	else:
		recruit(id, module_id)

func toggle_supply() -> void:
	landing_supply = not landing_supply
	starter_page()

func start_run(id: String) -> void:
	if not run.is_empty(): return
	prepare_departure()
	if not _valid_departure() or id!=initial_leader: return
	var before:=profile.duplicate(true)
	run = Run.begin(randi(),id,landing_supply and not profile.history.is_empty())
	run["investment"]=clampi(int(profile.get("merchant_investment",0)),0,Run.FUND_LIMIT)
	run.team = departure_order.duplicate()
	if lesson==null and not starting_orders.is_empty(): run["placements"]=starting_orders.duplicate()
	for assigned in run.team:
		if operator(assigned).get("special",false): run["loan"] = assigned
	run.hope -= _opening_spent()
	run.pool = available_roster().map(func(op): return op.id)
	run.phase = "map"
	if lesson!=null: lesson.offer_voucher()
	if not save():
		profile=before
		run=profile.run
		return
	opening_list.reset()
	voucher_list.reset()
	reserve_list.reset()
	departure_order.clear()
	if lesson==null: starting_orders={}
	initial_leader = ""
	landing_supply = false
	resume_run()

func resume_run() -> void:
	migrate_run_roster()
	if not run.is_empty(): Run.prepare_loans(run,roster)
	match str(run.get("phase","")):
		"map": map_page()
		"voucher": voucher()
		"event": event_page()
		"rest": rest_page()
		"shop": shop_page()
		"reward": reward_page()
		"battle","preview": battle_start()
		"end": end_page()
		_: region()

func status_title(title: String, back: Callable = Callable()) -> void:
	header(title,"",back)
	var readings := [
		["hope","希望  %d" % int(run.hope),61,CYAN],
		["integrity","生命  "+Run.integrity(run) if int(run.get("shield",0))>0 else "目标生命  "+Run.integrity(run),225,RED],
		["ingots","源石锭  %d" % int(run.ingots),474,INK]
	]
	for metric: Array in readings:
		picture(Marks.art(metric[0]),Rect2(metric[2],218,31,31),null,metric[3])
		caption(metric[1],Rect2(metric[2]+40,208,164,51),23)
	Plate.rule(screen,Vector2(60,265),600)

func map_page(previous_choice := "") -> void:
	begin_page("map")
	var route_view := preload("res://ui/journey_route.gd").new()
	var floor_number := int(run.floor)
	var fighters := Run.field_team(run)
	route_view.expanded_waves = fighters.size()>Operators.TEAM_CAPACITY and fighters.any(func(id): return operator(id).get("trial_operator",false))
	route_view.setup(run, Run.chart(run), Run.reachable(run), Run.FLOORS[floor_number-1])
	route_view.previewed.connect(sound.cue.bind("page", 0., -2.))
	route_view.entered.connect(choose_node)
	route_view.manifest_requested.connect(func(): manifest(str(route_view.selected.get("id","")) if route_view.panel.visible else ""))
	route_view.abort_requested.connect(func(): abort_prompt(Callable(),str(route_view.selected.get("id","")) if route_view.panel.visible else ""))
	page_back = func():
		if route_view.panel.visible: route_view.close_panel()
		elif save(): home()
	route_view.home_requested.connect(page_back)
	place(route_view, Rect2(0,0,720,1280))
	for item: Dictionary in route_view.nodes:
		if item.id == previous_choice or (lesson!=null and item.id in route_view.reachable):
			route_view.inspect(item,lesson!=null)
			break

func choose_node(id: String) -> void:
	if run.get("phase","")!="map": return
	var before:=run.duplicate(true)
	if not Run.take(run,id): return
	if not save():
		run=before
		profile.run=run
		map_page(id)
		return
	resume_run()

func battle_start() -> void:
	if page == "battle" or run.phase not in ["battle","preview"]:
		return
	var data := Run.selected(run)
	if data.is_empty():
		return
	migrate_run_roster()
	if run.phase=="preview":
		run.phase="battle"
		if not save():
			run.phase="preview"
			return
	var members: Array = []
	data["deploy_limit"] = Run.deploy_limit(run)
	data["blessings"] = Run.field_bonuses(run)
	data["leader_id"] = run.team.front()
	if run.get("placements") is Dictionary: data["formations"]=run.placements.duplicate()
	for id in Run.field_team(run):
		var op := operator(id)
		if not op.is_empty():
			op = with_module(op, str(run.get("skill_modules", {}).get(id, "")))
			op["promoted"] = run.promoted.has(id)
			members.append(Mastery.equipped(profile,op))
	data["ingots"] = int(run.ingots)
	begin_page("battle")
	var controller: Script = load("res://battle/battle.gd")
	stage = controller.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.finished.connect(battle_finished)
	stage.back_requested.connect(home)
	stage.set_touch_mapping(TouchMap.normalize(profile.get("touch")))
	stage.setup(data,members,int(run.goal),run.relics)
	mount_field()

func mount_field() -> void:
	screen.add_child(stage)
	sound.follow(stage)

func battle_finished(result: Dictionary) -> void:
	if page != "battle" or run.get("phase") != "battle": return
	_settle_fight(result)


func _settle_fight(result: Dictionary) -> void:
	if run.get("phase")!="battle" or page not in ["battle","report_retry"]: return
	var before:=wallet_before()
	var previous_ingots := int(run.ingots)
	var previous_hope := int(run.hope)
	var previous_carry := Run.carry_limit(run)
	var previous_deploy := Run.deploy_limit(run)
	var promotions := Mastery.credited(profile,result,roster,Run.field_team(run))
	Run.stage_result(run,result)
	if run.phase == "reward":
		var gained:=Training.report(profile,result,Run.selected(run).get("kind","")) if lesson==null else 0
		if gained>0: run.result.records=gained
		if not promotions.is_empty(): run.result["upgrades"] = promotions
		# Persist the actual credit, including an XP threshold crossing, for resumed debriefs.
		run.result["ingots_gained"] = int(run.ingots)-previous_ingots
		run.result["hope_gained"] = int(run.hope)-previous_hope
		if Run.carry_limit(run)>previous_carry: run.result.capacity = "携带上限 +1"
		if Run.deploy_limit(run)>previous_deploy: run.result.capacity = "部署上限 +1"
	if commit_wallet(before):
		resume_run()
		return
	# The live physics instance has ended. Keep its exact receipt so a
	# filesystem error costs neither a replay nor a second reward.
	begin_page("report_retry")
	caption("战报未写入",Rect2(71,337,563,89),45,INK,true)
	picture(preload("res://home/art/field_console.webp"),Rect2(171,461,378,247))
	caption("击倒  %d　　  漏敌  %d"%[result.get("kills",0),result.get("leaks",0)],Rect2(71,744,571,70),28,INK,true)
	action("重新保存战报",Rect2(109,898,500,96),_settle_fight.bind(result.duplicate(true)),GOLD).name="RetryReport"

func reward_page() -> void:
	var data := Run.selected(run)
	begin_page("reward")
	status_title("战后清点",home)
	var choices: Array = run.get("drops",[])
	if run.result.has("capacity"):
		caption(run.result.capacity,Rect2(459,124,193,59),24,CYAN,true)


	var field := Run.FieldMaps.layout(data.map_index,data.board_variant)
	var single := choices.is_empty()
	var improved: Array = run.result.get("upgrades",[])
	if not improved.is_empty():
		var key := improved[0] as Dictionary
		var note := "潜能  %s · %s"%[key.name,key.title] if improved.size()==1 else "潜能解锁  %d 人"%improved.size()
		var btn := action(note,Rect2(67,293,582,68),_after_action.bind(improved,0),GOLD)
		btn.name = "Service"
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size",23)
	var landscape := Run.FieldMaps.Biome.ground(field)
	var pane := landscape.get_size()/Vector2(3,2)
	var crop := AtlasTexture.new()
	crop.atlas = landscape
	crop.region = Rect2(Vector2(field.edition%3,field.edition/3)*pane,pane).grow(-2)
	crop.filter_clip = true
	Plate.photograph(screen,crop,Rect2(79,296,562,373 if single else 138) if improved.is_empty() else Rect2(79,376,562,300 if single else 66))
	var y := 713 if single else 466
	Folio.Print.label(self,data.title,Rect2(63,y,338 if run.result.has("records") else 585,69),45 if single else 36,INK,false)
	if run.result.has("records"):
		const Badge:=preload("res://roster/gallery_badge.gd")
		var counter: String="+%d"%run.result.records
		var label: String="作战记录 "+counter
		var crew:=Run.field_team(run).map(operator).filter(func(op):return Training.eligible(profile,op))
		if lesson==null and not crew.is_empty():
			var records:=action(counter,Rect2(418,y+1,239,67),preload("res://ui/academy.gd").review_party.bind(self,crew))
			records.name="FieldTraining"
			records.accessibility_name=label+"，培养本队干员"
			Badge.tab(records,"pine")
			records.icon=Badge.RECORD
			records.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			records.add_theme_constant_override("icon_max_width",64)
			records.add_theme_font_size_override("font_size",30)
			for state in ["normal","hover","pressed","disabled"]:
				records.get_theme_stylebox(state).content_margin_left=37.
				records.get_theme_stylebox(state).content_margin_right=35.
		else:
			Badge.record(screen,Rect2(463,y+6,65,55))
			Folio.Print.label(self,counter,Rect2(541,y+9,120,51),29,CYAN)
	var summary:="击倒 %d    漏过 %d"%[int(run.result.get("kills",0)),int(run.result.get("leaks",0))]
	Folio.Print.label(self,summary,Rect2(65,y+75,573 if single else 242,52),27 if single else 25,INK,false)
	if run.result.get("rescue",false):
		caption("时光之末 · 目标生命恢复至 1",Rect2(65,y+136,573,50),27,CYAN)
	elif run.result.has("ingots_gained"):
		var gains := "源石锭 +%d" % int(run.result.ingots_gained)
		if run.result.get("hope_gained",0) > 0:
			gains += "    希望 +%d" % int(run.result.hope_gained)
		Folio.Print.label(self,gains,Rect2(65,y+136,573,50) if single else Rect2(329,y+75,330,52),27 if single else 24,CYAN,false)
	if single:
		if run.result.get("rescue",false):
			action("继续调查",Rect2(167,1029,386,97),reward_claim.bind(""),GOLD)
			return
		action("完成调查" if data.kind=="end" and run.floor==Run.FLOORS.size() else "领取招募券",Rect2(167,1029,386,97),reward_claim.bind(""),GOLD)
	else:
		caption("选择一件藏品",Rect2(64,603,580,44),24,ASH)
		for i in choices.size():
			var id: String = choices[i]
			item_card(Run.relic(id),657+i*132.0,"收下",reward_claim.bind(id))
		action("放弃藏品并继续",Rect2(203,1076,315,67),reward_claim.bind(""),RED)

func _after_action(improved: Array, index: int) -> void:
	if run.get("phase","")!="reward" or index>=improved.size(): return
	var back := reward_page if index+1==improved.size() else _after_action.bind(improved,index+1)
	var op := operator(improved[index].id)
	gallery(back,op.id,{"potential":true,"support_only":op.get("special",false),"all":op.get("special",false),"focus":improved[index].rank,"debrief":true,
		"route_label":"下一位   %d / %d"%[index+1,improved.size()] if index+1<improved.size() else ""})


func reward_claim(id: String, target: Variant = "") -> void:
	if run.phase != "reward" or (not id.is_empty() and id not in run.get("drops",[])):
		return
	if not id.is_empty() and (not Run.can_offer(run,Run.relic(id)) or not _promotion_ready(id,target)): return
	var before:=profile.duplicate(true)
	before.run=run.duplicate(true)
	if not id.is_empty() and not Run.add_relic(run,id,target): return
	if id=="joker": run.result["promoted_by_joker"] = run.joker_target
	var data := Run.selected(run)
	var grant: bool = data.kind!="end" or run.floor<Run.FLOORS.size()
	run.drops = []
	if grant and not run.result.get("rescue",false) and not Run.voucher_options(run, available_roster()).is_empty():
		run.return_phase = "complete"
		Run.choose_voucher(run,available_roster())
	else:
		Run.finish_node(run)
	if not save():
		profile=before
		run=profile.run
		return
	resume_run()

func voucher() -> void:
	enrollment.show_voucher(self)

func recruit(id: String, module_id: String = "") -> void:
	if run.phase != "voucher":
		return
	var before:=run.duplicate(true)
	var offers := Run.voucher_options(run, available_roster())
	if id == "refund":
		if not Run.affordable_options(run,available_roster()).is_empty(): return
		run.hope += 1
	elif not id.is_empty():
		var op := operator(id)
		if not offers.any(func(offered): return offered.id == id):
			return
		var already: bool = run.team.has(id)
		var cost := Run.hope_cost(int(op.rarity),already,run)
		if run.hope < cost:
			return
		if not already and not op.get("skill_modules", []).is_empty():
			if module_id.is_empty():
				module_page(id, false)
				return
			if not op.skill_modules.any(func(module): return module.id == module_id):
				return
			run.get_or_add("skill_modules", {})[id] = module_id
		run.hope -= cost
		if already:
			run.promoted.append(id)
		else:
			run.team.append(id)
	var destination := str(run.return_phase)
	run.voucher_role = ""
	run.erase("voucher_extra")
	run.return_phase = "map"
	if destination == "complete":
		Run.finish_node(run)
	elif destination == "shop":
		run.phase = "shop"
	else:
		run.phase = "map"
	if not save():
		run=before
		profile.run=run
		return
	voucher_list.reset()
	resume_run()

func event_page() -> void:
	Folio.event(self)

func option(y: float,title: String,effect: String,callback: Callable,allowed := true) -> void:
	Plate.rule(screen,Vector2(62,y),596)
	var btn := action(title,Rect2(65,y+4,589,77),callback,RED,allowed)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.accessibility_name = title + "，" + effect
	caption(effect,Rect2(256,y+4,395,77),24,INK if allowed else ASH).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func rest_page() -> void:
	begin_page("rest")
	status_title("中继站休整",home)
	picture(preload("res://home/art/bunk_module.webp"),Rect2(76,337,566,398))
	var restored := mini(2,int(run.cap)-int(run.goal))
	var repair := "目标生命 +%d" % restored if restored > 0 else "目标生命已满"
	option(838,"维修核心",repair,utility.bind("rest_goal"),restored > 0)
	option(943,"整理名册","希望 +2",utility.bind("rest_hope"))
	Plate.rule(screen,Vector2(62,1049),596)

func utility(effect: String) -> void:
	if run.phase not in ["event","rest","shop"]: return
	if effect not in {"event":["repair","salvage","coin","skip"],"rest":["rest_goal","rest_hope","skip"],"shop":["skip"]}[run.phase]: return
	if effect=="coin" and "coin" in run.relics: return
	if effect=="repair" and (run.goal>=run.cap or run.ingots<2): return
	if effect=="salvage" and run.goal<=1: return
	if effect=="rest_goal" and run.goal>=run.cap: return
	var previous:=run.duplicate(true)
	match effect:
		"repair":
			run.ingots -= 2
			run.goal += 1
		"salvage":
			run.goal -= 1
			run.ingots += 2
		"rest_goal": run.goal = mini(run.cap,run.goal+2)
		"rest_hope": run.hope += 2
		"coin": Run.add_relic(run,"coin")
	Run.finish_node(run)
	if commit_run(previous): resume_run()

func shop_page() -> void:
	Folio.shop(self)

func shop_key(id: String) -> String:
	return "%s/%s/%s" % [str(int(run.floor)),run.selected,id]

func shop_refresh() -> void:
	if page!="shop" or run.phase!="shop": return
	var before:=run.duplicate(true)
	if not Run.refresh_shop(run): return
	if commit_run(before): shop_page()

func investment_page() -> void:
	if run.phase=="shop": Folio.investment(self)

func invest_ingot() -> void:
	if page!="investment" or run.phase!="shop" or run.ingots<1 or not run.has("merchant"): return
	if int(run.merchant.invested)>=3 or int(run.get("investment",0))>=Run.FUND_LIMIT: return
	var before:=run.duplicate(true)
	var old_value: Variant=profile.get("merchant_investment")
	run.ingots-=1
	run.merchant.invested+=1
	run.investment=int(run.get("investment",0))+1
	profile.merchant_investment=run.investment
	if commit_run(before):
		sound.cue("coin")
		investment_page()
	elif old_value==null: profile.erase("merchant_investment")
	else: profile.merchant_investment=old_value

func shop_buy(id: String, target: Variant = "") -> void:
	if run.phase != "shop" or run.offers.has(shop_key(id)):
		return
	if id == "voucher" and Run.affordable_options(run, available_roster()).is_empty():
		return
	if id!="voucher" and not Run.can_offer(run,Run.relic(id)): return
	var price:=Run.price(run,id)
	if price<1: return
	if run.ingots < price:
		return
	if id!="voucher" and not _promotion_ready(id,target): return
	var previous:=run.duplicate(true)
	run.ingots -= price
	run.offers.append(shop_key(id))
	run.hope+=Run._bonus(run,"purchase_hope")
	if id == "voucher":
		run.return_phase = "shop"
		Run.choose_voucher(run,available_roster())
	elif not Run.add_relic(run,id,target):
		run=previous
		profile.run=run
		return
	if commit_run(previous):
		sound.cue("coin")
		resume_run()

func atlas_icon(which: String, index: int) -> Texture2D:
	if which=="relics":
		return Run.relic_texture(index)
	var path := "res://assets/interface/%s.png" % which
	if not ResourceLoader.exists(path):
		return null
	var image: Texture2D = load(path)
	var width := float(image.get_width()) / 4.0
	var height := float(image.get_height()) / 2.0
	var tile := AtlasTexture.new()
	tile.atlas = image
	tile.region = Rect2(float(index%4)*width,float(index/4)*height,width,height)
	tile.filter_clip = true
	return tile

func item_card(item: Dictionary, y: float, button: String = "", handler: Callable = Callable(), allowed: bool = true) -> void:
	var height := 186 if page == "shop" else 132
	Plate.rule(screen,Vector2(61,y),598)
	var texture := atlas_icon("relics",int(item.icon)) if item.has("icon") else preload("res://assets/interface/open_voucher.png")
	picture(texture,Rect2(61,y+(height-103)*.5,103,103))
	Folio.Print.label(self,item.name,Rect2(170,y+7,362,40),28,INK,false)
	Folio.Print.prose(self,_relic_effect(item),Rect2(170,y+50,352,79),21,ASH)
	if handler.is_valid():
		var control:=action("",Rect2(61,y,598,height),handler,RED,allowed)
		control.accessibility_name="%s，%s"%[item.name,button]
		control.name="ChoosePromotion" if item.get("id","")=="joker" else "Take_"+str(item.get("id",""))
		caption(button,Rect2(466,(height-76)*.5,128,76),25,RED if allowed else ASH,true,control)
func _relic_effect(item: Dictionary) -> String:
	if item.get("id","")=="joker" and run.get("joker_target","") in run.get("team",[]):
		return "%s 已免费进阶"%operator(run.joker_target).name
	var key: String=item.get("id","")
	if run.get("grants",{}).has(key):
		var names: Array=run.grants[key].map(func(id): return operator(id).get("name",id))
		return "已进阶   "+"、".join(names)
	if run.get("guests",{}).has(key): return "临时招募   %s · 已进阶"%operator(run.guests[key]).get("name","")
	for stat in ["altar","urgent_hp","urgent_haste"]:
		if item.get("effect",{}).has(stat) and key in run.relics:
			return "%s    当前 %d 层"%[item.description,run.get(stat,0)]
	if item.get("effect",{}).has("rescue") and run.get("rescued",false): return "已触发 · "+item.description
	return item.description

var _promotion_item: String=""

func _promotion_ready(item_id: String, target: Variant) -> bool:
	var item:=Run.relic(item_id)
	if not item.get("effect",{}).has("promotion"): return true
	var picks: Array=target if target is Array else ([] if target=="" else [target])
	if not picks.is_empty() and (page!="promotion" or _promotion_item!=item_id): return false
	var limit:=Run.promotion_limit(run,item_id)
	if limit<1: return false
	for who in picks:
		if who not in run.team or who in run.promoted or picks.count(who)>1: return false
	if picks.size()>=limit: return Run.valid_selection(run,item_id,picks)
	var buying: bool = run.phase=="shop"
	var cost:=Run.price(run,item_id) if buying else 0
	begin_page("promotion")
	_promotion_item=item_id
	header(item.name,"",shop_page if buying else reward_page)
	picture(atlas_icon("relics",item.icon),Rect2(58,213,106,106))
	var count: String="选择一名干员进阶" if limit==1 else "选择进阶干员   %d / %d"%[picks.size(),limit]
	caption(count,Rect2(179,216,470,54),30)
	caption("共 %d 锭"%cost if buying else "免招募券与希望",Rect2(180,266,470,44),23,CYAN)
	Plate.rule(screen,Vector2(61,333),598)
	var list := operator_list(Rect2(61,352,600,786))
	for id in run.team:
		if id in run.promoted: continue
		var op := operator(id)
		var row := operator_row(op,list,"高台" if Operators.is_highland(op) else "地面")
		var chosen:=picks.duplicate()
		if id in picks: chosen.erase(id)
		else: chosen.append(id)
		var callback := shop_buy.bind(item_id,chosen) if buying else reward_claim.bind(item_id,chosen)
		var label:=("支付 %d 锭进阶"%cost if buying else "免费进阶") if chosen.size()==limit else ("取消选择" if id in picks else "选择")
		var tint: Color=CYAN if id in picks else RED
		var key:=action("",Rect2(0,1,578,77),callback,tint,true,row)
		key.name="Promote_"+str(id)
		key.accessibility_name=op.name+" "+label
		caption(label,Rect2(339,4,229,70),25,tint,true,key)
	return false

func operator(id: String) -> Dictionary:
	for op in roster:
		if op.id == id:
			return op
	return {}

func available_roster() -> Array:
	var group: Array = run.get("team",[])
	var pool := port_roster().filter(func(op): return group.has(op.id) or _compatible(op,group))
	var loan := operator(str(run.get("loan","")))
	if not loan.is_empty() and loan.get("special",false) and group.has(loan.id): pool.append(loan)
	return pool

func port_roster() -> Array:
	var owned: Dictionary = profile.get("gacha_owned",{})
	return roster.filter(func(op): return op.get("founder",false) or (not op.get("special",false) and int(owned.get(op.get("ownership_id",op.id),0))>0))

func with_module(op: Dictionary, chosen: String) -> Dictionary:
	var copy := op.duplicate(true)
	if op.get("skill_modules", []).is_empty():
		return copy
	var selection := chosen if not chosen.is_empty() else str(op.skill_modules[0].id)
	for module in op.skill_modules:
		if module.id == selection:
			copy["active_module"] = module.id
			copy["skill"] = module.name
	return copy


func operator_list(rect: Rect2) -> VBoxContainer:
	var scroll := preload("res://ui/operator_scroll.gd").new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	place(scroll,rect)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",4)
	scroll.add_child(list)
	return list

func _inspect_recruit(row: Panel, op: Dictionary, back: Callable, expanded: bool) -> void:
	if expanded:
		row.custom_minimum_size.y = 180
		caption("%s   ·   %s   ·   %d 技力"%[op.skill,op.activation,op.sp_cost],Rect2(9,79,562,36),22,CYAN,false,row)
		var summary := wrapped(op.skill_desc,Rect2(9,115,562,60),20,ASH,row)
		summary.max_lines_visible = 2
		summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var inspect := Button.new()
	inspect.name = "Details_"+str(op.id)
	inspect.flat = true
	inspect.accessibility_name = "查看%s的干员档案"%op.name
	var temporary: bool = op.get("special",false) and run.get("loan","")==op.id
	inspect.pressed.connect(gallery.bind(back,str(op.id),{"all":true,"support_only":true} if temporary else {}))
	place(inspect,Rect2(0,0,336,77),row)

func operator_row(op: Dictionary, list: Container, slot: String) -> Panel:
	var row := Panel.new()
	row.name = "Row_" + str(op.id)
	row.custom_minimum_size.y = 79
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override("panel",box(Color(Plate.PEN,.001),Plate.RULE))
	list.add_child(row)
	var face := preload("res://roster/idle_portrait.gd").new()
	face.setup(op)
	place(face,Rect2(1,2,74,74),row)
	var visible:=str(op.get("short_name",op.name))
	var title:=caption(visible,Rect2(82,1,163,41),22 if str(op.name).length()>6 else 26,INK,false,row)
	title.clip_text=true
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	title.accessibility_name=str(op.name)
	row.accessibility_name=str(op.name)
	var detail := "%d星  %s" % [int(op.rarity),op.get("class","")]
	if page=="manifest":
		detail += "  远程" if Operators.is_highland(op) else "  地面"
		detail += "  " + slot.get_slice(" ",0)
	elif not slot.is_empty():
		detail += "  " + slot
	var ink := ASH
	if slot.ends_with("队长"): ink = CYAN if Operators.is_highland(op) else RED
	caption(detail,Rect2(82,39,197,34),20,ink,false,row).name = "Role"
	return row

func manifest(previous_choice := "", replacing := -1) -> void:
	begin_page("manifest")
	status_title("编队与藏品",map_page.bind(previous_choice))
	if replacing<0 and run.team.size()>1:
		action("托管部署",Rect2(481,127,180,60),team_book.orders.bind(self,false,manifest.bind(previous_choice)),CYAN).name="ArrangeOrders"
	var limit := Run.carry_limit(run)
	var size := mini(limit,run.team.size())
	var bench: int = run.team.size()-size
	caption("携带 %d/%d     部署上限 %d     后备 %d"%[size,limit,Run.deploy_limit(run),bench],Rect2(61,277,598,54),26,CYAN)
	if replacing>=size or bench<=0: replacing = -1
	if replacing>=0:
		page_back = manifest.bind(previous_choice)
		var chosen := operator(run.team[replacing])
		caption("替换%s%s"%[chosen.get("short_name",chosen.name)," · 领队" if replacing==0 else ""],Rect2(61,330,421,58),24,RED)
		action("取消",Rect2(505,323,142,67),manifest.bind(previous_choice)).name = "CancelExchange"
		var pool: Array = run.team.slice(size).map(func(id):return operator(id))
		var reserves := reserve_list.show(self,"reserve_"+str(chosen.id),pool,Rect2(60,407,600,755),manifest.bind(previous_choice,replacing))
		for op: Dictionary in reserve_list.visible:
			var i: int = run.team.find(op.id)
			var row := operator_row(op,reserves,"%d费"%int(op.cost))
			var allowed := replacing!=0 or Operators.can_lead(op)
			caption("已进阶" if op.id in run.promoted else op.activation,Rect2(280,0,131,78),21,CYAN,true,row)
			action("换入" if allowed else "仅地面",Rect2(431,4,145,70),_exchange.bind(replacing,i,previous_choice,op.id),RED,allowed,row).name = "Bring_"+op.id
		return
	var list := operator_list(Rect2(60,343,603,817))
	for i in size:
		var op := operator(run.team[i])
		if op.is_empty(): continue
		var row := operator_row(op,list,"领队" if i==0 else ("已进阶" if op.id in run.promoted else "%d费"%int(op.cost)))
		var promoted: bool=op.id in run.promoted
		if i>0 and Operators.can_lead(op):
			action("设为领队",Rect2(282,4,144,70),_appoint.bind(i,previous_choice,op.id),CYAN,true,row).name="Lead_"+op.id
		else:
			caption("已进阶" if promoted else op.activation,Rect2(286,0,130,78),23,CYAN,true,row)
		if bench>0:
			var can_swap: bool = i>0 or run.team.slice(size).any(func(id): return Operators.can_lead(operator(id)))
			action("替换" if can_swap else "仅地面",Rect2(431,4,145,70),manifest.bind(previous_choice,i),RED,can_swap,row).name = "Replace_"+op.id
	if bench>0:
		var names := PackedStringArray()
		for id in run.team.slice(size): names.append(operator(id).name)
		var reserve := Label.new()
		reserve.text = "后备　"+"、".join(names)
		reserve.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reserve.add_theme_font_size_override("font_size",22)
		reserve.add_theme_color_override("font_color",ASH)
		reserve.custom_minimum_size.y = 58
		list.add_child(reserve)
	var heading := Label.new()
	heading.custom_minimum_size.y = 52
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font",Plate.display_face())
	heading.add_theme_font_size_override("font_size",28)
	heading.add_theme_color_override("font_color",CYAN)
	heading.text = "藏品   %d" % run.relics.size()
	list.add_child(heading)
	for id in run.relics:
		var relic := Run.relic(id)
		if relic.is_empty():
			continue
		var row := Panel.new()
		row.name = "Carried_" + str(id)
		row.custom_minimum_size.y = 76
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_theme_stylebox_override("panel",box(Color(Plate.PEN,.001),Plate.RULE))
		list.add_child(row)
		picture(atlas_icon("relics",int(relic.icon)),Rect2(7,2,69,68),row)
		Folio.Print.label(self,relic.name,Rect2(87,0,490,37),24,INK,false,row)
		var body: Label=wrapped(_relic_effect(relic),Rect2(87,37,501,34),20,ASH,row)
		row.custom_minimum_size.y=maxf(76,body.get_minimum_size().y+46)

func _refresh_orders() -> void:
	if not run.has("placements"): return
	var valid: Dictionary={}
	var crew: Array=Run.field_team(run)
	if run.placements is Dictionary:
		if run.placements.get("auto_start")==true: valid["auto_start"]=true
		for id in crew.slice(1):
			var order: Variant=run.placements.get(id)
			if order=="follow" or order==("post" if Operators.is_highland(operator(id)) else "separate"): valid[id]=order
			if run.placements.get("first")==id: valid["first"]=id
	if valid.is_empty(): run.erase("placements")
	else: run["placements"]=valid


func _appoint(index: int, previous: String, expected_id: String) -> void:
	if page!="manifest" or run.phase!="map" or index<=0 or index>=Run.field_team(run).size(): return
	if run.team[index]!=expected_id or not Operators.can_lead(operator(expected_id)): return
	var before:=run.duplicate(true)
	run.team.push_front(run.team.pop_at(index))
	_refresh_orders()
	if not save():
		run=before
		profile.run=run
	manifest(previous)


func _exchange(outgoing: int, incoming: int, previous: String, expected_id: String) -> void:
	if page!="manifest" or run.phase!="map": return
	var limit := Run.carry_limit(run)
	if outgoing<0 or outgoing>=limit or incoming<limit or incoming>=run.team.size(): return
	if run.team[incoming]!=expected_id: return
	if outgoing==0 and not Operators.can_lead(operator(run.team[incoming])): return
	reserve_list.reset()
	var before:=run.duplicate(true)
	var old: String = run.team[outgoing]
	run.team[outgoing] = run.team[incoming]
	run.team[incoming] = old
	_refresh_orders()
	if not save():
		run=before
		profile.run=run
	manifest(previous)

func abort_prompt(back: Callable = Callable(),previous_choice := "") -> void:
	begin_page("abort")
	var previous := back if back.is_valid() else map_page.bind(previous_choice)
	header("结束本次调查？","",previous)
	picture(preload("res://home/art/scout_rover.webp"),Rect2(135,401,450,201))
	wrapped("本次行程按撤离结算，可查看已抵达层和战斗记录。",Rect2(77,626,563,119),27,INK)
	action("确认撤离",Rect2(66,820,215,86),abort,RED).name = "ConfirmWithdrawal"
	action("返回调查记录" if back.is_valid() else "继续调查",Rect2(293,815,357,96),previous,GOLD).name = "KeepInvestigation"

func abort() -> void:
	if run.is_empty() or run.get("phase")=="end": return
	var previous:=run.duplicate(true)
	run.result = {"win":false, "reason":"主动撤离"}
	run.phase = "end"
	if commit_run(previous): end_page()

func end_page() -> void:
	begin_page("end")
	var logbook := preload("res://ui/archive/investigation_archive.gd").new()
	logbook.setup(run, roster)
	logbook.return_requested.connect(archive)
	screen.add_child(logbook)
	logbook.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func archive() -> void:
	if run.get("phase","") != "end":
		return
	var before:=wallet_before()
	var receipt := {"win":run.result.get("win",false),"floor":run.floor,"reason":run.result.get("reason","调查结束"),"kills":run.kills,"leaks":run.leaks}
	profile.history.push_front(receipt)
	if profile.history.size() > 20:
		profile.history.pop_back()
	receipt["guidestones"] = Run.payout(run)
	profile.gacha_credits = int(profile.gacha_credits) + int(receipt.guidestones)
	remember_exploration()
	run = {}
	if commit_wallet(before): home()
	else: end_page()

func history(back := Callable()) -> void:
	begin_page("history")
	header("行动记录","",back if back.is_valid() else home)
	if profile.history.is_empty():
		picture(preload("res://home/art/scout_rover.webp"),Rect2(116,372,488,290))
		caption("尚无已归档的行动",Rect2(80,730,560,74),28,ASH,true)
	for i in mini(profile.history.size(),10):
		var entry: Dictionary = profile.history[i]
		var y := 224+i*92
		var reward := entry.has("guidestones")
		caption(str(entry.reason),Rect2(65,y,285,45 if reward else 80),26,CYAN if entry.win else INK)
		if reward:
			preload("res://ui/star_stone.gd").place(screen,Rect2(65,y+45,29,29))
			caption("+%d" % int(entry.guidestones),Rect2(102,y+41,147,37),22,CYAN)
		caption("%s    击倒 %d    漏过 %d" % [Run.depth_label(int(entry.floor)),int(entry.kills),int(entry.leaks)],Rect2(301,y,347,80),22,ASH).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Plate.rule(screen,Vector2(64,y+83),586)

var curio_book := preload("res://ui/curio_book.gd").new()

func catalog(back := Callable(), selected_id := "") -> void:
	curio_book.open(self,back,selected_id)

# The lesson teaches placement with a known recruit. Never couple that flow
# to random table order or put the lesson receipt into the real profile.
func _recruitment_pool() -> Array:
	return roster if lesson==null else roster.filter(func(card):return card.id==lesson.GUEST)


func open_gacha(back := Callable(), return_caption := "返回工作台", parked: Beacon = null) -> void:
	begin_page("gacha")
	var controller: Script = load("res://gacha/gacha.gd")
	gacha = controller.new()
	gacha.sound_enabled = not bool(profile.get("muted",false))
	gacha.return_caption = return_caption
	gacha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(gacha)
	gacha.setup(_recruitment_pool(),profile,parked)
	sound.beacon = gacha
	gacha.pull_requested.connect(pull)
	gacha.exchange_requested.connect(_invite.bind(gacha))
	gacha.back_requested.connect(back if back.is_valid() else home)

func _invite(id: String,ticket: int,source: Control) -> void:
	if page!="gacha" or source!=gacha or gacha._mode!="offer" or not gacha._pending or gacha._ticket!=ticket or gacha._chosen!=id or lesson!=null: return
	var receipt: Dictionary=gacha.Odds.exchange(_recruitment_pool(),profile,id)
	if receipt.ok:
		var prior:=profile.duplicate(true)
		profile.gacha_owned=receipt.owned
		profile.gacha_vouchers=receipt.vouchers
		if not save():
			profile=prior
			run=profile.run
			receipt={"ok":false,"reason":"保存失败，联络券已退回"}
	gacha.exchange_result(receipt,ticket)


func pull(count: int) -> void:
	if page != "gacha" or gacha._mode!="counter" or gacha._rules or (lesson!=null and count!=1):
		return
	var controller: Script = gacha.get_script()
	var receipt: Dictionary = controller.draw(_recruitment_pool(),profile,count,gacha.channel)
	if not receipt.ok:
		gacha.show_error(str(receipt.reason))
		return
	var previous := profile.duplicate(true)
	profile.gacha_credits = receipt.credits
	profile.gacha_owned = receipt.owned
	profile.gacha_serial = receipt.serial
	if lesson==null:
		profile.gacha_vouchers=receipt.vouchers
		profile.gacha_pity=receipt.pity
		profile.gacha_first_ten=receipt.first_ten
	if not save():
		profile = previous
		run = profile.run
		gacha.show_error("保存失败，请重试。")
		return
	gacha.show_result(receipt)


func _compatible(candidate: Dictionary, group: Array, except := -1) -> bool:
	if candidate.is_empty(): return false
	for i in group.size():
		if except==i: continue
		var other := operator(group[i])
		if not other.is_empty() and other.ownership_id==candidate.ownership_id: return false
	return true


func _loan_candidates() -> Array:
	if departure_order.size()!=3 or opening_slot<0 or opening_slot>=3: return []
	for i in departure_order.size():
		if i!=opening_slot and operator(departure_order[i]).get("special",false): return []
	var budget := _opening_budget()-_opening_spent()+Run.hope_cost(operator(departure_order[opening_slot]).rarity,false)
	return roster.filter(func(op): return op.get("special",false) and op.id!=departure_order[opening_slot] and (opening_slot!=0 or Operators.can_lead(op)) and Run.hope_cost(op.rarity,false)<=budget)


func _show_loans() -> void:
	if page=="starter": gallery(starter_page,"",{"loan":true})


func _choose_loan(id: String) -> void:
	if page!="gallery" or not _loan_candidates().any(func(op): return op.id==id): return
	departure_order[opening_slot] = id
	_trim_orders()
	initial_leader = departure_order.front()
	opening_slot = (opening_slot+1)%3
	starter_page()


func operator_practice(id: String, on_post: bool, view_state: Dictionary, back: Callable) -> void:
	var focus := operator(id)
	if focus.is_empty() or page!="gallery": return
	focus = Mastery.equipped(profile,focus,view_state.get("full",false))
	var upper := Operators.is_highland(focus)
	var escort := operator("char_123_fang" if focus.name!="芬" else "char_172_svrash")
	var companion := operator("char_124_kroos" if focus.name!="克洛丝" else "char_278_orchid")
	var medic := operator("char_285_medic2")
	var archive := id=="char_512_aprot"
	if archive: companion = operator("char_122_beagle")
	var squad := [escort,focus] if upper else [focus]
	if focus.id!=companion.id: squad.append(companion)
	if focus.id!=medic.id: squad.append(medic)
	var spec := {"id":"training","title":"作战演习","floor":2,"seed":9182,"map_index":int(view_state.get("terrain",0)),"deploy_limit":4,"practice":true}
	if archive:
		spec["archive"] = true
		spec.title = "猩红孤钻"
	var return_to := gallery.bind(back,id,view_state)
	begin_page("battle")
	var exercise := preload("res://battle/battle.gd").new()
	stage = exercise
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exercise.back_requested.connect(return_to,CONNECT_ONE_SHOT)
	exercise.finished.connect(_practice_over.bind(id,on_post,view_state,back),CONNECT_ONE_SHOT)
	exercise.set_touch_mapping(TouchMap.normalize(profile.get("touch")))
	exercise.setup(spec,squad,12,[])
	mount_field()
	exercise.exit_btn.text = "返回档案"
	exercise.gain_cost(99.)
	if upper:
		if on_post:
			var plan := exercise.Highland.suggest(exercise,exercise.pending[0])
			var landing: Vector2 = plan.get("at",exercise.level.posts[0])
			if not exercise._commit_deployment(0,-1,landing,plan.get("facing",Vector2.UP)):
				exercise._commit_deployment(0,-1,exercise.level.posts[0],Vector2.UP)
		else:
			exercise._commit_deployment(0,0,Vector2.INF,Vector2.UP)
	var target := exercise.roster[1 if upper else 0]
	var owner := 0
	for t in exercise.teams:
		if t.members.has(target): owner = t.id
	if not exercise.pending.is_empty() and exercise.teams[0].members.size()<3:
		exercise._commit_deployment(0,0,Vector2.INF,Vector2.UP)
	if target.sp_cost>0 and target.active_until<=exercise.clock: target.charge = 1.
	exercise._select_team(owner)
	exercise._refresh_controls()


func _practice_over(result: Dictionary, id: String, on_post: bool, state: Dictionary, back: Callable) -> void:
	var op := operator(id)
	var return_to := gallery.bind(back,id,state)
	begin_page("practice_result")
	header("演习记录","",return_to)
	var picture_scene := preload("res://roster/idle_portrait.gd").new()
	picture_scene.setup(op)
	place(picture_scene,Rect2(223,248,274,274))
	caption(op.name,Rect2(62,535,596,83),40 if op.name.length()<11 else 32,INK,true)
	caption(result.reason,Rect2(74,634,570,65),28,CYAN,true)
	Plate.rule(screen,Vector2(86,742),548,Plate.CLOTH,2)
	caption("击倒 %d      最高连击 %d      用时 %.1f 秒"%[result.kills,result.combo,result.duration],Rect2(69,774,584,76),24,INK,true)
	action("再演习一次",Rect2(143,915,430,86),_practice_again.bind(id,on_post,state,back),GOLD).name = "Again"
	action("返回档案",Rect2(143,1020,430,80),return_to).name = "Dossier"


func _practice_again(id: String, high: bool, state: Dictionary, back: Callable) -> void:
	if page!="practice_result": return
	page = "gallery"
	operator_practice(id,high,state,back)
