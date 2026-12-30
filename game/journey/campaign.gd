extends "res://journey/squad.gd"
## Chapter and branch selection. Inspection is free. Only a successful
## engagement records a road, charges supplies or stamps a chapter.
const March=preload("res://journey/encounter.gd")
var spread:=0
var top_back: Callable
var chapter_back: Callable
var unfiled: Dictionary={}
var current_token:=0
var gear_back: Callable


func open(host,back: Callable) -> void:
	attach(host)
	top_back=back
	var book:=state()
	var active:=Book.pending(app.profile,bank)
	if not active.is_empty():
		region=int(active.spec.mission.stage)
		step=int(active.spec.mission.step)
		gear=int(active.spec.mission.tactic)
		spread=region/4
		preview_job()
		return
	var last:=Book.field(book,"debrief")
	if not last.is_empty() and not Book.stage(int(last.get("region",-1)),int(last.get("job",-1))).is_empty():
		region=int(last.region)
		step=int(last.job)
		gear=int(last.get("tactic",0))
		spread=region/4
		report()
		return
	var target:=mini(Book.itinerary(book),Book.read().size()-1)
	spread=target/4
	index()


func prev(delta: int) -> void:
	spread=posmod(spread+delta,3)
	index()


func index() -> void:
	leaf("journey","远征手册",top_back)
	var book:=state()
	var total:=Book.itinerary(book)
	var marks:=0
	var tasks:=0
	for c in Book.read().size():
		marks+=Book.medals(book,c)
		tasks+=Book.pages_done(book,c)
	words("零件  %d"%Book.parts(book),Rect2(437,121,212,64),23,Green,false,true)
	words("地区  %d / 12"%total,Rect2(66,212,190,54),22)
	words("作战  %d / 84"%tasks,Rect2(253,212,199,54),22,Ink,true)
	words("勋章  %d / 84"%marks,Rect2(442,212,209,54),22,Red,false,true)
	for i in 4:
		var c:=i+spread*4
		var area: Dictionary=Book.read()[c]
		var y:=281+i*169
		rule(y)
		var accessible:=c<=total
		photo(c,Rect2(74,y+22,183,123))
		words(area.site,Rect2(288,y+13,320,50),31,Red if c==total else Ink)
		words(area.title,Rect2(289,y+64,359,45),22,Green)
		var status: String="先通过"+Book.read()[c-1].site if not accessible else "作战 %d / 7    勋章 %d"%[Book.pages_done(book,c),Book.medals(book,c)]
		if c==total and accessible: status="行进中    "+status
		words(status,Rect2(289,y+107,356,42),20,Green if c==total else Faint)
		hit("Region%d"%c,area.site+"  "+status,Rect2(60,y+4,598,159),chapter.bind(c),accessible)
	rule(955)
	button("VolumeBack","前页",Rect2(60,974,143,66),prev.bind(-1))
	words(["西行手记","旧道来信","回返航线"][spread],Rect2(205,972,307,68),26,Ink,true)
	button("VolumeNext","后页",Rect2(512,974,142,66),prev.bind(1))
	button("JourneyLog","归档",Rect2(62,1064,193,82),records,0,true,25)
	var here:=mini(11,total)
	var finished:=total==12
	var title: String="接收回信" if finished else "前往"+Book.read()[here].site
	button("CurrentStop",title,Rect2(273,1056,376,98),endings if finished else chapter.bind(here),2,true,29)


func chapter(c: int) -> void:
	if c<0 or c>=Book.read().size() or c>Book.itinerary(state()): return
	region=c
	spread=c/4
	leaf("destination",Book.read()[c].site,index)
	var area: Dictionary=Book.read()[c]
	var book:=state()
	var done:=Book.passed(book,c,6)
	var side:=Book.road(book,c)
	var rec:=Book.recommended(book,c)
	button("ReadComms","通讯",Rect2(507,129,144,61),correspondence)
	photo(c,Rect2(72,228,266,178))
	words(area.title,Rect2(365,227,290,56),26,Green)
	if side:
		words(area.left if side==1 else area.right,Rect2(365,292,290,44),23,Ink)
		words("目标生命 +3" if side==1 else "初始费用 +8",Rect2(365,342,290,47),22,Red)
	else:
		words("救援   目标生命 +3",Rect2(365,296,290,44),22,Ink)
		words("架线   初始费用 +8",Rect2(365,346,290,44),22,Ink)
	var options: Array=[0,1,2,3,6,4,5]
	for place in options.size():
		var k: int=options[place]
		var job:=Book.stage(c,k)
		var y:=440+place*81
		var current:=Book.record(book,c,k)
		var lock:=Book.locked(book,c,k)
		var color:=Faint if not lock.is_empty() else (Red if rec==k and not Book.passed(book,c,k) else Ink)
		if k==4: Plate.rule(app.screen,Vector2(63,y),595,Green,3)
		else: rule(y)
		var name:=Book.title(c,k)
		words(Book.STEPS[k],Rect2(66,y+11,94,58),21,Green if lock.is_empty() else Faint)
		words(name,Rect2(165,y+5,271,69),25,color)
		var status:=lock
		if status.is_empty():
			status="已获勋章" if current.get("medal",false) else ("已通过" if current.get("cleared",false) else "首通 +%d"%int(job.award))
			if k==side and k in [1,2]: status="已采用"
		words(status,Rect2(407,y+11,244,58),21,Red if lock.is_empty() and not current.get("cleared",false) else Faint,false,true)
		hit("Mission%d"%k,name+"  "+status,Rect2(55,y+2,609,77),visit.bind(k),lock.is_empty())
	rule(1012)
	if done:
		var last:=region==11
		button("NextArea","接收回信" if last else "前往"+Book.read()[c+1].site,Rect2(296,1040,356,93),endings if last else chapter.bind(c+1),2,true,26)
		button("AreaOrders","选路线",Rect2(63,1044,207,83),route_sheet)
	else:
		button("MoreRecord","行程记录",Rect2(62,1049,216,82),records)
		button("Approach","前往"+Book.title(c,rec),Rect2(283,1040,373,99),visit.bind(rec),2,true,26)


func destination() -> void:
	chapter(region)


func correspondence() -> void:
	var area: Dictionary=Book.read()[region]
	leaf("correspondence",area.title,destination)
	photo(region,Rect2(82,239,548,284))
	words(area.voice,Rect2(67,558,581,58),28,Red)
	lines(area.intro,Rect2(67,630,581,149),25)
	rule(805)
	if Book.passed(state(),region,6):
		words("离站电文",Rect2(68,822,595,55),25,Green)
		lines(area.outro,Rect2(68,887,580,133),23)
	else:
		var names:=PackedStringArray()
		for id in area.guests: names.append(bank[id].short_name)
		words("本地增援",Rect2(68,823,595,52),25,Green)
		words("、".join(names),Rect2(68,887,580,60),23)
	button("ContinueNotes","回到"+area.site,Rect2(155,1046,410,87),destination,2,true,27)


func records() -> void:
	leaf("travel_log","行程记录",index)
	var book:=state()
	var cleared:=0
	var seconds:=0.
	var leaks:=0
	var merit:=0
	for c in Book.read().size():
		for k in 7:
			var data:=Book.record(book,c,k)
			if data.get("cleared",false):
				cleared+=1
				seconds+=float(data.get("first_time",0.))
				leaks+=int(data.get("first_stats",{}).get("leaks",0))
				merit+=int(data.get("medal",false))
	photo(0,Rect2(80,235,557,267))
	words("已通过  %d / 84    ·    勋章  %d"%[cleared,merit],Rect2(65,538,590,63),29)
	words("首次通过的战斗    %d 分 %02d 秒"%[int(seconds)/60,int(seconds)%60],Rect2(67,611,577,49),22,Green)
	words("初次通过累计漏敌  %d"%leaks,Rect2(67,660,577,49),22,Faint)
	rule(732)
	for i in 3:
		var n:=Book.count_routes(book,(i+1)%3)
		var y:=744+i*77
		words(["居民获救","接通电台","取回信物"][i],Rect2(67,y+5,300,62),24)
		words("%d / %d"%[n,6 if i<2 else 12],Rect2(452,y+4,198,64),24,Red if n>=(6 if i<2 else 12) else Faint,false,true)
	button("ReadEndings","回信簿",Rect2(128,1047,459,96),endings,2,true,28)


func route_sheet() -> void:
	leaf("route_choice","中继调度",destination)
	var area: Dictionary=Book.read()[region]
	photo(region,Rect2(82,242,549,292))
	for side in [1,2]:
		var ready:=Book.passed(state(),region,side)
		var star: bool=Book.road(state(),region)==side
		var y: int=570+int(side-1)*215
		words(area.left if side==1 else area.right,Rect2(69,y+18,485,50),29)
		words(Book.route_effect(side),Rect2(68,y+83,375,66),22,Green)
		button("Road%d"%side,"已采用" if star else ("改选" if ready else "回访"),Rect2(449,y+60,192,82),switch_road.bind(side),1 if star else 0,not star)
		rule(y+188)
	button("RouteDone","返回",Rect2(181,1047,354,96),destination,2,true,27)


func switch_road(side: int) -> void:
	if not Book.passed(state(),region,side):
		visit(side)
		return
	var old: Dictionary=app.wallet_before()
	if not Book.choose_road(state(),region,side): return
	if app.commit_wallet(old): route_sheet()


func endings() -> void:
	leaf("letters","回信簿",index)
	var book:=state()
	var done:=Book.itinerary(book)==12
	photo(11,Rect2(81,240,552,265))
	for i in 3:
		var y:=546+i*169
		var held: bool=Book.field(book,"endings").get(str(i))==true
		var allowed:=Book.unlocks(book,i)
		var textdata: Array=Book.ENDINGS[i]
		words(textdata[0],Rect2(66,y+12,371,60),29,Red if allowed else Ink)
		var need: String=textdata[1]
		if not done: need="抵达星见镇后"+need
		elif not held: need+="   %d/%d"%[Book.count_routes(book,(i+1)%3),6 if i<2 else 12]
		words(need,Rect2(67,y+78,379,52),21,Green)
		button("Letter%d"%i,"再读" if held else ("接听" if allowed else "查路线"),Rect2(457,y+36,190,81),letter.bind(i) if allowed else track.bind(i),2 if allowed and not held else 0,true,23)
		rule(y+155)
	button("LetterDone","返回手册",Rect2(170,1077,379,81),index)


func track(n: int) -> void:
	var book:=state()
	if Book.itinerary(book)<12:
		chapter(Book.itinerary(book))
		return
	for c in 12:
		if n==2 and not Book.passed(book,c,5):
			chapter(c)
			return
		if n<2 and Book.road(book,c)!=n+1:
			region=c
			spread=c/4
			route_sheet()
			return
	index()


func letter(n: int) -> void:
	if app.page!="letters": return
	var before: Dictionary=app.wallet_before()
	var gain:=Book.sign(app.profile,n)
	if gain<0 or (gain>0 and not app.commit_wallet(before)): return
	var body: Array=Book.ENDINGS[n]
	leaf("ending_letter",body[0],endings)
	photo([7,0,11][n],Rect2(80,241,554,288))
	lines(body[2],Rect2(66,581,585,185),25)
	lines(body[3],Rect2(66,786,585,164),25,Green)
	if gain: words("星导石  +%d"%gain,Rect2(67,931,586,60),25,Red)
	button("EndReturn","返回工作台",Rect2(134,1041,449,98),app.home,2,true,27)


func visit(k: int) -> void:
	if not Book.locked(state(),region,k).is_empty(): return
	step=k
	gear=0
	preview_job()


func preview_job() -> void:
	var job:=Book.stage(region,step)
	var book:=state()
	if job.is_empty(): index(); return
	var live:=Book.pending(app.profile,bank)
	var underway:=not live.is_empty()
	if not Book.transport(book,job,gear): gear=0
	var voice: String=job.speaker
	var colony: Dictionary=Book.read()[region]
	leaf("expedition",job.title,app.home if underway else destination)
	words(colony.site,Rect2(434,131,216,55),21,Green,false,true)
	var group: Array=live.crew if underway else convoy()
	var spec:=Book.mission(book,region,step,gear,group,orders())
	preview(job.map,job.layout,Rect2(61,226,232,320))
	var kind: String=Field.Maps.worlds[Field.Maps.WORLDS[job.map]].enemies.boss.name if job.boss else March.PATTERNS[job.form][0]
	words(kind,Rect2(321,220,335,57),29,Red)
	var hint:=March.briefing(job)
	if job.boss: hint="击破首领    ·    限时 %d 秒\n"%Field.BossBattle.LIMIT+hint.substr(0,hint.rfind("\n"))
	lines(hint,Rect2(321,283,331,116),21)
	words("生命  %d      初费  %d"%[spec.integrity,spec.mission.advance],Rect2(320,409,334,56),22,Green)
	words("勋章   "+Book.requirement(job),Rect2(320,465,335,62),22,Ink)
	rule(563)
	words(voice,Rect2(63,575,588,42),23,Red)
	lines(job.words,Rect2(64,629,587,114),23)
	rule(752)
	_lineup(group,767)
	if not underway:
		button("ExpeditionParty","编队",Rect2(509,782,151,73),edit_party.bind(preview_job))
	else: words("已出发",Rect2(509,782,151,72),22,Red,true)
	rule(891)
	var prior:=Book.record(book,region,step)
	var amount:=int(job.award) if not prior.get("cleared",false) else 0
	var resource: String="首通  +%d 星导石"%amount if amount else "已通过  ·  最快 %.1f 秒"%float(prior.get("best",0.))
	if not prior.get("medal",false) and gear!=4: resource+="      勋章  +%d 星导石"%Book.MERIT
	elif prior.get("medal",false): resource+="      已获勋章"
	words(resource,Rect2(64,905,591,47),22,Green)
	var item: String=Book.TACTICS[gear]
	var charge: int=Book.PRICES[gear]
	if charge: item+="  −%d 零件"%charge
	words(item,Rect2(64,962,229,51),22,Ink)
	words(Book.EFFECT[gear],Rect2(272,961,377,51),21,Red if gear==4 else Faint,false,true)
	if underway: button("Regroup","重新编队",Rect2(65,1057,201,82),reconsider)
	else: button("Equip","整备  %d"%Book.parts(book),Rect2(65,1057,202,82),equip)
	button("EnterExpedition","继续作战" if underway else "进入作战",Rect2(282,1044,376,104),start,2,true,32)


func equip() -> void:
	var job:=Book.stage(region,step)
	leaf("expedition_gear","行前整备",preview_job)
	words("零件  %d"%Book.parts(state()),Rect2(436,130,218,58),23,Green,false,true)
	for i in Book.TACTICS.size():
		var y:=235+142*i
		var ready:=Book.transport(state(),job,i)
		var active:=i==gear
		var fee: int=Book.PRICES[i]
		var label: String=Book.TACTICS[i]
		if fee: label+="    ·    %d 零件"%fee
		words(label,Rect2(65,y,398,65),27,Red if active else Ink)
		var desc: String=Book.EFFECT[i] if i!=4 or ready else "本次行动失利后可用"
		words(desc,Rect2(65,y+65,420,52),21,Green)
		button("Gear%d"%i,"已带上" if active else ("带上" if ready else ("未遇险" if i==4 else "不足")),Rect2(489,y+16,163,82),pick_gear.bind(i),1 if active else 0,not active and ready)
		rule(y+129)
	words("胜利时消耗零件，失利时退还。",Rect2(66,965,580,54),22,Faint)
	button("CloseGear","返回行动",Rect2(155,1040,409,91),preview_job,2,true,28)


func pick_gear(n: int) -> void:
	if not Book.transport(state(),Book.stage(region,step),n): return
	gear=n
	preview_job()


func reconsider() -> void:
	if app.page!="expedition" or Book.field(state(),"flight").is_empty(): return
	var saved: Dictionary=app.wallet_before()
	state().erase("flight")
	if app.commit_wallet(saved): preview_job()


func start() -> void:
	if app.page!="expedition": return
	var job:=Book.pending(app.profile,bank)
	if job.is_empty():
		var saved: Dictionary=app.wallet_before()
		var book:=Book.write(app.profile)
		book.erase("flight")
		var ticket:=Book.prepare(app.profile,bank,region,step,gear)
		if ticket.is_empty():
			app.profile=saved
			app.run=app.profile.run
			return
		if not app.commit_wallet(saved): return
		job=Book.pending(app.profile,bank)
	if job.is_empty(): return
	current_token=int(job.seq)
	var members:=Book.equipped(app.profile,job.crew,bank)
	launch(job.spec,members,accept.bind(current_token),app.home)


func accept(result: Dictionary,token: int) -> void:
	if app.page not in ["battle","travel_retry"] or token!=current_token: return
	var previous: Dictionary=app.wallet_before()
	var summary:=Book.settle(app.profile,bank,token,result)
	if summary.is_empty(): return
	if not app.commit_wallet(previous):
		unfiled=result.duplicate(true)
		leaf("travel_retry","行动记录未保存",Callable())
		photo(region,Rect2(79,285,555,310))
		words(Book.title(region,step),Rect2(69,667,585,76),33,Red,true)
		words("击倒  %d     漏敌  %d"%[result.kills,result.leaks],Rect2(69,758,585,70),25,Green,true)
		button("RetryLog","重新保存",Rect2(150,993,420,95),accept.bind(unfiled,token),2,true,28)
		return
	current_token=0
	unfiled={}
	report()


func report() -> void:
	var report_=Book.field(state(),"debrief")
	if report_.is_empty(): index(); return
	var job:=Book.stage(region,step)
	var won: bool=report_.win
	var sentence: String="行动完成" if won else "失去联系"
	if won and int(report_.job)==6: sentence="中继接通"
	leaf("travel_report",sentence,file.bind("base"))
	words(job.title,Rect2(415,133,234,57),23,Green,false,true)
	photo(region,Rect2(79,233,552,222))
	words("击倒 %d    漏敌 %d    生命 %d    %.1f 秒"%[report_.kills,report_.leaks,report_.life,report_.duration],Rect2(66,479,588,61),24)
	rule(550)
	words("星导石  +%d"%report_.stones,Rect2(64,561,330,55),27,Red)
	var balance: String="零件  +%d   −%d"%[report_.earned,report_.paid] if report_.paid else "零件  +%d"%report_.earned
	words(balance,Rect2(369,560,284,55),23,Green,false,true)
	var label: String=Book.requirement(job)
	var rating:=("达成" if report_.met else "未达成") if int(report_.tactic)!=4 else "采用救援"
	if report_.badge: rating="新勋章"
	words(label,Rect2(64,621,385,55),23)
	words(rating,Rect2(441,621,207,55),23,Red if report_.met else Faint,false,true)
	rule(689)
	if won:
		var area: Dictionary=Book.read()[region]
		var note: String=area.outro if step==6 else job.words
		if step in [1,2]:
			note=Book.route_effect(Book.road(state(),region))+"。"
			if Book.passed(state(),region,6): note+="两条支路已接通，可以在中继调度中改选。"
			else: note+="这项支援将持续到本地行动结束。"
		elif step==5: note="信物归档    %d / 12\n"%Book.count_routes(state(),0)+area.outro
		elif step not in [6,5]:
			var next:=Book.stage(region,Book.recommended(state(),region))
			note="来讯    "+next.speaker+"\n"+next.words
		lines(note,Rect2(66,708,586,151),23)
	else:
		words(report_.reason,Rect2(68,711,587,59),27,Red)
		lines("本地救援可用。目标生命 +8，初始费用 +16。救援通关后仍可回访补齐勋章。",Rect2(66,776,585,112),22)
	var upgraded:=PackedStringArray()
	for p in report_.get("upgrades",[]):
		if p is Dictionary and p.has("id") and bank.has(p.id): upgraded.append(bank[p.id].short_name)
	if not upgraded.is_empty(): words("潜能提升   "+"、".join(upgraded),Rect2(65,861,585,52),22,Green)
	button("Contributions","查看战报",Rect2(62,919,229,71),contributions)
	if not won: button("AskRescue","请求救援",Rect2(388,918,260,71),file.bind("rescue"),1)
	else: button("ReplayJob","再战",Rect2(436,919,212,71),file.bind("repeat"))
	rule(1001)
	button("StayRegion","返回本地",Rect2(65,1043,218,80),file.bind("local"))
	var forward: String="前往下站" if step==6 and region<11 else "继续行程"
	if step==6 and region==11: forward="接收回信"
	button("NextJob",forward if won else "调整编队",Rect2(304,1030,354,101),file.bind("next" if won else "party"),2,true,28)


func contributions() -> void:
	var debrief:=Book.field(state(),"debrief")
	if debrief.is_empty(): return
	leaf("travel_stats","干员战报",report)
	words("最高连击  %d"%debrief.combo,Rect2(442,128,211,55),22,Red,false,true)
	var columns: Array=[["干员",67,208],["输出",279,112],["治疗",404,113],["技能",538,113]]
	for col in columns: words(col[0],Rect2(col[1],226,col[2],65),23,Green,true)
	var i:=0
	for id in debrief.crew:
		var card: Dictionary=bank[id]
		var y:=309+136*i
		rule(y)
		wrap_face(card,Rect2(57,y+11,94,99))
		words(card.short_name,Rect2(151,y+11,130,58),23)
		var metrics: Dictionary=debrief.contributions.get(id,{})
		if metrics.is_empty():
			words("未上阵",Rect2(154,y+66,260,44),20,Faint)
		else:
			words("%.1f 秒入场"%metrics.first,Rect2(150,y+65,189,43),20,Faint)
			for p in 3:
				var amount: float=metrics.get(["damage","healing","skills"][p],0)
				words(str(roundi(amount)),Rect2(columns[p+1][1],y+13,111,71),23,Green,true)
		i+=1
	rule(1000)
	button("StatsBack","返回",Rect2(171,1043,375,93),report,2,true,27)


func file(where: String) -> void:
	if app.page!="travel_report" or Book.field(state(),"debrief").is_empty(): return
	var previous: Dictionary=app.wallet_before()
	state().erase("debrief")
	if not app.commit_wallet(previous): return
	match where:
		"base": app.home()
		"local": destination()
		"rescue":
			gear=4
			preview_job()
		"next":
			if step==6:
				if region==11: endings()
				else: chapter(region+1)
			elif step in [0,5] or Book.pages_done(state(),region)==7: destination()
			else: visit(Book.recommended(state(),region))
		"party": edit_party(preview_job)
		"repeat":
			if gear==4 or not Book.transport(state(),Book.stage(region,step),gear): gear=0
			preview_job()
