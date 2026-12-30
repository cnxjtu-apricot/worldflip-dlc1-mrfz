extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		48: _char_133_mm(key)
		49: _char_302_glaze(key)
		50: _char_385_finlpp(key)
		51: _char_337_utage(key)
		52: _char_159_peacok(key)
		53: _char_301_cutter(key)
		54: _char_258_podego(key)
		55: _char_328_cammou(key)
		56: _char_272_strong(key)
		57: _char_366_acdrop(key)
		58: _char_271_spikes(key)
		59: _char_381_bubble(key)
		60: _char_347_jaksel(key)
		61: _char_440_pinecn(key)
		62: _char_452_bstalk(key)
		63: _char_469_indigo(key)


# 梅
func _char_133_mm(key: String) -> void:
	match key:
		"body":
			# 麻痹弹仓
			if rank>=2:
				tier = 2
				clause = 48200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("shock")
					fired(true)
		"hit":
			# 麻痹弹仓
			if rank>=2:
				tier = 2
				clause = 48201
				if same and (not skill and use("shock")):
					if evidence: old_state = state_digest()
					halt(f,.7)
					fired()
			# 电击转移
			if rank>=4:
				tier = 4
				clause = 48400
				if same and (skill and last_enemy==nfoe() and condition(f,"halt") and round_once()):
					if evidence: old_state = state_digest()
					halt(close_to(f),.4)
					fired()
		"status":
			# 调查线索
			if rank>=3:
				tier = 3
				clause = 48300
				if same and (condition(f,"stun")):
					if evidence: old_state = state_digest()
					mark(f,"stun",2.)
					fired()
		"touch":
			# 调查线索
			if rank>=3:
				tier = 3
				clause = 48301
				if teammate() and (eat(f,"stun")):
					if evidence: old_state = state_digest()
					refund()
					fired()


# 安比尔
func _char_302_glaze(key: String) -> void:
	match key:
		"hit":
			# 阻挡弹
			if rank>=2:
				tier = 2
				clause = 49200
				if same and (not skill and use("dart")):
					if evidence: old_state = state_digest()
					status(f,"bind",.8)
					fired()
			# 雷达标记
			if rank>=3:
				tier = 3
				clause = 49300
				if same and (not view(f)):
					if evidence: old_state = state_digest()
					status(f,"reveal",2.)
					mark(f,"out")
					fired()
		"volley":
			# 阻挡弹
			if rank>=2:
				tier = 2
				clause = 49201
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("dart")
					fired()
		"tick":
			# 定点接应
			if rank>=4:
				tier = 4
				clause = 49400
				if same and (skill and not foes("@out base").is_empty()):
					if evidence: old_state = state_digest()
					watch_stuns()
					fired()


# 清流
func _char_385_finlpp(key: String) -> void:
	match key:
		"heal":
			# 水波交接
			if rank>=2:
				tier = 2
				clause = 50200
				if same and (raw>0. and every(3)):
					if evidence: old_state = state_digest()
					heal(patient(1.,u,u),40)
					fired()
			# 抗性急诊
			if rank>=3:
				tier = 3
				clause = 50300
				if same and ((condition(u,"stun") or condition(u,"freeze")) and not marked(u,"resist")):
					if evidence: old_state = state_digest()
					shorten(u,"stun")
					shorten(u,"freeze")
					mark(u,"resist",maxf(time_left(u,"stun"),time_left(u,"freeze")))
					fired()
			# 溢流
			if rank>=4:
				tier = 4
				clause = 50400
				if same and (skill and spill()>0.):
					if evidence: old_state = state_digest()
					handoff(u,patient(999.,{},u,"range"))
					fired()


# 宴
func _char_337_utage(key: String) -> void:
	match key:
		"tick":
			# 分神
			if rank>=2:
				tier = 2
				clause = 51200
				if same and (not has("stayed") and over(1.,held() and now-last_strike>=1.)):
					if evidence: old_state = state_digest()
					self_life(6)
					flag("stayed")
					fired()
			# 分神
			if rank>=2:
				tier = 2
				clause = 51201
				if same and (not held()):
					if evidence: old_state = state_digest()
					use("stayed")
					fired(true)
		"touch":
			# 低血缠斗
			if rank>=3:
				tier = 3
				clause = 51300
				if same and (hp()<.5 and eat(f,"fast") and delay(2.,f)):
					if evidence: old_state = state_digest()
					ar(f,40)
					self_life(2)
					fired()
			# 低血缠斗
			if rank>=3:
				tier = 3
				clause = 51301
				if same and (hp()<.5):
					if evidence: old_state = state_digest()
					mark(f,"fast",.6)
					fired(true)
		"hit":
			# 破门引敌
			if rank>=4:
				tier = 4
				clause = 51400
				if same and (arts and once()):
					if evidence: old_state = state_digest()
					taunts()
					fired()


# 断罪者
func _char_159_peacok(key: String) -> void:
	match key:
		"body":
			# 断罪一击
			if rank>=2:
				tier = 2
				clause = 52200
				if (linked(a) and ball() and inc("punch",3)==3):
					if evidence: old_state = state_digest()
					flag("heavy")
					fired()
		"deal":
			# 断罪一击
			if rank>=2:
				tier = 2
				clause = 52201
				if same and (contact and use("heavy")):
					if evidence: old_state = state_digest()
					alter(400 if roll(5.) else 130)
					put("punch",0)
					fired()
		"tick":
			# 落地仲裁
			if rank>=3:
				tier = 3
				clause = 52300
				if same and (can_act() and now>=m.since+1. and once()):
					if evidence: old_state = state_digest()
					unique(target(""),"ticket",2.)
					fired()
			# 再审
			if rank>=4:
				tier = 4
				clause = 52401
				if same and (local.has("traps")):
					if evidence: old_state = state_digest()
					trap_tick()
					fired(true)
		"touch":
			# 落地仲裁
			if rank>=3:
				tier = 3
				clause = 52301
				if not same and (eat(f,"ticket") and inc("punch",3)==3):
					if evidence: old_state = state_digest()
					flag("heavy")
					fired()
		"switch":
			# 再审
			if rank>=4:
				tier = 4
				clause = 52400
				if same and (tag=="backfire"):
					if evidence: old_state = state_digest()
					snare_field(origin,1.,1.,"silence",1.,1.,1,false)
					fired()


# 刻刀
func _char_301_cutter(key: String) -> void:
	match key:
		"body":
			# 红移留刃
			if rank>=2:
				tier = 2
				clause = 53200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("knife")
					fired(true)
		"volley":
			# 红移留刃
			if rank>=2:
				tier = 2
				clause = 53201
				if same and (not skill and use("knife")):
					if evidence: old_state = state_digest()
					strike_again("ph",40,"")
					strike_again("ph",40,"")
					fired()
		"shot":
			# 双刃回能
			if rank>=3:
				tier = 3
				clause = 53300
				if same:
					if evidence: old_state = state_digest()
					forget("knife_sp")
					fired(true)
		"sp":
			# 双刃回能
			if rank>=3:
				tier = 3
				clause = 53301
				if same:
					if evidence: old_state = state_digest()
					flag("skip",.01)
					fired(true)
		"hit":
			# 双刃回能
			if rank>=3:
				tier = 3
				clause = 53302
				if same and (last_enemy==nfoe() and has_target(f) and not has("skip") and round_once() and roll(20)):
					if evidence: old_state = state_digest()
					trickle()
					fired()
			# 防空交班
			if rank>=4:
				tier = 4
				clause = 53400
				if same and (skill and condition(f,"flying") and has_target(partner("狙击"))):
					if evidence: old_state = state_digest()
					early(partner("狙击"),.3)
					unique(f,"prey",2.)
					unique(partner("狙击"),"sniper",2.)
					fired()
		"aim":
			# 防空交班
			if rank>=4:
				tier = 4
				clause = 53401
				if teammate() and (marked(a,"sniper") and has_target(choose_mark("prey"))):
					if evidence: old_state = state_digest()
					aim_mark("prey",true)
					fired()


# 波登可
func _char_258_podego(key: String) -> void:
	match key:
		"volley":
			# 花香药剂
			if rank>=2:
				tier = 2
				clause = 54200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("dose")
					fired()
		"shot":
			# 花香药剂
			if rank>=2:
				tier = 2
				clause = 54201
				if same and (not skill and has("dose") and has_target(injured_other()) and hp(injured_other())<.5 and use("dose")):
					if evidence: old_state = state_digest()
					heal(injured_other(),90)
					set_x("skip")
					fired()
		"finish":
			# 花圃
			if rank>=3:
				tier = 3
				clause = 54300
				if same and (has_target(ally("other 辅助","near",1.,site()))):
					if evidence: old_state = state_digest()
					zone_repeat()
					fired()
		"timer":
			# 花圃
			if rank>=3:
				tier = 3
				clause = 54301
				if same and (tag=="spores"):
					if evidence: old_state = state_digest()
					remedy()
					fired()
		"status":
			# 跟踪孢子
			if rank>=4:
				tier = 4
				clause = 54400
				if same and (skill and condition(f,"silence")):
					if evidence: old_state = state_digest()
					mark(f,"spore",1.5)
					fired(true)
		"touch":
			# 跟踪孢子
			if rank>=4:
				tier = 4
				clause = 54401
				if not same and (not near(f,1.,site()) and eat(f,"spore") and single(f)):
					if evidence: old_state = state_digest()
					splash(.5,40,"ar")
					fired()


# 卡达
func _char_328_cammou(key: String) -> void:
	match key:
		"hit":
			# 协调起手
			if rank>=2:
				tier = 2
				clause = 55200
				if same and (cycle_target("chain",3)):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"tick":
			# 备用火控
			if rank>=3:
				tier = 3
				clause = 55300
				if same and (not has("bank") and over(2.,can_act() and foes().is_empty())):
					if evidence: old_state = state_digest()
					flag("bank")
					fired()
		"shot":
			# 备用火控
			if rank>=3:
				tier = 3
				clause = 55301
				if same and (use("bank")):
					if evidence: old_state = state_digest()
					ar(f,50)
					fired()
		"kill":
			# 回收再投
			if rank>=4:
				tier = 4
				clause = 55400
				if (skill and nfoe() in m.get("tracks",[]) and has_target(target("base")) and single()):
					if evidence: old_state = state_digest()
					retarget_track()
					fired()


# 孑
func _char_272_strong(key: String) -> void:
	match key:
		"touch":
			# 断螯收刀
			if rank>=2:
				tier = 2
				clause = 56200
				if same and (use("ready")):
					if evidence: old_state = state_digest()
					status(f,"silence",1.)
					fired()
			# 断螯收刀
			if rank>=2:
				tier = 2
				clause = 56201
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("ready")
					fired()
		"kill":
			# 解剖记录
			if rank>=3:
				tier = 3
				clause = 56300
				if same and (infected(f) and once()):
					if evidence: old_state = state_digest()
					flag("dish")
					fired()
		"tick":
			# 解剖记录
			if rank>=3:
				tier = 3
				clause = 56301
				if same and (has("dish") and has_target(patient(1.,m,m,"team")) and use("dish")):
					if evidence: old_state = state_digest()
					heal(patient(1.,m,m,"team"),60)
					fired()
		"heal":
			# 分盘
			if rank>=4:
				tier = 4
				clause = 56400
				if same and (skill and spill()>0.):
					if evidence: old_state = state_digest()
					handoff(u,patient(1.,u,u))
					fired()


# 酸糖
func _char_366_acdrop(key: String) -> void:
	match key:
		"shot":
			# 花式换靶
			if rank>=2:
				tier = 2
				clause = 57200
				if same and (has_target(prior("twice")) and not marked(f,"twice") and seen(prior("twice"))):
					if evidence: old_state = state_digest()
					ph(prior("twice"),50)
					eat(prior("twice"),"twice")
					fired()
			# 交叉枪线
			if rank>=4:
				tier = 4
				clause = 57400
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("retarget")
					fired()
		"volley":
			# 花式换靶
			if rank>=2:
				tier = 2
				clause = 57201
				if same and (count_hits()>0 and cycle_target("rapid",2)):
					if evidence: old_state = state_digest()
					unique(f,"twice")
					fired()
		"tick":
			# 滑步无碍
			if rank>=3:
				tier = 3
				clause = 57300
				if same:
					if evidence: old_state = state_digest()
					infantry()
					fired(true)
		"deal":
			# 滑步无碍
			if rank>=3:
				tier = 3
				clause = 57301
				if same and (not front_line(f) and eat(f,"front")):
					if evidence: old_state = state_digest()
					set_x("floor",30.)
					fired()


# 芳汀
func _char_271_spikes(key: String) -> void:
	match key:
		"hit":
			# 拆解记号
			if rank>=2:
				tier = 2
				clause = 58200
				if same and (condition(f,"flying")):
					if evidence: old_state = state_digest()
					next_sniper(f)
					fired()
			# 拆解记号
			if rank>=2:
				tier = 2
				clause = 58201
				if teammate() and (role(a,"狙击") and eat(f,"drone")):
					if evidence: old_state = state_digest()
					pay_sp(a)
					fired()
		"touch":
			# 小玩笑
			if rank>=3:
				tier = 3
				clause = 58300
				if same and (not skill and use("next")):
					if evidence: old_state = state_digest()
					ar(f,60)
					fired()
		"body":
			# 小玩笑
			if rank>=3:
				tier = 3
				clause = 58301
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("next")
					fired()
		"kill":
			# 恶作剧接棒
			if rank>=4:
				tier = 4
				clause = 58400
				if same and (skill and not main_target() and condition(f,"flying") and has_target(close_to(f,2.,"flying")) and round_once()):
					if evidence: old_state = state_digest()
					next_sniper(close_to(f,2.,"flying"))
					fired()


# 泡泡
func _char_381_bubble(key: String) -> void:
	match key:
		"hurt":
			# 尖刺痕
			if rank>=2:
				tier = 2
				clause = 59200
				if same and (has_target(f) and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"thorn",3.)
					fired()
			# 护壳接击
			if rank>=3:
				tier = 3
				clause = 59300
				if same and (has("close")):
					if evidence: old_state = state_digest()
					guard_one(m,40,3.)
					fired()
			# 护壳接击
			if rank>=3:
				tier = 3
				clause = 59301
				if same:
					if evidence: old_state = state_digest()
					flag("close",1.)
					fired(true)
		"touch":
			# 尖刺痕
			if rank>=2:
				tier = 2
				clause = 59201
				if not same and (eat(f,"thorn")):
					if evidence: old_state = state_digest()
					status(f,"weaken",5.,5.)
					fired()
		"finish":
			# 余刺
			if rank>=4:
				tier = 4
				clause = 59400
				if same and (not around(m,1.2,"@thorn").is_empty()):
					if evidence: old_state = state_digest()
					retaliate(around(m,1.2,"@thorn"))
					fired()


# 杰克
func _char_347_jaksel(key: String) -> void:
	match key:
		"body":
			# 预备拳
			if rank>=2:
				tier = 2
				clause = 60200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("punch")
					fired()
		"touch":
			# 预备拳
			if rank>=2:
				tier = 2
				clause = 60201
				if same and (use("punch")):
					if evidence: old_state = state_digest()
					ph(f,50)
					mark(f,"brand",2.)
					fired()
		"dodge":
			# 躲闪步
			if rank>=3:
				tier = 3
				clause = 60300
				if same and (not arts and has_target(ally("other","near",.8))):
					if evidence: old_state = state_digest()
					buff(ally("other","near",.8),"dodge",20,2.,1)
					fired()
		"hit":
			# 反手击
			if rank>=4:
				tier = 4
				clause = 60400
				if same and (skill and not f.get("locked",{}).is_empty() and eat(f,"brand")):
					if evidence: old_state = state_digest()
					interrupt(f)
					fired()


# 松果
func _char_440_pinecn(key: String) -> void:
	match key:
		"body":
			# 长钉预装
			if rank>=2:
				tier = 2
				clause = 61200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("nail")
					fired()
		"deal":
			# 长钉预装
			if rank>=2:
				tier = 2
				clause = 61201
				if same and (normal() and main_target() and use("nail")):
					if evidence: old_state = state_digest()
					set_x("pen",20.)
					fired()
		"gadget":
			# 电源接力
			if rank>=3:
				tier = 3
				clause = 61300
				if (linked(a) and tag=="bumper" and arrivals==1 and now-m.since<=6. and battle()):
					if evidence: old_state = state_digest()
					trickle(2)
					fired()
		"hit":
			# 定向泄压
			if rank>=4:
				tier = 4
				clause = 61400
				if same and (skill and casts>=3 and single()):
					if evidence: old_state = state_digest()
					ph(through(f),40)
					fired()


# 豆苗
func _char_452_bstalk(key: String) -> void:
	match key:
		"petDie":
			# 定点接力
			if rank>=2:
				tier = 2
				clause = 62200
				if same and (not o.get("temporary",false)):
					if evidence: old_state = state_digest()
					keep("nest",{"at":at})
					flag("nest",2.)
					fired()
			# 蟹群接防
			if rank>=4:
				tier = 4
				clause = 62400
				if same and (o.get("temporary",false) and not next_to_pet(o).is_empty()):
					if evidence: old_state = state_digest()
					dismantle()
					fired()
		"touch":
			# 定点接力
			if rank>=2:
				tier = 2
				clause = 62201
				if not same and (has("nest") and near(f,1.,getv("nest")) and use("nest")):
					if evidence: old_state = state_digest()
					m["rebuild"]=maxf(now,m.get("rebuild",now)-2.)
					fired()
		"contactPet":
			# 护巢
			if rank>=3:
				tier = 3
				clause = 62300
				if same and (not o.get("temporary",false)):
					if evidence: old_state = state_digest()
					mark(f,"caught",.3)
					fired(true)
		"hit":
			# 护巢
			if rank>=3:
				tier = 3
				clause = 62301
				if same and (marked(f,"caught") and not next_to_pet(f).is_empty() and delay(1.)):
					if evidence: old_state = state_digest()
					pet_restore(next_to_pet(f),10)
					fired()


# 深靛
func _char_469_indigo(key: String) -> void:
	match key:
		"shot":
			# 守灯
			if rank>=2:
				tier = 2
				clause = 63200
				if same and (m.get("bank",0)>=3 and is_same(f,target("range","far"))):
					if evidence: old_state = state_digest()
					status(f,"bind",.6)
					fired()
		"tick":
			# 避开束缚
			if rank>=3:
				tier = 3
				clause = 63300
				if same and (m.get("bank",0)>=3 and not foes("range bind").is_empty() and foes("range !bind").is_empty()):
					if evidence: old_state = state_digest()
					charge_mark()
					fired()
			# 迷宫接棒
			if rank>=4:
				tier = 4
				clause = 63401
				if same and (has("pool")):
					if evidence: old_state = state_digest()
					trap_hit()
					fired(true)
		"aim":
			# 避开束缚
			if rank>=3:
				tier = 3
				clause = 63301
				if same and (not choose_mark("charged").is_empty()):
					if evidence: old_state = state_digest()
					aim_mark("charged",true)
					fired()
		"touch":
			# 迷宫接棒
			if rank>=4:
				tier = 4
				clause = 63400
				if not same and (condition(f,"bind")):
					if evidence: old_state = state_digest()
					flag("pool",1.)
					keep("pool",{"at":at})
					put("avoid",nfoe())
					fired()
