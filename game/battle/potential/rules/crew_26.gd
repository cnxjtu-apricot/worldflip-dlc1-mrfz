extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		416: _char_4236_tmslot(key)
		417: _char_4237_jcinta(key)
		418: _char_4219_yukari(key)
		419: _char_4218_aigis(key)
		420: _char_4232_hbound(key)
		421: _char_393_toledo(key)
		422: _char_4169_caledo(key)
		423: _char_4245_alga(key)
		424: _char_4241_renatu(key)
		425: _char_4240_roland(key)
		426: _char_285_medic2(key)
		427: _char_286_cast3(key)
		428: _char_502_nblade(key)
		429: _char_500_noirc(key)
		430: _char_503_rang(key)
		431: _char_501_durin(key)


# 时隙
func _char_4236_tmslot(key: String) -> void:
	match key:
		"pulse":
			# 新产品测评
			if rank>=2:
				tier = 2
				clause = 416200
				if same and (tag=="unit" and roll(15.)):
					if evidence: old_state = state_digest()
					halt(f,.6)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 416301
				if same and (tag=="unit" and eat(f,"trial")):
					if evidence: old_state = state_digest()
					ar(f,30.)
					fired()
		"hit":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 416300
				if same and (not skill and x.basic and last_enemy!=nfoe()):
					if evidence: old_state = state_digest()
					mark(f,"trial",2.)
					fired()
		"finish":
			# 手动回收
			if rank>=4:
				tier = 4
				clause = 416400
				if same and (x.early and m.live.get("unitOnly",false)):
					if evidence: old_state = state_digest()
					extra_drones()
					fired()


# 嘉辛塔
func _char_4237_jcinta(key: String) -> void:
	match key:
		"incoming":
			# 淑女风范
			if rank>=2:
				tier = 2
				clause = 417200
				if not same and (p.flying(f) and near(a,2. if skill else 1.) and once(a)):
					if evidence: old_state = state_digest()
					alter(80.)
					mark(a,"hit_air",4.)
					fired()
		"supply":
			# 支援号令·γ型
			if rank>=3:
				tier = 3
				clause = 417300
				if same and (tag=="full"):
					if evidence: old_state = state_digest()
					flag("owed")
					fired()
			# 伞下归队
			if rank>=4:
				tier = 4
				clause = 417401
				if same and (skill and not ward("under").is_empty() and x.has("list")):
					if evidence: old_state = state_digest()
					favor(ward("under"))
					eat(ward("under"),"under")
					fired()
		"cast":
			# 支援号令·γ型
			if rank>=3:
				tier = 3
				clause = 417301
				if not same and (linked(a) and has("owed")):
					if evidence: old_state = state_digest()
					hand_reserve()
					fired()
		"tick":
			# 支援号令·γ型
			if rank>=3:
				tier = 3
				clause = 417302
				if same and (has("owed")):
					if evidence: old_state = state_digest()
					assist_air()
					fired(true)
			# 伞下归队
			if rank>=4:
				tier = 4
				clause = 417400
				if same and (skill):
					if evidence: old_state = state_digest()
					umbrella()
					fired(true)


# 岳羽由加莉
func _char_4219_yukari(key: String) -> void:
	match key:
		"finish":
			# 治愈之风
			if rank>=2:
				tier = 2
				clause = 418200
				if same:
					if evidence: old_state = state_digest()
					air_last()
					fired()
		"shot":
			# 龙卷箭
			if rank>=3:
				tier = 3
				clause = 418300
				if same and (not skill and every(4)):
					if evidence: old_state = state_digest()
					set_x("flurry",3)
					set_x("flurry_hit",30.)
					set_x("spell")
					keep("arrows",{"at":at})
					after(.23,"pulse",f,60.,"arrows")
					fired()
		"timer":
			# 龙卷箭
			if rank>=3:
				tier = 3
				clause = 418301
				if same and (tag=="arrows"):
					if evidence: old_state = state_digest()
					arrow_ring()
					fired()
		"supply":
			# 引风
			if rank>=4:
				tier = 4
				clause = 418400
				if same and (tag=="magic"):
					if evidence: old_state = state_digest()
					mark(u,"sigil",5.)
					fired()
		"hit":
			# 引风
			if rank>=4:
				tier = 4
				clause = 418401
				if not same and (condition(f,"lift") and (a.active_until>now or not x.basic) and eat(a,"sigil")):
					if evidence: old_state = state_digest()
					heal(a,45.)
					fired()


# 埃癸斯
func _char_4218_aigis(key: String) -> void:
	match key:
		"block":
			# 反暗影特殊压制兵装
			if rank>=2:
				tier = 2
				clause = 419200
				if same and (not arts and once()):
					if evidence: old_state = state_digest()
					suppress_target()
					fired()
		"aim":
			# 反暗影特殊压制兵装
			if rank>=2:
				tier = 2
				clause = 419201
				if same and (not skill and has_target(prior("suppress"))):
					if evidence: old_state = state_digest()
					focus(prior("suppress"))
					fired()
			# 启动狂宴模式
			if rank>=3:
				tier = 3
				clause = 419300
				if same and (skill):
					if evidence: old_state = state_digest()
					start_kick()
					fired()
		"pulse":
			# 启动狂宴模式
			if rank>=3:
				tier = 3
				clause = 419301
				if same and (tag=="kick"):
					if evidence: old_state = state_digest()
					m.rest_until=now+.4
					fired()
			# 脱靶收尾
			if rank>=4:
				tier = 4
				clause = 419400
				if same and (tag=="kick" and x.lost and count_hits()>0):
					if evidence: old_state = state_digest()
					m.rest_until=now
					fired()


# 旅骨
func _char_4232_hbound(key: String) -> void:
	match key:
		"aura":
			# 潜水作业
			if rank>=2:
				tier = 2
				clause = 420200
				if same and (skill):
					if evidence: old_state = state_digest()
					bones()
					fired()
		"tick":
			# 触礁
			if rank>=3:
				tier = 3
				clause = 420300
				if same and (skill and now-m.activated<1.):
					if evidence: old_state = state_digest()
					inflict(around(site(),1.2,"ground"),"snare",maxf(.06,1.-now+m.activated),25.)
					fired()
		"pulse":
			# 沉降
			if rank>=4:
				tier = 4
				clause = 420400
				if same and (tag=="field"):
					if evidence: old_state = state_digest()
					heavy_station()
					fired()


# 德·托莱多
func _char_393_toledo(key: String) -> void:
	match key:
		"aura":
			# “贵族血统”
			if rank>=2:
				tier = 2
				clause = 421200
				if same:
					if evidence: old_state = state_digest()
					pillar_holds()
					fired()
		"tick":
			# 以假乱真
			if rank>=3:
				tier = 3
				clause = 421300
				if same:
					if evidence: old_state = state_digest()
					weaker()
					fired(true)
		"finish":
			# 传说退场
			if rank>=4:
				tier = 4
				clause = 421400
				if same:
					if evidence: old_state = state_digest()
					leave_column()
					fired()
		"broken":
			# 传说退场
			if rank>=4:
				tier = 4
				clause = 421401
				if same and (tag=="tower"):
					if evidence: old_state = state_digest()
					leave_column()
					fired()


# 镜匠
func _char_4169_caledo(key: String) -> void:
	match key:
		"resource":
			# 工匠的素养
			if rank>=2:
				tier = 2
				clause = 422200
				if same and (tag=="burst"):
					if evidence: old_state = state_digest()
					keep("next_life",now+1.)
					fired(true)
			# 镜面回击
			if rank>=4:
				tier = 4
				clause = 422400
				if same and (tag=="burst" and skill and x.element=="mad" and m.get("converting_mad",false)):
					if evidence: old_state = state_digest()
					flag("mirror")
					fired()
		"tick":
			# 工匠的素养
			if rank>=2:
				tier = 2
				clause = 422201
				if same:
					if evidence: old_state = state_digest()
					burst_life()
					fired(true)
		"shot":
			# 无公差切割
			if rank>=3:
				tier = 3
				clause = 422300
				if same and (contact and (use("mirror") or not skill and every(3))):
					if evidence: old_state = state_digest()
					set_x("slice")
					fired()


# 奥尔佳
func _char_4245_alga(key: String) -> void:
	match key:
		"shot":
			# 先声夺人
			if rank>=2:
				tier = 2
				clause = 423200
				if (near(a,1.5 if skill else 1.)):
					if evidence: old_state = state_digest()
					first_glory()
					fired()
			# 交叉施压
			if rank>=3:
				tier = 3
				clause = 423300
				if same and (contact and every(3)):
					if evidence: old_state = state_digest()
					set_x("twin")
					set_x("lock_power")
					alter(70.)
					fired()
		"tick":
			# 先声夺人
			if rank>=2:
				tier = 2
				clause = 423201
				if same:
					if evidence: old_state = state_digest()
					best_elite()
					fired(true)
		"hit":
			# 集火指令
			if rank>=4:
				tier = 4
				clause = 423400
				if not same and (eat(f,"sign")):
					if evidence: old_state = state_digest()
					flag("next_twin")
					fired()
			# 集火指令
			if rank>=4:
				tier = 4
				clause = 423401
				if same and (x.shot.get("twin",false) and x.shot.get("pulse_no",0)==1 and use("next_twin")):
					if evidence: old_state = state_digest()
					halt(f,1.)
					fired()


# 初旬
func _char_4241_renatu(key: String) -> void:
	match key:
		"tick":
			# 新编大百科全书
			if rank>=2:
				tier = 2
				clause = 424200
				if same:
					if evidence: old_state = state_digest()
					look_in()
					fired(true)
			# 重捕
			if rank>=4:
				tier = 4
				clause = 424400
				if same and (skill):
					if evidence: old_state = state_digest()
					remember_in()
					fired(true)
		"aim":
			# 新编大百科全书
			if rank>=2:
				tier = 2
				clause = 424201
				if same and (not skill):
					if evidence: old_state = state_digest()
					focus(aim_for("@seen"))
					fired()
		"shot":
			# 无接触救助
			if rank>=3:
				tier = 3
				clause = 424300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					flag("echo")
					fired()
		"heal":
			# 无接触救助
			if rank>=3:
				tier = 3
				clause = 424301
				if same and (raw>0. and use("echo")):
					if evidence: old_state = state_digest()
					restore(patient(999.,{},u,"range"),raw*.5)
					fired()
		"volley":
			# 无接触救助
			if rank>=3:
				tier = 3
				clause = 424302
				if same:
					if evidence: old_state = state_digest()
					use("echo")
					fired(true)


# 罗兰
func _char_4240_roland(key: String) -> void:
	match key:
		"hit":
			# 迷途的引路人
			if rank>=2:
				tier = 2
				clause = 425200
				if same and (x.basic and main_target() and round_once()):
					if evidence: old_state = state_digest()
					assist_station()
					fired()
		"kill":
			# 循心之所向
			if rank>=3:
				tier = 3
				clause = 425300
				if same and (marked(f,"allocated") and battle()):
					if evidence: old_state = state_digest()
					m["can_move_station"]=true
					fired()
		"switch":
			# 接应阵地
			if rank>=4:
				tier = 4
				clause = 425400
				if same and (tag=="station"):
					if evidence: old_state = state_digest()
					flag("change")
					fired()
		"volley":
			# 接应阵地
			if rank>=4:
				tier = 4
				clause = 425401
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					station_reset()
					fired()


# Lancet-2
func _char_285_medic2(key: String) -> void:
	match key:
		"deploy":
			# 随车分诊
			if rank>=2:
				tier = 2
				clause = 426200
				if same and (battle()):
					if evidence: old_state = state_digest()
					see_spray()
					fired()
			# 急救储备
			if rank>=4:
				tier = 4
				clause = 426400
				if same and (arrivals==1 and party("heal").is_empty()):
					if evidence: old_state = state_digest()
					flag("reserve")
					fired()
		"supply":
			# 随车分诊
			if rank>=2:
				tier = 2
				clause = 426201
				if same and (tag=="spray"):
					if evidence: old_state = state_digest()
					follow_spray()
					fired()
		"heal":
			# 双人分流
			if rank>=3:
				tier = 3
				clause = 426300
				if same and (skill and x.spill>0.):
					if evidence: old_state = state_digest()
					restore(patient(999.,{},u,"range"),minf(x.spill,power()*.5))
					fired()
		"hurt":
			# 急救储备
			if rank>=4:
				tier = 4
				clause = 426401
				if (injured(a) and can_heal(a) and use("reserve")):
					if evidence: old_state = state_digest()
					heal_all(party("heal"),60.)
					fired()


# Castle-3
func _char_286_cast3(key: String) -> void:
	match key:
		"deploy":
			# 列队护甲
			if rank>=2:
				tier = 2
				clause = 427200
				if same and (battle()):
					if evidence: old_state = state_digest()
					issue_drill()
					fired()
		"incoming":
			# 列队护甲
			if rank>=2:
				tier = 2
				clause = 427201
				if (not arts and eat(a,"plates")):
					if evidence: old_state = state_digest()
					alter(50.)
					fired()
		"shot":
			# 接力切入
			if rank>=3:
				tier = 3
				clause = 427300
				if not same and (contact):
					if evidence: old_state = state_digest()
					drill_line()
					fired()
		"touch":
			# 接力切入
			if rank>=3:
				tier = 3
				clause = 427301
				if same:
					if evidence: old_state = state_digest()
					answer_drill()
					fired()
		"cast":
			# 整队信号
			if rank>=4:
				tier = 4
				clause = 427400
				if same:
					if evidence: old_state = state_digest()
					flag("global",4.)
					issue_drill(true)
					fired()


# 夜刀
func _char_502_nblade(key: String) -> void:
	match key:
		"death":
			# 临时领队
			if rank>=2:
				tier = 2
				clause = 428200
				if not same and (linked(a)):
					if evidence: old_state = state_digest()
					step_forward()
					fired()
			# 归队追击
			if rank>=3:
				tier = 3
				clause = 428300
				if same:
					if evidence: old_state = state_digest()
					war["fallen"]=true
					fired()
			# 交接班
			if rank>=4:
				tier = 4
				clause = 428400
				if same and (not m.get("quick_return",false) and battle()):
					if evidence: old_state = state_digest()
					b.potential.successors["return:"+str(m.group)]=serial
					fired()
		"paddle":
			# 临时领队
			if rank>=2:
				tier = 2
				clause = 428201
				if same and (use("lead")):
					if evidence: old_state = state_digest()
					order_team()
					fired()
		"touch":
			# 归队追击
			if rank>=3:
				tier = 3
				clause = 428301
				if same and (war.erase("fallen")):
					if evidence: old_state = state_digest()
					sp(ally("team other charge","sp"))
					fired()


# 黑角
func _char_500_noirc(key: String) -> void:
	match key:
		"cast":
			# 盾侧掩护
			if rank>=2:
				tier = 2
				clause = 429200
				if same:
					if evidence: old_state = state_digest()
					use("redirected")
					fired(true)
		"targeted":
			# 盾侧掩护
			if rank>=2:
				tier = 2
				clause = 429201
				if not same and (linked(a)):
					if evidence: old_state = state_digest()
					share_impact()
					fired()
		"touch":
			# 挡路
			if rank>=3:
				tier = 3
				clause = 429300
				if same and (skill and single(f)):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"finish":
			# 换防
			if rank>=4:
				tier = 4
				clause = 429400
				if same:
					if evidence: old_state = state_digest()
					faded_guard()
					fired()


# 巡林者
func _char_503_rang(key: String) -> void:
	match key:
		"shot":
			# 截空
			if rank>=2:
				tier = 2
				clause = 430200
				if same and (x.boosted and p.flying(f)):
					if evidence: old_state = state_digest()
					set_x("retarget")
					set_x("air_only")
					fired()
		"hit":
			# 巡空标记
			if rank>=3:
				tier = 3
				clause = 430300
				if same and (x.basic and not x.boosted and p.flying(f) and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"tag",2.)
					fired()
		"aim":
			# 巡空标记
			if rank>=3:
				tier = 3
				clause = 430301
				if not same and (role(a,"速射手")):
					if evidence: old_state = state_digest()
					focus(aim_for("@tag flying"),2.)
					fired()
		"kill":
			# 掩护弹道
			if rank>=4:
				tier = 4
				clause = 430400
				if (role(a,"速射手") and eat(f,"tag")):
					if evidence: old_state = state_digest()
					sp(ally("team charge","sp"))
					fired()


# 杜林
func _char_501_durin(key: String) -> void:
	match key:
		"dodge":
			# 闪身吟唱
			if rank>=2:
				tier = 2
				clause = 431200
				if same and (arts):
					if evidence: old_state = state_digest()
					trickle()
					fired()
			# 回敬施法者
			if rank>=3:
				tier = 3
				clause = 431300
				if same and (arts and has_target(f)):
					if evidence: old_state = state_digest()
					unique(f,"mage",2.)
					fired()
			# 小个子掩护
			if rank>=4:
				tier = 4
				clause = 431400
				if same and (arts):
					if evidence: old_state = state_digest()
					buff(ally("other","low",1.),"evade",30.,2.,1)
					fired()
		"aim":
			# 回敬施法者
			if rank>=3:
				tier = 3
				clause = 431301
				if same and (m.charge>=1. and has_target(prior("mage"))):
					if evidence: old_state = state_digest()
					focus(prior("mage"))
					fired()
		"shot":
			# 回敬施法者
			if rank>=3:
				tier = 3
				clause = 431302
				if same and (x.boosted):
					if evidence: old_state = state_digest()
					eat(f,"mage")
					fired()
