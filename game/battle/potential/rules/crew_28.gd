extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		448: _char_508_aguard(key)
		449: _char_511_asnipe(key)
		450: _char_509_acast(key)
		451: _char_510_amedic(key)
		452: _char_513_apionr(key)
		453: _char_600_cpione(key)
		454: _char_601_cguard(key)
		455: _char_602_cdfend(key)
		456: _char_603_csnipe(key)
		457: _char_604_ccast(key)
		458: _char_605_cmedic(key)
		459: _char_606_csuppo(key)
		460: _char_607_cspec(key)
		461: _char_608_acpion(key)
		462: _char_609_acguad(key)
		463: _char_610_acfend(key)


# Sharp
func _char_508_aguard(key: String) -> void:
	match key:
		"dodge":
			# 拔刀还击
			if rank>=2:
				tier = 2
				clause = 448200
				if same and (skill and near(f,1.)):
					if evidence: old_state = state_digest()
					ph(f,60.)
					fired()
		"touch":
			# 孤身迎战
			if rank>=3:
				tier = 3
				clause = 448300
				if same and (skill and around(m,1.,"",f).is_empty() and single(f)):
					if evidence: old_state = state_digest()
					halt(f,.6)
					fired()
			# 收刀护身
			if rank>=4:
				tier = 4
				clause = 448400
				if same and (skill):
					if evidence: old_state = state_digest()
					two_strikes()
					fired()
		"finish":
			# 收刀护身
			if rank>=4:
				tier = 4
				clause = 448401
				if same and (use("spare_blade")):
					if evidence: old_state = state_digest()
					boon("dodge",100.,3.,1)
					fired()


# Stormeye
func _char_511_asnipe(key: String) -> void:
	match key:
		"shot":
			# 交叉校准
			if rank>=2:
				tier = 2
				clause = 449200
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("air_first")
					fired()
		"volley":
			# 移交火线
			if rank>=3:
				tier = 3
				clause = 449300
				if same and (skill and single() and count_hits()>=2):
					if evidence: old_state = state_digest()
					arm_scope()
					fired()
		"aim":
			# 移交火线
			if rank>=3:
				tier = 3
				clause = 449301
				if not same and (role(a,"狙击")):
					if evidence: old_state = state_digest()
					focus(prior("feather"))
					fired()
		"critical":
			# 顺风追击
			if rank>=4:
				tier = 4
				clause = 449400
				if same and (skill and f.hp<=0. and b.potential.volleys.get(serial,{}).get("pulse_no",0)==0):
					if evidence: old_state = state_digest()
					b.potential.volleys[serial].get_or_add("extra_aim",{})[f.id]=true
					fired()


# Pith
func _char_509_acast(key: String) -> void:
	match key:
		"hit":
			# 开路
			if rank>=2:
				tier = 2
				clause = 450200
				if same and (x.basic and f.get("res",0)>0):
					if evidence: old_state = state_digest()
					mark(f,"lens",1.)
					fired()
			# 群法交班
			if rank>=3:
				tier = 3
				clause = 450300
				if not same and (x.get("focused",false) and view(f) and delay(2.)):
					if evidence: old_state = state_digest()
					ar(f,40.)
					fired()
		"deal":
			# 开路
			if rank>=2:
				tier = 2
				clause = 450201
				if not same and (arts and role(a,"术师") and eat(f,"lens")):
					if evidence: old_state = state_digest()
					set_x("res_pen",10.)
					set_x("focused")
					fired()
		"shot":
			# 余音
			if rank>=4:
				tier = 4
				clause = 450400
				if not same and (skill and role(a,"术师")):
					if evidence: old_state = state_digest()
					mark(a,"chant",1.)
					fired()
			# 余音
			if rank>=4:
				tier = 4
				clause = 450402
				if not same and (eat(a,"glow")):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
		"finish":
			# 余音
			if rank>=4:
				tier = 4
				clause = 450401
				if same and (not x.early):
					if evidence: old_state = state_digest()
					inherit_cast()
					fired()


# Touch
func _char_510_amedic(key: String) -> void:
	match key:
		"heal":
			# 交叉急救
			if rank>=2:
				tier = 2
				clause = 451200
				if same and (hp(u)>=.999):
					if evidence: old_state = state_digest()
					keep("last_cured",u._serial)
					fired(true)
			# 交叉急救
			if rank>=2:
				tier = 2
				clause = 451202
				if same and (not skill and raw>0. and x.spill>.001 and hp(u)>=.999):
					if evidence: old_state = state_digest()
					transfer_care()
					fired()
			# 应急储能
			if rank>=3:
				tier = 3
				clause = 451300
				if same and (raw>0.):
					if evidence: old_state = state_digest()
					supply_next()
					fired()
			# 医疗接力
			if rank>=4:
				tier = 4
				clause = 451400
				if not same and (skill and role(a,"医疗") and view(a,true) and raw>0. and single()):
					if evidence: old_state = state_digest()
					share_spark()
					fired()
		"supply":
			# 交叉急救
			if rank>=2:
				tier = 2
				clause = 451201
				if same and (x.has("list")):
					if evidence: old_state = state_digest()
					triage_again()
					fired()
		"cast":
			# 应急储能
			if rank>=3:
				tier = 3
				clause = 451301
				if (eat(a,"reclaim")):
					if evidence: old_state = state_digest()
					pay_cast()
					fired()
		"tick":
			# 应急储能
			if rank>=3:
				tier = 3
				clause = 451302
				if same:
					if evidence: old_state = state_digest()
					pay_later()
					fired(true)


# 郁金香
func _char_513_apionr(key: String) -> void:
	match key:
		"shot":
			# 钻锋
			if rank>=2:
				tier = 2
				clause = 452200
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("petals")
					fired()
		"hit":
			# 钻锋
			if rank>=2:
				tier = 2
				clause = 452201
				if same and (x.shot.get("petals",false) and x.shot.get("pulse_no",0)==0 and x.basic and f.armor>power()*.5 and round_once()):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"touch":
			# 接敌
			if rank>=3:
				tier = 3
				clause = 452300
				if not same and (linked(a)):
					if evidence: old_state = state_digest()
					unique(f,"trace")
					fired()
		"kill":
			# 接敌
			if rank>=3:
				tier = 3
				clause = 452301
				if same and (x.basic and x.shot.get("petals",false)):
					if evidence: old_state = state_digest()
					flag("seek")
					fired()
		"aim":
			# 接敌
			if rank>=3:
				tier = 3
				clause = 452302
				if same and (has("seek") and near(prior("trace"),1.5)):
					if evidence: old_state = state_digest()
					focus(prior("trace"),2.)
					use("seek")
					fired()
		"volley":
			# 接敌
			if rank>=3:
				tier = 3
				clause = 452303
				if same:
					if evidence: old_state = state_digest()
					use("seek")
					fired(true)
			# 余香
			if rank>=4:
				tier = 4
				clause = 452400
				if same and (casts==2 and x.get("petals",false) and battle()):
					if evidence: old_state = state_digest()
					sp(ally("team other charge","sp",1.))
					fired()


# 预备干员-先锋(卫戍协议)
func _char_600_cpione(key: String) -> void:
	match key:
		"supply":
			# 旗令候补
			if rank>=2:
				tier = 2
				clause = 453200
				if same and (tag=="dispatch"):
					if evidence: old_state = state_digest()
					relay_spare()
					fired()
		"cast":
			# 破阵信号
			if rank>=3:
				tier = 3
				clause = 453300
				if same:
					if evidence: old_state = state_digest()
					flag("signal")
					fired()
		"touch":
			# 破阵信号
			if rank>=3:
				tier = 3
				clause = 453301
				if same and (use("signal")):
					if evidence: old_state = state_digest()
					halt(f,.4)
					fired()
		"leave":
			# 撤岗交旗
			if rank>=4:
				tier = 4
				clause = 453400
				if same:
					if evidence: old_state = state_digest()
					relay_signal()
					fired()


# 预备干员-近卫(卫戍协议)
func _char_601_cguard(key: String) -> void:
	match key:
		"touch":
			# 单挑
			if rank>=2:
				tier = 2
				clause = 454200
				if same and (skill):
					if evidence: old_state = state_digest()
					challenge_duel()
					fired()
		"kill":
			# 补位斩
			if rank>=3:
				tier = 3
				clause = 454300
				if not same and (skill and marked(f,"challenged") and single("pass")):
					if evidence: old_state = state_digest()
					inherit_challenge()
					fired()
		"focus":
			# 护卫接锋
			if rank>=4:
				tier = 4
				clause = 454400
				if not same and (tag=="locked" and linked(a) and marked(f,"challenged") and redirect_aim(a)):
					if evidence: old_state = state_digest()
					eat(f,"challenged")
					fired()


# 预备干员-重装(卫戍协议)
func _char_602_cdfend(key: String) -> void:
	match key:
		"touch":
			# 盾缘拦停
			if rank>=2:
				tier = 2
				clause = 455200
				if same and (skill):
					if evidence: old_state = state_digest()
					shield_wall()
					fired()
		"targeted":
			# 盾后掩护
			if rank>=3:
				tier = 3
				clause = 455300
				if not same and (not arts and marked(f,"wall") and near(f,1.) and eat(f,"wall")):
					if evidence: old_state = state_digest()
					share_raw(50.)
					inc("guards",2)
					fired()
		"cast":
			# 守位交替
			if rank>=4:
				tier = 4
				clause = 455400
				if same:
					if evidence: old_state = state_digest()
					put("guards",0)
					fired(true)
		"incoming":
			# 守位交替
			if rank>=4:
				tier = 4
				clause = 455401
				if same and (arts and val("guards")>=2 and single("res")):
					if evidence: old_state = state_digest()
					lower(minf(raw*.2,m.def))
					fired()


# 预备干员-狙击(卫戍协议)
func _char_603_csnipe(key: String) -> void:
	match key:
		"hit":
			# 高空校准
			if rank>=2:
				tier = 2
				clause = 456200
				if same and (skill and p.flying(f) and single("first")):
					if evidence: old_state = state_digest()
					unique(f,"sparrow",2.)
					fired()
			# 交叉火力
			if rank>=3:
				tier = 3
				clause = 456300
				if not same and (linked(a) and role(a,"速射手") and marked(f,"sparrow") and once(str(f.id)+":"+str(getv(".sparrow:"+key_of(f))))):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
			# 转移阵地
			if rank>=4:
				tier = 4
				clause = 456401
				if same and (x.basic and eat(f,"again") and single("second")):
					if evidence: old_state = state_digest()
					unique(f,"sparrow",2.)
					fired()
		"aim":
			# 高空校准
			if rank>=2:
				tier = 2
				clause = 456201
				if same and (skill):
					if evidence: old_state = state_digest()
					focus(prior("sparrow"))
					fired()
		"tick":
			# 转移阵地
			if rank>=4:
				tier = 4
				clause = 456400
				if same and (skill):
					if evidence: old_state = state_digest()
					watch_bird()
					fired(true)


# 预备干员-术师(卫戍协议)
func _char_604_ccast(key: String) -> void:
	match key:
		"hit":
			# 续唱
			if rank>=2:
				tier = 2
				clause = 457200
				if same and (skill and x.basic):
					if evidence: old_state = state_digest()
					singing()
					fired()
		"shot":
			# 领唱
			if rank>=3:
				tier = 3
				clause = 457300
				if not same and (linked(a) and role(a,"术师") and use("choral")):
					if evidence: old_state = state_digest()
					skill_recipient(a,.85)
					fired()
		"kill":
			# 转调
			if rank>=4:
				tier = 4
				clause = 457400
				if not same and (skill):
					if evidence: old_state = state_digest()
					keep_chant()
					fired()


# 预备干员-医疗(卫戍协议)
func _char_605_cmedic(key: String) -> void:
	match key:
		"hurt":
			# 随车问诊
			if rank>=2:
				tier = 2
				clause = 458200
				if not same and (linked(a)):
					if evidence: old_state = state_digest()
					unique(a,"hurt",1.)
					fired()
		"supply":
			# 随车问诊
			if rank>=2:
				tier = 2
				clause = 458201
				if same and (x.has("list")):
					if evidence: old_state = state_digest()
					tactical_favor()
					fired()
		"heal":
			# 病情交接
			if rank>=3:
				tier = 3
				clause = 458300
				if same and (x.spill>0. and hp(u)>=.999):
					if evidence: old_state = state_digest()
					restore(patient(1.,u,u),x.spill*.5)
					fired()
			# 轮班医疗
			if rank>=4:
				tier = 4
				clause = 458400
				if same and (skill and raw>0.):
					if evidence: old_state = state_digest()
					per_cast["served"]=true
					fired()
		"finish":
			# 轮班医疗
			if rank>=4:
				tier = 4
				clause = 458401
				if same:
					if evidence: old_state = state_digest()
					leave_medic()
					fired()
		"offer":
			# 轮班医疗
			if rank>=4:
				tier = 4
				clause = 458402
				if not same and (eat(a,"senior")):
					if evidence: old_state = state_digest()
					alter(120.)
					fired()


# 预备干员-辅助(卫戍协议)
func _char_606_csuppo(key: String) -> void:
	match key:
		"status":
			# 接力停顿
			if rank>=2:
				tier = 2
				clause = 459200
				if same and (condition(f,"halt")):
					if evidence: old_state = state_digest()
					reserve_stall()
					fired()
		"aim":
			# 接力停顿
			if rank>=2:
				tier = 2
				clause = 459201
				if same:
					if evidence: old_state = state_digest()
					move_stall()
					fired()
		"touch":
			# 缓行靶
			if rank>=3:
				tier = 3
				clause = 459300
				if not same and (linked(a)):
					if evidence: old_state = state_digest()
					relay_stop()
					fired()
		"shot":
			# 回声咏唱
			if rank>=4:
				tier = 4
				clause = 459400
				if same and (skill):
					if evidence: old_state = state_digest()
					double_relay()
					fired()


# 预备干员-特种(卫戍协议)
func _char_607_cspec(key: String) -> void:
	match key:
		"touch":
			# 突入
			if rank>=2:
				tier = 2
				clause = 460200
				if same and (skill and single("first")):
					if evidence: old_state = state_digest()
					halt(f,.4)
					fired()
		"targeted":
			# 断后
			if rank>=3:
				tier = 3
				clause = 460300
				if not same and (skill and linked(a) and not arts):
					if evidence: old_state = state_digest()
					rear_guard()
					fired()
		"finish":
			# 反复切入
			if rank>=4:
				tier = 4
				clause = 460400
				if same and (not x.early and per_cast.get("relieved",false) and battle()):
					if evidence: old_state = state_digest()
					m["extra_retreat"]=true
					fired()


# 郁金香(卫戍协议)
func _char_608_acpion(key: String) -> void:
	match key:
		"movement":
			# 先遣冲锋
			if rank>=2:
				tier = 2
				clause = 461200
				if same and (casts==0):
					if evidence: old_state = state_digest()
					front_charge()
					fired()
		"deal":
			# 成对破盾
			if rank>=3:
				tier = 3
				clause = 461300
				if same and (x.basic and skill):
					if evidence: old_state = state_digest()
					skewer()
					fired()
		"volley":
			# 追斩
			if rank>=4:
				tier = 4
				clause = 461400
				if same and (skill and x.kills>0):
					if evidence: old_state = state_digest()
					pursue_lone()
					fired()


# Sharp(卫戍协议)
func _char_609_acguad(key: String) -> void:
	match key:
		"touch":
			# 寸步不退
			if rank>=2:
				tier = 2
				clause = 462200
				if same:
					if evidence: old_state = state_digest()
					accumulated_slash()
					fired()
		"dodge":
			# 快刀
			if rank>=3:
				tier = 3
				clause = 462300
				if same:
					if evidence: old_state = state_digest()
					flag("twins")
					fired()
		"shot":
			# 快刀
			if rank>=3:
				tier = 3
				clause = 462301
				if same and (contact and use("twins")):
					if evidence: old_state = state_digest()
					set_x("paired")
					fired()
		"incoming":
			# 孤注
			if rank>=4:
				tier = 4
				clause = 462400
				if same and (skill):
					if evidence: old_state = state_digest()
					indomitable()
					fired()
		"deal":
			# 孤注
			if rank>=4:
				tier = 4
				clause = 462401
				if same and (contact and use("edge_ready")):
					if evidence: old_state = state_digest()
					pierce_again()
					fired()


# Mechanist(卫戍协议)
func _char_610_acfend(key: String) -> void:
	match key:
		"aura":
			# 反馈装甲
			if rank>=2:
				tier = 2
				clause = 463200
				if same and (skill):
					if evidence: old_state = state_digest()
					mark_slow()
					fired()
		"cast":
			# 稳定结构
			if rank>=3:
				tier = 3
				clause = 463300
				if same and (hp()<.5 and battle()):
					if evidence: old_state = state_digest()
					shield(m,m.hp_max*.10,m.duration)
					fired()
		"pulse":
			# 应力转移
			if rank>=4:
				tier = 4
				clause = 463400
				if same and (tag=="inversion" and x.n>=2):
					if evidence: old_state = state_digest()
					guard_shield()
					fired()
