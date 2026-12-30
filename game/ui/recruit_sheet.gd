extends RefCounted
## Three opening vouchers live only on the desk. The actual run (and hope
## payment) is still created by start_run after the formation is confirmed.
const Plate := preload("res://ui/ship_plate.gd")
const Mark := preload("res://ui/interface_marks.gd")
const Badge := preload("res://roster/gallery_badge.gd")
const Portrait := preload("res://roster/idle_portrait.gd")
const Operators := preload("res://battle/trial_operators.gd")
const Selector := preload("res://roster/selector.gd")
const Rules := preload("res://route.gd")
const ENVELOPE := preload("res://assets/interface/journey_second/tickets.png")
const TEAM := preload("res://assets/interface/journey_second/team.png")
const SHEET := preload("res://assets/interface/journey_second/dossier.png")
const STOCK := preload("res://ui/recruit_stock.gdshader")
const CARDS := preload("res://assets/interface/journey_review/candidate.png")
const INSIGNIA := preload("res://assets/interface/journey_second/professions.png")
const CLASSES := ["先锋","狙击","辅助","近卫","重装","术师","医疗","特种"]
const PAGE := 6

var host
var confirmed := []
var picking := false
var _last_order := []
var _selected_id := ""
var _list
var _opening := false
var _records := []
var _budget := 0
var _cards: Array[Button] = []
var _preview: Control
var _board: TextureRect
var _surface: Control
var _offer: Array = []
var _support: Button


func _label(text: String, rect: Rect2, px: int, ink:=Plate.PEN, center:=false, parent: Control=null) -> Label:
	var face := Plate.display_face()
	var width := face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var label: Label = host.caption(text,rect,mini(px,floori(px*rect.size.x/maxf(width,1.))),ink,center,parent)
	label.add_theme_font_override("font",face)
	label.clip_text = true
	label.accessibility_name = text
	return label


func _key(id: String, text: String, rect: Rect2, cb: Callable, px:=25, ink:=Plate.CLOTH, parent: Control=null) -> Button:
	var b: Button = host.action(text,rect,cb,Plate.CLOTH,true,parent)
	b.name = id
	b.accessibility_name = text
	Plate.imprint(b,ink)
	b.add_theme_font_size_override("font_size",px)
	return b


func _back(cb: Callable, spot:=Vector2(66,67)) -> void:
	host.page_back = cb
	var b := _key("ReturnRecruit","",Rect2(spot,Vector2(71,72)),cb)
	b.accessibility_name = "返回"
	Plate.return_key(b)


func _face(op: Dictionary, rect: Rect2, parent: Control) -> void:
	var face := Portrait.new()
	face.setup(op)
	host.place(face,rect,parent)


func _art(texture: Texture2D, target: Rect2, region:=Rect2(), parent: Control=null) -> TextureRect:
	if region.has_area():
		var clip := AtlasTexture.new()
		clip.atlas = texture
		clip.region = region
		clip.filter_clip = true
		texture = clip
	var part := Badge.icon(host.screen if parent==null else parent,texture,target)
	part.stretch_mode = TextureRect.STRETCH_SCALE
	return part


func _ink_button(id: String, text: String, callback: Callable) -> Button:
	var bounds := Rect2(82,997,554,113) if id=="FillOpening" else Rect2(67,1014,583,89)
	var key := _key(id,text,bounds,callback,42,Plate.INK)
	for state in ["normal","hover","focus","pressed"]:
		var skin := StyleBoxEmpty.new()
		skin.content_margin_right = 70
		key.add_theme_stylebox_override(state,skin)
	key.add_theme_color_override("font_hover_color",Color.WHITE)
	return key


func show_opening(app, fresh: bool) -> void:
	host = app
	var previous: String = app.page
	app.begin_page("starter")
	if app.lesson!=null:
		_formation()
		return
	if fresh:
		confirmed.clear()
		picking = false
		_last_order.clear()
		_selected_id = ""
	if previous in ["team_plans","testing_party"] and app.departure_order!=_last_order:
		confirmed.assign([0,1,2])
	if previous=="gallery" and picking and _last_order.size()==3:
		for i in 3:
			if app.departure_order[i]!=_last_order[i]:
				accept_slot(i)
	_last_order = app.departure_order.duplicate()
	if picking: _picker(true)
	elif confirmed.size()==3: _formation()
	else: _tickets()


func accept_slot(slot: int) -> void:
	if not confirmed.has(slot): confirmed.append(slot)
	picking = false
	_selected_id = ""


func open_slot(slot: int) -> void:
	picking = true
	_selected_id = host.departure_order[slot]
	host.opening_list.reset()
	# Seats are pre-filled with a legal, zero-cost trio. A voucher opens on
	# the proposed profession. Changing its filter never mutates the party.
	var op: Dictionary = host.operator(_selected_id)
	if not confirmed.has(slot) and not op.special:
		host.opening_list.criteria = {"job":op["class"]}
	host.starter_page()


func _return_to_group() -> void:
	picking = false
	host.starter_page()


func _complete() -> void:
	if host.page!="starter" or not host._valid_departure(): return
	confirmed.assign([0,1,2])
	host.starter_page()


func _heading(art: Texture2D, text: String) -> void:
	_art(art,Rect2(0,0,720,1280))
	var top := 98 if art==ENVELOPE else 76
	_back(host.region,Vector2(168,top-36))
	_label(text,Rect2(229,top-33,166,66),38)
	Badge.icon(host.screen,Mark.art("hope"),Rect2(410,top-16,32,32),Plate.CLOTH)
	_label("希望 %d"%(host._opening_budget()-host._opening_spent()),Rect2(450,top-26,98,52),26,Plate.CLOTH)


func _job(key: Button, op: Dictionary, area: Rect2) -> void:
	var index := CLASSES.find(op["class"])
	if index<0: return
	var w := INSIGNIA.get_width()/4.
	var h := INSIGNIA.get_height()/2.
	var mark := _art(INSIGNIA,area,Rect2(w*(index%4),h*(index/4),w,h),key)
	mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func _footer(ready: bool) -> void:
	var y := 1136 if ready else 1147
	_key("OpenPlans","方案簿",Rect2(38,y,170,87),host._trial_from_starter.bind(true),27,Plate.INK)
	_key("TryParty","编队演习",Rect2(474,y,190,87),host._trial_from_starter.bind(false),27,Plate.INK)
	if ready: _key("ArrangeOrders","托管部署",Rect2(221,y,238,87),host.team_book.orders.bind(host,true,host.starter_page),27,Plate.INK)


func _tickets() -> void:
	_heading(ENVELOPE,"初始招募")
	_label("选择招募券",Rect2(103,430,311,60),34)
	_label("剩余 %d"%(3-confirmed.size()),Rect2(471,430,160,60),29,Plate.CLOTH,true)
	for i in 3:
		var op: Dictionary = host.operator(host.departure_order[i])
		var chosen := confirmed.has(i)
		var key := _key("Seat%d"%i,"",Rect2(82+190*i,515,174,417),host.choose_opening_slot.bind(i))
		key.accessibility_name = ("调整" if chosen else "使用")+op["class"]+"招募券"
		if chosen:
			_face(op,Rect2(15,39,144,145),key)
		else:
			_job(key,op,Rect2(11,40,152,152))
		_label(op.get("short_name",op.name) if chosen else op["class"],Rect2(7,183,160,68),43,Plate.PEN,true,key)
		_label("首发" if i==0 else ("驻台或随队" if Operators.is_highland(op) else "地面"),Rect2(7,251,160,50),25,Plate.PENCIL,true,key)
		_label("已招募" if chosen else "选人",Rect2(9,339,156,59),31,Plate.CLOTH if chosen else Plate.RUST,true,key)
	_ink_button("FillOpening","采用推荐编队" if confirmed.is_empty() else "补齐推荐队员",_complete)
	_footer(false)


func _formation() -> void:
	_heading(TEAM,"初始编队")
	for i in 3:
		var op: Dictionary = host.operator(host.departure_order[i])
		var key := _key("Seat%d"%i,"",Rect2(39+215*i,276,211,333),host.choose_opening_slot.bind(i))
		key.accessibility_name = "替换"+op.name
		_face(op,Rect2(24,32,163,160),key)
		_label(op.get("short_name",op.name),Rect2(8,184,195,54),36,Plate.PEN,true,key)
		var posting: String = "驻台或随队" if Operators.is_highland(op) else "地面"
		if host.lesson==null:
			posting = {"post":"驻台","follow":"随队","separate":"独立"}.get(host.starting_orders.get(op.id,""),posting)
			if host.starting_orders.get("first","")==op.id: posting="优先"+posting
		_label("首发 · 免费" if i==0 else "%s · %d费"%[posting,op.cost],Rect2(5,239,201,41),23,Plate.CLOTH,true,key)
		_label("借调" if op.special else op["class"],Rect2(5,292,201,40),24,Plate.INK,true,key)
	_label("初始招募券",Rect2(65,639,180,55),28)
	for i in 3:
		var op: Dictionary = host.operator(host.departure_order[i])
		var key := _key("AdjustSeat%d"%i,"",Rect2(54+209*i,717,191,245),host.choose_opening_slot.bind(i))
		key.disabled = host.lesson!=null
		key.accessibility_name = "调整第%d位"%[i+1]
		_job(key,op,Rect2(47,7,97,97))
		_label(op["class"],Rect2(8,98,175,40),29,Plate.PEN,true,key)
	if host.lesson==null:
		_support = _key("SupportRequest","借调第%d位"%(host.opening_slot+1),Rect2(486,636,172,61),host._show_loans,25,Plate.RUST)
		_support.disabled = host._loan_candidates().is_empty()
		if not host.profile.history.is_empty():
			var supply := Rules.relic("kettle")
			var title := "取消补给" if host.landing_supply else "携带补给"
			var key := _key("Supply","",Rect2(248,637,218,55),host.toggle_supply)
			_label(title,Rect2(51,0,164,29),23,Plate.RUST,true,key)
			_label("生命 +2  希望 +1",Rect2(51,28,164,25),17,Plate.CLOTH,true,key)
			key.accessibility_name = title+"  "+supply.description
			Badge.icon(key,host.atlas_icon("relics",supply.icon),Rect2(0,3,50,50))
			key.disabled = host.landing_supply and host._opening_budget()<=host._opening_spent()
			key.tooltip_text = supply.name+"  "+supply.description
		_footer(true)
	_ink_button("StartInvestigation","三人出发",host.start_run.bind(host.initial_leader)).disabled = not host._valid_departure()


func show_voucher(app) -> void:
	host = app
	app.begin_page("voucher")
	_picker(false)


func _price(op: Dictionary) -> int:
	return Rules.hope_cost(int(op.rarity),not _opening and host.run.team.has(op.id),{} if _opening else host.run)


func _affordable(op: Dictionary) -> bool:
	return _price(op)<=_budget


func _group() -> Array:
	var slot: int = host.opening_slot
	return host.port_roster().filter(func(op): return host._compatible(op,host.departure_order,slot) and (slot!=0 or Operators.can_lead(op)))


func _redraw() -> void:
	if _opening: host.starter_page()
	else: host.voucher()


func _filter() -> void:
	Selector.open_in(host.screen,_records,_list.criteria,host.profile,_apply,_affordable)


func _apply(options: Dictionary) -> void:
	_list.criteria = options.duplicate(true)
	_list.page = 0
	_redraw()


func _turn(direction: int) -> void:
	_list.page = posmod(_list.page+direction,_list.count)
	_selected_id = ""
	_redraw()


func _picker(opening: bool) -> void:
	_opening = opening
	_list = host.opening_list if opening else host.voucher_list
	_records = _group() if opening else Rules.voucher_options(host.run,host.available_roster())
	var label: String
	var status: String
	var key: String
	if opening:
		var old: Dictionary = host.operator(host.departure_order[host.opening_slot])
		_budget = host._opening_budget() - host._opening_spent() + Rules.hope_cost(old.rarity,false)
		label = str(_list.criteria.get("job","联合")) + "招募券"
		status = "已招募  %d/3"%confirmed.size()
		key = "seat%d"%host.opening_slot
	else:
		var run: Dictionary = host.run
		_budget = int(run.hope)
		var limit := Rules.carry_limit(run)
		var role := str(run.voucher_role)
		if run.has("voucher_extra"): role+=" / "+str(run.voucher_extra)
		label = ("联合" if role.is_empty() else role)+"招募券"
		status = "携带 %d/%d"%[mini(limit,run.team.size()),limit]
		if run.team.size()>=limit and _records.any(func(op): return op.id not in run.team): status = "新干员转入后备"
		key = "%s:%d:%d:%s:%s"%[str(run.seed),run.get("fights",0),run.team.size(),role,run.promoted]
		if _list.scope!=key or host.lesson!=null:
			_list.reset()
			_selected_id = ""
	_list.scope = key
	_offer = Selector.filter(_records,_list.criteria,host.profile,_affordable)
	_list.population = _offer.size()
	_list.count = maxi(1,ceili(float(_list.population)/PAGE))
	_list.page = clampi(_list.page,0,_list.count-1)
	_list.visible = _offer.slice(_list.page*PAGE,(_list.page+1)*PAGE)
	var visible: Array = _list.visible
	if not visible.any(func(op): return op.id==_selected_id):
		_selected_id = visible.front().id if not visible.is_empty() else ""
		for op: Dictionary in visible:
			if _affordable(op) and (opening or not op.id in host.run.team):
				_selected_id = op.id
				break
	_board = _art(SHEET,Rect2(0,0,720,1280))
	_back(_return_to_group if opening else host.home,Vector2(45,98))
	_label(label,Rect2(122,101,332,65),31 if label.length()>7 else 41)
	_label(status,Rect2(465,104,189,56),26,Plate.CLOTH,true)
	if host.lesson==null:
		_key("SearchRoster","筛选",Rect2(49,177,100,59),_filter,24,Plate.INK)
		if not _list.criteria.is_empty():
			_key("ClearList","全职业" if opening else "全部",Rect2(145,177,93,59),_apply.bind({}),23,Plate.INK)
		if opening:
			_support = _key("SupportRequest","借调支援",Rect2(497,177,157,59),host._show_loans,22,Plate.INK)
			_support.disabled = host._loan_candidates().is_empty()
		else:
			_label("%d / %d"%[_list.page+1,_list.count],Rect2(517,177,132,59),23,Plate.INK,true)
	if _list.count>1:
		for side in [-1,1]:
			var b := _key("ListPrev" if side<0 else "ListNext","",Rect2(3 if side<0 else 663,277,54,412),_turn.bind(side))
			b.accessibility_name = "上页" if side<0 else "下页"
			Badge.icon(b,Badge.art("previous" if side<0 else "next"),Rect2(11,182,32,45),Plate.INK)
	if opening and _list.count>1:
		_label("%d / %d"%[_list.page+1,_list.count],Rect2(302,660,116,22),16,Plate.INK,true)
	_cards.clear()
	for i in visible.size():
		var op: Dictionary = visible[i]
		var scale_factor := 1.25 if visible.size()==2 else (1.04 if visible.size()==3 else .925)
		var cell := Vector2(201,224)*scale_factor
		var top := 254. if visible.size()>3 else 459.-cell.y*.5
		var left := 360.-cell.x*.5*mini(3,visible.size()-3*(i/3))
		var area := Rect2(Vector2(left+cell.x*(i%3)+3.,top+cell.y*(i/3)).round(),(Vector2(194,222)*scale_factor).round())
		if visible.size()==1: area=Rect2(59,266,602,388)
		var b := _key("Pick_"+op.id,"",area,_select.bind(op.id))
		b.accessibility_name = "查看%s，%d 希望"%[op.name,_price(op)]
		_cards.append(b)
	if visible.is_empty():
		_label("没有符合条件的干员",Rect2(90,391,540,74),30,Plate.INK,true)
		if not _list.criteria.is_empty(): _key("ResetList","清除筛选",Rect2(221,473,278,66),_apply.bind({}),27,Plate.INK)
	_surface = host.screen
	if host.lesson==null:
		# operator_scroll owns the native finger until release, including
		# drags that start and finish on the same candidate or paid action.
		var sheet := preload("res://ui/operator_scroll.gd").new()
		sheet.name = "RecruitList"
		sheet.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sheet.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		host.place(sheet,Rect2(0,0,720,1280))
		_surface = Control.new()
		_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sheet.add_child(_surface)
		for button in host.screen.get_children():
			if button is Button: button.reparent(_surface,false)
	_select(_selected_id)

func _select(id: String) -> void:
	_selected_id = id
	if is_instance_valid(_preview):
		_preview.get_parent().remove_child(_preview)
		_preview.queue_free()
	_preview = Control.new()
	_preview.name = "Selection"
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.place(_preview,Rect2(0,0,720,1280),_surface)
	for i in _cards.size():
		var op: Dictionary = _list.visible[i]
		var picked: bool = op.id==id
		if _cards.size()==1:
			var illustration := Badge.icon(_preview,load(op.cutin),_cards[i].get_rect())
			illustration.name="RecruitPortrait"
			continue
		var region := Rect2(344 if picked else 82,330,257,295)
		var card := _art(CARDS,_cards[i].get_rect(),region,_preview)
		var matte := ShaderMaterial.new()
		matte.shader = STOCK
		matte.set_shader_parameter("badge_origin",region.position)
		card.material = matte
		card.scale = card.size / Vector2(194,222)
		card.size = Vector2(194,222)
		_face(op,Rect2(36,22,122,116),card)
		_label(str(op.get("short_name",op.name)),Rect2(9,136,176,39),27,Plate.INK if picked else Plate.PEN,true,card)
		var promote: bool = not _opening and host.run.team.has(op.id)
		if promote:
			_label("进阶 %d"%_price(op),Rect2(19,171,156,39),24,Plate.RUST,true,card)
		else:
			Badge.icon(card,Mark.art("hope"),Rect2(60,179,23,23),Plate.CLOTH)
			_label(str(_price(op)),Rect2(88,171,54,39),26,Plate.PEN if _affordable(op) else Plate.RUST,true,card)
	_board.material = null
	var offer: Dictionary = host.operator(id)
	if not offer.is_empty():
		var price := _price(offer)
		var remaining := _budget-price
		_label("希望 %d → %d"%[_budget,remaining] if remaining>=0 else "希望 %d · 差 %d"%[_budget,-remaining],Rect2(234,178,260,58),28,Plate.INK if remaining>=0 else Plate.GOLD,true,_preview)
		_details(offer)
		var promo: bool = not _opening and host.run.team.has(id)
		var text := "%s   %d 希望"%["进阶" if promo else "招募",price]
		var action := _key("Recruit_"+id,text if remaining>=0 else "希望不足",Rect2(306,1131,365,86),_confirm.bind(id),32,Plate.INK,_preview)
		action.add_theme_color_override("font_disabled_color",Plate.INK)
		action.disabled = remaining<0
		if action.disabled:
			var muted := ShaderMaterial.new()
			muted.shader = STOCK
			muted.set_shader_parameter("mute_action",true)
			_board.material = muted
	else:
		_label("无可选干员",Rect2(268,749,370,75),34,Plate.PENCIL,false,_preview)
		_label("返回",Rect2(304,1130,365,88),30,Plate.INK,true,_preview)
		_key("NoCandidateBack","",Rect2(304,1130,365,88),_return_to_group if _opening else host.home,22,Plate.INK,_preview).accessibility_name="返回"
		_label("希望 %d"%_budget,Rect2(234,178,260,58),28,Plate.INK,true,_preview)
	if _opening:
		_key("ReturnTickets","返回编队" if confirmed.size()==3 else "返回选券",Rect2(50,1132,233,87),_return_to_group,29,Plate.CLOTH,_preview)
	else:
		var refund := Rules.affordable_options(host.run,host.available_roster()).is_empty()
		_key("RedeemTicket" if refund else "PassTicket","领取 1 希望" if refund else "放弃招募",Rect2(50,1132,233,87),host.recruit.bind("refund" if refund else ""),28,Plate.CLOTH,_preview)


func _confirm(id: String) -> void:
	if id!=_selected_id or not _list.visible.any(func(o): return o.id==id and _affordable(o)): return
	if _opening: host.choose_opening_member(id)
	else: host.recruit(id)


func _details(raw: Dictionary) -> void:
	var op:=preload("res://roster/training.gd").apply(host.profile,raw)
	_face(op,Rect2(84,740,140,128),_preview)
	_label(op.name,Rect2(253,706,358,69),43,Plate.PEN,false,_preview)
	var ribbon := Badge.stars(int(op.rarity))
	Badge.icon(_preview,ribbon,Rect2(255,776,28*ribbon.get_width()/float(ribbon.get_height()),28))
	Badge.icon(_preview,Badge.job(op["class"]),Rect2(254,824,36,36),Plate.CLOTH)
	var station := "驻台或随队" if Operators.is_highland(op) else "地面"
	_label("%s  ·  %s     部署 %d"%[op["class"],station,op.cost],Rect2(301,813,351,54),24,Plate.PEN,false,_preview)
	var extra := {"all":true,"support_only":true} if op.get("special",false) else {}
	var dossier := _key("Details_"+op.id,"",Rect2(63,704,578,162),host.gallery.bind(_redraw,op.id,extra),22,Plate.CLOTH,_preview)
	dossier.accessibility_name = "查看%s的干员档案"%op.name
	dossier.tooltip_text = dossier.accessibility_name
	Badge.icon(dossier,Badge.art("next"),Rect2(568,29,18,23))
	var promoting: bool = not _opening and host.run.team.has(op.id)
	for i in 3:
		var kind: String = ["hp","atk","def"][i]
		Badge.icon(_preview,Badge.art(kind),Rect2(83+i*193,903,37,35))
		_label("%d"%roundi(op[kind]),Rect2(141+i*193,897,109,48),30,Plate.PEN,false,_preview)
	_label(op.skill,Rect2(70,956,336,56),33,Plate.PEN,false,_preview)
	var cost := "部署时发动" if int(op.sp_cost)==0 else "%s   %d 技力"%[op.activation,op.sp_cost]
	_label(cost,Rect2(414,956,239,56),23,Plate.CLOTH,true,_preview)
	var text: String = "进阶后    生命上限 +18%    攻击力 +9%" if promoting else op.skill_desc
	if not _opening and host.run.return_phase=="complete" and host.run.result.has("promoted_by_joker"):
		text = str(host.operator(host.run.result.promoted_by_joker).name)+" 已进阶    "+text
	var detail: Label = host.wrapped(text,Rect2(71,1017,581,104),22,Plate.PENCIL,_preview)
	detail.max_lines_visible = 3
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
