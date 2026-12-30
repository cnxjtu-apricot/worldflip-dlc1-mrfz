extends RefCounted
## Hostile convoys in the long campaign. Each formation changes where the
## escort enters, whether the leader advances first and who covers a breach.
const PATTERNS:={
	"arrival":["陆续接敌",12.3,"步兵先到，末队从另一侧入场"],
	"rush":["急行军",10.1,"快敌开道，援军紧随"],
	"brace":["盾墙",14.6,"重敌先发，步兵从同侧压进"],
	"split":["分进合击",13.7,"左右交错，末波两面同时到达"],
	"rain":["隔岸远袭",13.4,"远袭敌压阵，两翼有步兵掩护"],
	"chase":["尾随追兵",11.4,"快敌尾随主队，后路有第二批"],
	"fan":["散兵线",12.8,"各入口轮换，留意兵群散开方向"],
	"siege":["围攻",14.2,"重敌与远袭敌分守两侧"],
	"stand":["决战",12.9,"主力交替出场，末队有强敌增援"]
}
const TAGS:={"runner":"快敌","heavy":"重敌","thrower":"远袭敌","crawler":"步兵"}
const CYCLE:=["runner","thrower","heavy"]
var live:=false
var task: Dictionary={}
var stats: Dictionary={}
var last_early:=-1
const Objectives=preload("res://journey/book.gd")
var surge:=0.
var wave_count:=3


func begin(spec: Dictionary,level: Dictionary,base: Array[Dictionary]) -> Array[Dictionary]:
	live=spec.get("mission") is Dictionary
	task=spec.mission if live else {}
	stats={"early":0,"runner":0,"heavy":0,"thrower":0,"ranged":0,"squad":0,"gained":0}
	last_early=-1
	surge=0.
	wave_count=3
	if not live: return base
	wave_count=int(task.waves)
	return schedule(task,level)


static func schedule(job: Dictionary,level: Dictionary) -> Array[Dictionary]:
	var form: String=job.form
	var mouths: int=level.gates.size()
	var out: Array[Dictionary]=[]
	var moment:=.65
	var wave_count_: int=int(job.waves)
	var depth:=int(job.floor)
	var step:=int(job.beat)
	var priority: String={"fast":"runner","heavy":"heavy","mark":"thrower"}.get(job.medal,job.rival)
	var harder: bool=job.risk
	for w in wave_count_:
		var last:=w==wave_count_-1
		var mouth: int=(int(job.gate)+w+floori(w/2.)*step)%mouths
		var units:=1 if w==0 or depth==1 else 2
		var advance: bool=(w+step)%2==0
		var main: String=CYCLE[(w+step)%3]
		match form:
			"arrival": units=1 if not last else 2
			"rush": main="runner"; advance=true
			"brace": main="heavy"; advance=true
			"split": units=2
			"rain": main="thrower"; advance=false
			"chase": main="runner"; advance=false
			"fan": units=mini(3,mouths)
			"siege": main="heavy"; units=2; advance=true
			"stand": units=2 if not job.boss else 1
		if w in [0,1]: main=priority
		if last: main=job.rival
		# At the interchange, one group merges late with the pursuers.
		# The market opens in a running column, then stalls behind two guards.
		var interchange: bool=job.id=="road-3" and w%2==1
		var market: bool=job.id=="sunrise-0" and w>1 and w%2==0
		if interchange: main="thrower"
		if market: main="heavy"; advance=false
		if w>1 and mouths>2 and not job.boss and form in ["split","fan","stand"] and depth>=3: units=mini(mouths,3)
		if job.boss: units=1 if w<3 else 2
		for i in units:
			var gate: int=(mouth+i+int(form=="fan" and i==1 and mouths>=4))%mouths
			if form=="brace" and i>0: gate=mouth
			if form=="fan": gate=(mouth+(2 if i==1 and mouths>=4 else (1 if i==2 and mouths>=4 else i)))%mouths
			var officer: String=main if i==0 else CYCLE[(w+i+step)%3]
			if form=="siege" and i>0: officer="thrower"
			var lag:=i*1.4
			if form=="split": lag=i*(.14 if last else 1.95)
			if form=="chase" or form=="brace": lag=i*3.6
			if form=="fan": lag=i*2.13
			if interchange: lag=i*3.4
			var guards:=2+int((w+step+i)%3==0)+int(depth>=4 and i==0)
			if form=="rush": guards=2
			if form=="arrival": guards=2+w%2
			if job.boss: guards=2
			var gap:=.63 if form=="rush" else (.96 if form=="brace" else .79)
			var officer_index:=0 if advance else guards
			for n in guards+1:
				var troop:=n!=officer_index
				out.append({"time":moment+lag+gap*n,"wave":w+1,"gate":gate,"floor":depth,
					"kind":"crawler" if troop else officer,"pack":troop,"enhance":harder and not troop and i==0,"head":not troop and i==0})
		if harder or (last and not job.boss and form in ["chase","stand","siege"]):
			out.append({"time":moment+6.92,"wave":w+1,"gate":(mouth+mouths-1)%mouths,"floor":depth,"kind":("runner" if harder else priority),"pack":false,"enhance":false})
		moment+=(10.5 if job.boss else float(PATTERNS[form][1]))+((w+step)%3-1)*.55
	out.sort_custom(func(a,b):return a.time<b.time)
	return out


func amend(foe: Dictionary,entry: Dictionary,b) -> void:
	if not live: return
	foe["convoy"]=int(entry.wave)
	if task.tactic==3:
		foe.speed*=.82
		foe.warn_at+=1.2
	if task.tactic==4: foe.attack*=.78
	if entry.get("head",false):
		match task.form:
			"rush","chase":
				foe.warn_at=maxf(b.clock+3.6,foe.warn_at-1.15)
				foe.speed*=1.08
			"brace","siege":
				foe.armor+=2.
				foe.speed*=.9
			"rain": foe.cool=.22
			"stand": foe.attack*=1.08


func hit(b,foe: Dictionary,source: Dictionary) -> void:
	if not live: return
	if source.has("_serial"):
		var kind: String="ranged" if b._uses_highland(source) else "squad"
		stats[kind]+=1
	if foe.hp<=0. and foe.kind in CYCLE: stats[foe.kind]+=1


func ready(b) -> bool:
	if not live or b.ended or b.paused or b.drawer_open or b._skill_previewing() or b.skill_show.busy() or b.skill_show.hold_left>0.: return false
	if b.queue_cursor<1 or b.queue_cursor>=b.waves.size(): return false
	var next: Dictionary=b.waves[b.queue_cursor]
	return next.wave!=last_early and b.waves[b.queue_cursor-1].wave<next.wave and next.time-b.clock>1.3


func call_wave(b) -> bool:
	if not ready(b): return false
	var next: Dictionary=b.waves[b.queue_cursor]
	last_early=int(next.wave)
	var credit:=bonus(b)
	var shift: float=next.time-b.clock-.23
	for i in range(b.queue_cursor,b.waves.size()): b.waves[i].time-=shift
	var before: int=b._budget()
	b.gain_cost(credit)
	stats.early+=1
	stats.gained+=b._budget()-before
	surge=b.clock+1.25
	return true


func caption(b) -> String:
	var report: Dictionary={"leaks":b.spilled,"combo":b.best_combo,"contributions":b.contributions,"objective":stats,"life":b.life}
	if task.tactic==4: return "现场救援    ·    本次不记勋章"
	var goal:=Objectives.medal_required(task)
	var have:=Objectives.progress(task,report)
	var hint:=Objectives.requirement(task)
	if task.medal=="spill": return "勋章    "+hint+("   ·   保持中" if have>0 else "   ·   已漏敌")
	return "勋章    %s    %d / %d"%[hint,mini(have,goal),goal]


func bonus(b) -> int:
	var until: float=b.waves[b.queue_cursor].time-b.clock
	return mini(clampi(ceili(until*.58),1,7),maxi(0,int(b.MaxDP)-b._budget()))


func label(b) -> String:
	var until: float=b.waves[b.queue_cursor].time-b.clock
	var credit:=bonus(b)
	return "迎敌 +%d费   %d秒"%[credit,ceili(until)] if credit>0 else "提前迎敌    %d秒"%ceili(until)


static func groups(plan: Array[Dictionary],wave: int) -> Dictionary:
	var gates: Array=[]
	var kinds: Dictionary={}
	var count:=0
	var first: String=""
	var at:=0.
	for row in plan:
		if int(row.wave)!=wave: continue
		if first.is_empty():
			first=row.kind
			at=float(row.time)
		if row.gate not in gates: gates.append(row.gate)
		kinds[row.kind]=kinds.get(row.kind,0)+1
		count+=1
	var leaders:=PackedStringArray()
	for k in kinds:
		if k!="crawler": leaders.append(TAGS[k]+str(kinds[k]))
	return {"posts":gates,"n":count,"kinds":kinds,"text":"、".join(leaders),"first":TAGS.get(first,""),"time":at}


static func briefing(task_: Dictionary) -> String:
	var level:=preload("res://battle/maps.gd").layout(int(task_.map),int(task_.layout))
	var plan:=schedule(task_,level)
	var first:=groups(plan,1)
	var last:=groups(plan,int(task_.waves))
	return "%s先到   ·   %d 波\n首波  %s\n末波  %s"%[first.first,task_.waves,first.text,last.text]
