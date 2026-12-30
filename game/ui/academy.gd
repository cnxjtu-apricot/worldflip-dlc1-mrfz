extends Control
## A full-page training record. Keep the caller and its scroll/encounter
## alive while hidden. Never restart a live wave to change an operator.
const Progress:=preload("res://home/patrol_progress.gd")
const Training:=preload("res://roster/training.gd")
const Mastery:=preload("res://roster/mastery.gd")
const Badge:=preload("res://roster/gallery_badge.gd")
const Selector:=preload("res://roster/selector.gd")
const Print:=preload("res://ui/printed_screen.gd")
const Paper:=preload("res://ui/ship_plate.gd")
const Unit:=preload("res://home/patrol_unit.gd")
const Portrait:=preload("res://roster/idle_portrait.gd")
const HALL:=preload("res://assets/interface/academy/hall.png")
const Ink:=Paper.PEN
const Green:=Paper.CLOTH
const Red:=Paper.RUST
const Muted:=Paper.PENCIL
const PAGE:=8
const TRACKS:=["level","elite","skill"]
var app: Control
var source: Control
var patrol:=false
var from_report:=false
var screen: Control
var _previous: Callable
var page_back: Callable
var actor: Node2D
var current: Dictionary
var tab:="level"
var steps:=1
var _warning:=""
var _slot:=-1
var _selection: Array[Dictionary]=[]
var _pool: Array[Dictionary]=[]
var _filters: Dictionary={}
var _index:=0
var _locked:=false
var _direct:=false
var _leaving:=false

static func open(host: Control, origin: Control, id: String, field:=false, slot:=-1) -> void:
	if not is_instance_valid(origin) or not origin.visible or host.screen.has_node("Academy"): return
	if not field and not Training.eligible(host.profile,host.operator(id)): return
	var view:=new()
	view.name="Academy"
	view.app=host
	view.source=origin
	view.patrol=field
	view._slot=slot
	view._direct=field and slot>=0
	view._previous=host.page_back
	view.z_index=256
	host.place(view,Rect2(0,0,720,1280))
	origin.hide()
	host.page_back=view._back
	if field:
		origin.review=true
		view._pool.assign(origin.owned)
		for player in origin.friends: view._selection.append(player.op)
		view._locked=origin.pinned()
		if slot<0:
			view._squad()
			return
	view._select(host.operator(id))


# Open from a settled receipt without claiming another drop or rolling a voucher.
static func review_party(host: Control, crew: Array) -> void:
	if host.page!="reward" or host.run.get("phase")!="reward" or crew.is_empty(): return
	host.begin_page("academy")
	var view:=new()
	view.name="Academy"
	view.app=host
	view.from_report=true
	view._selection.assign(crew)
	host.place(view,Rect2(0,0,720,1280))
	host.page_back=view._back
	view._party()

func _party() -> void:
	_book("队伍培养",app.reward_page)
	_stock(452,74,642)
	var pages:=ceili(float(_selection.size())/PAGE)
	var start:=_index*PAGE
	var height:=clampi(884/_selection.size(),110,176)
	var inset:=(height-106)/2
	for i in mini(PAGE,_selection.size()-start):
		var op:=_selection[start+i]
		var state:=Training.progress(app.profile,op)
		var row:=action("",Rect2(68,173+i*height,579,height-2),_select.bind(op))
		row.name="Train_"+op.id
		row.accessibility_name="培养 "+op.name
		_head(row,op,Rect2(6,5+inset*.43,92+inset,94+inset))
		_label(op.short_name,Rect2(117+inset,1+inset,377,56),31+inset/6,Ink,false,row)
		var values:=[state.level,state.elite,state.skill]
		for stat in 3:
			var x:=118+inset+stat*103
			var ink:=Green if stat==1 else Color.WHITE
			var symbol:=Badge.icon(row,Badge.art(["level","passive","charge"][stat]),Rect2(x,57+inset,37,36),ink)
			symbol.accessibility_name=["等级","精英","技能"][stat]
			var number:=_label(str(values[stat]),Rect2(x+45,51+inset,50,47),25,Green,false,row)
			number.accessibility_name=symbol.accessibility_name+" "+number.text
		Badge.icon(row,Badge.art("next"),Rect2(519,35+inset,25,36))
	if pages>1: _pages(pages,_turn_party)

func _turn_party(direction: int) -> void:
	_index+=direction
	_party()

func _process(dt: float) -> void:
	if is_instance_valid(actor): actor.tick(dt,false)

func _unhandled_key_input(event: InputEvent) -> void:
	if not _leaving and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _back() -> void:
	if _leaving: return
	var filter:=get_node_or_null("PersonnelFilter")
	if filter: filter.cancel()
	elif page_back.is_valid(): page_back.call()

func _close() -> void:
	if _leaving: return
	_leaving=true
	app.page_back=_previous
	source.show()
	if patrol: source.resume_review()
	else: source._rebuild()
	hide()
	queue_free()

# The stock page, captions, typography and touch behaviour are the same
# printed controls as the merchant. All layout belongs to the new sheet.
func place(widget: Control, rect: Rect2, parent: Control=null) -> void:
	app.place(widget,rect,screen if parent==null else parent)

func caption(text: String, rect: Rect2, px:=23, color:=Ink, middle:=false, parent: Control=null) -> Label:
	return app.caption(text,rect,px,color,middle,screen if parent==null else parent)

func action(text: String, rect: Rect2, handler: Callable, color:=Color.TRANSPARENT, allowed:=true, parent: Control=null) -> Button:
	return app.action(text,rect,handler,color,allowed,screen if parent==null else parent)

func _sheet(style: String) -> void:
	if is_instance_valid(screen):
		screen.hide()
		remove_child(screen)
		screen.queue_free()
	actor=null
	screen=Control.new()
	screen.name="Sheet"
	place(screen,Rect2(0,0,720,1280),self)
	Print.draw(self,style)
	if not _warning.is_empty():
		Print.label(self,_warning,Rect2(83,1053 if style=="book" else 1029,545,39),23,Red)
		_warning=""

func _label(value: String, rect: Rect2, size_: int, color:=Ink, center:=false, parent: Control=null) -> Label:
	return Print.label(self,value,rect,size_,color,center,parent)

func _button(id: String, text: String, bounds: Rect2, call_: Callable, paper: String, px:=28) -> Button:
	var key:=action(text,bounds,call_)
	key.name=id
	key.accessibility_name=text
	key.add_theme_font_size_override("font_size",px)
	Badge.tab(key,paper)
	return key

func _select(op: Dictionary) -> void:
	if not Training.eligible(app.profile,op): return
	current=op
	var state:=Training.progress(app.profile,op)
	tab="elite" if state.elite<2 and state.level==Training.LEVEL_CAPS[state.elite] else "level"
	steps=1
	_train()

func _tab(next: String, count:=1) -> void:
	tab=next
	steps=count
	_train()

func _rating(op: Dictionary, state: Dictionary) -> int:
	return Training.patrol_stats(op,state,Mastery.progress(app.profile,op).rank).rating

func _train(feedback:=false) -> void:
	_sheet("journal")
	var change:=Training.quote(app.profile,current,tab,steps)
	var now: Dictionary=change.start
	var after: Dictionary=change.after
	var cost: int=change.cost
	var owned:=Training.records(app.profile)
	page_back=_party if from_report else (_squad if patrol and not _direct else _close)
	var back:=Print.command(self,"AcademyBack","",Rect2(42,114,84,84),page_back,24,Ink)
	back.accessibility_name="返回"
	_label(current.get("short_name",current.name),Rect2(127,111,277,85),45)
	_stock(469,127,659)
	var picture:=Badge.icon(screen,HALL,Rect2(67,257,587,309))
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.clip_contents=true
	actor=Unit.new()
	screen.add_child(actor)
	actor.position=Vector2(279,505)
	actor.operator(current,144.)
	if feedback: actor.attack(true)
	var words:=["等级 %d/%d"%[now.level,Training.LEVEL_CAPS[now.elite]],"精英 %d"%now.elite,"技能 %d/%d"%[now.skill,Training.SKILL_CAPS[now.elite]]]
	for i in 3:
		_button("Track_"+TRACKS[i],words[i],Rect2(61+201*i,603,193,67),_tab.bind(TRACKS[i]),"pine" if tab==TRACKS[i] else "ivory",28)
	var stats_a:=Training.stats(current,now)
	var stats_b:=Training.stats(current,after)
	var pending:=0
	if tab=="level":
		var cap: int=Training.LEVEL_CAPS[now.elite]
		_label("升至 %d 级"%after.level if now.level<cap else "已达等级上限",Rect2(68,678,267,67),32)
		if now.level<cap:
			_button("OneLevel","+1",Rect2(356,683,100,61),_tab.bind("level"),"cloth" if steps==1 else "ivory")
			_button("ToCap","升至上限",Rect2(463,683,190,61),_tab.bind("level",10),"cloth" if steps>1 else "ivory",25)
		_stat_table(stats_a,stats_b,754)
	elif tab=="elite":
		pending=mini(2,int(now.elite)+1)
		_label("等级上限  %d"%Training.LEVEL_CAPS[pending],Rect2(66,678,275,67),31,Green)
		_label("技能上限  %d"%Training.SKILL_CAPS[pending],Rect2(363,678,286,67),31,Green,true)
		if cost==0 and now.elite<2:
			var preview:=now.duplicate()
			preview.elite=pending
			stats_b=Training.stats(current,preview)
		_stat_table(stats_a,stats_b,754)
	else:
		_label(current.skill,Rect2(67,677,421,66),36)
		if after.skill>now.skill: _label("升至 %d 级"%after.skill,Rect2(474,678,181,64),28,Green,true)
		var active: bool=current.sp_cost>0
		_metric("charge","技力回复",stats_a.gain,stats_b.gain,747 if active else 794,active)
		_metric("trigger","发动时攻击",stats_a.burst,stats_b.burst,812 if active else 810)
		if current.sp_cost==0:
			_label("部署时发动",Rect2(70,738,574,60),24,Muted)
	var current_score:=_rating(current,now)
	var next_score:=_rating(current,after)
	var change_text: String="  +%d"%(next_score-current_score) if next_score>current_score else ""
	var pos:=166 if patrol else 245
	_mark(screen,"swords",Rect2(pos,898,39,38),"巡剿战力")
	var rating:=_label(str(current_score)+change_text,Rect2(pos+55,886,234,58),31,Green)
	rating.name="FieldRating"
	rating.accessibility_name="巡剿战力 %d%s"%[current_score,change_text]
	var command: String={"level":"升级","elite":"精英化","skill":"升级技能"}[tab]
	var cb: Callable=_pay.bind(tab,steps,change)
	var allowed: bool=change.ok
	var line:=str(cost)
	if cost==0:
		if now.elite>=2:
			command="已满级"
			line=""
		elif tab=="elite":
			command="前往升级"
			cb=_tab.bind("level",1)
			line="需要等级 %d"%Training.LEVEL_CAPS[now.elite]
			allowed=true
		else:
			command="查看精英化"
			cb=_tab.bind("elite",1)
			line="需要精英 %d"%(int(now.elite)+1)
			allowed=true
	elif not allowed:
		line="%d   差 %d"%[cost,cost-owned]
	var earn: bool=not from_report and not patrol and not allowed and cost>0 and source.can_form
	if cost>0: Badge.record(screen,Rect2(68,1070 if earn else 1109,65,54),true)
	if earn:
		_label(line,Rect2(142,1070,212,52),26,Red)
		var route:=Print.command(self,"EarnRecords","前往巡剿",Rect2(59,1120,202,67),_earn,28,Green)
		Badge.icon(route,Badge.art("next"),Rect2(177,18,22,31))
	else:
		_label(line,Rect2(143 if cost else 64,1094,215 if cost else 304,86),29,Red if not allowed else Ink)
	var submit:=Print.command(self,"Train",command,Rect2(390,1081,273,99),cb,35,Paper.INK)
	submit.disabled=not allowed
	submit.add_theme_color_override("font_disabled_color",Color("#f4d0ab"))
	submit.accessibility_name=command+("，消耗作战记录 " if cost else " ")+line
	if patrol: _symbol("ChangeSeat","swap","换员",Rect2(520,879,121,76),_choose.bind(_slot))

func _earn() -> void:
	if _leaving or patrol or app.page!="gallery" or not source.can_form: return
	_leaving=true
	app.patrol()
	reparent(app.screen,false)
	mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	var tween:=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(self,"position:y",-1280.,.32)
	tween.tween_property(self,"modulate:a",0.,.32)
	tween.chain().tween_callback(queue_free)

func _stat_table(old: Dictionary, future: Dictionary, y: int) -> void:
	for i in 4:
		var attr: String=["hp","atk","def","res"][i]
		var x:=64+149*i
		_mark(screen,attr,Rect2(x+9,y+5,44,50),["生命","攻击","防御","法抗"][i])
		_label(str(old[attr]),Rect2(x+61,y,84,63),34)
		var diff:=int(future[attr])-int(old[attr])
		if diff>0: _label("+%d"%diff,Rect2(x+62,y+56,83,49),25,Green)

func _metric(id: String, label: String, value: int, next: int, y: int, enabled:=true) -> void:
	if not enabled: return
	Badge.icon(screen,Badge.art(id),Rect2(69,y+6,53,55))
	_label(label,Rect2(136,y,197,65),29,Muted)
	_label("+%d%%"%value,Rect2(340,y,116,65),32)
	if next>value:
		Badge.icon(screen,Badge.art("next"),Rect2(464,y+15,26,35))
		_label("+%d%%"%next,Rect2(525,y,124,65),36,Green)

func _pay(which: String, size_: int, change: Dictionary) -> void:
	if _leaving or which!=tab or size_!=steps: return
	var was: Variant=app.profile.get("training")
	var old: Variant=was.duplicate(true) if was is Dictionary else null
	var record: Variant=app.profile.get("drill_records")
	if not Training.purchase(app.profile,current,which,size_,change): return
	if not app.save():
		if old==null: app.profile.erase("training")
		else: app.profile.training=old
		if record==null: app.profile.erase("drill_records")
		else: app.profile.drill_records=record
		_warning="记录未保存，未扣除材料"
		_train()
		return
	if patrol: source.refresh_stats()
	steps=1
	_train(true)

func _book(title: String, back: Callable) -> void:
	_sheet("book")
	page_back=back
	var key:=action("",Rect2(74,64,77,77),back)
	key.name="AcademyBack"
	Paper.return_key(key)
	key.accessibility_name="返回"
	_label(title,Rect2(150,62,366,83),46)

func _mark(parent: Control, id: String, bounds: Rect2, accessible: String) -> TextureRect:
	var image:=Badge.icon(parent,Badge.art(id),bounds)
	image.accessibility_name=accessible
	return image

func _symbol(id: String, asset: String, title_: String, area: Rect2, fn: Callable) -> Button:
	var key:=_button(id,"",area,fn,"ivory")
	key.accessibility_name=title_
	var side:=57. if asset=="restore" else 46.
	_mark(key,asset,Rect2((area.size-Vector2.ONE*side)*.5,Vector2.ONE*side),title_)
	return key

func _stock(x: int, y: int, right: int) -> void:
	var count:=Training.records(app.profile)
	Badge.record(screen,Rect2(x-4,y+2,62,56))
	var amount:=_label(str(count),Rect2(x+65,y,right-x-65,60),32,Green)
	amount.name="Records"
	amount.accessibility_name="作战记录 %d"%count

func _squad() -> void:
	_direct=false
	_book("固定阵容" if _locked else "自动轮换",_close)
	_stock(456,74,642)
	var total:=0
	for i in _selection.size():
		var op: Dictionary=_selection[i]
		var state:=Training.progress(app.profile,op)
		var rate:=_rating(op,state)
		total+=rate
		var y:=246+139*i
		var row:=action("",Rect2(75,y,430,131),_open_member.bind(i))
		row.name="Seat_"+str(i)
		row.accessibility_name="培养%s，等级 %d，战力 %d"%[op.name,state.level,rate]
		_head(row,op,Rect2(5,3,103,116))
		_label(op.get("short_name",op.name),Rect2(125,3,293,61),35,Ink,false,row)
		_mark(row,"level",Rect2(125,70,35,35),"等级")
		_label(str(state.level),Rect2(169,61,67,51),26,Green,false,row)
		_mark(row,"swords",Rect2(249,72,31,32),"战力")
		_label(str(rate),Rect2(293,61,123,51),27,Green,false,row)
		_symbol("Swap_"+str(i),"swap","替换"+str(op.name),Rect2(515,y+24,120,78),_choose.bind(i))
	var bump:=total-int(source._review_rating)
	_mark(screen,"swords",Rect2(84,170,38,38),"队伍战力")
	var score:=_label(str(total),Rect2(132,156,97 if bump else 145,65),32,Green)
	score.name="TeamPower"
	score.accessibility_name="队伍战力 %d"%total
	if bump:
		var delta:=_label("%+d"%bump,Rect2(139+mini(88,ceili(Paper.display_face().get_string_size(str(total),HORIZONTAL_ALIGNMENT_LEFT,-1,32).x)),159,67,61),23,Red if bump<0 else Green)
		delta.name="PowerChange"
	var cleared:=Progress.highest(app.profile)
	_mark(screen,"summit",Rect2(296,165,43,43),"最高通关")
	var high:=_label("%d/%d"%[cleared,Progress.LIMIT],Rect2(345,155,105,66),25,Ink)
	high.name="Cleared"
	high.accessibility_name="已通过 %d 关，共 %d 关"%[cleared,Progress.LIMIT]
	var rate:=Progress.rate(app.profile)
	_mark(screen,"overnight",Rect2(461,166,44,44),"离线收入")
	preload("res://ui/star_stone.gd").place(screen,Rect2(510,170,36,36))
	var amount:=_label("%d/h"%rate,Rect2(551,155,94,66),25,Green)
	amount.name="AwayRate"
	amount.accessibility_name="离线每小时 %d 星导石"%rate
	Paper.rule(screen,Vector2(84,230),551)
	var can_rotate:=_pool.size()>_selection.size()
	var restore: bool=not _locked and not source.saved_lineup().is_empty()
	if can_rotate:
		_button("Rotate","开始轮换" if _locked else "换一组",Rect2(78,947,205 if restore else 254,83),_rotate,"ivory",30)
	var left:=296 if restore else (344 if can_rotate else 82)
	var right:=508 if restore else 628
	_button("PinCrew","归队" if _locked else "固定本队",Rect2(left,947,right-left,83),_deploy,"pine",30)
	if restore:
		_symbol("RestoreCrew","restore","恢复上次固定的巡剿阵容",Rect2(520,947,108,83),_restore)

func _head(parent: Control, op: Dictionary, bounds: Rect2) -> void:
	var face:=Portrait.new()
	face.setup(op)
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(face,bounds,parent)

func _change_crew(next: Array, lock_it: bool) -> bool:
	if _leaving: return false
	if not source.set_lineup(next,lock_it):
		_warning="编队未保存"
		_squad()
		return false
	_locked=source.pinned()
	_selection.clear()
	for member in source.friends: _selection.append(member.op)
	return true

func _deploy() -> void:
	if _locked or _change_crew(_selection,true): _close()

func _rotate() -> void:
	if _change_crew(_selection,false): _squad()

func _restore() -> void:
	var saved: Array=source.saved_lineup()
	if not saved.is_empty() and _change_crew(saved,true): _squad()

func _open_member(i: int) -> void:
	_slot=i
	_select(_selection[i])

func _choose(i: int) -> void:
	_slot=i
	_filters={}
	_index=0
	_list()

func _filter() -> void:
	Selector.open_in(self,_pool,_filters,app.profile,_accept)

func _accept(value: Dictionary) -> void:
	_filters=value.duplicate(true)
	_index=0
	_list()

func _browse(direction: int) -> void:
	_index+=direction
	_list()

func _list() -> void:
	_book("替换"+str(_selection[_slot].short_name),_squad)
	_button("Filter","筛选",Rect2(508,64,134,73),_filter,"ivory",26)
	var shown:=Selector.filter(_pool,_filters,app.profile)
	var rates: Dictionary={}
	for op: Dictionary in shown: rates[op.id]=_rating(op,Training.progress(app.profile,op))
	if _filters.get("order","")=="": shown.sort_custom(func(a,b):return rates[a.id]>rates[b.id])
	var pages:=maxi(1,ceili(float(shown.size())/PAGE))
	_index=clampi(_index,0,pages-1)
	var start:=_index*PAGE
	for i in mini(PAGE,shown.size()-start):
		var op: Dictionary=shown[start+i]
		var state:=Training.progress(app.profile,op)
		var y:=165+i*111
		var current_slot:=_selection.find_custom(func(who):return who.id==op.id)
		var row:=action("",Rect2(71,y,579,106),_replace.bind(op),Color.TRANSPARENT,current_slot!=_slot)
		row.name="Select_"+op.id
		row.accessibility_name=op.name+" 战力 %d"%rates[op.id]
		_head(row,op,Rect2(3,4,91,95))
		_label(op.short_name,Rect2(109,0,275,55),31,Ink,false,row)
		var profession:=Badge.icon(row,Badge.job(op["class"]),Rect2(109,60,32,29),Green)
		profession.accessibility_name=op["class"]
		_mark(row,"level",Rect2(173,58,31,31),"等级")
		_label(str(state.level),Rect2(212,52,77,44),24,Green,false,row)
		if current_slot>=0:
			var selected:=current_slot==_slot
			_mark(row,"acquired" if selected else "swap",Rect2(338,31,42,42),"当前" if selected else "换位")
			row.accessibility_name+="，当前" if selected else "，交换位置"
		_mark(row,"swords",Rect2(411,35,33,34),"战力")
		_label(str(rates[op.id]),Rect2(458,12,103,78),32,Green,false,row)
	if shown.is_empty(): _label("没有符合条件的干员",Rect2(86,472,539,84),31,Muted,true)
	_pages(pages,_browse)

func _pages(pages: int, turn: Callable) -> void:
	_label("%d / %d"%[_index+1,pages],Rect2(225,1059,255,72),31,Ink,true)
	for dir in [-1,1]:
		if _index+dir<0 or _index+dir>=pages: continue
		var btn:=action("",Rect2(91 if dir<0 else 435,1047,148,96),turn.bind(dir))
		btn.name="Previous" if dir<0 else "Next"
		btn.accessibility_name="上一页" if dir<0 else "下一页"
		Badge.icon(btn,Badge.art("previous" if dir<0 else "next"),Rect2(47,22,42,51))

func _replace(op: Dictionary) -> void:
	if _leaving or not op in _pool or _selection[_slot].id==op.id: return
	var other:=_selection.find_custom(func(who):return who.id==op.id)
	var next:=_selection.duplicate()
	if other>=0: next[other]=next[_slot]
	next[_slot]=op
	if _change_crew(next,true): _squad()
