extends RefCounted
## Shared lineups use operator IDs only. A lineup is neither a grant of
## ownership nor a saved combat instance. Re-validate it when leaving camp.
const Shortlist := preload("res://roster/shortlist.gd")
const Inset := preload("res://ui/field_inset.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Ops := preload("res://battle/trial_operators.gd")
const Battle := preload("res://battle/battle.gd")
const Mastery := preload("res://roster/mastery.gd")
const Portrait := preload("res://roster/idle_portrait.gd")
const TouchMap := preload("res://battle/touch_map.gd")
const Rules := preload("res://route.gd")
const LIMIT := 6
const THREATS := ["常规","紧急","首领"]
var app
var ids: Array=[]
var post: Array=[false,true,false]
var search:=Shortlist.new()
var return_to: Callable
var slot:=0
var terrain:=0
var edition:=0
var threat:=0
var full:=false
var charged:=false
var from_starter:=false
var replace_index:=-1
var nonce:=0
var latest: Dictionary={}


func _button(title: String, key: String, rect: Rect2, cb: Callable, active:=false, enabled:=true, stamp:=false, px:=24) -> Button:
	var button: Button=app.action(title,rect,cb,Plate.GOLD if stamp else (Plate.RUST if active else Plate.CLOTH),enabled)
	button.name=key
	button.add_theme_font_size_override("font_size",px)
	if active and not stamp: Plate.imprint(button,Plate.RUST,true)
	return button


func _title(value: String, rect: Rect2, px:=24, center:=false, ink:=Plate.PEN, parent: Control=null) -> Label:
	var label: Label=app.caption(value,rect,px,ink,center,parent)
	label.clip_text=true
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label.accessibility_name=value
	return label


func _face(op: Dictionary, rect: Rect2, parent=null) -> void:
	var view:=Portrait.new()
	view.setup(op)
	app.place(view,rect,parent)


func _valid(group: Array) -> bool:
	if group.size()!=3: return false
	var seen:={}
	for id in group:
		if not id is String: return false
		var op: Dictionary=app.operator(id)
		if op.is_empty() or seen.has(op.ownership_id): return false
		seen[op.ownership_id]=true
	return Ops.can_lead(app.operator(group.front()))


func _total(group: Array) -> int:
	var total:=0
	for id in group: total+=Rules.hope_cost(app.operator(id).rarity,false)
	return total


func _op(i: int) -> Dictionary:
	return app.operator(ids[i])


func _on_post(i: int) -> bool:
	return i>0 and post[i] and Ops.is_highland(_op(i))


func enter(host, back: Callable, from_port: bool, open_book:=false) -> void:
	app=host
	return_to=back
	from_starter=from_port
	if from_port: ids=host.departure_order.duplicate()
	elif ids.is_empty() and not host.run.is_empty(): ids=host.run.team.slice(0,3)
	if not _valid(ids): ids=host.DEPARTURE_ORDER.duplicate()
	if from_port:
		post=[false,true,false]
		for i in [1,2]:
			if host.starting_orders.has(ids[i]): post[i]=host.starting_orders[ids[i]]=="post"
	if open_book: plans(true)
	else: arrange()


func _return() -> void:
	if not return_to.is_valid(): return
	search.release()
	return_to.call()


func _lead() -> void:
	if app.page!="testing_party": return
	ids.push_back(ids.pop_front())
	post.push_back(post.pop_front())
	arrange()


func arrange() -> void:
	nonce+=1
	app.begin_page("testing_party")
	app.header("编队演习","",_return)
	_button("方案簿","Plans",Rect2(493,124,168,67),plans)
	for i in 3:
		var op:=_op(i)
		var x:=61.+i*203.
		var member:=_button("","PartySeat%d"%i,Rect2(x,223,191,198),_change.bind(i))
		member.accessibility_name="更换"+op.name
		_title("领队" if i==0 else "%s · %d 费"%[op["class"],op.cost],Rect2(1,0,189,35),20,true,Plate.CLOTH,member)
		_face(op,Rect2(37,33,116,116),member)
		_title(op.short_name,Rect2(3,149,185,41),24,true,Plate.PEN,member)
		if i==0:
			_button("轮换领队","Rotate",Rect2(x,429,191,61),_lead)
		elif Ops.is_highland(op):
			_button("驻台" if _on_post(i) else "随队","Role%d"%i,Rect2(x,429,191,61),_role.bind(i),_on_post(i))
		else:
			_title("随队",Rect2(x,429,191,61),23,true,Plate.PENCIL)
	Plate.rule(app.screen,Vector2(60,504),600)
	var debut:=_total(ids)
	var next: String=Rules.MAPS[terrain/2][terrain%2]
	_title(next,Rect2(64,518,343,61),32)
	_button("更换场地","Terrain",Rect2(473,518,185,61),_map_sheet)
	var preview:=Inset.new()
	preview.name="Table"
	app.place(preview,Rect2(65,590,203,287))
	preview.setup(terrain,edition)
	var enemies: Dictionary=Battle.Maps.worlds[Battle.Maps.WORLDS[terrain]].enemies
	var name: String=enemies.boss.name if threat==2 else preview.level.tactic+"  ·  "+enemies.heavy.name
	_title(name,Rect2(285,580,372,52),22,false,Plate.PENCIL)
	for i in 3:
		_button(THREATS[i],"Threat%d"%i,Rect2(281+i*126,639,121,62),_difficulty.bind(i),threat==i)
	_button("满潜试用" if full else "当前潜能","PracticeRank",Rect2(281,713,183,64),_toggle.bind("full"),full)
	_button("开场满技力" if charged else "初始技力","PracticeSP",Rect2(471,713,190,64),_toggle.bind("charged"),charged,true,false,22)
	_title("全员到位    演习不计胜场",Rect2(289,798,380,55),21,false,Plate.CLOTH)
	Plate.rule(app.screen,Vector2(61,902),598)
	var allowed: bool=from_starter and app.can_depart(ids,app._opening_budget())
	var note: String="希望 %d / %d"%[debut,app._opening_budget()] if from_starter else "招募需要 %d 希望"%debut
	_title(note,Rect2(62,920,293,59),24)
	if from_starter:
		var reason:="用于出发" if allowed else _restriction(ids)
		_button(reason,"ApplyLineup",Rect2(353,919,306,63),_use.bind(ids.duplicate()),false,allowed,false,22)
	else: _button("记录编队","StoreLineup",Rect2(438,919,221,63),plans)
	_button("开始演习","StartParty",Rect2(138,1040,444,92),_launch.bind(nonce),false,true,true,32)


func _restriction(group: Array) -> String:
	if not _valid(group): return "名单已变更"
	if group.filter(func(id):return app.operator(id).special).size()>1: return "最多借调一人"
	var known: Array=app.port_roster().map(func(op):return op.id)
	for id in group:
		if id not in known and not app.operator(id).special: return "含未联结干员"
	var gap:=_total(group)-int(app._opening_budget())
	return "还差 %d 希望"%gap if gap>0 else "阵容不适用"


func _role(i: int) -> void:
	if app.page!="testing_party": return
	post[i]=not post[i]
	arrange()


func _difficulty(i: int) -> void:
	if app.page!="testing_party": return
	threat=i
	arrange()


func _toggle(option: String) -> void:
	if app.page!="testing_party": return
	if option=="full": full=not full
	else: charged=not charged
	arrange()


func _change(i: int) -> void:
	if app.page!="testing_party": return
	slot=i
	search.reset()
	_select()


func _select() -> void:
	app.begin_page("try_select")
	app.header("更换领队" if slot==0 else "更换队员","",arrange)
	var current:=_op(slot)
	_face(current,Rect2(62,219,102,102))
	_title(current.name,Rect2(179,220,460,48),26)
	_title(current.branch+"    "+current.skill,Rect2(179,267,477,49),22,false,Plate.CLOTH)
	var choices: Array=app.roster.filter(func(op): return op.id!=ids[slot] and (slot>0 or Ops.can_lead(op)) and app._compatible(op,ids,slot))
	var column:=search.show(app,"trial_"+str(slot),choices,Rect2(61,340,603,809),_select,Callable(),"",true,true)
	for op: Dictionary in search.visible:
		var row: Panel=app.operator_row(op,column,op.branch)
		var full_name: String=op.name
		var inspect: Button=app.action("",Rect2(0,0,274,76),_inspect.bind(op.id),Plate.CLOTH,true,row)
		inspect.name="Examine_"+op.id
		inspect.flat=true
		inspect.accessibility_name="查看"+full_name
		_title("%s · %d费"%[op.recovery,op.cost],Rect2(273,3,149,69),20,true,Plate.PENCIL,row)
		var add: Button=app.action("换入",Rect2(431,3,145,70),_choose.bind(op.id,slot),Plate.RUST,true,row)
		add.name="Try_"+op.id
		add.accessibility_name="演习换入"+op.name


func _inspect(id: String) -> void:
	if app.page!="try_select": return
	app.gallery(_select,id,{"all":true,"direct":true})


func _choose(id: String, seat: int) -> void:
	if app.page!="try_select" or seat!=slot: return
	var planned:=ids.duplicate()
	planned[slot]=id
	if not _valid(planned): return
	ids=planned
	post[slot]=slot!=0 and Ops.is_highland(_op(slot))
	arrange()


func _map_sheet() -> void:
	app.begin_page("practice_map")
	app.header("演习场地","",arrange)
	for i in 10:
		var x:=64+(i%2)*303
		var y:=218+(i/2)*149
		var tile:=_button("","Map%d"%i,Rect2(x,y,286,144),_map_pick.bind(i),i==terrain)
		var level:=Inset.new()
		app.place(level,Rect2(6,4,95,134),tile)
		level.setup(i,edition)
		var name: String=Rules.MAPS[i/2][i%2]
		tile.accessibility_name=name
		_title(name,Rect2(111,19,172,55),24,false,Plate.RUST if terrain==i else Plate.PEN,tile)
		var enemy: Dictionary=Battle.Maps.worlds[Battle.Maps.WORLDS[i]].enemies
		_title(enemy.boss.name if threat==2 else enemy.heavy.name,Rect2(111,74,172,46),19,false,Plate.PENCIL,tile)
	_title("层深",Rect2(64,967,105,59),23)
	for i in 5:
		_button("−%d 层"%(i+1),"Depth%d"%i,Rect2(152+102*i,964,96,63),_depth.bind(i),i==edition,true,false,21)
	_button("返回编队","TerrainDone",Rect2(153,1064,414,84),arrange,false,true,true,27)


func _depth(i: int) -> void:
	if app.page!="practice_map": return
	edition=i
	_map_sheet()


func _map_pick(i: int) -> void:
	if app.page!="practice_map": return
	terrain=i
	arrange()


func stored() -> Array:
	var raw=app.profile.get("lineups",[])
	var result: Array=[]
	var used:={}
	if not raw is Array: return []
	for record in raw:
		if result.size()>=LIMIT: break
		if not record is Dictionary or not record.get("ids") is Array or not _valid(record.ids): continue
		var copy: Dictionary={"ids":record.ids.duplicate(),"post":[false,false,false]}
		if record.get("post") is Array and record.post.size()==3:
			for i in [1,2]: copy.post[i]=record.post[i] is bool and record.post[i] and Ops.is_highland(app.operator(copy.ids[i]))
		var key:=str([copy.ids,copy.post])
		if not used.has(key):
			used[key]=true
			result.append(copy)
	return result


func _copy_plan() -> Dictionary:
	return {"ids":ids.duplicate(),"post":[false,_on_post(1),_on_post(2)]}


func plans(direct:=false) -> void:
	replace_index=-1
	_list_plans(direct)


func _list_plans(direct: bool) -> void:
	nonce+=1
	app.begin_page("team_plans")
	app.header("方案簿","",_return if direct else arrange)
	var book:=stored()
	_title("已记录  %d / %d"%[book.size(),LIMIT],Rect2(419,130,235,55),23,true,Plate.CLOTH)
	var copy:=_copy_plan()
	var same:=book.has(copy)
	_title("当前编队",Rect2(66,216,167,58),24)
	for i in 3:
		_face(_op(i),Rect2(194+i*80,208,74,74))
	if not same and book.size()<LIMIT:
		_button("记录这队","SaveTeam",Rect2(445,214,211,66),_save.bind(-1,direct,nonce),false,true,true)
	elif same: _title("已记录",Rect2(463,214,190,66),24,true,Plate.CLOTH)
	else: _title("选择替换的队伍",Rect2(445,214,210,66),21,true,Plate.RUST)
	Plate.rule(app.screen,Vector2(60,293),600)
	for j in book.size():
		var entry: Dictionary=book[j]
		var y:=303+128*j
		for i in 3:
			var op: Dictionary=app.operator(entry.ids[i])
			_face(op,Rect2(60+i*89,y+3,80,79))
			_title("领队" if i==0 else ("驻台" if entry.post[i] else "随队"),Rect2(60+i*89,y+84,80,33),18,true,Plate.PENCIL)
		var active: bool=copy==entry
		if active and direct and from_starter:
			var matching: Dictionary={}
			for i in [1,2]: matching[ids[i]]="post" if entry.post[i] else "follow"
			var actual: Dictionary=app.starting_orders.duplicate()
			actual.erase("auto_start")
			active=actual==matching
		var caption: String=app.operator(entry.ids[0]).short_name
		_title(caption,Rect2(335,y,178,55),24,false,Plate.CLOTH)
		_title("%d 希望"%_total(entry.ids),Rect2(335,y+53,156,54),21,false,Plate.PENCIL)
		var rect:=Rect2(505,y+20,150,77)
		if replace_index==j:
			_button("覆盖","ConfirmPlan",Rect2(491,y,161,59),_save.bind(j,direct,nonce),true)
			_button("取消","KeepPlan",Rect2(491,y+60,161,59),plans.bind(direct))
		elif not same and book.size()>=LIMIT:
			_button("覆盖此队","ReplacePlan%d"%j,Rect2(490,y,173,60),_replace.bind(j,direct),false,true,false,22)
			_button("调出","LoadPlan%d"%j,Rect2(497,y+60,162,59),_load.bind(j,direct,nonce))
		else:
			_button("调出" if not active else "当前","LoadPlan%d"%j,rect,_load.bind(j,direct,nonce),active,not active)
		Plate.rule(app.screen,Vector2(64,y+124),592)
	if book.is_empty():
		for i in 3:
			var row:=_op(i)
			_face(row,Rect2(100,356+189*i,150,150))
			_title(row.name,Rect2(272,376+189*i,384,60),27)
			_title(row.branch+"    "+row.skill,Rect2(272,442+189*i,374,50),21,false,Plate.CLOTH)
	_button("调整演习编队" if direct else "返回编队","PlansDone",Rect2(146,1086,429,75),arrange,false,true,false,26)


func _replace(i: int, direct: bool) -> void:
	if app.page!="team_plans": return
	replace_index=i
	_list_plans(direct)


func _save(index: int, direct: bool, current: int) -> void:
	if app.page!="team_plans" or nonce!=current or not _valid(ids) or app.lesson!=null: return
	var list:=stored()
	var item:=_copy_plan()
	if item in list: return
	if index<0:
		if list.size()>=LIMIT: return
		list.append(item)
	else:
		if index!=replace_index or index>=list.size(): return
		list[index]=item
	var had: bool=app.profile.has("lineups")
	var before=app.profile.get("lineups")
	app.profile["lineups"]=list
	if not app.save():
		if had: app.profile.lineups=before
		else: app.profile.erase("lineups")
		return
	plans(direct)


func _load(index: int, direct: bool, current: int) -> void:
	if app.page!="team_plans" or nonce!=current: return
	var book:=stored()
	if index<0 or index>=book.size(): return
	ids=book[index].ids.duplicate()
	post=book[index].post.duplicate()
	if direct and from_starter and app.can_depart(ids,app._opening_budget()): _use(ids)
	else: arrange()


func _use(group: Array) -> void:
	if not from_starter or app.page not in ["team_plans","testing_party"] or not app.run.is_empty(): return
	if not app.can_depart(group,app._opening_budget()): return
	app.departure_order=group.duplicate()
	app.starting_orders={"auto_start":true} if app.starting_orders.get("auto_start",false)==true else {}
	for i in [1,2]:
		if Ops.is_highland(_op(i)): app.starting_orders[group[i]]="post" if _on_post(i) else "follow"
		else: app.starting_orders[group[i]]="follow"
	app.initial_leader=group[0]
	app.opening_slot=0
	app.opening_list.reset()
	app.starter_page()


func _launch(current: int) -> void:
	if current!=nonce or app.page not in ["testing_party","trial_report"] or not _valid(ids): return
	nonce+=1
	var title: String=Rules.MAPS[terrain/2][terrain%2]
	var map: String=Battle.Maps.WORLDS[terrain]
	var spec:={"id":"party","title":title,"practice":true,"floor":edition+1,"map_index":terrain,"board_variant":edition,
		"seed":900127+terrain*317+edition*71+threat,"leader_id":ids[0],"deploy_limit":3,
		"variant":"urgent" if threat==1 else "normal","boss":threat==2,
		"boss_name":Battle.Maps.worlds[map].enemies.boss.name if threat==2 else ""}
	var members:=[]
	for i in 3: members.append(Mastery.equipped(app.profile,_op(i),full))
	if ids.has("char_512_aprot"): spec["archive"]=true
	app.begin_page("battle")
	var field:=Battle.new()
	app.stage=field
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.set_touch_mapping(TouchMap.normalize(app.profile.get("touch")))
	field.finished.connect(_result.bind(nonce),CONNECT_ONE_SHOT)
	field.back_requested.connect(arrange,CONNECT_ONE_SHOT)
	field.setup(spec,members,12,[])
	app.mount_field()
	field.exit_btn.text="返回编队"
	var valid:=field._deployed_count()==1
	for i in [1,2]:
		if not valid or field.pending.is_empty():
			valid=false
			break
		var op: Dictionary=field.pending.front()
		field.gain_cost(float(field._price(op)))
		if _on_post(i):
			var best: Dictionary=field.Highland.suggest(field,op)
			valid=not best.is_empty() and field._commit_deployment(0,-1,best.at,best.facing)
		else: valid=field._commit_deployment(0,0,Vector2.INF,Vector2.UP)
	if not valid:
		arrange()
		app.failure.text="当前场地无法按此顺序部署。"
		return
	if charged:
		for op: Dictionary in field.roster:
			if op.sp_cost>0 and op.active_until<=field.clock: op.charge=1.
	field._select_team(0)
	field._refresh_controls()


func _result(report: Dictionary, current: int) -> void:
	if app.page!="battle" or current!=nonce: return
	nonce+=1
	app.begin_page("trial_report")
	app.header("演习战报","",arrange)
	_title("守住中继" if report.win else "作战失利",Rect2(437,126,216,61),26,true,Plate.CLOTH if report.win else Plate.RUST)
	_title("%s    %s    %.1f 秒"%[Rules.MAPS[terrain/2][terrain%2],THREATS[threat],report.duration],Rect2(58,227,600,56),28,true)
	_title("击倒 %d     漏过 %d     最高连击 %d"%[report.kills,report.leaks,report.combo],Rect2(56,288,601,55),23,true,Plate.CLOTH)
	Plate.rule(app.screen,Vector2(60,360),600)
	for i in 3:
		var op:=_op(i)
		var data: Dictionary=report.get("contributions",{}).get(op.id,{})
		var y:=373+i*171
		_face(op,Rect2(64,y+13,117,117))
		_title(op.short_name,Rect2(184,y,298,55),28)
		_title("开技 %d 次"%int(data.get("skills",0)),Rect2(478,y+2,176,52),21,true,Plate.CLOTH)
		_title("伤害 %d      治疗 %d      击倒 %d"%[roundi(data.get("damage",0)),roundi(data.get("healing",0)),int(data.get("kills",0))],Rect2(184,y+53,478,48),22)
		_title("承伤 %d      盾吸收 %d"%[roundi(data.get("hurt",0)),roundi(data.get("guard",0))],Rect2(184,y+100,476,46),21,false,Plate.PENCIL)
		Plate.rule(app.screen,Vector2(60,y+161),600)
	var scenario: String=str([terrain,edition,threat])
	var note: String=report.reason
	if latest.get("scenario","")==scenario:
		var previous: Dictionary=latest.report
		note="上一场   击倒 %d   漏过 %d   用时 %.1f 秒"%[previous.kills,previous.leaks,previous.duration]
	latest={"scenario":scenario,"report":report.duplicate(true)}
	_title(note,Rect2(63,902,594,55),23,true,Plate.CLOTH)
	_button("调整编队","Adjust",Rect2(66,1020,270,89),arrange)
	_button("原阵再战","Repeat",Rect2(346,1020,302,89),_launch.bind(nonce),false,true,true,29)


# Deployment preferences are keyed by character, not portrait position.
# An ID is only a hint. The same cost, seat and position checks still apply.
func orders(host, from_start: bool, back: Callable) -> void:
	app=host
	if app.lesson!=null: return
	var source: Array=app.departure_order if from_start else Rules.field_team(app.run)
	if source.size()<2: return
	var settings: Dictionary=app.starting_orders if from_start else app.run.get("placements",{})
	app.begin_page("tactics")
	app.header("托管部署","",back)
	_button("重置站位","AutoAll",Rect2(480,128,176,62),_set_order.bind("","",from_start,back))
	var auto: bool=settings.get("auto_start",false)==true
	var toggle:=_button("开局托管" if auto else "开局手动","StartAssisted",Rect2(315,128,155,62),_set_order.bind("","start",from_start,back),auto)
	toggle.accessibility_name="改为开局手动" if auto else "改为开局托管"
	var front: Dictionary=app.operator(source[0])
	_face(front,Rect2(62,214,78,78))
	_title("领队   "+front.short_name,Rect2(155,219,303,72),24)
	_title("首发免费",Rect2(489,219,172,72),22,true,Plate.CLOTH)
	Plate.rule(app.screen,Vector2(60,301),600)
	var list: VBoxContainer=app.operator_list(Rect2(59,313,609,702))
	list.get_parent().name="DeployChoices"
	for i in range(1,source.size()):
		var op: Dictionary=app.operator(source[i])
		var line:=Panel.new()
		line.custom_minimum_size=Vector2(582,122)
		line.add_theme_stylebox_override("panel",Plate.style(Color.TRANSPARENT,Color.TRANSPARENT))
		list.add_child(line)
		_face(op,Rect2(0,5,97,97),line)
		_title("%s  ·  %d 费"%[op.short_name,op.cost],Rect2(105,1,316,46),22,false,Plate.PEN,line)
		var assigned:=str(settings.get(op.id,"auto"))
		for j in 3:
			var code: String=["auto","follow","post" if Ops.is_highland(op) else "separate"][j]
			var word: String=["自动","随队","驻台" if Ops.is_highland(op) else "独立成队"][j]
			var cmd:=_set_order.bind(str(op.id),code,from_start,back)
			var key: Button=app.action(word,Rect2(96+j*112,49,111,62),cmd,Plate.CLOTH,true,line)
			key.name=code+"_"+op.id
			key.accessibility_name=op.name+" "+word+("，已选择" if assigned==code else "")
			key.add_theme_font_size_override("font_size",21)
			Plate.imprint(key,Plate.CLOTH,assigned==code)
		var priority: bool=settings.get("first","")==op.id
		var fav: Button=app.action("优先出场" if not priority else "已优先",Rect2(439,37,142,71),_set_order.bind(str(op.id),"first",from_start,back),Plate.CLOTH,true,line)
		fav.name="Priority_"+op.id
		fav.add_theme_font_size_override("font_size",22)
		Plate.imprint(fav,Plate.CLOTH,priority)
		fav.accessibility_name=op.name+(" 优先上场" if not priority else " 取消优先")
		Plate.rule(line,Vector2(0,119),582)
	_button("返回编队","OrdersDone",Rect2(161,1058,396,84),back,false,true,true,27)


func _set_order(id: String, command: String, from_start: bool, back: Callable) -> void:
	if app.page!="tactics": return
	var crew: Array=app.departure_order if from_start else Rules.field_team(app.run)
	var options: Dictionary=app.starting_orders if from_start else app.run.get("placements",{})
	var choices:=options.duplicate()
	if command=="start":
		if choices.get("auto_start",false)==true: choices.erase("auto_start")
		else: choices["auto_start"]=true
	elif id.is_empty():
		choices.clear()
		if options.get("auto_start")==true: choices["auto_start"]=true
	elif id not in crew or id==crew.front(): return
	elif command=="first":
		if choices.get("first","")==id: choices.erase("first")
		else: choices["first"]=id
	elif command=="auto": choices.erase(id)
	elif command in ["follow","post","separate"]:
		if command=="post" and not Ops.is_highland(app.operator(id)): return
		if command=="separate" and Ops.is_highland(app.operator(id)): return
		choices[id]=command
	else: return
	var y: int=app.screen.get_node("DeployChoices").scroll_vertical
	if from_start: app.starting_orders=choices
	else:
		var had: bool=app.run.has("placements")
		app.run["placements"]=choices
		if not app.save():
			if had: app.run.placements=options
			else: app.run.erase("placements")
	orders(app,from_start,back)
	app.screen.get_node("DeployChoices").set_deferred("scroll_vertical",y)
