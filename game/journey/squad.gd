extends "res://journey/paper.gd"
## The saved expedition is distinct from the party being recruited in a
## five-floor survey. Temporary local allies are rechecked at departure.
var region:=0
var step:=0
var gear:=0
var slot:=0
var roster_back: Callable
var roster_open:=false


func convoy() -> Array:
	return Book.convoy(app.profile,region,bank)


func orders() -> Dictionary:
	return Book.formation(Book.field(state(),"orders"),convoy(),bank)


func _policy_name(member: Dictionary,setting: Dictionary) -> String:
	var mode: String=setting.get(member.id,"")
	return {"post":"驻台","separate":"独立","follow":"随队"}.get(mode,"自动")


func _lineup(items: Array,y: int) -> void:
	for i in items.size():
		var op: Dictionary=bank[items[i]]
		wrap_face(op,Rect2(62+i*87,y,80,80))
		if i==0: words("领队",Rect2(62,y+77,81,31),17,Red,true)
		else:
			var command:=orders()
			var tag: String="优先" if command.get("first")==op.id else _policy_name(op,command)
			words(tag,Rect2(62+i*87,y+77,81,31),17,Green,true)


func edit_party(back: Callable) -> void:
	roster_back=back
	arrange()


func arrange() -> void:
	leaf("long_party","远征编队",roster_back)
	var group:=convoy()
	var policy:=orders()
	var auto: bool=policy.get("auto_start",false)==true
	button("LongAuto","开局托管" if auto else "开局手动",Rect2(463,126,196,62),change.bind(-1,"start"),1 if auto else 0)
	var name: String=Book.read()[region].site
	words(name,Rect2(63,211,246,53),26,Green)
	var count:=0
	for id in group: count+=int(bank[id].get("special",false))
	words("借调  %d / 1"%count,Rect2(352,211,298,53),23,Faint,false,true)
	for i in group.size():
		var member: Dictionary=bank[group[i]]
		var y:=274+i*148
		rule(y)
		wrap_face(member,Rect2(54,y+20,108,110))
		var local: bool=member.id in Book.read()[region].guests and not member.get("founder",false) and Book.Mastery.progress(app.profile,member).copies==0
		var term: String="借调" if member.get("special",false) else ("增援" if local else str(member["class"]))
		words(member.short_name,Rect2(166,y+9,243,56),26)
		words("%s   %d费"%[term,member.cost],Rect2(411,y+12,146,51),21,Green)
		hit("PartyFile%d"%i,"查看"+member.name,Rect2(57,y+5,445,64),inspect.bind(member.id,arrange))
		button("Change%d"%i,"换人",Rect2(549,y+5,112,66),select_slot.bind(i),0,true,22)
		if i==0:
			words("领队   ·   免费出场",Rect2(166,y+67,400,65),22,Red)
		else:
			var active: bool=policy.get("first")==member.id
			var pref:=_policy_name(member,policy)
			button("LongCommand%d"%i,pref,Rect2(160,y+74,130,63),change.bind(i,"pose"),1 if pref!="自动" else 0,true,22)
			button("Priority%d"%i,"已优先" if active else "优先",Rect2(299,y+74,147,63),change.bind(i,"first"),1 if active else 0,true,22)
			button("MakeLead%d"%i,"设为领队",Rect2(454,y+74,197,63),change.bind(i,"leader"),0,Book.Operators.can_lead(member),22)
	rule(1014)
	button("ResetStance","重置站位",Rect2(62,1054,232,80),change.bind(-1,"reset"))
	button("PartyDone","返回行动",Rect2(324,1044,329,99),roster_back,2,true,28)


func save_plan(group: Array,formation: Dictionary) -> bool:
	if not Book.permissions(app.profile,region,group,bank): return false
	var previous: Dictionary=app.wallet_before()
	if not Book.plan(app.profile,region,group,formation,bank): return false
	return app.commit_wallet(previous)


func change(i: int,code: String) -> void:
	if app.page!="long_party": return
	var group:=convoy()
	var pref:=orders()
	if code=="start":
		if pref.has("auto_start"): pref.erase("auto_start")
		else: pref.auto_start=true
	elif code=="reset": pref={"auto_start":true} if pref.get("auto_start",false) else {}
	elif i<1 or i>=group.size(): return
	else:
		var id: String=group[i]
		match code:
			"first":
				if pref.get("first")==id: pref.erase("first")
				else: pref.first=id
			"pose":
				match pref.get(id,""):
					"": pref[id]="post" if Book.Operators.is_highland(bank[id]) else "separate"
					"post","separate": pref[id]="follow"
					_: pref.erase(id)
			"leader":
				if not Book.Operators.can_lead(bank[id]): return
				group.push_front(group.pop_at(i))
			_: return
	save_plan(group,pref)
	arrange()


func select_slot(i: int) -> void:
	slot=i
	search.reset()
	search.scope=""
	select()


func inspect(id: String,back: Callable) -> void:
	app.gallery(back,id,{"all":true,"direct":true})


func select() -> void:
	leaf("long_select","更换领队" if slot==0 else "更换队员",arrange)
	var group:=convoy()
	var current: Dictionary=bank[group[slot]]
	wrap_face(current,Rect2(60,207,94,95))
	words(current.name,Rect2(161,209,474,49),27)
	var support:=PackedStringArray()
	for id in Book.read()[region].guests: support.append(bank[id].short_name)
	words("本地增援    "+"、".join(support),Rect2(161,261,490,46),21,Green)
	var picks: Array=[]
	for row: Dictionary in bank.values():
		if row.id in group or not Book.valid_card(app.profile,region,row): continue
		var check:=group.duplicate()
		check[slot]=row.id
		if Book.permissions(app.profile,region,check,bank): picks.append(row)
	picks.sort_custom(func(a,b):return a.id in Book.read()[region].guests and not b.id in Book.read()[region].guests)
	var source:=str(region)+"/"+str(slot)
	var host:=search.show(app,"dispatch_"+source,picks,Rect2(61,320,603,818),select,Callable(),"",true,true)
	for row: Dictionary in search.visible:
		var kind: String="本地增援" if row.id in Book.read()[region].guests else ("借调" if row.get("special",false) else row.branch)
		var panel: Panel=app.operator_row(row,host,kind)
		hit("Open_"+row.id,"干员档案  "+row.name,Rect2(0,0,330,76),inspect.bind(row.id,select),true,panel)
		words("%d费"%row.cost,Rect2(290,0,103,76),21,Green,true,false,panel)
		button("Add_"+row.id,"换入",Rect2(431,3,145,70),replace.bind(row.id,slot),1,true,22,panel)


func replace(id: String,i: int) -> void:
	if app.page!="long_select" or i!=slot: return
	var group:=convoy()
	if id not in bank or id in group: return
	group[slot]=id
	if save_plan(group,orders()):
		search.reset()
		arrange()
