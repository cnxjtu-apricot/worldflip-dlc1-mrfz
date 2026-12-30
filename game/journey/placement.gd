extends "res://journey/squad.gd"
const Flow:=preload("res://journey/encounter.gd")
const Overlay:=preload("res://journey/post_layer.gd")
const Stations:=preload("res://battle/highland.gd")
var plan_back: Callable
var plot: Dictionary={}
var officer:=""
var dispatch:=1
var skill_preview:=false
var map_scale: Control
var show_auto:=false
var plan_notice:=""


func layouts() -> Dictionary:
	var key: String=Book.stage(region,step).id
	var saved:=Book.field(Book.field(state(),"stations"),key)
	return Book.allocation(saved,convoy(),bank,64)


func candidates() -> Array:
	return convoy().slice(1).filter(func(id):return Book.Operators.is_highland(bank[id]))


func chart(back: Callable) -> void:
	if app.page!="expedition" or not Book.field(state(),"flight").is_empty(): return
	plan_back=back
	plot=layouts()
	dispatch=1
	skill_preview=false
	var ready:=candidates()
	officer=ready.front() if not ready.is_empty() else ""
	show_auto=orders().get("auto_start",false)==true
	plan_notice=""
	chart_page()


func chart_page() -> void:
	var job:=Book.stage(region,step)
	leaf("forward_plan","布防图",plan_back)
	button("PlanAuto","开局托管" if show_auto else "开局手动",Rect2(454,128,202,61),flip.bind("auto"),1 if show_auto else 0)
	map_scale=Inset.new()
	map_scale.name="PostPlan"
	app.place(map_scale,Rect2(57,218,439,620))
	map_scale.setup(job.map,job.layout)
	map_scale.clip_contents=true
	var world: Dictionary=map_scale.level
	var contacts:=Flow.groups(Flow.schedule(job,world),dispatch)
	var crew:=candidates()
	var actor: Dictionary=bank.get(officer,{})
	plot=Book.allocation(plot,convoy(),bank,world.posts.size())
	var layer:=Overlay.new()
	layer.setup(map_scale,plot,actor,contacts.posts,skill_preview)
	var reserved:={}
	for id in plot:
		var seat: int=int(plot[id][0])
		reserved[seat]=id
		var center: Vector2=map_scale.projection*world.posts[seat]
		var face:=wrap_face(bank[id],Rect2(center-Vector2(21,35),Vector2(42,42)),map_scale)
		face.modulate.a=1. if id==officer else .80
	if not officer.is_empty():
		for i in world.posts.size():
			var point: Vector2=map_scale.projection*world.posts[i]
			var tag: String="空高台" if not reserved.has(i) else bank[reserved[i]].name+"驻守"
			var key:=hit("Seat%d"%i,"高台 %d  %s"%[i+1,tag],Rect2(point-Vector2(24,24),Vector2(48,48)),station.bind(i),true,map_scale)
			key.tooltip_text=tag
	words("远程候补",Rect2(505,216,153,55),21,Green,true)
	if crew.is_empty():
		lines("编队没有可驻台的候补。",Rect2(518,341,132,218),22)
	for i in crew.size():
		var id: String=crew[i]
		var card: Dictionary=bank[id]
		var y:=276+136*i
		if officer!=id: rule(y-4,512,138)
		var face:=wrap_face(card,Rect2(543,y+1,77,72))
		var name: String=card.short_name
		var info:=words(name,Rect2(502,y+65,154,35),20,Red if member_selected(id) else Ink,true)
		if id!=officer: face.modulate.a=.7
		var label: String=Stations.NAMES[plot[id][1]] if plot.has(id) else "未选台"
		words(label,Rect2(502,y+96,155,32),18,Green,true)
		if member_selected(id): Plate.rule(app.screen,Vector2(513,y+129),135,Red,3)
		hit("Pick_"+id,info.text+"  "+label,Rect2(501,y,157,132),choose_actor.bind(id))
	rule(847)
	button("ShowPreviousWave","上波",Rect2(55,861,114,59),wave_by.bind(-1))
	words("第 %d 波   %d 人   %s"%[dispatch,contacts.n,contacts.text],Rect2(167,855,381,66),21,Ink,true)
	button("ShowNextWave","下波",Rect2(549,861,113,59),wave_by.bind(1))
	var directions:=["朝上","朝右","朝下","朝左"]
	if not actor.is_empty():
		for i in 4:
			var active: bool=plot.has(officer) and plot[officer][1]==i
			button("Face%d"%i,directions[i],Rect2(60+107*i,937,102,60),face_post.bind(i),1 if active else 0,plot.has(officer),21)
		var hold: String="技能射界" if skill_preview else "普攻射界"
		var alternate: bool=not actor.get("skill_mask",[]).is_empty() or actor.get("skill_kind")=="push"
		button("Reach",hold,Rect2(496,937,161,60),flip.bind("skill"),1 if skill_preview else 0,alternate,21)
	var hint:=plan_notice
	if hint.is_empty():
		if officer.is_empty(): hint="首领和入口按实际战场显示"
		elif plot.has(officer):
			hint="已指定高台，托管时优先使用此位置" if show_auto else "已指定高台，开启托管后生效"
		else: hint="点选高台为"+str(actor.short_name)+"布防    ·    叹号标出本波入口"
	words(hint,Rect2(62,1004,595,50),21,Red if not plan_notice.is_empty() else Green,true)
	button("ClearSeat","取消选台",Rect2(57,1060,196,86),flip.bind("remove"),0,plot.has(officer))
	button("SavePlot","保存布防",Rect2(269,1056,386,96),store_post,2,true,28)


func member_selected(id: String) -> bool:
	return officer==id


func flip(mode: String) -> void:
	plan_notice=""
	match mode:
		"auto": show_auto=not show_auto
		"skill": skill_preview=not skill_preview
		"remove": plot.erase(officer)
	chart_page()


func choose_actor(id: String) -> void:
	if id not in candidates(): return
	officer=id
	skill_preview=false
	plan_notice=""
	chart_page()


func wave_by(delta: int) -> void:
	var n:=int(Book.stage(region,step).waves)
	dispatch=posmod(dispatch-1+delta,n)+1
	plan_notice=""
	chart_page()


func station(i: int) -> void:
	if officer.is_empty() or not is_instance_valid(map_scale) or i<0 or i>=map_scale.level.posts.size(): return
	plan_notice=""
	for id in plot:
		if id==officer or plot[id][0]!=i: continue
		plan_notice=bank[id].short_name+"已选此台"
		chart_page()
		return
	if plot.size()>=3 and not plot.has(officer):
		plan_notice="保留一支移动队，最多三人驻台"
	else:
		var origin: Vector2=map_scale.level.posts[i]
		var target: Vector2=map_scale.level.gates[0]
		var suggested:=0
		var bearing: Vector2=origin.direction_to(target)
		for direction in 4:
			if bearing.dot(Stations.DIRECTIONS[direction])>bearing.dot(Stations.DIRECTIONS[suggested]): suggested=direction
		if plot.has(officer):
			suggested=(int(plot[officer][1])+1)%4 if plot[officer][0]==i else int(plot[officer][1])
		plot[officer]=[i,suggested]
	chart_page()


func face_post(direction: int) -> void:
	if direction<0 or direction>3 or not plot.has(officer): return
	plot[officer][1]=direction
	plan_notice=""
	chart_page()


func store_post() -> void:
	if app.page!="forward_plan" or not Book.field(state(),"flight").is_empty(): return
	var previous: Dictionary=app.wallet_before()
	var job:=Book.stage(region,step)
	var crew:=convoy()
	var pref:=orders()
	if show_auto: pref.auto_start=true
	else: pref.erase("auto_start")
	if not Book.plan(app.profile,region,crew,pref,bank): return
	var saved:=Book.page(state(),"stations")
	if plot.is_empty(): saved.erase(job.id)
	else: saved[job.id]=Book.allocation(plot,crew,bank,map_scale.level.posts.size())
	if app.commit_wallet(previous): plan_back.call()
