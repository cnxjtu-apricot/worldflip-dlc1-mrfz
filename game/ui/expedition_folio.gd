extends RefCounted
## The clipboard and merchant display are populated from the live save.
const Print := preload("res://ui/printed_screen.gd")
const Art := preload("res://ui/folio_art.gd")
const Marks := preload("res://ui/interface_marks.gd")
const Paper := preload("res://ui/ship_plate.gd")
const Run := preload("res://route.gd")
const INK := Paper.PEN
const GREEN := Paper.CLOTH
const RED := Paper.RUST
const PICTURES := [
	preload("res://assets/story/camp.png"),preload("res://home/art/labyrinth_sky.webp"),
	preload("res://assets/story/bridge.png"),preload("res://home/art/labyrinth_causeway.webp"),
	preload("res://assets/story/rift.webp")
]

static func symbol(button: Button, art: Texture2D, span: int, tint := Color.WHITE) -> void:
	button.icon = art
	button.expand_icon = true
	var pad := maxf(14.,(button.size.x-span-button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x-18.)*.5)
	for key in ["normal","hover","pressed","focus","disabled"]:
		var style := button.get_theme_stylebox(key).duplicate() as StyleBox
		style.content_margin_left = pad
		style.content_margin_right = pad
		button.add_theme_stylebox_override(key,style)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width",span)
	button.add_theme_constant_override("h_separation",12)
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_color_override("icon_"+state+"_color",tint)

static func illustration(app: Control, art: Texture2D, frame: Rect2) -> void:
	var image := TextureRect.new()
	image.texture = art
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	app.place(image,frame)

static func journal(app: Control, line: Array, index: int, replay: bool, back: Callable) -> void:
	Print.draw(app,"journal")
	Print.title(app,"先遣队通讯",back if replay else app.region,157,126)
	Print.label(app,"%d / %d"%[index+1,app.BRIEFING.size()],Rect2(522,117,118,78),32,GREEN)
	illustration(app,load("res://assets/story/%s.png"%line[1]),Rect2(66,257,588,311))
	Print.label(app,str(line[0]),Rect2(62,593,592,78),49,Paper.DEEP,false)
	Paper.rule(app.screen,Vector2(66,681),8,RED,26)
	Print.label(app,"阿米娅的调查日志",Rect2(92,664,524,57),28,GREEN,false)
	var speech := Print.prose(app,str(line[2]),Rect2(63,735,595,211),34,INK)
	speech.name="MessageText"
	if index>0:
		Print.command(app,"PreviousMessage","上一段",Rect2(52,1081,130,96),app.briefing.bind(index-1,replay),29,GREEN)
	if index+1<app.BRIEFING.size():
		Print.command(app,"EndReplay","结束回放" if replay else "跳过通讯",Rect2(192,1081,183,96),app.finish_briefing.bind(replay),29,GREEN)
		Print.command(app,"NextMessage","下一段",Rect2(390,1082,272,94),app.briefing.bind(index+1,replay),35,Paper.INK)
	else:
		Print.command(app,"FinishBriefing","返回" if replay else "先遣队出发",Rect2(390,1082,272,94),app.finish_briefing.bind(replay),35,Paper.INK)

static func _scene(depth: int) -> Texture2D:
	if depth<=1: return PICTURES[0]
	var atlas: Texture2D=load("res://assets/interface/edition/fieldscenes.png")
	var cell := atlas.get_size()*.5
	var n:=depth-2
	return Print.crop(atlas,Rect2(cell*Vector2(n%2,n/2)+Vector2(3,3),cell-Vector2(6,6)))

static func investigation(app: Control) -> void:
	app.begin_page("investigation")
	Print.draw(app,"investigation")
	Print.title(app,"调查记录",app.home)
	var active: bool = not app.run.is_empty()
	var depth := clampi(int(app.run.get("floor",1)),1,Run.FLOORS.size())
	if active and app.run.phase!="end":
		Print.command(app,"EndInvestigation","结束调查",Rect2(466,97,188,78),app.abort_prompt.bind(app.investigation),30,RED)
	illustration(app,_scene(depth),Rect2(61,210,597,349))
	var location := "%s  %s"%[Run.depth_label(depth),Run.FLOORS[depth-1]] if active else "入口营地"
	Print.stamp(app.screen,"ridge" if active else "camp",Rect2(60,500,401 if active else 276,60))
	Print.label(app,location,Rect2(194 if active else 137,497,235 if active else 156,64),36,Paper.INK,false)
	for i in 5:
		var x:=106+i*129
		if i<4: Print.stamp(app.screen,"trail",Rect2(x+36,629,59,8))
		if i==depth-1:
			Print.stamp(app.screen,"pin",Rect2(x-30,591,60,76))
		else:
			Print.stamp(app.screen,"checked" if i<depth-1 else "stop",Rect2(x-19,614,38,38))
	Paper.rule(app.screen,Vector2(56,693),606,Paper.RULE,2)
	var best := int(app.profile.get("deepest_floor",0))
	var facts := [["layers","最深","−%d"%best if best else "入口"],["chest","藏品",str(app.curio_book.found(app.profile,app.run).size())]]
	if active:
		facts.push_front(["operators","同行",str(app.run.team.size())])
		facts.push_front(["map","节点",str(app.run.hops.size())])
	var span := 600.0 / facts.size()
	for i in facts.size():
		var field: Array = facts[i]
		var x := 60 + i*span
		if i>0: Paper.rule(app.screen,Vector2(x,716),2,Paper.RULE,133)
		var mark := Marks.art("operators") if field[0]=="operators" else Art.icon(field[0])
		var tint := GREEN if field[0]=="operators" else Color.WHITE
		app.picture(mark,Rect2(x+36,706,78,59) if active else Rect2(x+10,728,126,110),null,tint)
		var tx := x if active else x+140
		Print.label(app,field[1],Rect2(tx,760 if active else 726,150,43),24 if active else 37,GREEN if active else INK)
		Print.label(app,field[2],Rect2(tx,796 if active else 775,150,65),42 if active else 49,Paper.DEEP)
	Paper.rule(app.screen,Vector2(56,870),606,Paper.RULE,2)
	Print.command(app,"调阅行动记录","行动记录",Rect2(42,898,311,127),app.history.bind(app.investigation),36,INK,104)
	Print.command(app,"重读先遣队通讯","先遣通讯",Rect2(367,898,311,127),app.read_briefing.bind(app.investigation),36,INK,114)
	var title := "查看迷宫"
	if active: title = "查看结算" if app.run.phase=="end" else "继续调查"
	Print.command(app,"ResumeSurvey",title,Rect2(70,1069,581,132),app.resume_run if active else app.region_from.bind(app.investigation),55,Paper.INK,161)

static func orders(app: Control, back: Callable) -> void:
	app.begin_page("orders")
	Print.draw(app,"orders")
	Print.title(app,"先遣队委托",back if back.is_valid() else app.home)
	Print.label(app,"稳定回返空洞",Rect2(67,907,548,93),58,Paper.INK,false)
	app.picture(Marks.art("depth"),Rect2(74,1014,40,42),null,Paper.INK)
	Print.label(app,"−5 F",Rect2(124,1005,92,62),34,Paper.INK,false)
	app.picture(Marks.art("integrity"),Rect2(232,1014,42,42),null,Paper.INK)
	Print.label(app,"守住中继",Rect2(283,1000,218,70),33,Paper.INK,false)
	app.picture(Marks.art("normal"),Rect2(76,1118,41,42),null,Paper.INK)
	Print.label(app,"标准",Rect2(122,1091,105,98),37,Paper.INK)
	app.picture(Marks.art("event"),Rect2(299,1106,91,69),null,Paper.INK)
	var active: bool = not app.run.is_empty()
	Print.command(app,"OpenSurvey","继续调查" if active else "查看迷宫",Rect2(263,1084,406,109),app.resume_run if active else app.region_from.bind(app.orders.bind(back)),48,Paper.INK,116)

static func event(app: Control) -> void:
	var run: Dictionary = app.run
	app.begin_page("event")
	var level:=int(run.floor)
	var entry: Array = Run.EVENTS[level-1]
	var surface:=Print.draw(app,"event")
	Print.title(app,entry[0],app.home,131,137)
	balances(app,222)
	if level>1: illustration(app,_scene(level),Rect2(54,272,610,269))
	Print.label(app,entry[1],Rect2(51,550,617,78),47,Paper.DEEP,false)
	Print.prose(app,entry[2],Rect2(54,625,608,79),27,INK)
	var full: bool = run.goal>=run.cap
	var offers: Array = [
		["repair","修复中继",not full and run.ingots>=2,"目标生命已满" if full else "源石锭不足"],
		["salvage","回收零件",run.goal>1,"须保留 1 点生命"],
		["coin","搜查暗格",not run.relics.has("coin"),"暗格已空"]]
	for i in offers.size():
		var opt: Array=offers[i]
		var y: int=[709,844,984][i]
		var rect:=Rect2(35,y,651,123 if i<2 else 135)
		var tile: Button=Print.command(app,"Event_"+opt[0],"",rect,app.utility.bind(opt[0]),35,INK)
		tile.disabled=not opt[2]
		var effect: String=["源石锭 −2，目标生命 +1","目标生命 −1，源石锭 +2",Run.relic("coin").description][i]
		tile.accessibility_name=opt[1]+"，"+(effect if opt[2] else opt[3])
		if not opt[2]:
			var size:=surface.texture.get_size()/Print.Size
			var muted:=TextureRect.new()
			muted.texture=Print.crop(surface.texture,Rect2(rect.position*size,rect.size*size))
			muted.modulate=Color(.83,.82,.79)
			muted.mouse_filter=Control.MOUSE_FILTER_IGNORE
			muted.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			app.place(muted,Rect2(Vector2.ZERO,rect.size),tile)
		var ink:=Paper.INK if i==2 else (INK if opt[2] else Paper.PENCIL)
		Print.label(app,opt[1],Rect2(180,8,365,58),40,ink,false,tile)
		if not opt[2]:
			Print.label(app,opt[3],Rect2(181,62,365,49),26,ink,false,tile)
		elif i==2:
			app.picture(Run.relic_texture(1),Rect2(440,3,124,123),tile)
			Print.label(app,Run.relic("coin").name,Rect2(181,66,128,47),26,ink,false,tile)
			app.picture(Marks.art("ingots"),Rect2(306,70,38,36),tile,ink)
			Print.label(app,"+10",Rect2(354,63,80,51),31,ink,false,tile)
		else:
			for j in 2:
				app.picture(Marks.art("integrity" if j==0 else "ingots"),Rect2(182+j*137,69,40,40),tile,RED if j==0 else GREEN)
				Print.label(app,[["+1","−2"],["−1","+2"]][i][j],Rect2(234+j*137,62,78,51),31,INK,false,tile)
	Print.command(app,"LeaveEvent","直接离开",Rect2(191,1128,339,85),app.utility.bind("skip"),33,GREEN)

static func balances(app: Control, y: int) -> void:
	var run: Dictionary=app.run
	var balance := [["hope","%d"%run.hope,"希望"],["integrity",Run.integrity(run),"目标生命"],["ingots","%d"%run.ingots,"源石锭"]]
	for i in balance.size():
		var nameplate: Array = balance[i]
		var x := 94 + 202*i
		app.picture(Marks.art(nameplate[0]),Rect2(x,y-24,48,48),null,[GREEN,RED,INK][i])
		var readout: Label = app.caption(nameplate[1],Rect2(x+60,y-37,141,74),25 if nameplate[1].length()>5 else 38)
		readout.accessibility_name = nameplate[2]+" "+nameplate[1]

static func shop(app: Control) -> void:
	app.begin_page("shop")
	app.page_back=app.home
	var run: Dictionary=app.run
	illustration(app,preload("res://assets/interface/stall.png"),Rect2(0,0,720,1280))
	Paper.return_key(app.action("返回",Rect2(73,97,87,85),app.home))
	app.caption("诡意行商",Rect2(163,97,301,82),48)
	balances(app,234)
	var stock:=Run.stock(run)
	for i in stock.size():
		var id: String=stock[i]
		var item:=Run.relic(id)
		var price:=Run.price(run,id,stock)
		var title: String="职业招募券" if id=="voucher" else item.name
		var effect: String="随机职业" if id=="voucher" else app._relic_effect(item)
		var blocked:=_blocked(app,id)
		var sold: bool=run.offers.has(app.shop_key(id)) or run.relics.has(id)
		var deficit:=maxi(price-int(run.ingots),0)
		var allowed:=blocked.is_empty() and deficit==0
		var x:=51+328*(i%2)
		var y:=298+420*(i/2)
		var sprite: Texture2D=preload("res://assets/interface/open_voucher.png") if id=="voucher" else Run.relic_texture(item.icon)
		var show_item: Button=app.action("",Rect2(x,y,289,291),_details.bind(app,id))
		show_item.name="Inspect_"+id
		show_item.accessibility_name=title+"，"+effect
		app.picture(sprite,Rect2(19,0,251,197),show_item,Color(1,1,1,.45) if sold else Color.WHITE)
		Print.label(app,title,Rect2(4,206,281,43),31,Paper.DEEP,true,show_item)
		var short_text:=effect if effect.length()<=23 else effect.left(22)+"…"
		var lines:=Print.prose(app,short_text,Rect2(9,246,271,53),22,Paper.PENCIL,show_item)
		lines.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		lines.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		lines.add_theme_constant_override("line_spacing",0)
		var tile: Button=app.action("",Rect2(x,y+297,289,82),app.shop_buy.bind(id),GREEN,allowed)
		tile.name="ChoosePromotion" if id=="joker" else "Buy_"+id
		tile.accessibility_name="%s，%s，%d 源石锭 %s"%[title,effect,price,blocked]
		if not blocked.is_empty():
			app.caption(blocked,Rect2(5,5,279,64),26,RED,true,tile)
		else:
			if allowed: Paper.Print.place(tile,"stamp",Rect2(15,2,259,74))
			app.picture(Marks.art("ingots"),Rect2(53,17,44,41),tile,Paper.INK if allowed else INK)
			app.caption(str(price),Rect2(105,5,52,64),32,Paper.INK if allowed else INK,true,tile)
			app.caption("购入" if allowed else "差 %d"%deficit,Rect2(158,5,92,64),25,Paper.INK if allowed else RED,true,tile)
	var leave: Button=app.action("离开",Rect2(201,1152,318,97),app.utility.bind("skip"))
	leave.add_theme_font_size_override("font_size",42)
	symbol(leave,Marks.art("back"),49,GREEN)
	if run.has("merchant"):
		var cost:=Run.refresh_cost(run)
		var label: String="已换完" if cost<0 else ("免费换货" if cost==0 else "换货 %d 锭"%cost)
		for bounds in [Rect2(16,1158,165,83),Rect2(539,1158,165,83)]:
			Paper.Print.place(app.screen,"paper",bounds)
		Print.command(app,"RefreshStock",label,Rect2(14,1155,169,90),app.shop_refresh,25,GREEN).disabled=cost<0 or run.ingots<cost
		Print.command(app,"ShopFund","投资",Rect2(537,1155,169,90),app.investment_page,29,GREEN)


static func _blocked(app: Control, id: String) -> String:
	var run: Dictionary=app.run
	if run.offers.has(app.shop_key(id)): return "已购入"
	if id in run.relics: return "已持有"
	if id=="voucher":
		if Run.affordable_options(run,app.available_roster()).is_empty():
			return "暂无人选" if Run.voucher_options(run,app.available_roster()).is_empty() else "希望不足"
	elif not Run.can_offer(run,Run.relic(id)):
		return "全员已进阶" if id=="joker" else "暂无人选"
	return ""


static func _details(app: Control, id: String) -> void:
	if app.run.phase!="shop": return
	var item:=Run.relic(id)
	var price:=Run.price(app.run,id)
	if price<1: return
	app.begin_page("merchandise")
	Print.draw(app,"journal")
	Print.title(app,"诡意行商",app.shop_page,157,126)
	Print.label(app,"%d 锭"%app.run.ingots,Rect2(487,117,161,78),32,GREEN)
	var ticket:=id=="voucher"
	app.picture(preload("res://assets/interface/open_voucher.png") if ticket else Run.relic_texture(item.icon),Rect2(200,244,320,318))
	Print.label(app,"职业招募券" if ticket else item.name,Rect2(62,593,592,78),48,Paper.DEEP,false)
	Print.label(app,"招募" if ticket else item.group,Rect2(63,664,524,57),28,GREEN,false)
	Print.prose(app,"随机获得一张有可招募或可进阶人选的职业招募券。" if ticket else app._relic_effect(item),Rect2(63,738,595,148),31,INK)
	if not ticket: Print.prose(app,item.flavor,Rect2(63,888,595,118),22,Paper.PENCIL)
	Print.command(app,"ReturnStall","返回货架",Rect2(58,1081,218,96),app.shop_page,31,GREEN)
	var why:=_blocked(app,id)
	if why.is_empty() and app.run.ingots<price: why="还差 %d 锭"%(price-app.run.ingots)
	var text:=why if not why.is_empty() else "购入  %d 锭"%price
	var key:=Print.command(app,"BuyItem",text,Rect2(390,1082,272,94),app.shop_buy.bind(id),33,Paper.INK)
	key.disabled=not why.is_empty()


static func investment(app: Control) -> void:
	app.begin_page("investment")
	var run: Dictionary=app.run
	var saved:=int(run.get("investment",0))
	Print.draw(app,"journal")
	Print.title(app,"行商账簿",app.shop_page,157,126)
	Print.label(app,"%d 锭"%run.ingots,Rect2(487,117,161,78),32,GREEN)
	illustration(app,PICTURES[2],Rect2(66,257,588,311))
	Print.label(app,"累计投资   %d / %d"%[saved,Run.FUND_LIMIT],Rect2(62,581,592,79),43,Paper.DEEP,false)
	Print.label(app,"跨调查保留    本店已投 %d / 3"%int(run.merchant.invested),Rect2(63,661,580,54),26,GREEN,false)
	var y:=741
	for grant in [[3,"每家店首次免费换货"],[6,"招募券减免 1 锭"],[9,"所有藏品减免 1 锭"]]:
		Print.label(app,"%d 锭"%grant[0],Rect2(64,y,88,65),28,RED,false)
		Print.label(app,grant[1],Rect2(178,y,354,65),28,INK,false)
		if saved>=grant[0]: Print.label(app,"已生效",Rect2(542,y,116,65),26,GREEN,false)
		y+=91
	Print.command(app,"ReturnStall","返回货架",Rect2(58,1081,218,96),app.shop_page,31,GREEN)
	var why:="投资已满" if saved>=Run.FUND_LIMIT else ("本店已满" if run.merchant.invested>=3 else ("源石锭不足" if run.ingots<=0 else "投资 1 锭"))
	Print.command(app,"Invest",why,Rect2(390,1082,272,94),app.invest_ingot,32,Paper.INK).disabled=why!="投资 1 锭"
