extends RefCounted

const FLOORS := ["星屑入口", "折光回廊", "断桥庭院", "悬空环廊", "空洞中枢"]
const FieldMaps = preload("res://battle/maps.gd")
const MAPS := [
	["森林中继", "绿洲回廊"], ["船首栈桥", "要塞侧庭"], ["机城转运场", "神社参道"],
	["雪原折径", "深谷断桥"], ["高速环线", "涩谷空洞"]
]
const BOSSES := {3: "管理者 / 三联艾基尔", 5: "统领AI / 始龙之眼"}
const FLOOR_NOTES := [
	"森林和绿洲的地形映入入口。小队在林间架起第一座中继。",
	"航船与兽族要塞在两侧重现。第二处中继同时接到两道回波。",
	"机人旧城区与大和神社先后出现在空洞里，层末守卫随抵达的盘面而变。",
	"冰桥横跨雪原，深谷的断桥两端亮起了紫色裂隙。",
	"高速路与涩谷的街区绕着回返坐标旋转。守住阵列，等最后一次信号校准。"
]
const EVENTS := [
	["第一枚路标", "石阶旁的标记", "循着石阶上的刻痕，分队找到了一座旧中继台。铜制的接点还很完整。"],
	["晶柱的回声", "叠在一起的两次回波", "循着莱特辨出的那一道回声，分队在镜面后找到了备用线圈。"],
	["断桥下的灯", "悬在断口的旧灯", "桥面已折断，桥下的灯架却还连着一段完好的供能回路。"],
	["失准的星盘", "指针停在两道岔路之间", "史黛拉认出了星盘的朝向，用它就能给中继站校准信号。"],
	["旧锚点", "与基地车同频的脉冲", "空洞边缘还留着上一次传输的回波。接入缆线，便能借用锚点的储能。"]
]
const TYPES := {"normal":"普通作战", "urgent":"紧急作战", "event":"不期而遇", "shop":"诡意行商", "rest":"休整", "end":"层末作战"}
const Catalogue := preload("res://assets/prts/catalogue.gd")
const RELICS := Catalogue.ALL
const CLASS_ICONS := {"近卫":0,"术师":1,"重装":2,"医疗":3,"狙击":4,"先锋":5,"辅助":6,"特种":7}

# Recruitment order doubles as the saved formation. The leading slots
# travel to battle. Further recruits remain available at the route desk.
static func carry_limit(run: Dictionary) -> int:
	return 6+mini(2,maxi(0,int(run.get("xp",0)))/8)+_bonus(run,"carry")

static func deploy_limit(run: Dictionary) -> int:
	return 4+int(int(run.get("xp",0))>=12)+_bonus(run,"deploy")

static func field_team(run: Dictionary) -> Array:
	return run.team.slice(0,carry_limit(run))

static func depth_label(floor_number: int) -> String:
	return "−%d 层" % floor_number

static func begin(seed_value: int, starter: String, supply: bool) -> Dictionary:
	var run := {
		"seed":seed_value, "floor":1, "goal":8, "cap":8, "hope":6, "ingots":3, "xp":0,
		"team":[starter], "skill_modules":{}, "promoted":[], "relics":[], "phase":"voucher",
		"selected":"", "visited":[], "offers":[], "return_phase":"map", "leaks":0,"kills":0,"fights":0,"hops":[],
		"voucher_role":"", "shield":0, "result":{}, "drops":[], "version":2,"path_version":3
	}
	if supply:
		add_relic(run, "kettle")
	return run

# A floor is reconstructed solely from its seed and route revision. Saved
# R4 expeditions finish their current floor on the original, immutable chart.
static func chart(run: Dictionary) -> Array[Dictionary]:
	return graph(int(run.seed),int(run.floor),int(run.get("path_version",2)))


static func _mix(items: Array, dice: RandomNumberGenerator) -> void:
	for i in range(items.size()-1,0,-1):
		var j:=dice.randi_range(0,i)
		var temp=items[j]
		items[j]=items[i]
		items[i]=temp


static func graph(seed_value: int, floor: int, revision:=3) -> Array[Dictionary]:
	if revision<3: return _old_chart(seed_value,floor)
	var dice:=RandomNumberGenerator.new()
	dice.seed=hash([seed_value,floor,"forks 3"])
	var layers:=dice.randi_range(4,5) if floor<=2 else dice.randi_range(5,6)
	var result: Array[Dictionary]=[]
	var prior: Array[Dictionary]=[]
	var stalls:=dice.randi_range(2,layers-2)
	# At least one merchant, one high-risk combat and one alternative to
	# fighting. Shop and rest forks may be mutually exclusive.
	var respite:=dice.randi_range(1,layers-2)
	if respite==stalls: respite=1
	for col in layers:
		var tip:=col==0 or col==layers-1
		var width:=1 if tip else (3 if dice.randf()<.26+.075*floor else 2)
		var kinds: Array=["normal" if col==0 else "end"] if tip else []
		if not tip:
			if col==1: kinds.append("urgent")
			if col==stalls: kinds.append("shop")
			if col==respite: kinds.append("rest")
			if col==1 and "rest" not in kinds: kinds.append("event")
			var pool:=["normal","event","urgent","rest"]
			_mix(pool,dice)
			if col!=1 and kinds.size()<width: kinds.append("normal")
			for kind in pool:
				if kinds.size()>=width: break
				if kind not in kinds: kinds.append(kind)
			_mix(kinds,dice)
		var row: Array[Dictionary]=[]
		for i in width:
			var id: String="entry" if col==0 else ("exit" if tip else "fork_%d_%d"%[col,i])
			var item:=node(id,col,i,kinds[i],[],dice,floor,col==0 and floor==1)
			item["width"]=width
			item["layers"]=layers
			item["shift"]=dice.randi_range(-17,17) if not tip else dice.randi_range(-86,86)
			row.append(item)
			result.append(item)
		if not prior.is_empty(): _connect_rows(prior,row,dice)
		prior=row
	return result


static func _connect_rows(prior: Array[Dictionary], row: Array[Dictionary], dice: RandomNumberGenerator) -> void:
	# Adjacent ordered branches can merge or fork. They never cross. Every
	# node has predecessors and every choice still leads to the exit.
	var a:=prior.size()
	var b:=row.size()
	if a==1 or b==1:
		for source in prior:
			for target in row: source.next.append(target.id)
	elif a==b:
		for i in a: prior[i].next.append(row[i].id)
		var first:=dice.randi_range(0,a-2)
		for i in a-1:
			if i!=first and dice.randf()<.4: continue
			var right:=dice.randi_range(0,1)
			prior[i+right].next.append(row[i+1-right].id)
	else:
		for i in a:
			for j in b:
				if absi(i*(b-1)-j*(a-1))<=1: prior[i].next.append(row[j].id)


static func _old_chart(seed_value: int, floor: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	# Keep the original salt and draw order: an in-flight save regenerates its locked map.
	rng.seed = hash([seed_value, floor, "port"])
	var upper: String = "event" if floor == 1 else (["event","rest"])[rng.randi_range(0,1)]
	var supply := "shop" if floor % 2 == 1 else "rest"
	var nodes: Array[Dictionary] = [
		node("entry", 0, 1, "normal", ["top","bottom"], rng, floor, floor == 1),
		node("top", 1, 0, upper, ["supply","center"], rng, floor),
		node("bottom", 1, 2, "urgent", ["center","risk"], rng, floor),
		node("supply", 2, 0, supply, ["exit"], rng, floor),
		node("center", 2, 1, "rest" if floor % 2 else "shop", ["exit"], rng, floor),
		node("risk", 2, 2, "normal", ["exit"], rng, floor),
		node("exit", 3, 1, "end", [], rng, floor)
	]
	if floor >= 3:
		nodes[0].next.append("crossing")
		nodes.append(node("crossing", 1, 1, "normal", ["supply", "risk"], rng, floor))
	return nodes

static func node(id: String, column: int, row: int, kind: String, links: Array, rng: RandomNumberGenerator, floor: int, fixed_first: bool = false) -> Dictionary:
	var index := 0 if fixed_first else rng.randi_range(0,1)
	var map_index := 2 * (floor - 1) + index
	var title: String = MAPS[floor - 1][index]
	match kind:
		"event": title = EVENTS[floor-1][0]
		"rest": title = "中继站休整"
		"shop": title = "诡意行商"
	var encounter_seed := rng.randi()
	# Keep the entrance and finale regional. Forks can open into any biome at this depth.
	if kind=="urgent" or id in ["risk","crossing"] or (kind=="normal" and id.begins_with("fork_")):
		map_index = posmod(hash([encounter_seed,id,"side site"]),FieldMaps.WORLDS.size())
		title = MAPS[map_index/2][map_index%2]
	return {"id":id,"column":column,"row":row,"kind":kind,"next":links,"seed":encounter_seed,
		"board_variant":clampi(floor-1,0,FieldMaps.DEPTHS-1),
		"title":title, "map_index":map_index,"floor":floor,
		"variant":"urgent" if kind == "urgent" else "normal",
		"boss":kind == "end" and BOSSES.has(floor),
		"boss_name":FieldMaps.worlds[FieldMaps.WORLDS[map_index]].enemies.boss.name if kind == "end" and BOSSES.has(floor) else ""}

static func selected(run: Dictionary) -> Dictionary:
	for item in chart(run):
		if item.id == run.selected:
			return item
	return {}

static func reachable(run: Dictionary) -> Array:
	var visited: Array = run.visited
	if visited.is_empty():
		return ["entry"]
	for item in chart(run):
		if item.id == visited.back():
			return item.next
	return []

# A shop preview and the shop itself draw from the same private seed.
# Once entered the item IDs stay in the run. Loading or buying won't shuffle them.
const STOCK_LIMIT := 2
const FUND_LIMIT := 9
const OLD_SHELF := ["voucher","toolbox","joker","coin_toy"]

static func can_offer(run: Dictionary, item: Dictionary) -> bool:
	if not item.get("playable",false) or item.id in run.relics: return false
	var upgrades:=int(item.effect.get("promotion",0))
	if upgrades>0 and run.promoted.size()>=run.team.size(): return false
	if item.effect.has("temporary"):
		var guest: String=run.get("candidates",{}).get(str(item.effect.temporary),"")
		if guest.is_empty() or guest in run.team: return false
	return true


static func _shelf(run: Dictionary, data: Dictionary, change: int, seen: Array) -> Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([int(run.seed),int(run.floor),str(data.get("id","")),change,"merchant 3"])
	var slots:=["voucher"]
	var pool: Array=[]
	for item in RELICS:
		if item.price<=0 or not can_offer(run,item) or item.id in seen: continue
		pool.append(item)
	_mix(pool,rng)
	var families: Array=[]
	# A reduced-price basic curio, a different speciality and a wildcard.
	# The chance of expensive goods grows on later floors.
	for price in [8,12,16 if rng.randf()<.18+.13*int(run.floor) else 8]:
		if pool.is_empty(): break
		var index:=pool.find_custom(func(it):return it.price==price and it.group not in families)
		if index<0: index=pool.find_custom(func(it):return it.price==price)
		var next: Dictionary=pool.pop_at(maxi(0,index))
		slots.append(next.id)
		families.append(next.group)
	return slots


static func stock(run: Dictionary, data: Dictionary={}) -> Array:
	if data.is_empty(): data=selected(run)
	var active: Dictionary=run.get("merchant",{})
	if not active.is_empty() and active.node==data.get("id","") and int(active.floor)==int(run.floor):
		return active.items
	if int(run.get("path_version",2))<3: return OLD_SHELF.duplicate()
	return _shelf(run,data,0,[])


static func _visit_shop(run: Dictionary, data: Dictionary) -> void:
	var ids:=stock(run,data)
	run.merchant={"node":data.id,"floor":int(run.floor),"items":ids,"seen":ids.duplicate(),"changes":0,"invested":0}


static func price(run: Dictionary, id: String, items: Array=[]) -> int:
	if items.is_empty(): items=stock(run)
	if id not in items: return -1
	var capital:=int(run.get("investment",0))
	var amount: int=4 if id=="voucher" else int(relic(id).get("price",0))
	if int(run.get("path_version",2))>=3:
		if items.find(id)==1: amount=mini(amount,5)
		if id=="voucher" and capital>=6: amount-=1
		if id!="voucher" and capital>=9: amount-=1
	if _bonus(run,"half_price")>0: amount=ceili(amount*.5)
	return maxi(1,amount)


static func refresh_cost(run: Dictionary) -> int:
	var changes:=int(run.get("merchant",{}).get("changes",0))
	if changes>=STOCK_LIMIT: return -1
	if run.has("merchant"):
		var seen: Array=run.merchant.seen
		if not RELICS.any(func(item):return item.price>0 and item.id not in seen and can_offer(run,item)): return -1
	return 0 if changes==0 and int(run.get("investment",0))>=3 else (changes+1)*2


static func refresh_shop(run: Dictionary) -> bool:
	if run.phase!="shop" or not run.has("merchant"): return false
	var cost:=refresh_cost(run)
	if cost<0 or run.ingots<cost: return false
	var stall: Dictionary=run.merchant
	var items:=_shelf(run,selected(run),int(stall.changes)+1,stall.seen)
	if items.size()<2: return false
	run.ingots-=cost
	stall.changes+=1
	stall.items=items
	stall.seen.append_array(items.slice(1))
	return true


static func take(run: Dictionary, node_id: String) -> bool:
	if run.phase != "map" or not reachable(run).has(node_id):
		return false
	run.selected = node_id
	var data := selected(run)
	run.phase = "battle" if data.kind in ["normal","urgent","end"] else data.kind
	if run.phase!="battle": run.ingots += _bonus(run,"on_visit")
	if run.phase=="shop": _visit_shop(run,data)
	return true

# Offers are derived from the seed and unused identities. An unowned guest is
# promoted only in this expedition, never added to the account or patrol.
static func prepare_loans(run: Dictionary, roster: Array) -> void:
	var present: Dictionary={}
	for op: Dictionary in roster:
		if op.id in run.team: present[op.get("ownership_id",op.id)]=true
	var candidates: Dictionary={}
	for stars in [5,6]:
		var possible: Array=[]
		for op: Dictionary in roster:
			if op.get("special",false) or int(op.rarity)!=stars or present.has(op.get("ownership_id",op.id)): continue
			possible.append(op.id)
		if possible.is_empty(): continue
		var dice:=RandomNumberGenerator.new()
		dice.seed=hash([int(run.seed),stars,"invite"])
		candidates[str(stars)]=possible[dice.randi_range(0,possible.size()-1)]
	run.candidates=candidates

static func integrity(run: Dictionary) -> String:
	var shield:=int(run.get("shield",0))
	return "%d/%d"%[run.goal,run.cap]+(" +%d"%shield if shield>0 else "")

static func voucher_options(run: Dictionary, operators: Array) -> Array:
	var role := str(run.get("voucher_role", ""))
	return operators.filter(func(op): return (role.is_empty() or role == op.get("class", "") or op.get("class","") == run.get("voucher_extra","-")) and not run.promoted.has(op.id))

static func affordable_options(run: Dictionary, operators: Array) -> Array:
	return voucher_options(run,operators).filter(func(op): return hope_cost(op.rarity,run.team.has(op.id),run)<=run.hope)

static func choose_voucher(run: Dictionary, operators: Array, opening: bool = false) -> void:
	run.phase = "voucher"
	run.voucher_role = ""
	run.erase("voucher_extra")
	if opening:
		return
	var options := voucher_options(run, operators)
	if options.is_empty():
		return
	var affordable := affordable_options(run,operators)
	if not affordable.is_empty(): options = affordable
	var fresh := options.filter(func(op): return not run.team.has(op.id))
	if not fresh.is_empty(): options = fresh
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(run.seed),int(run.floor),run.selected,int(run.fights),run.get("return_phase","")])
	if int(run.fights)%3!=0 or run.return_phase=="shop":
		run.voucher_role = str(options[rng.randi_range(0,options.size()-1)].get("class",""))

		if run.return_phase=="complete" and _bonus(run,"voucher_extra")>0:
			var extra:=affordable.filter(func(op): return op.get("class","")!=run.voucher_role)
			if extra.is_empty():
				extra=operators.filter(func(op): return op.id not in run.promoted and op.get("class","")!=run.voucher_role)
			if not extra.is_empty(): run.voucher_extra=extra[rng.randi_range(0,extra.size()-1)]["class"]

static func hope_cost(rarity: int, promote: bool, run: Dictionary={}) -> int:
	if promote:
		return maxi(0, rarity-3)
	return maxi(0,int({4:2,5:3,6:6}.get(rarity,0))-_bonus(run,"hope_cut")-_bonus(run,"hope_cut_%d"%rarity))

static func _key_grant(run: Dictionary) -> void:
	if int(run.xp)>=36 and not run.get("key_claimed",false) and _bonus(run,"key")>0:
		run["key_claimed"]=true
		run.ingots+=_bonus(run,"key")

static func _victory_effects(run: Dictionary, data: Dictionary) -> void:
	if data.kind=="urgent":
		for stat in ["urgent_hp","urgent_haste"]:
			if _bonus(run,stat)>0: run[stat]=mini(15,int(run.get(stat,0))+1)
	if _bonus(run,"altar")>0:
		var roll:=RandomNumberGenerator.new()
		roll.seed=hash([int(run.seed),int(run.fights),"altar"])
		if roll.randf()<.4: run["altar"]=mini(10,int(run.get("altar",0))+1)
	if _bonus(run,"tribute")>0:
		run.goal=maxi(1,int(run.goal)-2)
		run.ingots+=5
		run.hope+=1
	if _bonus(run,"shield_exchange")>0:
		run.goal=maxi(1,int(run.goal)-1)
		run.shield+=1
	_key_grant(run)

static func field_bonuses(run: Dictionary) -> Dictionary:
	return {"shield":maxi(0,int(run.get("shield",0))),"cap":int(run.cap),
		"altar":clampi(int(run.get("altar",0)),0,10),"urgent_hp":clampi(int(run.get("urgent_hp",0)),0,15),
		"urgent_haste":clampi(int(run.get("urgent_haste",0)),0,15)}

static func stage_result(run: Dictionary, result: Dictionary) -> void:
	if run.phase != "battle":
		return
	run.goal = clampi(int(result.life), 0, int(run.cap))
	run.fights += 1
	run.leaks += int(result.get("leaks", 0))
	run.kills += int(result.get("kills", 0))
	run.result = result.duplicate(true)
	run.shield=clampi(int(result.get("shield",run.get("shield",0))),0,maxi(0,int(run.get("shield",0))))
	var data := selected(run)
	if not result.win:
		if data.get("kind","end")!="end" and _bonus(run,"rescue")>0 and not run.get("rescued",false):
			run["rescued"]=true
			run.result["rescue"]=true
			run.goal=1
			run.drops=[]
			run.phase="reward"
			return
		run.phase = "end"
		return
	var old_xp := int(run.xp)
	# Carry sub-unit gains across battles. The visible wallet stays integral.
	var merit := (3 if data.kind in ["urgent","end"] else 2)*(100+_bonus(run,"xp"))+int(run.get("merit_fraction",0))
	var yield_ := (5 if data.boss else (4 if data.kind=="urgent" else 2))*(100+_bonus(run,"loot"))+int(run.get("ingot_fraction",0))
	run.xp += merit/100
	run.ingots += yield_/100
	run.merit_fraction = merit%100
	run.ingot_fraction = yield_%100
	run.hope += 3*(int(run.xp)/4-old_xp/4)
	run.goal = mini(int(run.cap),run.goal+_bonus(run,"victory_heal"))
	_victory_effects(run,data)
	run["drops"] = drop_choices(run,data)
	run.phase = "reward"

# Roll once at settlement. A resumed reward reads the stored offer.
static func drop_choices(run: Dictionary, data: Dictionary) -> Array:
	var pool := []
	for item in RELICS:
		if not can_offer(run,item): continue
		pool.append(item.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(run.seed),int(run.floor),data.id,"cache"])
	var rate: float = {"normal":.25,"urgent":.75,"end":1.}.get(data.kind,0.)
	if rng.randf()>=rate: return []
	var offer := []
	for i in mini(pool.size(),(1 if data.kind=="normal" else 2)+_bonus(run,"choices")):
		offer.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	return offer

static func payout(run: Dictionary) -> int:
	if run.result.get("win",false) and run.phase=="end": return 300
	return mini(120,20*run.get("hops",[]).filter(func(node): return node.kind in ["normal","urgent","end"]).size())

static func relic(id: String) -> Dictionary:
	var index: int = Catalogue.LOOKUP.get(id,-1)
	return RELICS[index] if index>=0 else {}

static func relic_texture(index: int) -> Texture2D:
	if index<0 or index>=Catalogue.ICONS.size(): return null
	return load("res://assets/prts/%s.png"%Catalogue.ICONS[index])

static func _bonus(run: Dictionary, key: String) -> int:
	var amount := 0
	for id in run.get("relics",[]):
		amount += int(relic(id).get("effect",{}).get(key,0))
	return amount

static func _convert_ids(previous: Variant, excluded := [], playable_only := false) -> Array:
	var updated := []
	if previous is Array:
		for old in previous:
			if not old is String: continue
			var id: String = Catalogue.REPLACEMENTS.get(old,old)
			if id in excluded or id in updated: continue
			var item := relic(id)
			if item.is_empty() or (playable_only and not item.playable): continue
			updated.append(id)
	return updated

# Preserve paid balances, unlocks and pending offers. Never reapply immediate
# grants, consume a voucher, or roll the outcome again when opening old saves.
static func migrate_relics(profile: Dictionary) -> void:
	var active: Dictionary = profile.get("run",{})
	if active.has("relics"):
		active.relics = _convert_ids(active.relics,[],true)
		if active.has("drops"): active.drops = _convert_ids(active.drops,active.relics,true)
	if profile.has("discovered_relics"):
		profile.discovered_relics = _convert_ids(profile.discovered_relics)

static func eligible_for_joker(run: Dictionary, target: String) -> bool:
	return target in run.team and not target in run.promoted and "joker" not in run.relics

static func promotion_limit(run: Dictionary, id: String) -> int:
	var count:=int(relic(id).get("effect",{}).get("promotion",0))
	return mini(count,maxi(0,run.team.size()-run.promoted.size()))

static func valid_selection(run: Dictionary, id: String, picks: Array) -> bool:
	if id in run.relics or picks.size()!=promotion_limit(run,id): return false
	for target in picks:
		if target not in run.team or target in run.promoted or picks.count(target)!=1: return false
	return true

static func add_relic(run: Dictionary, id: String, target: Variant = "") -> bool:
	var entry := relic(id)
	if not can_offer(run,entry): return false
	var effect: Dictionary = entry.effect
	var picks: Array=target if target is Array else ([] if target=="" else [target])
	if effect.has("promotion") and not valid_selection(run,id,picks): return false
	run.relics.append(id)
	run.cap += int(effect.get("goal",0))
	run.goal = mini(int(run.cap),run.goal+int(effect.get("goal",0))+int(effect.get("heal",0)))
	run.hope += int(effect.get("hope",0))
	run.ingots += int(effect.get("ingots",0))
	run.shield=int(run.get("shield",0))+int(effect.get("shield",0))
	if effect.has("convert"):
		run.shield+=maxi(0,int(run.goal)-1)
		run.goal=1
	if effect.has("promotion"):
		run.promoted.append_array(picks)
		run.get_or_add("grants",{})[id]=picks.duplicate()
		if id=="joker": run.joker_target=picks[0]
	if effect.has("temporary"):
		var guest: String=run.candidates[str(effect.temporary)]
		run.team.append(guest)
		run.promoted.append(guest)
		run.get_or_add("guests",{})[id]=guest
	if effect.has("key"): _key_grant(run)
	return true

static func finish_node(run: Dictionary) -> void:
	var node_id := str(run.selected)
	if node_id.is_empty() or run.visited.has(node_id):
		return
	var data := selected(run)
	run.erase("merchant")
	run.visited.append(node_id)
	run.hops.append({"floor":run.floor,"node":node_id,"name":data.title,"kind":data.kind})
	run.selected = ""
	run.phase = "map"
	if node_id != "exit":
		return
	if int(run.floor) == FLOORS.size():
		run.phase = "end"
		run.result["reason"] = "回返空洞已稳定"
		return
	run.floor += 1
	run.path_version = 3
	run.visited = []
