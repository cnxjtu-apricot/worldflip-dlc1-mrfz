extends RefCounted
const Run := preload("res://route.gd")
const Print := preload("res://ui/printed_screen.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Marks := preload("res://ui/interface_marks.gd")
const PER_PAGE := 10
const LEAF := Rect2(68,15,624,1139)
const INK := Plate.DEEP
const GREEN := Plate.CLOTH
const RED := Plate.RUST
var app: Control
var back: Callable
var category := ""
var mode := "all"
var query := ""
var page := 0
var selected := ""
var categories := {}
var overlay := ""
var matches: Array = []
var known: Array = []

static func in_pool(item: Dictionary) -> bool:
	return item.get("playable",false)

static func found(profile: Dictionary, run: Dictionary) -> Array:
	var result: Array=[]
	for id in profile.get("discovered_relics",[])+run.get("relics",[]):
		if not result.has(id) and in_pool(Run.relic(id)): result.append(id)
	return result

func open(host: Control, origin: Callable, item: String) -> void:
	app=host
	back=origin if origin.is_valid() else app.home
	category=""
	query=""
	mode="all"
	overlay=""
	known=found(app.profile,app.run)
	categories.clear()
	for data in Run.RELICS:
		categories[data.group]=int(categories.get(data.group,0))+1
	selected=item
	page=maxi(0,Run.RELICS.find(Run.relic(item)))/PER_PAGE
	_refresh()

func _refresh() -> void:
	matches=[]
	for data in Run.RELICS:
		if mode=="available" and not data.playable: continue
		if mode=="reference" and data.playable: continue
		if mode=="found" and data.id not in known: continue
		if not category.is_empty() and category!=data.group: continue
		if not query.is_empty():
			var index: String=" ".join([data.name," ".join(data.aliases),data.group,data.target,data.enhancement,data.tier,data.description])
			if index.findn(query)<0: continue
		matches.append(data)
	_show()

func _filter(scope: String, group: String="", term: String="") -> void:
	mode=scope
	category=group
	query=term.strip_edges()
	page=0
	overlay=""
	selected=""
	_refresh()

func _inspect(id: String) -> void:
	overlay="detail" if selected==id else ""
	selected=id
	_show()

func _close() -> void:
	overlay=""
	_show()

func _more(kind: String) -> void:
	overlay=kind
	_show()

func _submit() -> void:
	var search:=app.screen.get_node("RelicQuery") as LineEdit
	_filter("all","",search.text)

func _label(text: String, area: Rect2, size: int, ink:=INK, center:=false) -> Label:
	return Print.label(app,text,area,size,ink,center)

func _button(id: String, value: String, area: Rect2, fn: Callable, size:=28, tone:=GREEN) -> Button:
	return Print.command(app,id,value,area,fn,size,tone)

func _show_filter() -> void:
	var query_box:=LineEdit.new()
	query_box.name="RelicQuery"
	query_box.text=query
	query_box.placeholder_text="名称、职业或效果"
	query_box.accessibility_name="查找藏品"
	query_box.clear_button_enabled=true
	query_box.add_theme_font_size_override("font_size",30)
	query_box.add_theme_color_override("font_color",INK)
	query_box.add_theme_color_override("font_placeholder_color",Plate.PENCIL)
	query_box.add_theme_color_override("caret_color",RED)
	for state in ["normal","focus"]:
		var skin:=Plate.style(Color("#edd4aa"),Plate.RUST if state=="focus" else Plate.RULE)
		skin.content_margin_left=14
		query_box.add_theme_stylebox_override(state,skin)
	query_box.text_submitted.connect(func(_s): _submit())
	app.place(query_box,Rect2(97,172,421,78))
	_button("RelicSubmit","查找",Rect2(526,171,139,80),_submit,34,RED)
	_label("按分类",Rect2(99,274,324,66),35)
	var j:=0
	for key: String in categories:
		var rect:=Rect2(96+286*(j%2),350+(j/2)*118,278,100)
		Plate.Print.place(app.screen,"paper",rect)
		var button:=_button("Category_"+key,"",rect,_filter.bind("all",key))
		button.accessibility_name=key
		Print.label(app,key,Rect2(16,12,187,70),31,RED if key==category else INK,true,button)
		Print.label(app,str(categories[key]),Rect2(206,16,58,63),26,GREEN,true,button)
		j+=1
	_button("Group_reference","资料收录",Rect2(108,976,219,86),_filter.bind("reference"),30,GREEN)
	_button("RelicReset","清除筛选",Rect2(341,976,228,86),_filter.bind("all"),30,RED)

func _detail(current: Dictionary) -> void:
	app.picture(Run.relic_texture(current.icon),Rect2(183,153,390,336))
	_label(current.name,Rect2(96,481,568,82),47,INK,true).name="CurioName"
	_label(current.category+"  /  "+current.target+"  /  "+current.tier,Rect2(94,564,570,54),26,GREEN,true)
	Plate.rule(app.screen,Vector2(104,627),550,Plate.RULE,2)
	var description:=Print.prose(app,current.description,Rect2(105,644,552,173),30,INK)
	var y:=minf(828.,673.+description.get_minimum_size().y)
	Plate.rule(app.screen,Vector2(104,y),550)
	var series:=Run.RELICS.filter(func(it): return it.sequence_id==current.sequence_id)
	_label("同系列" if series.size()>1 else "藏品记录",Rect2(105,y+10,169,51),26,GREEN)
	if series.size()>1:
		var w:=minf(121.,390./series.size())
		for j in series.size():
			var next: Dictionary=series[j]
			var key:=_button("Series_"+str(j),"",Rect2(263+j*w,y+2,w,69),_swap.bind(next.id))
			key.accessibility_name=next.name+" "+next.tier
			key.tooltip_text=key.accessibility_name
			app.picture(Run.relic_texture(next.icon),Rect2(0,0,w,62),key)
			if next.id==current.id: Plate.rule(key,Vector2(8,63),w-16,RED,4)
	else:
		_label(current.enhancement,Rect2(291,y+10,357,55),26,Plate.PENCIL,true)
	Print.prose(app,current.flavor,Rect2(105,y+79,552,930-y),25,Plate.PENCIL)
	_button("BackToList","返回图鉴",Rect2(235,1023,263,80),_close,32,RED)

func _swap(id: String) -> void:
	selected=id
	var index:=matches.find(Run.relic(id))
	if index>=0: page=index/PER_PAGE

	_show()

func _show() -> void:
	app.begin_page("catalog")
	Print.draw(app,"book")
	var exit: Callable=back if overlay=="" else _close
	app.page_back=exit
	var close: Button=app.action("返回",Rect2(86,46,79,89),exit)
	close.name="Back"
	Plate.return_key(close)
	_label("分类检索" if overlay=="filter" else "藏品图鉴",Rect2(177,40,331,93),50)
	var progress:=mode in ["found","available"]
	var counter: String="%d / %d"%[known.size(),Run.RELICS.filter(in_pool).size()] if progress else "收录 %d"%Run.RELICS.size()
	_label(counter,Rect2(456,50,207,83),34,GREEN,true)
	Plate.rule(app.screen,Vector2(91,141),575,INK,3)
	if overlay=="filter":
		_show_filter()
		return
	if overlay=="detail":
		_detail(Run.relic(selected))
		return
	var narrowed:=not category.is_empty() or not query.is_empty() or mode=="reference"
	var filter_title: String=category if category!="" else ("检索结果" if query!="" else "分类检索")
	if mode=="reference": filter_title="资料收录"
	var tabs:=[["all","全部",107],["available","可获得",133],["found","已发现",133],["filter",filter_title,180]]
	var x:=89
	for tab in tabs:
		var active: bool=tab[0]=="filter" if narrowed else tab[0]==mode
		Print.stamp(app.screen,"tab" if active else "plain",Rect2(x,168,tab[2],81 if active else 60),Color.WHITE if active else Color(1,1,1,.43))
		_button("Group_"+tab[0],tab[1],Rect2(x,161,tab[2],73),_more.bind("filter") if tab[0]=="filter" else _filter.bind(tab[0]),27 if tab[1].length()<=5 else 24,Plate.INK if active else INK)
		x+=tab[2]+7
	if matches.is_empty():
		_label("尚未发现藏品" if mode=="found" else "没有匹配的藏品",Rect2(95,446,569,105),39,GREEN,true)
		_button("RelicReset","查看全部",Rect2(230,592,276,95),_filter.bind("all"),32,RED)
		return
	var pages := ceili(float(matches.size())/PER_PAGE)
	page=clampi(page,0,pages-1)
	var visible:=matches.slice(page*PER_PAGE,(page+1)*PER_PAGE)
	var current:=Run.relic(selected)
	if not visible.has(current):
		current=visible.front()
		selected=current.id
	_label(current.name,Rect2(337,268,326,76),43).name="CurioName"
	_label(current.group+" · "+current.tier,Rect2(338,341,316,44),24,GREEN)
	app.picture(Run.relic_texture(current.icon),Rect2(91,261,232,263))
	Plate.rule(app.screen,Vector2(320,277),2,Plate.RULE,241)
	Print.prose(app,current.description,Rect2(339,393,319,138),29,INK)
	var info:=_button("ReadCurio","",Rect2(91,253,573,292),_more.bind("detail"))
	info.accessibility_name=current.name+"，藏品详情"
	_label("已发现" if current.id in known else ("调查可得" if current.playable else "资料收录"),Rect2(96,527,225,47),24,GREEN,true)
	_button("ReadMore","查看详情",Rect2(487,523,169,55),_more.bind("detail"),23,RED)
	Plate.rule(app.screen,Vector2(94,589),567,INK,2)
	for i in visible.size():
		var item: Dictionary=visible[i]
		var rect:=Rect2(87+i%5*115,609+i/5*176,115,163)
		var tile:=_button("Relic_"+item.id,"",rect,_inspect.bind(item.id))
		tile.accessibility_name=item.name+"，"+("已发现" if item.id in known else ("未发现" if item.playable else "资料收录"))
		tile.tooltip_text=tile.accessibility_name
		var picked: bool=selected==item.id
		app.picture(Run.relic_texture(item.icon),Rect2(0,8,115,121),tile,Color.WHITE if picked or item.id in known or not item.playable else Color(.96,.94,.91,.91))
		if item.id in known: Print.stamp(tile,"checked",Rect2(80,9,30,30))
		if picked: Plate.rule(tile,Vector2(9,140),97,RED,6)
	_label("%d / %d"%[page+1,pages],Rect2(250,977,213,97),41,INK,true)
	for step in [-1,1]:
		var key:=_button("PreviousLeaf" if step<0 else "NextLeaf","",Rect2(137 if step<0 else 466,971,112,107),_turn.bind(step))
		key.disabled=page+step<0 or page+step>=pages
		key.accessibility_name="上一页" if step<0 else "下一页"
		app.picture(Marks.art("back" if step<0 else "forward"),Rect2(25,28,61,54),key,Color(GREEN,.25) if key.disabled else (GREEN if step<0 else RED))

func _turn(step: int) -> void:
	if page+step<0 or (page+step)*PER_PAGE>=matches.size(): return
	var surface: Texture2D
	if DisplayServer.get_name()!="headless" and not app.screen.has_node("TurningLeaf"):
		# Read only the visible bound page. Use the viewport transform on letterboxed phones.
		var viewport := app.get_viewport()
		var image := viewport.get_texture().get_image()
		if image and not image.is_empty():
			var crop := Rect2i((viewport.get_final_transform()*app.get_global_transform_with_canvas())*LEAF)
			crop = crop.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
			if crop.has_area(): surface = ImageTexture.create_from_image(image.get_region(crop))
	page += step
	selected = ""
	_show()
	if surface:
		var leaf := TextureRect.new()
		leaf.name = "TurningLeaf"
		leaf.texture = surface
		leaf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paper := ShaderMaterial.new()
		paper.shader = preload("res://ui/turn_sheet.gdshader")
		paper.set_shader_parameter("reverse",step<0)
		leaf.material = paper
		app.place(leaf,LEAF)
		var turn := leaf.create_tween().set_trans(Tween.TRANS_SINE)
		turn.tween_method(func(t: float): paper.set_shader_parameter("progress",t),0.,1.,.42)
		turn.tween_callback(leaf.queue_free)



