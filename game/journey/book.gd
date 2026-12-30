extends RefCounted
## The coast survey and the long journey share a wallet but have separate
## positions, crews and rewards. Reading this book never mutates a save.
const Mastery:=preload("res://roster/mastery.gd")
const Operators:=preload("res://battle/trial_operators.gd")
const Odds:=preload("res://gacha/draw.gd")
const DEPLOY:=["char_172_svrash","char_124_kroos","char_278_orchid","char_123_fang","char_285_medic2"]
const TACTICS:=["轻装出发","前置补给","加固中继","布设缓速带","现场救援"]
const EFFECT:=["无需消耗","初始费用 +12","目标生命 +5","敌人移速 −18%","生命 +8 · 费用 +16 · 本次不记勋章"]
const PRICES:=[0,1,1,2,0]
const MERIT:=40
const STEPS:=["前哨","救援","架线","接应","寻迹","险境","终点"]
const ENDINGS:=[
	["最后一班车","接回六地居民","天亮前，最后一名旅客下车，把折好的票递给了司机。票背印着那扇星门的坐标。回程的车道上，路边每隔几里就有一户人家点着灯。","远处传来了六声短响。第六声响起时，每一扇亮着的窗里，都有人朝基地车挥手。"],
	["全天候电台","接通六地电台","信标把第一封信送回了寄出它的那一天。收信人没有拆，只在封皮上写了两个字，收到。值班员把这次通联录进了车上的第一格。","再有人困在桥下时，只要敲六下栏杆，电台就会把他的坐标送上车。"],
	["无人掉队","取回十二地信物","十二件信物在桌上拼成了一张残缺的地图。缺口里放下我们自己的值班证，星门两侧的钟终于在同一秒报时。","从今往后，一个世界的晚班会接到另一个世界的早班。我们到家时，另一辆车已经开向了第一处求救信号。"]
]
static var chapters: Array=[]


static func read() -> Array:
	if chapters.is_empty():
		chapters=JSON.parse_string(FileAccess.get_file_as_string("res://assets/voyage.json"))
	return chapters


static func atlas(n: int) -> Texture2D:
	var slot:=clampi(n,0,11)
	var frame:=AtlasTexture.new()
	frame.atlas=load("res://assets/journey/atlas-west.webp" if slot<6 else "res://assets/journey/atlas-east.webp")
	frame.region=Rect2(slot%2*627+3,floori((slot%6)/2.)*418+3,621,412)
	frame.filter_clip=true
	return frame


static func counter(value: Variant,maximum:=999999) -> int:
	return clampi(int(value),0,maximum) if value is float or value is int else 0


static func ledger(profile: Dictionary) -> Dictionary:
	var raw: Variant=profile.get("voyage",{})
	return raw if raw is Dictionary else {}


static func write(profile: Dictionary) -> Dictionary:
	if not profile.get("voyage") is Dictionary: profile["voyage"]={}
	return profile.voyage


static func field(book: Dictionary,key: String) -> Dictionary:
	return book[key] if book.get(key) is Dictionary else {}


static func page(book: Dictionary,key: String) -> Dictionary:
	if not book.get(key) is Dictionary: book[key]={}
	return book[key]


static func parts(book: Dictionary) -> int:
	return counter(book.get("parts",4))


static func stage(c: int,k: int) -> Dictionary:
	if c<0 or c>=read().size() or k<0 or k>=read()[c].jobs.size(): return {}
	return read()[c].jobs[k]


static func record(book: Dictionary,c: int,k: int) -> Dictionary:
	return field(field(book,"reports"),str(stage(c,k).get("id","")))


static func passed(book: Dictionary,c: int,k: int) -> bool:
	return record(book,c,k).get("cleared")==true


static func medals(book: Dictionary,c: int) -> int:
	var earned:=0
	for k in 7: earned+=int(record(book,c,k).get("medal")==true)
	return earned


static func pages_done(book: Dictionary,c: int) -> int:
	var earned:=0
	for k in 7: earned+=int(passed(book,c,k))
	return earned


static func itinerary(book: Dictionary) -> int:
	for n in read().size():
		if not passed(book,n,6): return n
	return read().size()


static func road(book: Dictionary,c: int) -> int:
	var taken:=counter(field(book,"roads").get(read()[c].id,0),2)
	if taken in [1,2] and passed(book,c,taken): return taken
	return 1 if passed(book,c,1) else (2 if passed(book,c,2) else 0)


static func choose_road(book: Dictionary,c: int,k: int) -> bool:
	if k not in [1,2] or not passed(book,c,k): return false
	page(book,"roads")[read()[c].id]=k
	return true


static func count_routes(book: Dictionary,side: int) -> int:
	var count:=0
	for c in read().size():
		count+=int(passed(book,c,5)) if side==0 else int(road(book,c)==side)
	return count


static func locked(book: Dictionary,c: int,k: int) -> String:
	if stage(c,k).is_empty(): return "未找到行动"
	if c>0 and not passed(book,c-1,6): return "先通过"+read()[c-1].site
	if passed(book,c,k): return ""
	match k:
		1,2:
			if not passed(book,c,0): return "先通过"+stage(c,0).title
			if passed(book,c,3-k) and not passed(book,c,6): return "抵达终点后回访"
		3:
			if road(book,c)==0: return "先救援或架线"
		4:
			if not passed(book,c,6): return "抵达终点后开启"
			if not passed(book,c,1) or not passed(book,c,2): return "完成两条支路"
		5:
			if not passed(book,c,4): return "先通过"+stage(c,4).title
		6:
			if not passed(book,c,3): return "先通过"+stage(c,3).title
	return ""


static func recommended(book: Dictionary,c: int) -> int:
	for k in [0,1,2,3,6,4,5]:
		if not passed(book,c,k) and locked(book,c,k).is_empty(): return k
	return 6


static func unlocks(book: Dictionary,n: int) -> bool:
	if n<0 or n>=ENDINGS.size(): return false
	if field(book,"endings").get(str(n))==true: return true
	if itinerary(book)<read().size(): return false
	if n==2: return count_routes(book,0)>=read().size()
	return count_routes(book,n+1)>=6


static func sign(profile: Dictionary,n: int) -> int:
	var book:=ledger(profile)
	if not unlocks(book,n): return -1
	var seals:=page(book,"endings")
	if seals.get(str(n))==true: return 0
	seals[str(n)]=true
	var stones:=1000 if n==2 else 500
	profile.gacha_credits=int(profile.get("gacha_credits",0))+stones
	return stones


static func valid_card(profile: Dictionary,c: int,op: Dictionary) -> bool:
	return not op.is_empty() and (op.id in read()[c].guests or op.get("founder",false) or op.get("special",false) or Mastery.progress(profile,op).copies>0)


static func permissions(profile: Dictionary,c: int,party: Array,bank: Dictionary) -> bool:
	if party.size()!=DEPLOY.size() or c<0 or c>=read().size(): return false
	var identities:={}
	var guests:=0
	var first:=true
	for id in party:
		if not id is String or not bank.has(id): return false
		var op: Dictionary=bank[id]
		if not valid_card(profile,c,op) or (first and not Operators.can_lead(op)): return false
		first=false
		if identities.has(Mastery.identity(op)): return false
		identities[Mastery.identity(op)]=true
		guests+=int(bool(op.get("special",false)))
	return guests<=1


static func convoy(profile: Dictionary,c: int,bank: Dictionary) -> Array:
	var book:=ledger(profile)
	var planned: Variant=field(book,"presets").get(read()[c].id,book.get("crew",DEPLOY))
	if planned is Array and permissions(profile,c,planned,bank): return planned.duplicate()
	# Keep owned positions when a local escort is no longer available.
	var party: Array=[]
	if planned is Array and planned.size()==DEPLOY.size():
		party=planned.duplicate()
		for i in party.size():
			if bank.has(party[i]) and valid_card(profile,c,bank[party[i]]): continue
			for rescue in DEPLOY:
				if rescue not in party:
					party[i]=rescue
					break
	if permissions(profile,c,party,bank): return party
	return DEPLOY.duplicate()


static func formation(old: Dictionary,crew: Array,bank: Dictionary) -> Dictionary:
	var out:={}
	if old.get("auto_start",false)==true: out.auto_start=true
	for id in crew.slice(1):
		var value: Variant=old.get(id)
		if old.get("first")==id: out.first=id
		if value=="follow" or value==("post" if Operators.is_highland(bank[id]) else "separate"): out[id]=value
	return out


static func plan(profile: Dictionary,c: int,crew: Array,orders: Dictionary,bank: Dictionary) -> bool:
	if not permissions(profile,c,crew,bank): return false
	var book:=write(profile)
	page(book,"presets")[read()[c].id]=crew.duplicate()
	book.crew=crew.duplicate()
	book.orders=formation(orders,crew,bank)
	return true


static func equipped(profile: Dictionary,crew: Array,bank: Dictionary) -> Array:
	var members: Array=[]
	for id in crew:
		var op: Dictionary=bank[id]
		var actor:=Mastery.equipped(profile,op)
		actor.rank=maxi(1,int(actor.rank))
		members.append(actor)
	return members


static func title(c: int,k: int) -> String:
	if k==1: return read()[c].left
	if k==2: return read()[c].right
	return stage(c,k).title


static func transport(book: Dictionary,job: Dictionary,tactic: int) -> bool:
	if tactic<0 or tactic>=TACTICS.size(): return false
	if tactic==4: return counter(field(book,"attempts").get(job.id,0))>0
	return parts(book)>=int(PRICES[tactic])


static func route_effect(direction: int) -> String:
	return ["","安置居民 · 生命 +3","电台接通 · 初始费用 +8"][direction]


static func mission(book: Dictionary,c: int,k: int,tactic: int,crew: Array,orders: Dictionary) -> Dictionary:
	var task:=stage(c,k)
	if task.is_empty() or not transport(book,task,tactic): return {}
	var side:=road(book,c) if k>=3 else 0
	var hp: int=12+(3 if side==1 else 0)+[0,0,5,0,8][tactic]
	var dp: int=12+(8 if side==2 else 0)+[0,12,0,0,16][tactic]
	var order:=task.duplicate(true)
	order["side"]=side
	order["tactic"]=tactic
	order["advance"]=dp
	order["stage"]=c
	order["site"]=read()[c].site
	order["step"]=k
	return {"id":"line/"+task.id,"title":task.title,"floor":int(task.floor),"map_index":int(task.map),
		"board_variant":int(task.layout),"boss":bool(task.boss),"seed":int(task.seed),
		"variant":"urgent" if task.risk else "normal","deploy_limit":5,"leader_id":crew.front(),
		"formations":orders.duplicate(),"integrity":hp,"mission":order}


static func allocation(raw: Dictionary,members: Array,bank: Dictionary,count: int) -> Dictionary:
	var valid:={}
	var taken:={}
	for id in members.slice(1):
		if not bank.has(id) or not Operators.is_highland(bank[id]): continue
		var location: Variant=raw.get(id)
		if not location is Array or location.size()!=2: continue
		if not (location[0] is int or location[0] is float) or not (location[1] is int or location[1] is float): continue
		var seat:=int(location[0])
		var direction:=int(location[1])
		if seat<0 or seat>=count or direction<0 or direction>3 or taken.has(seat): continue
		taken[seat]=true
		valid[id]=[seat,direction]
		if valid.size()>=3: break
	return valid


static func prepare(profile: Dictionary,bank: Dictionary,c: int,k: int,tactic: int) -> Dictionary:
	var book:=ledger(profile)
	if not locked(book,c,k).is_empty() or not field(book,"flight").is_empty(): return {}
	var crew:=convoy(profile,c,bank)
	if not permissions(profile,c,crew,bank): return {}
	var orders:=formation(field(book,"orders"),crew,bank)
	if not transport(book,stage(c,k),tactic): return {}
	book=write(profile)
	book.serial=counter(book.get("serial",0),2147483645)+1
	book.last=c
	var saved:=field(field(book,"stations"),stage(c,k).id)
	var plot:=allocation(saved,crew,bank,64)
	book.flight={"region":c,"job":k,"tactic":tactic,"crew":crew,"orders":orders,"seq":book.serial,"side":road(book,c),"plot":plot}
	return book.flight


static func pending(profile: Dictionary,bank: Dictionary) -> Dictionary:
	var book:=ledger(profile)
	var ticket:=field(book,"flight")
	if ticket.is_empty(): return {}
	var c:=int(ticket.get("region",-1))
	var k:=int(ticket.get("job",-1))
	if not locked(book,c,k).is_empty() or not ticket.get("crew") is Array: return {}
	if not permissions(profile,c,ticket.crew,bank): return {}
	var mission_data:=mission(book,c,k,int(ticket.get("tactic",-1)),ticket.crew,formation(field(ticket,"orders"),ticket.crew,bank))
	if mission_data.is_empty(): return {}
	mission_data["plot"]=allocation(field(ticket,"plot"),ticket.crew,bank,64)
	for id in mission_data.plot: mission_data.formations[id]="post"
	return {"spec":mission_data,"crew":ticket.crew.duplicate(),"seq":int(ticket.seq)}


static func medal_required(job: Dictionary) -> int:
	match job.medal:
		"chain": return 12
		"care": return 6
		"skill": return 4
		"arts": return 12
		"heavy": return 2
		"call": return 1
		"fast": return 2
		"mark": return 2
	return 1


static func requirement(job: Dictionary) -> String:
	return {"spill":"全程零漏敌","fast":"击倒两名快敌","mark":"击倒两名远袭敌","chain":"达成 12 连击",
		"care":"余下至少 6 点生命","skill":"施放 4 次技能","arts":"远程命中 12 次","heavy":"击倒两名重敌","call":"提前迎敌 1 次"}.get(job.medal,"完成行动")


static func progress(job: Dictionary,result: Dictionary) -> int:
	var stats:=field(result,"objective")
	match job.medal:
		"spill": return int(int(result.get("leaks",0))==0)
		"heavy","mark","fast":
			return int(stats.get({"heavy":"heavy","mark":"thrower","fast":"runner"}[job.medal],0))
		"skill":
			var count:=0
			for value in result.get("contributions",{}).values(): count+=int(value.skills)
			return count
		"care": return int(result.get("life",0))
		"chain": return int(result.get("combo",0))
		"call": return int(stats.get("early",0))
		"arts": return int(stats.get("ranged",0))
	return 0


static func settle(profile: Dictionary,bank: Dictionary,seq: int,result: Dictionary) -> Dictionary:
	var book:=ledger(profile)
	var raw:=field(book,"flight")
	if raw.is_empty() or int(raw.get("seq",-1))!=seq: return {}
	var flight:=pending(profile,bank)
	if flight.is_empty() or result.get("map_id")!=flight.spec.id: return {}
	var task: Dictionary=flight.spec.mission
	var c:=int(raw.region)
	var k:=int(raw.job)
	var success: bool=result.get("win")==true
	var old:=record(book,c,k)
	var first: bool=success and old.get("cleared")!=true
	var merit: bool=success and int(raw.tactic)!=4 and progress(task,result)>=medal_required(task)
	var badge: bool=merit and old.get("medal")!=true
	var reward:=int(task.award)*int(first)+int(badge)*MERIT
	var cost:=int(PRICES[int(raw.tactic)]) if success else 0
	var earned:=1 if first else 0
	if first and k==6: earned+=1
	var elapsed: float=snappedf(float(result.get("duration",0.)),.01)
	var summary: Dictionary={"region":c,"job":k,"seq":seq,"win":success,"first":first,"badge":badge,"met":merit,
		"paid":cost,"earned":earned,"stones":reward,"value":progress(task,result),"route":int(task.side),"tactic":int(raw.tactic),
		"reason":result.get("reason",""),"duration":elapsed,"kills":int(result.kills),"leaks":int(result.leaks),"life":int(result.life),
		"crew":flight.crew,"contributions":result.get("contributions",{}).duplicate(true),"combo":int(result.get("combo",0))}
	if success:
		var report:=old.duplicate(true)
		report.cleared=true
		if first:
			report.first_time=elapsed
			report.first_crew=flight.crew.duplicate()
			report.first_stats={"leaks":summary.leaks,"life":summary.life,"kills":summary.kills,"calls":result.get("objective",{}).get("early",0)}
		if merit: report.medal=true
		report.best=minf(float(report.get("best",elapsed)),elapsed)
		report.leaks=mini(int(report.get("leaks",summary.leaks)),int(summary.leaks))
		report.combo=maxi(int(report.get("combo",0)),int(summary.combo))
		report.wins=counter(report.get("wins",0))+1
		page(book,"reports")[task.id]=report
		if k in [1,2] and not field(book,"roads").has(read()[c].id):
			choose_road(book,c,k)
		book.parts=parts(book)-cost+earned
		profile.gacha_credits=int(profile.get("gacha_credits",0))+reward
		if first:
			var rows: Array=flight.crew.filter(func(id):return Mastery.progress(profile,bank[id]).copies>0)
			summary.upgrades=Mastery.credited(profile,result,bank.values(),rows)
	else:
		var attempts:=page(book,"attempts")
		attempts[task.id]=counter(attempts.get(task.id,0))+1
	book.erase("flight")
	book["debrief"]=summary
	return summary
