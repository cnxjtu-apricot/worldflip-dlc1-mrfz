extends RefCounted
## Small, stable pages keep animated portraits out of the scene tree until
## the page is visible. A details visit returns to the same page and offset.
const Selector := preload("res://roster/selector.gd")
const ROWS := 12
var criteria: Dictionary = {}
var page := 0
var scroll := 0
var scope := ""
var count := 0
var population := 0
var _list: ScrollContainer
var visible: Array = []
var _redraw: Callable
var _host
var _records: Array
var _budget: Callable
var _epoch:=0


func reset() -> void:
	criteria={}
	page=0
	scroll=0
	_epoch+=1


func show(host, key: String, rows: Array, rect: Rect2, redraw: Callable, budget:=Callable(), legend: String="", always:=false, collections:=false) -> VBoxContainer:
	_host=host
	_redraw=redraw
	_records=rows
	_budget=budget
	if scope!=key:
		reset()
		scope=key
	_epoch+=1
	var all_rows:=Selector.filter(rows,criteria,host.profile,budget)
	population=all_rows.size()
	count=maxi(1,ceili(float(population)/ROWS))
	page=clampi(page,0,count-1)
	visible=all_rows.slice(page*ROWS,(page+1)*ROWS)
	var controls:=rows.size()>ROWS or always or not criteria.is_empty()
	var top:=rect.position.y
	if controls:
		var label: String=Selector.summary(criteria)
		var search: Button=host.action("筛选" if label.is_empty() else "改筛选",Rect2(60,top,112,59),_open.bind(collections),host.CYAN if label.is_empty() else host.RED)
		search.name="SearchRoster"
		search.accessibility_name="筛选干员，当前%d位"%population
		var hint: String=("%d 人"%population) if label.is_empty() else ("%d 人  %s"%[population,label])
		if count==1 and not legend.is_empty() and label.is_empty(): hint=legend+"    "+hint
		var w:=203 if count>1 else 355
		var info: Label=host.caption(hint,Rect2(182,top,w,58),21,host.ASH)
		info.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		info.clip_text=true
		info.accessibility_name=hint
		if count>1:
			host.action("上页",Rect2(387,top,84,59),_turn.bind(-1),host.CYAN).name="ListPrev"
			host.caption("%d / %d"%[page+1,count],Rect2(472,top,103,58),21,host.INK,true)
			host.action("下页",Rect2(576,top,86,59),_turn.bind(1),host.CYAN).name="ListNext"
		elif not label.is_empty():
			host.action("清除",Rect2(540,top,119,59),_apply.bind({}),host.CYAN).name="ClearList"
		rect.position.y+=66.
		rect.size.y-=66.
	elif not legend.is_empty():
		host.caption(legend,Rect2(64,top,590,49),21,host.CYAN)
		rect.position.y+=53.
		rect.size.y-=53.
	if visible.is_empty():
		host.caption("没有符合条件的干员",Rect2(rect.position+Vector2(5,25),Vector2(rect.size.x-10,64)),24,host.ASH,true)
		if not criteria.is_empty():
			host.action("清除筛选",Rect2(rect.position+Vector2(160,93),Vector2(280,68)),_apply.bind({}),host.CYAN).name="ResetList"
	var list: VBoxContainer=host.operator_list(rect)
	_list=list.get_parent()
	_list.name="RecruitList"
	if visible.is_empty(): _list.hide()
	_list.get_v_scroll_bar().value_changed.connect(_scrolled.bind(_epoch))
	if scroll>0: _restore.call_deferred(_epoch,scroll)
	return list


func _scrolled(value: float, epoch: int) -> void:
	if epoch==_epoch and is_instance_valid(_list) and _list.is_visible_in_tree(): scroll=roundi(value)


func _restore(epoch: int, y: int) -> void:
	if not is_instance_valid(_list) or epoch!=_epoch or not _list.is_inside_tree(): return
	await _list.get_tree().process_frame
	if is_instance_valid(_list) and epoch==_epoch and _list.is_visible_in_tree():
		_list.scroll_vertical=y


func _turn(delta: int) -> void:
	if not is_instance_valid(_list) or not _list.is_visible_in_tree(): return
	page=posmod(page+delta,count)
	scroll=0
	_redraw.call()


func _open(collections: bool) -> void:
	if not is_instance_valid(_list) or not _list.is_inside_tree() or not _host.screen.is_ancestor_of(_list): return
	if not visible.is_empty() and not _list.is_visible_in_tree(): return
	Selector.open_in(_host.screen,_records,criteria,_host.profile,_apply,_budget,collections)


func _apply(settings: Dictionary) -> void:
	criteria=settings.duplicate(true)
	page=0
	scroll=0
	_redraw.call()


func release() -> void:
	_redraw=Callable()
	_budget=Callable()
	_records=[]
	_list=null
	_host=null
	visible=[]
	_epoch+=1
