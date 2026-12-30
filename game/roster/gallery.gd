extends Control

signal back_requested
signal train_requested(id: String)
signal pin_requested(id: String)
signal team_requested(state: Dictionary)
const Selector := preload("res://roster/selector.gd")
var filters := {}
var can_form := false
signal practice_requested(id: String, on_post: bool, state: Dictionary)
signal loan_requested(id: String)

const PAGE_SIZE := 8
const REGISTER := preload("res://assets/interface/directory/register.png")
const DOSSIER := preload("res://assets/interface/directory/dossier.png")
const Badge := preload("res://roster/gallery_badge.gd")
const Briefs := preload("res://roster/potential_briefs.gd")
const Demo := preload("res://roster/gallery_demo.gd")
const Mastery := preload("res://roster/mastery.gd")
var profile := {}
var potential_tab := false
var trial_full := false
var highlight := 0
var note_offset := -1
var route_label := ""
var debrief := false
signal advance_requested
var register: Array = []
var owned := {}
var all_mode := false
var loan_mode := false
var support_only := false
var page_index := 0
var query := ""
var filter_rarity := 0
var _line: LineEdit

const BasicPreview := preload("res://roster/basic_preview.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Rules := preload("res://route.gd")
const Battle := preload("res://battle/battle.gd")

const INK := Plate.PEN
const SILVER := Plate.PENCIL
const AMBER := Plate.RUST
var operators: Array = []
var selected := ""
var job_filter := ""
var dossier_module := ""
var in_dossier := false
var skill_tab := false
var direct_entry := false
var content: Control
var list: ScrollContainer
var scroll_position := 0


func setup(roster: Array, available_ids: Array, operator_id := "", view_state := {}) -> void:
	# Directory, filters, direct links and page turns share one ordered list.
	# Unknown IDs from an older profile and extra copies add no cards.
	register = roster
	owned.clear()
	for id in available_ids: owned[id] = true
	loan_mode = view_state.get("loan",false)
	support_only = view_state.get("support_only",false)
	all_mode = view_state.get("all",false) or loan_mode
	page_index = int(view_state.get("index",0))
	filters = view_state.get("filters",{}).duplicate(true)
	can_form = view_state.get("can_form",false)
	query = view_state.get("query","")
	filter_rarity = int(view_state.get("rarity",0))
	operators = register if all_mode else roster.filter(func(op): return owned.has(op.id))
	selected = ""
	job_filter = view_state.get("job","")
	scroll_position = int(view_state.get("scroll",0))
	direct_entry = not operator_id.is_empty() and operators.any(func(op): return op.id == operator_id)
	in_dossier = direct_entry
	if direct_entry:
		selected = operator_id
	if in_dossier and view_state.has("direct"): direct_entry = view_state.direct
	skill_tab = view_state.get("skills",false)
	potential_tab = view_state.get("potential",false)
	trial_full = view_state.get("full",false)
	highlight = int(view_state.get("focus",0))
	note_offset = int(view_state.get("note_offset",-1))
	route_label = str(view_state.get("route_label",""))
	debrief = bool(view_state.get("debrief",false))
	dossier_module = ""
	if is_inside_tree():
		_rebuild(true)


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	_rebuild()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _draw() -> void:
	Plate.backdrop(self,Rect2(Vector2.ZERO,size))


func _rebuild(opening := false) -> void:
	if is_instance_valid(content):
		remove_child(content)
		content.queue_free()
	list = null
	_line = null
	content = Control.new()
	content.mouse_filter = MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(content)
	if opening: Plate.settle(content)
	if in_dossier:
		var op: Dictionary = operators.filter(func(row): return row.id == selected)[0]
		Badge.icon(content,DOSSIER,Rect2(0,-42,720,1336)).stretch_mode = TextureRect.STRETCH_SCALE
		var back := _button(content,"Back","",Rect2(48,67,68,68),_go_back)
		Plate.return_key(back)
		back.accessibility_name = "返回干员名录" if not direct_entry else "返回"
		_label(content,"干员档案",Rect2(116,62,238,74),44,INK)
		if owned.has(op.id):
			var rank:=Badge.icon(content,Badge.art("level"),Rect2(414,80,38,38))
			rank.accessibility_name="等级"
			var level:=_label(content,str(Mastery.Training.progress(profile,op).level),Rect2(460,72,56,51),28,Plate.CLOTH)
			level.name="OperatorLevel"
			level.accessibility_name="等级 "+level.text
		else:
			var state:="支援干员" if op.get("special",false) else "未联结"
			_label(content,state,Rect2(351,72,146,50),22,Plate.CLOTH,HORIZONTAL_ALIGNMENT_RIGHT)
		if not pin_requested.get_connections().is_empty():
			var pinned := Selector.marked(profile,op.id)
			var pin := _button(content,"Pin","",Rect2(539,28,120,109),_pin.bind(op))
			Badge.bookmark_button(pin,pinned,Rect2(16,-1,88,110))
			pin.accessibility_name = ("取消关注" if pinned else "关注")+op.name
		Plate.rule(content,Vector2(47,140),626,Plate.CLOTH,4)
		_dossier(op)
	else:
		_directory()


func _desk_key(id: String, title: String, bounds: Rect2, cb: Callable, active := false) -> Button:
	var key := _button(content,id,title,bounds,cb)
	Plate.imprint(key,Plate.GOLD if active else Plate.INK)
	if active: key.add_theme_color_override("font_color",Plate.GOLD)
	return key


func _directory() -> void:
	var hits := _visible_crew()
	Badge.icon(content,REGISTER,Rect2(0,-26,720,1306)).stretch_mode = TextureRect.STRETCH_SCALE
	var back := _button(content,"Back","",Rect2(170,69,68,80),_go_back)
	Plate.return_key(back)
	back.accessibility_name = "返回"
	var title := "借调支援" if loan_mode else ("全员名录" if all_mode else "干员名录")
	_label(content,title,Rect2(235,70,197,78),45,INK,HORIZONTAL_ALIGNMENT_CENTER)
	_label(content,"%d 人" % hits.size(),Rect2(432,77,110,66),23,Plate.CLOTH,HORIZONTAL_ALIGNMENT_CENTER)
	# Separate the two persistent destinations from the scrollable filters.
	if not loan_mode:
		var scope := _desk_key("ShowRegister","已联结" if all_mode else "全员试用",Rect2(32,1200,166,66),_toggle_register,true)
		Badge.tab(scope,"pine")
	if can_form:
		var team := _desk_key("TryParty","编队演习",Rect2(520,1200,166,66),_team)
		Badge.tab(team,"sienna")
	if operators.is_empty(): return
	var jobs: Array[String] = [""]
	for op: Dictionary in operators:
		if str(op["class"]) not in jobs: jobs.append(str(op["class"]))
	var list_top := 178
	var marked_only := bool(filters.get("pin",false))
	var show_pins := marked_only or operators.any(func(row): return Selector.marked(profile,row.id))
	if jobs.size()>2 or show_pins:
		var slots := jobs.size()+int(show_pins)
		var step := minf(72.,648./slots)
		var first_x := (720.-step*slots)*.5
		for i in jobs.size():
			var job := jobs[i]
			var active := job == job_filter
			var chip := _desk_key("Filter"+(job if job else "All"),"",Rect2(roundf(first_x+i*step),169,floorf(step)-4,65),_filter.bind(job))
			chip.accessibility_name = job if job else "全部职业"
			chip.tooltip_text = chip.accessibility_name
			if active: Plate.stamp(chip)
			chip.icon = Badge.job(job)
			chip.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip.add_theme_constant_override("icon_max_width",46 if job=="" else 39)
			for key in ["normal","hover","focus","pressed"]:
				chip.add_theme_color_override("icon_"+key+"_color",Plate.INK if active or key=="normal" else Plate.GOLD)
		if show_pins:
			var favorite := _button(content,"PinnedOnly","",Rect2(roundf(first_x+jobs.size()*step),169,floorf(step),65),_toggle_pinned)
			Badge.bookmark_button(favorite,marked_only,Rect2(roundf((step-44)*.5),3,44,56))
			favorite.accessibility_name = "取消星标筛选" if marked_only else "只看已关注"
			favorite.tooltip_text = favorite.accessibility_name
		list_top = 242
	var other_filters := filters.size()>int(marked_only)
	if all_mode or operators.size()>PAGE_SIZE or other_filters or not query.is_empty() or filter_rarity>0:
		_line = LineEdit.new()
		_line.name = "QuickFind"
		_line.placeholder_text = "干员、分支、技能"
		_line.text = query
		_line.clear_button_enabled = true
		_line.max_length = 36
		_line.add_theme_font_size_override("font_size",22)
		_line.add_theme_color_override("font_color",INK)
		_line.add_theme_color_override("font_placeholder_color",SILVER)
		_line.add_theme_color_override("caret_color",Plate.RUST)
		_line.add_theme_color_override("clear_button_color",Plate.PEN)
		for kind in ["normal","focus"]:
			var style := StyleBoxTexture.new()
			style.texture = Badge.art("ivory")
			style.modulate_color = Color(1.1,1.08,1.) if kind=="focus" else Color.WHITE
			style.content_margin_left = 16
			style.content_margin_right = 12
			_line.add_theme_stylebox_override(kind,style)
		_line.text_submitted.connect(_submit_find)
		_line.text_changed.connect(_find_changed)
		_put(content,_line,Rect2(36,list_top,314,54))
		_desk_key("Find","查找",Rect2(353,list_top,94,54),_submit_find.bind(""))
		_desk_key("Rank","%d 星" % filter_rarity if filter_rarity else "星级",Rect2(458,list_top,103,54),_cycle_rank,filter_rarity>0)
		_desk_key("MoreCriteria","筛选",Rect2(571,list_top,116,54),_advanced,not filters.is_empty())
		list_top += 59
		var criteria := _criteria()
		criteria.erase("pin")
		var showing := Selector.summary(criteria)
		if not showing.is_empty():
			var summary := _label(content,showing,Rect2(32,list_top,528,46),21,Plate.MUTED)
			summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_desk_key("ClearCriteria","清除",Rect2(560,list_top,127,46),_reset_search,true)
			list_top += 50
	list = preload("res://ui/operator_scroll.gd").new()
	list.name = "Operators"
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.follow_focus = true
	list.scroll_deadzone = 12
	list.gui_input.connect(_turn_wheel)
	var count := maxi(1,ceili(float(hits.size())/PAGE_SIZE))
	page_index = clampi(page_index,0,count-1)
	_put(content,list,Rect2(25,list_top,676,1200-list_top))
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",0)
	list.add_child(grid)
	# Offset the second column as printed on the desk. The lower right card
	# and its tab stay inside the touch container, even with active criteria.
	var row_h := floorf((list.size.y-43.)/4.)
	var sheet := hits.slice(page_index*PAGE_SIZE,(page_index+1)*PAGE_SIZE)
	for i in sheet.size(): _card(grid,sheet[i],i,row_h)
	if hits.is_empty():
		list.hide()
		_label(content,"没有匹配的干员",Rect2(62,562,596,87),28,Plate.INK,HORIZONTAL_ALIGNMENT_CENTER)
		Plate.stamp(_button(content,"ResetFilter","清除筛选",Rect2(190,677,340,79),_reset_search))
		return
	if count==1 and not is_instance_valid(_line):
		_desk_key("MoreCriteria","查找与筛选",Rect2(247,1198,226,69),_advanced)
	else:
		_pages(content,page_index+1,count,true)


func _turn_wheel(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if _visible_crew().size()>PAGE_SIZE:
			list.accept_event()
			_page(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)


func _card(grid: GridContainer, op: Dictionary, index: int, row_h: float) -> void:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(327,row_h)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(slot)
	var entry := Button.new()
	entry.name = "Pick_"+str(op.id)
	entry.position.y = 38 if index%2 else 0
	entry.mouse_filter = MOUSE_FILTER_PASS
	entry.pressed.connect(_select.bind(str(op.id)))
	slot.add_child(entry)
	Badge.apply(entry,op,Vector2(321,row_h-8), (index%2) != ((index/2)%2),Selector.marked(profile,op.id))
	if all_mode and not loan_mode and not owned.has(op.id):
		var status := "支援" if op.special else "试用"
		_label(entry,status,Rect2(222,entry.size.y*.508,76,entry.size.y*.17),18,AMBER,HORIZONTAL_ALIGNMENT_CENTER).name = "Availability"
		entry.accessibility_name += "，"+status


func _dossier(op: Dictionary) -> void:
	var hero := _mount(content,Rect2(44,151,632,291))
	hero.name = "PortraitStage"
	_art(hero,op,Rect2(16,17,250,255),true)
	var current := Mastery.progress(profile,op)
	_named(hero,str(op.name),Rect2(284,0,336,80),60,INK)
	var job_icon := Badge.icon(hero,Badge.job(str(op["class"])),Rect2(284,84,49,49),Plate.CLOTH)
	job_icon.accessibility_name = str(op["class"])
	Badge.icon(hero,Badge.stars(int(op.rarity)),Rect2(343,91,30*int(op.rarity),35))
	if current.rank>1 or trial_full:
		_label(hero,"满潜" if trial_full or current.rank==4 else "潜能 %d"%current.rank,Rect2(524,85,99,47),21,Plate.CLOTH,HORIZONTAL_ALIGNMENT_RIGHT)
	var high := Battle.Operators.is_highland(op)
	_named(hero,"高台 · 随队" if high else "地面 · 冲刺",Rect2(284,142,337,49),26,Plate.CLOTH)
	if loan_mode:
		Badge.tab(_button(hero,"Loan","借调  %d 希望" % Rules.hope_cost(op.rarity,false),Rect2(284,201,327,74),_loan.bind(op.id)),"sienna")
	elif high:
		Badge.tab(_button(hero,"Practice","驻台演习",Rect2(284,201,165,74),_practice.bind(op.id,true)),"sienna")
		Badge.tab(_button(hero,"Follow","随队演习",Rect2(450,201,165,74),_practice.bind(op.id,false)),"ivory")
	else:
		Badge.tab(_button(hero,"Practice","作战演习",Rect2(284,201,322,74),_practice.bind(op.id,false)),"sienna")
	var inspect := _mount(content,Rect2(56,452,608,696))
	inspect.name = "Inspector"
	var tabs := [["Attributes","属性",_change_tab.bind(false),not skill_tab and not potential_tab],
		["Skills","技能",_change_tab.bind(true),skill_tab],["Potential","潜能",_potential_tab,potential_tab]]
	if owned.has(op.id) and not train_requested.get_connections().is_empty() and not loan_mode:
		tabs.append(["Training","培养",_train.bind(op.id),false])
	var step:=612./tabs.size()
	for i in tabs.size():
		var item: Array = tabs[i]
		var tab := _button(inspect,item[0],item[1],Rect2(i*step,0,step-4,62),item[2])
		tab.add_theme_font_size_override("font_size",30)
		Badge.tab(tab,"pine" if item[3] else "ivory")
	if potential_tab: _upgrades(inspect,op,current)
	elif skill_tab: _skills(inspect,op)
	else: _attributes(inspect,Mastery.Training.apply(profile,op))
	_dossier_navigation(op)


func _criteria() -> Dictionary:
	return filters.merged({"job":job_filter,"query":query,"rarity":filter_rarity},true)


func _visible_crew() -> Array:
	return Selector.filter(operators,_criteria(),profile)


func _advanced() -> void:
	var state:=_criteria()
	if is_instance_valid(_line): state["query"]=_line.text.strip_edges()
	Selector.open_in(self,operators,state,profile,_accept_criteria,Callable(),all_mode and not loan_mode)


func _accept_criteria(state: Dictionary) -> void:
	job_filter=state.get("job","")
	query=state.get("query","")
	filter_rarity=int(state.get("rarity",0))
	for key in ["job","query","rarity"]: state.erase(key)
	filters=state
	scroll_position=0
	page_index=0
	_rebuild()


func _pin(op: Dictionary) -> void:
	if selected!=op.id or not in_dossier: return
	var pin := content.get_node("Pin") as Button
	pin_requested.emit(op.id)
	# A failed save restores the previous value. Read it back before showing the change.
	var marked := Selector.marked(profile,op.id)
	pin.get_node("FavoriteRibbon").texture = Badge.STARRED if marked else Badge.UNSTARRED
	pin.accessibility_name = ("取消关注" if marked else "关注")+op.name
	if not direct_entry and route_label.is_empty() and (filters.get("pin",false) or filters.get("order","")=="关注"):
		_dossier_navigation(op)


func _toggle_pinned() -> void:
	var state := _criteria()
	if is_instance_valid(_line): state["query"]=_line.text.strip_edges()
	if state.get("pin",false): state.erase("pin")
	else: state["pin"]=true
	_accept_criteria(state)


func _team() -> void:
	if not can_form or in_dossier: return
	if is_instance_valid(list): scroll_position=list.scroll_vertical
	team_requested.emit({"index":page_index,"all":all_mode,"job":job_filter,"query":query,"rarity":filter_rarity,
		"filters":filters,"scroll":scroll_position})



func _pages(parent: Control, number: int, total: int, directory: bool) -> void:
	var y := 1198 if directory else 1129
	var color := Plate.INK if directory else Plate.PEN
	_label(parent,"%d / %d" % [number,total],Rect2(253,y,214,69),29,color,HORIZONTAL_ALIGNMENT_CENTER)
	for delta in [-1,1]:
		var prev: bool = delta<0
		var key := ("BeforePage" if prev else "AfterPage") if directory else ("Previous" if prev else "Next")
		var command := _page.bind(delta) if directory else _turn_dossier.bind(delta)
		var x := (201 if prev else 429) if directory else (130 if prev else 463)
		var btn := _button(parent,key,"",Rect2(x,y,89 if directory else 127,69),command)
		btn.accessibility_name = ("上一" if prev else "下一")+("页" if directory else "位")
		btn.disabled = total<=1
		Badge.icon(btn,Badge.art("previous" if prev else "next"),Rect2(28 if directory else 47,16,33,37), Color(1,1,1,.4) if total<=1 else Color.WHITE)


func _turn_dossier(delta: int) -> void:
	var crew := _visible_crew()
	if crew.is_empty(): return
	var index := crew.find_custom(func(row): return row.id==selected)
	if index>=0: _select(crew[posmod(index+delta,crew.size())].id)


func _dossier_navigation(op: Dictionary) -> void:
	# The header arrow is always the return control. Reserve the paper
	# footer for paging or the next operator in a multi-award report.
	if not route_label.is_empty():
		var done:=_button(content,"Done",route_label,Rect2(172,1142,376,60),advance_requested.emit)
		Badge.tab(done,"sienna")
		return
	if direct_entry: return
	# Updating favorites can reorder this list. Leave the portrait and skill demo running.
	var previous := content.get_node_or_null("DossierPaging")
	if previous:
		content.remove_child(previous)
		previous.queue_free()
	var crew := _visible_crew()
	var index := crew.find(op)
	if index<0: return
	page_index = index/PAGE_SIZE
	if crew.size()>1:
		var pager := _mount(content,Rect2(Vector2.ZERO,content.size))
		pager.name = "DossierPaging"
		_pages(pager,index+1,crew.size(),false)


func _notes(parent: Control, id: String, value: String, bounds: Rect2, ink: Color, px: int) -> ScrollContainer:
	var notes := preload("res://ui/operator_scroll.gd").new()
	notes.name = id
	notes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(parent,notes,bounds)
	var detail := _label(notes,value,Rect2(0,0,bounds.size.x-24,0),px,ink)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.clip_text = false
	detail.custom_minimum_size.x = bounds.size.x-24
	return notes


func _hit_area(parent: Control, id: String, bounds: Rect2, action: Callable) -> Button:
	var key:=_button(parent,id,"",bounds,action)
	for state in ["normal","hover","pressed","focus","disabled"]:
		key.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	return key


func _attributes(inspect: Control, op: Dictionary) -> void:
	var stats := [["hp","生命"],["atk","攻击"],["def","防御"],["res","法抗"]]
	for i in stats.size():
		var key: String = stats[i][0]
		var x := i*152
		if i>0: _divider(inspect,x,88,74)
		Badge.icon(inspect,Badge.art(key),Rect2(x+12,99,50,50))
		var val := _named(inspect,str(int(op.get(key,0))),Rect2(x+72,88,78,74),37,INK)
		val.name = "Stat_"+key
		val.accessibility_name = stats[i][1]+" "+val.text
	Plate.rule(inspect,Vector2(0,177),608)
	var melee: bool=op.attack_module=="contact"
	var bounds:=Rect2(0,248,608,297) if melee else Rect2(0,239,608,321)
	var band := _panel(inspect,bounds,Color.TRANSPARENT if melee else Plate.CLOTH)
	var scene:=BasicPreview.new()
	_put(band,scene,Rect2(Vector2.ZERO,bounds.size) if melee else Rect2(23,19,562,282))
	scene.setup(op)
	var label: String=op.basic_label
	if scene.still: label="待命" if not scene.kit.has("bomb") else "延时引爆"
	_named(inspect,label,Rect2(3,180,317,63),34,INK)
	var cadence := "接触触发" if op.interval<=0 else "%s 秒 / 次"%String.num(op.interval,2)
	if scene.kit.has("song"): cadence="持续治疗"
	elif scene.still: cadence="无普攻"
	elif scene.splash: cadence="溅射   "+cadence
	elif scene.crowd: cadence="全体   "+cadence
	var beat:=_named(inspect,cadence,Rect2(319,185,245,56),23,SILVER)
	beat.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var arrow:=Badge.icon(inspect,Badge.art("next"),Rect2(576,199,23,30))
	var trigger:=_hit_area(inspect,"BasicInfo",Rect2(0,180,608,380),_toggle_attack)
	trigger.accessibility_name=scene.accessibility_name+"，"+cadence+"，查看详情"
	trigger.set_meta("arrow",arrow)
	trigger.set_meta("text",op.basic_desc)
	trigger.set_meta("band",band)
	var costs := [
		["hope","希望",str(Rules.hope_cost(int(op.rarity),false))],
		["deploy","部署费用",str(Battle.Operators.cost(op))],
		["time","再部署","%d 秒"%int(op.get("kit",{}).get("rejoin",Battle.RejoinSeconds))]
	]
	for i in costs.size():
		var x := i*208
		if i>0: _divider(inspect,x-14,579,71)
		Badge.icon(inspect,Badge.art(costs[i][0]),Rect2(x+34,586,53,55))
		var number := _label(inspect,costs[i][2],Rect2(x+100,578,102,70),33,INK)
		number.name = "Cost_"+str(costs[i][0])
		number.accessibility_name = costs[i][1]+" "+number.text
	Plate.rule(inspect,Vector2(0,677),608,Plate.CLOTH,2)


func _toggle_attack() -> void:
	var trigger:=find_child("BasicInfo",true,false) as Button
	if not trigger: return
	var band: Control=trigger.get_meta("band")
	var scene: Control=band.get_node("AttackPreview")
	var arrow: TextureRect=trigger.get_meta("arrow")
	var note:=band.get_node_or_null("AttackNotes")
	if note:
		band.remove_child(note)
		note.queue_free()
		scene.show()
	else:
		scene.hide()
		# Basic rules fit on the card. A scroll owner here would intercept
		# native touches meant for the full-size disclosure button above it.
		var rule:=_label(band,trigger.get_meta("text"),Rect2(38,22,532,band.size.y-44),25,INK if scene.contact else Plate.INK)
		rule.name="AttackNotes"
		rule.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	arrow.pivot_offset=arrow.size*.5
	arrow.rotation=0. if scene.visible else PI*.5
	trigger.accessibility_name=scene.accessibility_name+("，查看详情" if scene.visible else "，"+str(trigger.get_meta("text"))+"，返回演示")


func _panel(parent: Control, bounds: Rect2, fill: Color) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	if fill==Plate.CLOTH:
		var material := StyleBoxTexture.new()
		material.texture = Badge.art("cloth")
		panel.add_theme_stylebox_override("panel",material)
	else:
		var skin := Plate.style(fill,Color.TRANSPARENT)
		skin.set_corner_radius_all(5)
		panel.add_theme_stylebox_override("panel",skin)
	_put(parent,panel,bounds)
	return panel


func _divider(parent: Control, x: int, y: int, height: int) -> void:
	var bar := ColorRect.new()
	bar.color = Plate.RULE
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	_put(parent,bar,Rect2(x,y,2,height))


func _skills(inspect: Control, op: Dictionary) -> void:
	var modules: Array = op.get("skill_modules",[])
	var description := str(op.skill_desc)
	var caption := str(op.skill)
	var start_y := 153
	if not modules.is_empty():
		if not modules.any(func(m): return m.id == dossier_module): dossier_module = str(modules[0].id)
		var width := (593.0-12.0*(modules.size()-1))/modules.size()
		for i in modules.size():
			var module: Dictionary = modules[i]
			var active: bool = module.id == dossier_module
			_button(inspect,"Module_"+str(module.id),str(module.name),Rect2(7+i*(width+12),148,width,54),_preview_module.bind(str(module.id)),active)
			if active:
				description = str(module.description)
				caption = str(module.name)
		start_y += 56
	_named(inspect,caption,Rect2(0,74,282,72),38,INK)
	_skill_meter(inspect,op)
	var demo := Demo.new()
	_put(inspect,demo,Rect2(0,start_y,608,199))
	demo.setup(op)
	var repeat := _button(inspect,"Replay","",Rect2(542,start_y,66,64),demo.replay)
	repeat.accessibility_name = "重播"+caption
	Badge.icon(repeat,Badge.art("replay"),Rect2(18,15,33,33),Plate.INK)
	var y := start_y+205
	if op.skill_kind=="silver_slash":
		var metrics := [["damage","180%","每击物伤"],["duration","%s秒"%String.num(op.duration,2).trim_suffix(".0"),"持续"],["targets","×6","目标上限"],["penalty","30%","剩余防御"]]
		for i in metrics.size():
			var x := i*152
			var icon := Badge.icon(inspect,Badge.art(metrics[i][0]),Rect2(x+3,y+10,42,40))
			icon.accessibility_name = metrics[i][2]
			_label(inspect,metrics[i][1],Rect2(x+50,y+3,101,55),29,INK,HORIZONTAL_ALIGNMENT_CENTER)
			if i>0: _divider(inspect,x-6,y+10,41)
		y += 64
	var view := _notes(inspect,"AbilityNotes",description,Rect2(2,y,604,532-y),INK,22)
	if note_offset>0: view.set_deferred("scroll_vertical",note_offset)
	var passive := str(op.get("passive",""))
	if passive.is_empty(): return
	var band := _panel(inspect,Rect2(0,546,608,142),Plate.CLOTH)
	band.name = "Passive"
	Badge.icon(band,Badge.art("passive"),Rect2(31,24,78,64),Plate.INK)
	_label(band,"被动",Rect2(21,85,97,35),23,Plate.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	if op.skill_kind=="silver_slash":
		_label(band,"领袖",Rect2(123,18,106,55),38,Plate.INK)
		_label(band,"全队阵亡后返场",Rect2(239,28,260,41),23,Plate.INK)
		_label(band,"%d 秒"%Battle.RejoinSeconds,Rect2(124,66,109,55),39,Plate.INK)
		Badge.icon(band,Plate.Marks.art("back"),Rect2(251,84,38,27),Plate.INK).flip_h = true
		_label(band,"%d 秒"%(Battle.RejoinSeconds*.9),Rect2(322,63,220,60),43,Plate.GOLD)
	else:
		_notes(band,"PassiveNotes",passive,Rect2(125,21,449,99),Plate.INK,21)


func _skill_meter(inspect: Control, op: Dictionary) -> void:
	var cost := int(op.get("sp_cost",0))
	if cost==0:
		Badge.icon(inspect,Badge.art("deploy"),Rect2(374,89,52,45))
		_label(inspect,"部署时发动",Rect2(439,81,166,61),27,Plate.CLOTH)
		return
	var initial := int(op.initial_sp)
	var source: String = {"自回":"charge","攻回":"damage","受击":"def"}.get(op.recovery,"charge")
	Badge.icon(inspect,Badge.art(source),Rect2(294,86,50,50))
	var meter := ProgressBar.new()
	meter.name = "InitialSP"
	meter.show_percentage = false
	meter.max_value = cost
	meter.value = initial
	meter.mouse_filter = MOUSE_FILTER_IGNORE
	for item in [["background",Color("#dacbb0")],["fill",Plate.GOLD]]:
		var skin := Plate.style(item[1],Color.TRANSPARENT)
		skin.set_corner_radius_all(18)
		meter.add_theme_stylebox_override(item[0],skin)
	_put(inspect,meter,Rect2(354,91,176,41))
	_label(inspect,"%d / %d"%[initial,cost],Rect2(354,88,176,46),26,INK,HORIZONTAL_ALIGNMENT_CENTER)
	var trigger := "trigger" if op.activation=="手动" else "replay"
	Badge.icon(inspect,Badge.art(trigger),Rect2(546,84,57,53),Color.WHITE if op.activation=="手动" else Plate.CLOTH)
	var key := _button(inspect,"ChargeInfo","",Rect2(284,79,324,66),_toggle_meter.bind(inspect,op))
	key.accessibility_name = "%s · %s，初始技力 %d，消耗技力 %d" % [op.recovery,op.activation,initial,cost]
	key.tooltip_text = key.accessibility_name


func _toggle_meter(inspect: Control, op: Dictionary) -> void:
	var detail := inspect.get_node_or_null("MeterDetail")
	if detail:
		detail.queue_free()
		return
	var bubble := _panel(inspect,Rect2(0,153,608,59),Plate.PEN)
	bubble.name = "MeterDetail"
	var message := "%s · %s      初始技力 %d　消耗 %d" % [op.recovery,op.activation,op.initial_sp,op.sp_cost]
	_label(bubble,message,Rect2(12,0,582,59),23,Plate.INK,HORIZONTAL_ALIGNMENT_CENTER)


func _potential_tab() -> void:
	if potential_tab: return
	skill_tab = false
	potential_tab = true
	note_offset = -1
	_rebuild()


func _note_offset() -> int:
	if potential_tab: return -1
	var area := find_child("AbilityNotes",true,false) as ScrollContainer
	return area.scroll_vertical if area else -1


func _toggle_trial() -> void:
	note_offset = _note_offset()
	trial_full = not trial_full
	_rebuild()


func _expand_upgrade(tier: int) -> void:
	highlight = 0 if highlight == tier else tier
	_rebuild()


func _upgrades(inspect: Control, op: Dictionary, progress: Dictionary) -> void:
	var rank := int(progress.rank)
	if rank>0 and rank<4:
		var line := "胜场 %d / %d"%[progress.wins,progress.next]
		if not op.get("special",false) and not op.get("founder",false):
			line = "重复联结或"+line
		_label(inspect,line,Rect2(6,76,403,64),23,Plate.CLOTH)
	if not loan_mode and rank<4:
		var trial:=_button(inspect,"TrialRank","恢复潜能" if trial_full else "满潜演习",Rect2(423,78,185,60),_toggle_trial,trial_full)
		Badge.tab(trial,"pine" if trial_full else "ivory")
	# Keep all three effects in sight. Only the selected row uses its full rule.
	var y := 151 if rank<4 and (rank>0 or not loan_mode) else 92
	var available := 661-y
	for entry: Dictionary in op.get("duplicates",[]):
		var tier := int(entry.copy)
		var live := tier<=rank
		var testing := trial_full and not loan_mode and not live
		var opened := tier==highlight
		var height := available/3 if highlight<2 else (available-232 if opened else 116)
		Plate.rule(inspect,Vector2(2,y),603,Plate.CLOTH,1)
		var row:=_hit_area(inspect,"Tier%d"%tier,Rect2(2,y,603,height),_expand_upgrade.bind(tier))
		var top := 16 if opened else (height-102)/2
		var title := "%d    %s"%[tier,entry.title]
		var ink := AMBER if live else (Plate.CLOTH if testing else INK)
		_named(row,title,Rect2(6,top,470,55),31,ink)
		var seal := "acquired" if live else ("trial" if testing else "locked")
		var state := "已解锁" if live else ("演习" if testing else "未解锁")
		var badge:=Badge.icon(row,Badge.art(seal),Rect2(482,top+4,49,48),Color(1,1,1,1. if live or testing else .56))
		badge.accessibility_name=state
		var arrow:=Badge.icon(row,Badge.art("next"),Rect2(561,top+13,23,30))
		if opened:
			arrow.pivot_offset=arrow.size*.5
			arrow.rotation=PI*.5
		var rule:=str(entry.effect)
		var effect:=rule if opened else Briefs.short(op.id,tier,rule)
		row.accessibility_name="%s，%s，%s，%s"%[title,state,effect,"收起" if opened else "展开"]
		if opened:
			var more:=_label(row,effect,Rect2(6,top+61,585,height-top-69),23,INK)
			more.name="FullRule"
			more.vertical_alignment=VERTICAL_ALIGNMENT_TOP
			more.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		else:
			var brief:=_named(row,effect,Rect2(6,top+54,587,49),25,SILVER)
			brief.name="Summary"
		y+=height


func _select(id: String) -> void:
	if not _visible_crew().any(func(op): return op.id == id): return
	if is_instance_valid(list):
		scroll_position = list.scroll_vertical
	elif selected!=id:
		var index := _visible_crew().find_custom(func(row): return row.id==id)
		page_index = index/PAGE_SIZE
		scroll_position = 0
	selected = id
	in_dossier = true
	skill_tab = false
	potential_tab = false
	highlight = 0
	trial_full = false
	note_offset = -1
	dossier_module = ""
	_rebuild(true)


func _go_back() -> void:
	var overlay=get_node_or_null("PersonnelFilter")
	if overlay and overlay.visible:
		overlay.cancel()
		return
	if in_dossier and not direct_entry:
		in_dossier = false
		_rebuild(true)
	else:
		back_requested.emit()


func _change_tab(skills: bool) -> void:
	if skill_tab != skills or potential_tab:
		potential_tab = false
		note_offset = -1
		highlight = 0
		skill_tab = skills
		_rebuild()


func _preview_module(id: String) -> void:
	if dossier_module != id:
		dossier_module = id
		_rebuild()


func _filter(job: String) -> void:
	if job_filter != job:
		job_filter = job
		page_index = 0
		scroll_position = 0
		_rebuild()


func _mount(parent: Control,bounds: Rect2) -> Control:
	var mount := Control.new()
	mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent,mount,bounds)
	return mount

func _art(parent: Control, op: Dictionary, bounds: Rect2, contained := false) -> TextureRect:
	var art_path := str(op.get("full_art",""))
	if art_path.is_empty() or not ResourceLoader.exists(art_path):
		return null
	var art := preload("res://roster/idle_portrait.gd").new()
	art.name = "FullIllustration" if contained else "CardIllustration"
	art.setup(op)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if op.get("trial_operator",false) else CanvasItem.TEXTURE_FILTER_LINEAR
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if contained else TextureRect.STRETCH_SCALE
	art.mouse_filter = MOUSE_FILTER_IGNORE
	if op.get("trial_operator",false):
		var source := art.texture.get_size()
		var zoom := maxf(1.0,floorf(minf(bounds.size.x/source.x,bounds.size.y/source.y)))
		var image_size := source*zoom
		bounds = Rect2((bounds.get_center()-image_size*0.5).round(),image_size)
	_put(parent,art,bounds)
	return art


func _button(parent: Control, id: String, caption: String, rect: Rect2, command: Callable, active := false) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = caption
	btn.add_theme_font_size_override("font_size",23)
	Plate.imprint(btn,Plate.CLOTH,active)
	btn.pressed.connect(command)
	_put(parent,btn,rect)
	return btn


func _label(parent: Control, value: String, rect: Rect2, font_size: int, ink: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = value
	label.clip_text = true
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size",font_size)
	if font_size >= 27: label.add_theme_font_override("font",Plate.display_face())
	label.add_theme_color_override("font_color",ink)
	_put(parent,label,rect)
	return label


func _put(parent: Control,control: Control,rect: Rect2) -> void:
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size




func _named(parent: Control, title: String, bounds: Rect2, pixels: int, color: Color) -> Label:
	var item := _label(parent,title,bounds,pixels,color)
	var font := item.get_theme_font("font")
	var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	item.add_theme_font_size_override("font_size",maxi(16,mini(pixels,floori(pixels*(bounds.size.x-3.)/maxf(1.,width)))))
	return item


func _reset_search() -> void:
	filters={}
	job_filter = ""
	scroll_position = 0
	page_index = 0
	query = ""
	filter_rarity = 0
	_rebuild()


func _cycle_rank() -> void:
	filter_rarity = 6 if filter_rarity==0 else filter_rarity-1
	page_index = 0
	scroll_position = 0
	_rebuild()


func _find_changed(value: String) -> void:
	if value.is_empty() and not query.is_empty(): _submit_find(value)


func _submit_find(_text: String) -> void:
	query = _line.text.strip_edges()
	_line.release_focus()
	scroll_position = 0
	page_index = 0
	_rebuild()


func _toggle_register() -> void:
	all_mode = not all_mode
	operators = register if all_mode else register.filter(func(row): return owned.has(row.id))
	_reset_search()


func _page(delta: int) -> void:
	page_index = posmod(page_index+delta,maxi(1,ceili(float(_visible_crew().size())/PAGE_SIZE)))
	scroll_position = 0
	_rebuild()


func _train(id: String) -> void:
	train_requested.emit(id)

func _practice(id: String, high: bool) -> void:
	practice_requested.emit(id,high,{"index":page_index,"all":all_mode,"job":job_filter,"query":query,"rarity":filter_rarity,
		"filters":filters,"support_only":support_only,"direct":direct_entry,"scroll":scroll_position,"skills":skill_tab,"potential":potential_tab,"full":trial_full,"focus":highlight,
		"note_offset":_note_offset(),"route_label":route_label,"debrief":debrief})


func _loan(id: String) -> void:
	loan_requested.emit(id)
