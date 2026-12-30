extends Control
## A common paper sheet shared by the dossier, vouchers, deployments, trial
## parties and the exchange counter. Filtering never changes collection state.
const Plate = preload("res://ui/ship_plate.gd")
const Badge := preload("res://roster/gallery_badge.gd")
const Mastery = preload("res://roster/mastery.gd")
const INDEX_PATH := "res://assets/personnel.json"
const JOBS := ["先锋","近卫","重装","狙击","术师","医疗","辅助","特种"]
const TRAITS := ["治疗","防护","控制","位移","法伤","削弱","召唤","多段","费用","技力","持续","弹药"]
static var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
var records: Array
var save_state: Dictionary
var options: Dictionary
var terms: LineEdit
var accept: Button
var choices: Array[Dictionary] = []
var closed := false
var previous: Array = []
var result: Callable
var affordable: Callable
var show_collection: bool
var focus_before: Control


static func tags(row: Dictionary) -> Array:
	return index.get(row.id,{}).get("tags",[])


static func linked(profile: Dictionary, row: Dictionary) -> bool:
	return row.get("founder",false) or not row.get("special",false) and int(profile.get("gacha_owned",{}).get(Mastery.identity(row),0))>0


static func marked(profile: Dictionary, id: String) -> bool:
	var pins=profile.get("pins",[])
	return pins is Array and pins.has(id)


static func words(row: Dictionary) -> String:
	var person: Dictionary=index.get(row.id,{})
	if person.has("text"): return person.text
	return ("%s %s %s %s %s"%[row.get("name",""),row.get("branch",""),row.get("skill",""),row.get("class",""),row.id]).to_lower()


static func match_row(op: Dictionary, state: Dictionary, profile: Dictionary, budget: Callable, tokens: PackedStringArray) -> bool:
	if state.get("job","")!="" and op["class"]!=state.job: return false
	if state.get("rarity",0)!=0 and int(op.rarity)!=int(state.rarity): return false
	if state.get("station","")!="" and ((op.deployment=="both")!=(state.station=="远程")): return false
	if state.get("activation","")!="" and op.activation!=state.activation: return false
	if state.get("recovery","")!="" and op.recovery!=state.recovery: return false
	if state.get("afford",false) and budget.is_valid() and not budget.call(op): return false
	if state.get("pin",false) and not marked(profile,op.id): return false
	match state.get("collection",""):
		"已联结": if not linked(profile,op): return false
		"未联结": if linked(profile,op) or op.get("special",false): return false
		"借调": if not op.get("special",false): return false
	for tag in state.get("tags",[]):
		if tag not in tags(op): return false
	if not tokens.is_empty():
		var line := words(op)
		for token in tokens:
			if token not in line: return false
	return true


static func filter(records_: Array, state: Dictionary, profile: Dictionary, budget := Callable()) -> Array:
	var tokens := str(state.get("query","")).to_lower().strip_edges().replace("　"," ").split(" ",false)
	var out := []
	var ordering: String = state.get("order","")
	var scores := {}
	var pos := 0
	for op: Dictionary in records_:
		if not match_row(op,state,profile,budget,tokens): continue
		out.append(op)
		var score := 0
		match ordering:
			"星级": score=-int(op.rarity)
			"低费": score=int(op.cost)
			"潜能": score=-int(Mastery.progress(profile,op).rank)
			"出勤": score=-Mastery.wins(profile,op)
			"关注": score=-int(marked(profile,op.id))
		if not ordering.is_empty(): scores[op.id]=score*(records_.size()+1)+pos
		pos+=1
	if not ordering.is_empty(): out.sort_custom(func(a,b):return scores[a.id]<scores[b.id])
	return out


static func summary(state: Dictionary) -> String:
	var parts := PackedStringArray()
	if state.get("query","")!="": parts.append(str(state.query))
	if state.get("rarity",0)>0: parts.append("%d星"%state.rarity)
	for key in ["job","station","activation","recovery","collection"]:
		if state.get(key,"")!="": parts.append(state[key])
	if state.get("afford",false): parts.append("可用")
	if state.get("pin",false): parts.append("关注")
	for tag in state.get("tags",[]): parts.append(tag)
	if state.get("order","")!="": parts.append(str(state.order)+"优先")
	return " · ".join(parts)


static func open_in(host: Control, rows: Array, filters: Dictionary, profile: Dictionary, apply: Callable, budget:=Callable(), allow_ownership:=false) -> void:
	if host.find_child("PersonnelFilter",true,false)!=null: return
	var sheet := new()
	sheet.name="PersonnelFilter"
	sheet.size=Vector2(720,1280)
	sheet.records=rows
	sheet.options=filters.duplicate(true)
	sheet.save_state=profile
	sheet.result=apply
	sheet.affordable=budget
	sheet.show_collection=allow_ownership
	sheet.focus_before=host.get_viewport().gui_get_focus_owner()
	# Native list gestures arrive before GUI dispatch. Hide the caller so a
	# touch on the filter cannot also press a card on the old list.
	for item in host.get_children():
		if item is CanvasItem and item.visible:
			sheet.previous.append(item)
			item.hide()
	host.add_child(sheet)
	sheet._build()


func _button(label: String, id: String, rect: Rect2, cb: Callable, px:=23) -> Button:
	var button:=Button.new()
	button.text=label
	button.name=id
	button.position=rect.position
	button.size=rect.size
	button.clip_text=true
	button.add_theme_font_size_override("font_size",px)
	Plate.imprint(button,Plate.CLOTH)
	button.pressed.connect(cb)
	add_child(button)
	return button


func _label(label: String, x: float, y: float, w: float, px:=22) -> void:
	var note:=Label.new()
	note.text=label
	note.position=Vector2(x,y)
	note.size=Vector2(w,58.)
	note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size",px)
	note.add_theme_color_override("font_color",Plate.PENCIL if px<30 else Plate.PEN)
	if px>=30: note.add_theme_font_override("font",Plate.display_face())
	note.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(note)


func _group(key: String, labels: Array, x: float, y: float, width: float, columns: int, gap:=59) -> void:
	var w:=width/columns
	for i in labels.size():
		var token=labels[i]
		var display := "%d 星"%int(token) if key=="rarity" else str(token)
		var button:=_button(display,"Filter_"+key+"_"+str(token),Rect2(x+w*(i%columns),y+gap*(i/columns),w-4,gap-3),_change.bind(key,token))
		if key=="pin" or (key=="order" and token=="关注"):
			button.text=""
			button.tooltip_text="只看已关注" if key=="pin" else "已关注优先"
			Badge.bookmark(button,false,Rect2(roundf((button.size.x-42)*.5),1,42,52))
		choices.append({"button":button,"key":key,"value":token})


func _build() -> void:
	Plate.document(self)
	var back:=_button("返回","DismissFilter",Rect2(48,121,70,70),cancel)
	Plate.return_key(back)
	back.accessibility_name="放弃更改"
	_label("筛选干员",127,127,380,40)
	_button("清除筛选","ClearFilter",Rect2(481,127,175,58),_clear)
	Plate.rule(self,Vector2(60,199),600,Plate.PEN,3)
	terms=LineEdit.new()
	terms.name="SearchTerm"
	terms.text=options.get("query","")
	terms.placeholder_text="姓名、分支、阵营、技能或编号"
	terms.max_length=48
	terms.add_theme_font_size_override("font_size",24)
	terms.add_theme_color_override("font_color",Plate.PEN)
	terms.add_theme_color_override("caret_color",Plate.RUST)
	terms.add_theme_color_override("font_placeholder_color",Plate.PENCIL)
	for mode in ["normal","focus"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color(Plate.CLOTH,.075)
		style.border_color=Plate.RUST if mode=="focus" else Plate.CLOTH
		style.border_width_bottom=2
		style.content_margin_left=12
		style.content_margin_right=12
		terms.add_theme_stylebox_override(mode,style)
	terms.position=Vector2(64,213)
	terms.size=Vector2(592,64)
	add_child(terms)
	terms.text_changed.connect(_typed)
	terms.text_submitted.connect(func(_s):_apply())
	_label("职业",65,285,82)
	_group("job",JOBS,150,285,510,4)
	_label("星级",65,406,82)
	_group("rarity",[1,2,3,4,5,6],150,406,510,6)
	_label("行动",65,467,82)
	_group("station",["地面","远程"],150,467,255,2)
	_group("activation",["自动","手动"],405,467,255,2)
	_label("回复",65,528,82)
	_group("recovery",["自回","攻回","受击","部署"],150,528,510,4)
	Plate.rule(self,Vector2(65,594),590)
	_label("特性",65,607,82)
	_group("tags",TRAITS,150,607,510,4)
	Plate.rule(self,Vector2(65,798),590)
	_label("范围",65,809,82)
	_group("pin",["已关注"],150,809,128,1)
	if show_collection and affordable.is_valid():
		_group("collection",["已联结","未联结"],278,809,254,2)
		_group("afford",["可联络"],532,809,128,1)
	elif show_collection and records.any(func(row):return row.get("special",false)): _group("collection",["已联结","未联结","借调"],278,809,382,3)
	elif affordable.is_valid(): _group("afford",["只看可用"],282,809,190,1)
	else: _group("collection",["已联结","未联结"],278,809,256,2)
	_label("优先",65,878,82)
	_group("order",["低费","星级","潜能","出勤","关注"],150,878,510,5)
	Plate.rule(self,Vector2(65,953),590)
	accept=_button("查看干员","ApplyFilter",Rect2(141,1020,438,94),_apply,29)
	Plate.stamp(accept)
	_refresh()
	Plate.settle(self)


func _on(key: String, value: Variant) -> bool:
	if key=="tags": return value in options.get(key,[])
	if key in ["pin","afford"]: return options.get(key,false)
	return options.get(key,null)==value


func _change(key: String, value: Variant) -> void:
	if closed: return
	var active:=_on(key,value)
	if key=="tags":
		var collection: Array=options.get_or_add(key,[])
		if active: collection.erase(value)
		else: collection.append(value)
	elif active: options.erase(key)
	elif key in ["pin","afford"]: options[key]=true
	else: options[key]=value
	_refresh()


func _typed(query: String) -> void:
	options["query"]=query.strip_edges()
	_count()


func _count() -> void:
	var n:=filter(records,options,save_state,affordable).size()
	accept.text="查看 %d 人"%n if n>0 else "没有匹配的干员"
	accept.disabled=n==0


func _refresh() -> void:
	for item in choices:
		var b: Button=item.button
		var picked:=_on(item.key,item.value)
		Plate.imprint(b,Plate.CLOTH,picked)
		var ribbon := b.get_node_or_null("FavoriteRibbon") as TextureRect
		if ribbon: ribbon.texture = Badge.STARRED if picked else Badge.UNSTARRED
		b.accessibility_name=(b.tooltip_text if ribbon else b.text)+("，已选" if picked else "")
	_count()


func _clear() -> void:
	terms.text=""
	options={}
	_refresh()


func _apply() -> void:
	if closed or accept.disabled: return
	_typed(terms.text)
	if accept.disabled: return
	var callback:=result
	var snapshot:=options.duplicate(true)
	cancel()
	if callback.is_valid(): callback.call(snapshot)


func cancel() -> void:
	if closed: return
	closed=true
	for item in previous:
		if is_instance_valid(item): item.show()
	if is_instance_valid(focus_before): focus_before.grab_focus()
	previous.clear()
	hide()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if not closed and is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()
