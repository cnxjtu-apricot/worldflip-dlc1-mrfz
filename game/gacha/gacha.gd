extends Control
## The receipt is committed by the host before the bag is opened. This screen
## never updates the save, rolls a character, spends credits, or grants a copy.
signal pull_requested(count: int)
signal back_requested
signal exchange_requested(id: String,ticket: int)
const Selector=preload("res://roster/selector.gd")
var channel:=""
var _saved_counter: Control
var _ticket:=0
var _filters:={}
var _leaf:=0
var _limited:=false
var _chosen:=""
var _channel_button: Button
var _exchange_button: Button
var _pity_label: Label

const Odds = preload("res://gacha/draw.gd")
const PlateStyle = preload("res://ui/ship_plate.gd")
const Print := preload("res://ui/desk_print.gd")
const Badge := preload("res://roster/gallery_badge.gd")
const Stand = preload("res://roster/operator_stand.gd")
const Guidestone := preload("res://ui/star_stone.gd")
const Entry = preload("res://gacha/beacon_entry.gd")
const Movie = preload("res://gacha/wf_result.gd")
const OPEN_SECONDS := 0.50
const OPEN_HOLD := 0.27
const BASE := PlateStyle.DEEP
const LINE := PlateStyle.EDGE
const TEXT := PlateStyle.INK
const AQUA := PlateStyle.CYAN

var _roster: Array = []
var sound_enabled := true
var return_caption := "返回工作台"
var _profile: Dictionary = {}
var _result: Dictionary = {}
var _content: Control
var _status: Label
var _pending := false
var _mode := ""
var _portrait_cache: Dictionary = {}
var _bag: Node2D
var _entry: Node2D
var _parked_entry: Entry
var _at_camp := false
var _rows: Array = []
var _cursor := 0
var _age := 0.0
var _rules := false
var _rules_first_child := 0
var _movie: Node2D
var _outgoing: Control
var _reveal_transition: Tween


static func draw(roster: Array, profile: Dictionary, count: int, focus: String="") -> Dictionary:
	return Odds.draw(roster,profile,count,focus)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	if not _roster.is_empty() and not is_instance_valid(_content): _show_counter()


func setup(roster: Array, profile: Dictionary, parked: Entry = null) -> void:
	channel=""
	if is_instance_valid(_saved_counter):
		_saved_counter.queue_free()
		_saved_counter=null
	_roster = roster
	_profile = profile.duplicate(true)
	_profile.gacha_credits = int(_profile.get("gacha_credits",Odds.DEFAULT_CREDITS))
	_parked_entry = parked
	_at_camp = parked != null
	_pending = false
	if is_inside_tree(): _show_counter()


func show_error(message: String) -> void:
	_pending = false
	# A rejected receipt never launched the ship. Leave the original scene,
	# including its exact camera/mileage, intact for either retry or Back.
	if _mode!="counter" or not is_instance_valid(_status): _show_counter()
	_status.text = message
	_status.show()


func show_result(receipt: Dictionary) -> void:
	if not receipt.get("ok",false) or receipt.get("cards",[]).is_empty():
		show_error(str(receipt.get("reason","没有寻访结果")))
		return
	_result = receipt.duplicate(true)
	_result.credits = int(_result.credits)
	_profile.gacha_owned = _result.owned
	_profile.gacha_credits = _result.credits
	_profile.gacha_serial = _result.serial
	if _result.has("pity"): _profile.gacha_pity=_result.pity
	if _result.has("first_ten"): _profile.gacha_first_ten=_result.first_ten
	if _result.has("vouchers"): _profile.gacha_vouchers=_result.vouchers
	_pending = false
	_cursor = 0
	_rows = []
	for card: Dictionary in _result.cards:
		_rows.append(_movie_row(card))
	_show_entry()


static func _movie_row(card: Dictionary) -> Dictionary:
	# DLC 4/5/6 use WF silver/gold/rainbow bands 3/4/5.
	# This is the same start-tier and bonus rule as recruit_sequence.rows_from_pending.
	var final_tier := clampi(int(card.rarity)-1,3,5)
	var silver_start := bool(card.get("cinematic",false)) and final_tier>3
	var promotion := silver_start or final_tier==5
	return {"initial_rarity":3 if silver_start else mini(final_tier,4),
		"final_rarity":final_tier,"has_promotion":promotion,
		"bonus_miss":bool(card.get("bonus_miss",false)) and not promotion}


func _clear_screen(mode: String, unveil := false) -> void:
	_mode = mode
	set_process(false)
	if is_instance_valid(_reveal_transition):
		_reveal_transition.kill()
	if is_instance_valid(_outgoing):
		remove_child(_outgoing)
		_outgoing.queue_free()
		_outgoing = null
	if is_instance_valid(_content):
		if unveil:
			_outgoing = _content
			for button: BaseButton in _outgoing.find_children("*", "BaseButton", true, false):
				button.disabled = true
				button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			remove_child(_content)
			_content.queue_free()
	_content = Control.new()
	_content.name = mode.capitalize()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size = Vector2(720,1280)
	add_child(_content)
	if is_instance_valid(_outgoing):
		_content.modulate.a = 0.0
		_content.position.y = 24.0
		_reveal_transition = create_tween()
		_reveal_transition.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_reveal_transition.tween_property(_content, "modulate:a", 1.0, 0.24)
		_reveal_transition.tween_property(_content, "position:y", 0.0, 0.32)
		_reveal_transition.chain().tween_callback(_retire_outgoing)
	queue_redraw()

func _retire_outgoing() -> void:
	if is_instance_valid(_outgoing):
		remove_child(_outgoing)
		_outgoing.queue_free()
		_outgoing = null


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),BASE)

func _show_counter() -> void:
	_clear_screen("counter")
	_rules = false
	if is_instance_valid(_parked_entry):
		_entry = _parked_entry
		_parked_entry = null
	else:
		_entry = Entry.new()
		if _at_camp:
			_entry.park(false,true)
	_entry.sound_enabled = sound_enabled
	_entry.name = "RhodesIsland"
	_content.add_child(_entry)
	_terminal_header("信标寻访",true)
	_shade(Rect2(0,813,720,467),Color(BASE,0),BASE)
	_status = _label("",Rect2(42,900,634,61),25,TEXT,HORIZONTAL_ALIGNMENT_CENTER)
	_status.add_theme_constant_override("outline_size",7)
	_status.add_theme_color_override("font_outline_color",BASE)
	_status.hide()
	if not _roster.any(Odds.can_recruit):
		return
	var personal:=_roster.size()==1
	if not personal:
		_channel_button=_button("常设频道",Rect2(35,1030,184,72),false,_choose_channel)
		_channel_button.name="Channels"
		_exchange_button=_button("定向联络",Rect2(409,1030,276,72),false,_browse)
		_exchange_button.name="Exchange"
		_exchange_button.add_theme_font_size_override("font_size",22)
		_pity_label=_label("",Rect2(31,956,658,62),24,TEXT,HORIZONTAL_ALIGNMENT_CENTER)
		_pity_label.name="Guarantee"
		_pity_label.add_theme_constant_override("outline_size",6)
		_pity_label.add_theme_color_override("font_outline_color",BASE)
		_inscription()
	var rules_button := _button("寻访规则",Rect2(228 if not personal else 265,1030,172 if not personal else 190,72),false,_show_rules)
	rules_button.name = "Rules"
	rules_button.add_theme_font_size_override("font_size",20)
	var single := _button("单次寻访    %d"%Odds.PRICE_PER_DRAW,Rect2(35,1121,304,98),false,_request.bind(1))
	var ten := _button("十次寻访    %d"%(Odds.PRICE_PER_DRAW*10),Rect2(353,1121,332,98),true,_request.bind(10))
	single.name = "PullOne"
	ten.name = "PullTen"
	_update_pull_buttons(_content)
	for b: Button in [single,ten]:
		b.icon = Guidestone.ART
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_theme_constant_override("icon_max_width",32)
		b.add_theme_constant_override("h_separation",8)
		# Keep the stone within the printed edge, including the orange stamp.
		for state in ["normal","hover","pressed","disabled"]:
			var skin := b.get_theme_stylebox(state)
			skin.content_margin_left = 18
			skin.content_margin_right = 29


func _update_pull_buttons(counter: Control) -> void:
	var one := counter.get_node_or_null("PullOne") as Button
	if not one: return
	var ten := counter.get_node("PullTen") as Button
	one.disabled = (_pending and _mode=="counter") or _profile.gacha_credits<Odds.PRICE_PER_DRAW
	ten.disabled = one.disabled or _roster.size()==1 or _profile.gacha_credits<10*Odds.PRICE_PER_DRAW


# A patrol credit can arrive while a receipt, the bag animation, or the
# exchange directory is open. Keep that actor, receipt and channel intact.
func refresh_wallet(credits: int) -> void:
	_profile.gacha_credits=credits
	for amount: Label in find_children("CreditBalance","Label",true,false):
		amount.text=("星导石  " if amount.has_meta("stone_title") else "")+str(credits)
		if amount.get_parent().name=="SignalBalance": continue
		var stone:=amount.get_parent().get_node_or_null("Guidestone") as TextureRect
		if stone:
			var width:=amount.get_theme_font("font").get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,amount.get_theme_font_size("font_size")).x
			stone.position.x=amount.get_rect().end.x-width-53.
	if is_instance_valid(_saved_counter): _update_pull_buttons(_saved_counter)
	elif _mode=="counter": _update_pull_buttons(_content)


func take_parked_beacon() -> Entry:
	if _mode == "counter" and is_instance_valid(_entry) and _entry.camped:
		_content.remove_child(_entry)
		return _entry as Entry
	return null


func _show_rules() -> void:
	if _rules: return
	_rules = true
	_rules_first_child = _content.get_child_count()
	_block(Rect2(0,0,720,1280),Color(PlateStyle.DEEP,.68))
	_hit("RulesVeil","关闭寻访规则",Rect2(0,0,720,1280),_close_rules)
	Print.place(_content,"record",Rect2(23,86,674,1027))
	_label("信标寻访",Rect2(83,313,553,68),43,PlateStyle.PEN)
	PlateStyle.rule(_content,Vector2(83,398),551,PlateStyle.PEN,3)
	if _roster.size()==1:
		_label("特邀寻访    "+str(_roster[0].name),Rect2(86,447,553,85),29,PlateStyle.CLOTH)
		_label("本次邀请仅用于入队演练。",Rect2(86,538,553,71),24,PlateStyle.PEN)
	else:
		_label("单次 %d 星导石，十次 %d 星导石"%[Odds.PRICE_PER_DRAW,10*Odds.PRICE_PER_DRAW],Rect2(83,408,563,42),24,PlateStyle.CLOTH)
		_label("基础概率    6★ %d%%    5★ %d%%    4★及以下 %d%%"%[Odds.SIX,Odds.FIVE,Odds.LOW],Rect2(83,455,566,48),25,PlateStyle.RUST)
		_label("同档内每人等概率。职业频道优先同职业。",Rect2(83,505,562,43),23,PlateStyle.PEN)
		_label("各频道前 10 抽内至少获得一名五星或六星。",Rect2(83,559,566,41),23,PlateStyle.CLOTH)
		_label("单抽、十抽合计，仅一次。六星概率不变。",Rect2(83,600,566,41),23,PlateStyle.PEN)
		_label("连续 50 抽未出六星，从第 51 抽起每抽",Rect2(83,658,566,41),23,PlateStyle.CLOTH)
		_label("六星概率增加 2 个百分点，第 97 抽必得。",Rect2(83,699,566,41),23,PlateStyle.PEN)
		_label("全频道共计，获得六星后重置。",Rect2(83,740,566,41),23,PlateStyle.PEN)
		_label("每抽得 1 张联络券，重复干员额外得 1 张。",Rect2(83,798,565,41),23,PlateStyle.CLOTH)
		_label("定向联络不影响保底。",Rect2(83,839,565,41),23,PlateStyle.CLOTH)
	_button("返回寻访",Rect2(176,911,368,93),true,_close_rules)


func _close_rules() -> void:
	for i in range(_content.get_child_count()-1, _rules_first_child-1, -1):
		var part := _content.get_child(i)
		_content.remove_child(part)
		part.queue_free()
	_rules = false


func _credit(y := 51, ink := AQUA) -> void:
	var amount := _label("星导石  %d" % int(_profile.gacha_credits),Rect2(385,y-32,263,64),23,ink,HORIZONTAL_ALIGNMENT_RIGHT)
	amount.name="CreditBalance"
	amount.set_meta("stone_title",true)
	Guidestone.before_amount(amount)


func _request(count: int) -> void:
	if _pending or _mode!="counter" or _rules or (count!=1 and _roster.size()==1): return
	_pending = true
	pull_requested.emit(count)


func _show_entry() -> void:
	if _mode != "counter":
		_show_counter()
	for widget in _content.get_children():
		if widget != _entry:
			_content.remove_child(widget)
			widget.queue_free()
	_mode = "signal"
	_entry.finished.connect(_show_movie, CONNECT_ONE_SHOT)
	_entry.start(_rows)
	_toolbar(false)


func _show_movie() -> void:
	_clear_screen("movie")
	_movie = Movie.new()
	_movie.opening_sky_offset = Entry.DESCENT_SPAN
	_movie.sound_enabled = sound_enabled
	_movie.wallet = int(_profile.gacha_credits)
	_movie.configure(_rows[_cursor], _result.cards[_cursor])
	_movie.finished.connect(_on_delivery_finished, CONNECT_ONE_SHOT)
	_content.add_child(_movie)
	_toolbar(true)


func _on_delivery_finished() -> void:
	var remainder: float = _movie.presentation_elapsed - _movie.total_duration
	_show_bag()
	if remainder > 0.0:
		_process(remainder)


func _show_bag() -> void:
	if _mode != "movie":
		return
	_bag = _movie.delivery.counter
	_clear_screen("bag")
	_bag.reparent(_content, false)
	_bag.modulate.a = 1.0
	_bag.set_delivery(0)
	_toolbar(true)
	_age = 0.0
	_play_bag_sound(preload("res://assets/beacon/zipper.wav"), -4)
	set_process(true)


func _process(delta: float) -> void:
	if _mode != "bag":
		return
	var already_opened: bool = _bag.burst_emitted
	_age += delta
	var fraction := clampf(_age / OPEN_SECONDS, 0.0, 1.0)
	var opening := smoothstep(0.0, 1.0, fraction)
	if _bag.progress != opening:
		_bag.set_progress(opening)
	if not already_opened and _bag.burst_emitted:
		var band := int(_rows[_cursor].final_rarity)
		var cue := load("res://assets/beacon/native/audio/se_join_rarity2_star%d.mp3" % band) as AudioStream
		_play_bag_sound(cue, -9)
	if _age >= OPEN_SECONDS + OPEN_HOLD:
		_show_dossier()


func _play_bag_sound(stream: AudioStream, volume: float) -> void:
	if not sound_enabled:
		return
	var sound := AudioStreamPlayer.new()
	sound.bus = &"Effects"
	sound.stream = stream
	sound.volume_db = volume
	_content.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _show_dossier() -> void:
	_clear_screen("dossier", true)
	var row: Dictionary = _result.cards[_cursor]
	_paint_dossier(row)
	_receipt_button("Collect", "收下履历", _advance if _rows.size() > 1 else _show_counter)
	if _rows.size() > 1:
		_toolbar(false)


func _paint_dossier(row: Dictionary, review := false) -> void:
	PlateStyle.document(_content,"pass",Rect2(15,-206,690,1460))
	_terminal_header("干员履历",true,review)
	var illustration := _picture(_texture(str(row.get("cutin",row.full_art))),Rect2(87,258,540,534))
	illustration.name = "FullIllustration"
	if Selector.marked(_profile,row.id):
		Badge.bookmark(_content,true,Rect2(70,244,70,87)).accessibility_name="已关注"+str(row.name)
	illustration.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if row.get("trial_operator",false) else CanvasItem.TEXTURE_FILTER_LINEAR
	_label("★".repeat(int(row.rarity)),Rect2(71,785,397,47),29,PlateStyle.RUST)
	_label(str(row.name),Rect2(67,834,430,93),44 if str(row.name).length()>7 else 58,PlateStyle.PEN)
	_label("%s   ·   %s" % [row["class"],row.branch],Rect2(71,937,414,50),26,PlateStyle.CLOTH)
	_label(_copy_caption(row),Rect2(71,1015,564,45),23,PlateStyle.RUST)
	if row.has("unlock"):
		var nameplate := _label(row.unlock.title,Rect2(250,1015,394,45),23,PlateStyle.CLOTH)
		nameplate.clip_text = true
		nameplate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_portrait(row,Rect2(458,838,180,180))

func _shade(rect: Rect2, top: Color, bottom: Color) -> void:
	var veil := Control.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(veil,rect)
	veil.draw.connect(func(): PlateStyle.wash(veil,Rect2(Vector2.ZERO,veil.size),top,bottom))

func _terminal_header(title: String, allow_back: bool,review := false) -> void:
	var counter := _mode == "counter"
	var y := 81 if counter else (154 if not allow_back else 201)
	if counter:
		Print.place(_content,"paper",Rect2(21,20,678,126))
	else:
		PlateStyle.rule(_content,Vector2(61,y+43),596,PlateStyle.PEN,3)
	if allow_back:
		var back := _hit("Back","返回总览" if review else return_caption,Rect2(49,y-34,72,70),
			_show_results if review else func(): back_requested.emit())
		PlateStyle.return_key(back)
	_label(title,Rect2(131 if allow_back else 63,y-35,318,70),41,PlateStyle.PEN)
	_credit(y,PlateStyle.CLOTH)

func _receipt_button(id: String, caption: String, action: Callable) -> void:
	var receipt := _button(caption,Rect2(57,1108,605,93),false,action)
	receipt.name = id
	PlateStyle.imprint(receipt,PlateStyle.INK)

func _advance() -> void:
	if _cursor+1 >= _rows.size():
		_show_results()
	else:
		_cursor += 1
		_show_movie()


func _toolbar(current: bool) -> void:
	# These shortcuts navigate an already committed receipt. Their hit area
	# extends beyond the low-contrast ink, clear of the balance on the bag.
	if _mode == "dossier":
		var small := _button("查看总览",Rect2(503,255,144,64),false,_show_results)
		small.name = "Skip"
		PlateStyle.imprint(small,PlateStyle.CLOTH)
		return
	var start := 463 if current else 589
	var strip := Panel.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass := PlateStyle.style(Color("#0b152965"),Color.TRANSPARENT)
	glass.corner_radius_top_left = 19
	glass.corner_radius_bottom_left = 19
	strip.add_theme_stylebox_override("panel",glass)
	_place(strip,Rect2(start,17,720-start,43))
	_shortcut("Skip","查看总览",591,_show_results)
	if current:
		PlateStyle.rule(_content,Vector2(589,27),1,Color("#d8e4f18a"),23)
		if _mode=="movie": _shortcut("SkipOne","直接收件",463,_show_bag)
		elif _mode=="bag": _shortcut("Reveal","查看履历",463,_show_dossier)


func _shortcut(id: String, title: String, x: int, callback: Callable) -> void:
	var key := _hit(id,title,Rect2(x,3,126,71),callback)
	key.text = title
	key.tooltip_text = ""
	key.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	key.add_theme_font_size_override("font_size",21)
	key.add_theme_color_override("font_color",Color("#e4edf3da"))
	key.add_theme_color_override("font_hover_color",Color.WHITE)
	key.add_theme_color_override("font_pressed_color",Color("#ffc973"))
	key.add_theme_color_override("font_focus_color",Color("#ffc973"))
	key.add_theme_stylebox_override("focus",StyleBoxEmpty.new())


func _hit(id: String, description: String, rect: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.tooltip_text = description
	button.accessibility_name = description
	button.flat = true
	for key in ["normal","hover","pressed","disabled"]:
		button.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	button.pressed.connect(callback)
	_place(button,rect)
	return button


func _show_results() -> void:
	if _mode == "results":
		return
	_clear_screen("results")
	var cards: Array = _result.cards
	if cards.size() == 1:
		_paint_dossier(cards[0])
		_receipt_button("More","返回寻访",_show_counter)
		return
	var dispatch := preload("res://assets/interface/directory/delivery.png")
	Badge.icon(_content,dispatch,Rect2(0,-49,720,1330)).stretch_mode = TextureRect.STRETCH_SCALE
	_label("寻访结果",Rect2(89,63,260,72),48,PlateStyle.PEN)
	var balance := _label("%d"%int(_profile.gacha_credits),Rect2(384,66,220,68),39,PlateStyle.PEN,HORIZONTAL_ALIGNMENT_RIGHT)
	balance.name="CreditBalance"
	Guidestone.before_amount(balance)
	var new_count := cards.filter(func(row): return bool(row.new)).size()
	PlateStyle.rule(_content,Vector2(85,138),551)
	_label("寻访 %d 次    新收录 %d 位    联络券 +%d" % [cards.size(),new_count,_result.get("earned",0)],
		Rect2(83,142,555,59),26,PlateStyle.CLOTH,HORIZONTAL_ALIGNMENT_CENTER)
	for index in cards.size():
		var col := index % 2
		var line := floori(index/2.)
		_result_ticket(cards[index],index,Rect2(28+col*340,223+line*183,321,174))
	var more := _button("返回寻访",Rect2(33,1154,310,88),true,_show_counter)
	more.name = "More"
	Badge.tab(more,"pine")
	var confirm := _button(return_caption,Rect2(356,1154,332,88),true,func(): back_requested.emit())
	confirm.name = "Confirm"
	Badge.tab(confirm,"sienna")

func _result_ticket(row: Dictionary,index: int,rect: Rect2) -> void:
	var pass_card := Button.new()
	pass_card.name = "Receipt%d" % index
	_place(pass_card,rect)
	Badge.apply(pass_card,row,rect.size,int(row.rarity)>=5,Selector.marked(_profile,row.id))
	pass_card.accessibility_name += "，"+_copy_caption(row)
	pass_card.pressed.connect(_review_card.bind(row))
	var tag := Label.new()
	tag.name = "Acquired"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.text = "新" if row.get("new",false) else "×%d"%int(row.get("copies",1))
	if row.has("unlock"): tag.text = "潜能 %d"%int(row.unlock.copy)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size",21)
	tag.add_theme_font_override("font",PlateStyle.display_face())
	tag.add_theme_color_override("font_color",PlateStyle.INK)
	var span := maxf(59,PlateStyle.display_face().get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+26)
	var ink := "sienna" if row.get("new",false) or row.has("unlock") else "pine"
	var banner := Badge.icon(pass_card,Badge.art(ink),Rect2(rect.size.x-span-18,rect.size.y*.493,span,rect.size.y*.196))
	banner.name = "CopyStatus"
	banner.stretch_mode = TextureRect.STRETCH_SCALE
	tag.size = banner.size
	banner.add_child(tag)

func _review_card(row: Dictionary) -> void:
	if _mode!="results": return
	_clear_screen("dossier")
	_paint_dossier(row,true)
	_receipt_button("ReviewBack","返回总览",_show_results)

func _copy_caption(row: Dictionary) -> String:
	if row.has("unlock"): return "解锁潜能 %d"%row.unlock.copy
	return "首次收录" if bool(row.get("new", false)) else "已持有 ×%d" % int(row.get("copies", 1))


func _texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _portrait_cache.has(path):
		return _portrait_cache[path]
	if ResourceLoader.exists(path, "Texture2D"):
		var texture := load(path) as Texture2D
		_portrait_cache[path] = texture
		return texture
	return null


func _portrait(row: Dictionary, rect: Rect2) -> void:
	var stand := Stand.new()
	stand.name = "Stand_%s_%d" % [row.id, _content.get_child_count()]
	_place(stand, rect)
	stand.setup(row,true)


func _picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(picture, rect)
	return picture


func _label(caption: String, rect: Rect2, font_size: int, ink := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	if font_size >= 38: label.add_theme_font_override("font",PlateStyle.display_face())
	label.add_theme_color_override("font_color", ink)
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(label, rect)
	return label


func _button(caption: String, rect: Rect2, primary: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_size_override("font_size",28 if rect.size.x > 300 else 23)
	if primary:
		PlateStyle.stamp(button)
	else:
		PlateStyle.button(button)
	button.pressed.connect(action)
	_place(button, rect)
	return button


func _box(bg: Color, stroke: Color) -> StyleBox:
	return preload("res://ui/ship_plate.gd").style(bg, stroke)


func _panel(rect: Rect2, bg: Color) -> void:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(bg, LINE))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(panel, rect)


func _block(rect: Rect2, fill: Color) -> void:
	var block := ColorRect.new()
	block.color = fill
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(block, rect)


# Channel and exchange pages borrow the counter. Its parked truck stays
# alive and returns to the caller without replaying the departure.
func _inscription() -> void:
	if _mode!="counter" or not is_instance_valid(_channel_button): return
	_channel_button.text="常设频道" if channel.is_empty() else channel+"频道"
	_exchange_button.text="定向联络　%d 券"%Odds.vouchers(_profile,_roster)
	var misses:=Odds.pity(_profile)
	var first:=Odds.opening(_profile,channel)
	var intro:="首十已达成" if first>=Odds.FIRST_TEN else "首十  %d / 10"%first
	if first==Odds.FIRST_TEN-1: intro="下次必得 5★ 以上"
	_pity_label.text="下次 6★ %d%%    ·    至多 %d 抽获 6★    ·    %s"%[Odds.six_rate(misses),Odds.GUARANTEE-misses,intro]


func _sheet(kind: String) -> void:
	if _mode=="counter":
		_saved_counter=_content
		_saved_counter.hide()
	else:
		remove_child(_content)
		_content.queue_free()
	_mode=kind
	_ticket+=1
	_content=Control.new()
	_content.name=kind.capitalize()
	_content.size=Vector2(720,1280)
	add_child(_content)
	PlateStyle.document(_content)


func close_book() -> void:
	if _pending or not is_instance_valid(_saved_counter): return
	if _mode=="offer":
		directory()
		return
	remove_child(_content)
	_content.queue_free()
	_content=_saved_counter
	_saved_counter=null
	_content.show()
	_mode="counter"
	_ticket+=1
	_inscription()


func _sheet_title(title: String,info: String) -> void:
	var back:=_hit("CloseBook","返回寻访",Rect2(48,133,74,72),close_book)
	PlateStyle.return_key(back)
	_label(title,Rect2(132,125,316,80),40,PlateStyle.PEN)
	_label(info,Rect2(390,132,260,71),23,PlateStyle.CLOTH,HORIZONTAL_ALIGNMENT_RIGHT)
	PlateStyle.rule(_content,Vector2(61,216),596,PlateStyle.PEN,3)


func _choose_channel() -> void:
	if _mode!="counter" or _rules or _pending: return
	_sheet("channel")
	_sheet_title("寻访频道","六星保底共用")
	var count: int=_roster.filter(Odds.can_recruit).size()
	var full:=_button("常设频道    ·    %d 位干员"%count,Rect2(68,244,584,79),channel.is_empty(),_tune.bind(""))
	full.name="OpenAll"
	if not channel.is_empty(): PlateStyle.imprint(full,PlateStyle.CLOTH)
	for i in Odds.CLASSES.size():
		var occupation: String=Odds.CLASSES[i]
		var n:=_roster.filter(func(row):return Odds.can_recruit(row) and row["class"]==occupation).size()
		var key:=_button(occupation+"     %d 位"%n,Rect2(67+300*(i%2),344+91*floorf(i/2.),283,83),channel==occupation,_tune.bind(occupation))
		key.name="Channel%d"%i
		if channel!=occupation: PlateStyle.imprint(key,PlateStyle.CLOTH)
		key.disabled=n==0
	PlateStyle.rule(_content,Vector2(65,733),584)
	_label("按六星、五星、四星及以下三档抽取。",Rect2(68,751,582,51),23,PlateStyle.PEN)
	_label("同档内本职业等概率。空档由常设同档补位。",Rect2(68,804,582,51),23,PlateStyle.PEN)
	_label("每个频道首次 10 抽内必得五星或六星。",Rect2(68,857,582,51),24,PlateStyle.CLOTH)
	var key:=_button("查看当前频道名单",Rect2(102,964,510,86),true,_browse)
	key.name="BrowsePool"


func _tune(next: String) -> void:
	if _mode!="channel" or _pending: return
	channel=next
	close_book()


func _browse() -> void:
	if _pending or (_mode!="channel" and _mode!="counter") or _rules: return
	_limited=_mode=="channel"
	_filters={}
	_leaf=0
	directory()


func _cards() -> Array:
	if not _limited or channel.is_empty(): return _roster.filter(Odds.can_recruit)
	var result: Array=[]
	for arr: Array in Odds.buckets_for(_roster,channel).values(): result.append_array(arr)
	return result


func _turn(n: int) -> void:
	if _mode!="directory" or _pending: return
	_leaf+=n
	directory()


func _conditions() -> void:
	if _mode!="directory" or _pending: return
	var funds:=Odds.vouchers(_profile,_roster)
	var enough:=func(card: Dictionary): return Odds.PRICES[int(card.rarity)-1]<=funds and Odds.Training.progress(_profile,card).rank<4
	Selector.open_in(_content,_cards(),_filters,_profile,_set_conditions,enough,true)


func _set_conditions(criteria: Dictionary) -> void:
	_filters=criteria.duplicate(true)
	_leaf=0
	directory()


func _toggle_scope() -> void:
	if _mode!="directory" or _pending: return
	_limited=not _limited
	_leaf=0
	directory()


func directory() -> void:
	_sheet("directory")
	var wallet:=Odds.vouchers(_profile,_roster)
	_sheet_title("定向联络","联络券  %d"%wallet)
	var all:=_cards()
	var enough:=func(row: Dictionary): return Odds.PRICES[int(row.rarity)-1]<=wallet and Odds.Training.progress(_profile,row).rank<4
	var rows:=Selector.filter(all,_filters,_profile,enough)
	var pages:=maxi(1,ceili(rows.size()/7.))
	_leaf=posmod(_leaf,pages)
	var focus: String=channel+"频道" if _limited and not channel.is_empty() else "常设全员"
	var scope:=_button(focus+"   %d"%rows.size(),Rect2(59,234,261,66),false,_toggle_scope)
	scope.name="Scope"
	PlateStyle.imprint(scope,PlateStyle.CLOTH)
	scope.disabled=channel.is_empty()
	var filter:=_button("名单筛选" if Selector.summary(_filters).is_empty() else "改筛选",Rect2(326,234,165,66),false,_conditions)
	filter.name="ExchangeFilter"
	PlateStyle.imprint(filter,PlateStyle.CLOTH)
	var clear:=_button("清空",Rect2(497,234,154,66),false,_set_conditions.bind({}))
	clear.name="ClearSearch"
	PlateStyle.imprint(clear,PlateStyle.CLOTH)
	clear.disabled=_filters.is_empty()
	for i in mini(7,rows.size()-7*_leaf):
		var row: Dictionary=rows[_leaf*7+i]
		var y:=310+i*99
		_portrait(row,Rect2(59,y,90,92))
		var rank: Dictionary=Odds.Training.progress(_profile,row)
		var label: String=row.name
		if _limited and not channel.is_empty() and row["class"]!=channel: label+="  ·  补位"
		_label(label,Rect2(155,y+2,348,46),26 if label.length()<12 else 21,PlateStyle.PEN)
		var line: String="未联结" if rank.rank<1 else ("潜能已满" if rank.rank>=4 else "潜能 %d"%rank.rank)
		_label("%d★   %s     %s"%[row.rarity,row["class"],line],Rect2(155,y+44,324,44),22,PlateStyle.CLOTH)
		var price:=int(Odds.PRICES[int(row.rarity)-1])
		var button:=_button("%d 券"%price if rank.rank<4 else "查看",Rect2(500,y+15,151,65),rank.rank<4 and price<=wallet,_inspect.bind(row.id,_ticket))
		if not (rank.rank<4 and price<=wallet): PlateStyle.imprint(button,PlateStyle.CLOTH)
		button.name="Check_"+row.id
		button.accessibility_name="查看%s，%d张联络券"%[row.name,price]
		PlateStyle.rule(_content,Vector2(68,y+95),582)
	if rows.is_empty():
		_label("名单中没有符合条件的干员",Rect2(70,496,576,67),27,PlateStyle.CLOTH,HORIZONTAL_ALIGNMENT_CENTER)
		_button("清除筛选",Rect2(163,614,394,78),true,_set_conditions.bind({})).name="RestoreAll"
	_label("%d / %d"%[_leaf+1,pages],Rect2(223,1022,268,78),25,PlateStyle.CLOTH,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		var key:=_button("上一页" if not i else "下一页",Rect2(64+394*i,1022,194,77),false,_turn.bind(i*2-1))
		PlateStyle.imprint(key,PlateStyle.CLOTH)
		key.name="Previous" if i==0 else "Next"
		key.disabled=pages<2
	_label("每次寻访得 1 券，重复干员再得 1 券",Rect2(60,1110,600,49),22,PlateStyle.PENCIL,HORIZONTAL_ALIGNMENT_CENTER)


func _inspect(id: String,current: int) -> void:
	if _mode!="directory" or _ticket!=current or _pending: return
	var idx:=_roster.find_custom(func(row):return row.id==id and Odds.can_recruit(row))
	if idx<0: return
	_chosen=id
	_offer(_roster[idx])


func _offer(card: Dictionary,message: String="",purchased:=false) -> void:
	_sheet("offer")
	var price:=int(Odds.PRICES[int(card.rarity)-1])
	var balance:=Odds.vouchers(_profile,_roster)
	var level:=Odds.Training.progress(_profile,card)
	var full: bool=level.rank>=4
	var ok: bool=not full and balance>=price
	_sheet_title("联络成功" if purchased else "定向联络","联络券  %d"%balance)
	_picture(_texture(str(card.get("cutin",card.full_art))),Rect2(101,245,513,422)).texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait(card,Rect2(479,652,152,152))
	_label(card.name,Rect2(70,664,410,74),41 if card.name.length()<9 else 33,PlateStyle.PEN)
	_label("%d★    %s    ·    %s"%[int(card.rarity),card["class"],card.branch],Rect2(75,739,407,57),24,PlateStyle.CLOTH)
	_label("技能    "+card.skill,Rect2(74,810,553,57),24,PlateStyle.PEN)
	var hint: String="首次联结" if level.rank==0 else ("潜能已满" if full else "解锁潜能 %d    %s"%[level.rank+1,card.duplicates[level.rank-1].title])
	if purchased: hint=_copy_caption(card)+("    "+str(card.unlock.title) if card.has("unlock") else "")
	_label(hint,Rect2(73,873,581,54),24 if hint.length()<19 else 21,PlateStyle.RUST)
	if not ok and not purchased and not full and message.is_empty(): message="还差 %d 张联络券"%(price-balance)
	if not purchased and ok and message.is_empty(): message="使用 %d 张，剩余 %d 张"%[price,balance-price]
	if purchased: message="已加入干员名录"
	_label(message,Rect2(73,927,581,54),22,PlateStyle.CLOTH)
	if purchased:
		_button("返回名录",Rect2(115,1003,481,92),true,close_book).name="Received"
		return
	var cancel:=_button("返回名录",Rect2(63,1003,237,83),false,close_book)
	cancel.name="Decline"
	PlateStyle.imprint(cancel,PlateStyle.CLOTH)
	var confirm:=_button(("联络   %d 券"%price) if not full else "潜能已满",Rect2(318,998,331,95),true,_send.bind(_ticket))
	confirm.name="Obtain"
	confirm.disabled=not ok


func _send(ticket: int) -> void:
	if _pending or _mode!="offer" or ticket!=_ticket: return
	_pending=true
	exchange_requested.emit(_chosen,ticket)


func exchange_result(receipt: Dictionary, ticket: int) -> void:
	if _mode!="offer" or _ticket!=ticket: return
	_pending=false
	if receipt.ok:
		_profile.gacha_owned=receipt.owned.duplicate(true)
		_profile.gacha_vouchers=receipt.vouchers
		_offer(receipt.card,"",true)
	else:
		var idx:=_roster.find_custom(func(row):return row.id==_chosen)
		if idx>=0: _offer(_roster[idx],receipt.reason)
		else: close_book()


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	_content.add_child(control)
