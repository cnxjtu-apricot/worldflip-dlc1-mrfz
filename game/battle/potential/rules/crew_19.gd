extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		304: _char_486_takila(key)
		305: _char_421_crow(key)
		306: _char_473_mberry(key)
		307: _char_431_ashlok(key)
		308: _char_449_glider(key)
		309: _char_496_wildmn(key)
		310: _char_489_serum(key)
		311: _char_4013_kjera(key)
		312: _char_422_aurora(key)
		313: _char_4025_aprot2(key)
		314: _char_4019_ncdeer(key)
		315: _char_1021_kroos2(key)
		316: _char_476_blkngt(key)
		317: _char_492_quercu(key)
		318: _char_4036_forcer(key)
		319: _char_4016_kazema(key)


# 龙舌兰
func _char_486_takila(key: String) -> void:
	match key:
		"hurt":
			# 伺机而动
			if rank>=2:
				tier = 2
				clause = 304200
				if same and (not skill and has_target(f)):
					if evidence: old_state = state_digest()
					ar(f,30.)
					unique(f,"retort")
					fired()
			# 当机立断
			if rank>=3:
				tier = 3
				clause = 304300
				if same and (not skill and has_target(f) and not has("blade") and every(2)):
					if evidence: old_state = state_digest()
					flag("blade")
					fired()
		"shot":
			# 当机立断
			if rank>=3:
				tier = 3
				clause = 304301
				if same and (skill and use("blade")):
					if evidence: old_state = state_digest()
					ph(f,70.)
					fired()
		"aim":
			# 蓄势反斩
			if rank>=4:
				tier = 4
				clause = 304400
				if same and (skill and m.get("overcharged",false) and not choose_mark("retort").is_empty() and single()):
					if evidence: old_state = state_digest()
					aim_mark("retort",true)
					fired()


# 羽毛笔
func _char_421_crow(key: String) -> void:
	match key:
		"kill":
			# 渐入佳境
			if rank>=2:
				tier = 2
				clause = 305200
				if same:
					if evidence: old_state = state_digest()
					inc("harvest",4)
					fired()
		"aura":
			# 渐入佳境
			if rank>=2:
				tier = 2
				clause = 305201
				if same and (val("harvest")>0):
					if evidence: old_state = state_digest()
					aura(m,"haste",val("harvest")*8.)
					fired()
		"touch":
			# 高速切割
			if rank>=3:
				tier = 3
				clause = 305300
				if same and (use("scythe")):
					if evidence: old_state = state_digest()
					after(.12,"pulse",f,60.,"return")
					fired()
			# 高速切割
			if rank>=3:
				tier = 3
				clause = 305301
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("scythe")
					fired()
		"timer":
			# 高速切割
			if rank>=3:
				tier = 3
				clause = 305302
				if same and (tag=="return"):
					if evidence: old_state = state_digest()
					stroke_flurry()
					fired()
		"volley":
			# 满势收割
			if rank>=4:
				tier = 4
				clause = 305400
				if same and (val("harvest")==4 and count_hits()>=2):
					if evidence: old_state = state_digest()
					life(ally("other heal","low",1.),2.)
					fired()


# 桑葚
func _char_473_mberry(key: String) -> void:
	match key:
		"heal":
			# 助手
			if rank>=2:
				tier = 2
				clause = 306200
				if (role(a,"医疗") and raw>0. and not party("other 医疗").is_empty() and delay(4.,a)):
					if evidence: old_state = state_digest()
					heal(u,20.)
					fired()
		"supply":
			# 治愈云雾
			if rank>=3:
				tier = 3
				clause = 306300
				if same and (x.has("list") and use("cloud")):
					if evidence: old_state = state_digest()
					new_cloud()
					fired()
		"offer":
			# 治愈云雾
			if rank>=3:
				tier = 3
				clause = 306301
				if same and (has("soothe")):
					if evidence: old_state = state_digest()
					alter(150.)
					fired()
		"resource":
			# 治愈云雾
			if rank>=3:
				tier = 3
				clause = 306302
				if same and (tag=="cleanse" and use("soothe")):
					if evidence: old_state = state_digest()
					replenish(u,raw*.5)
					fired()
		"pulse":
			# 治愈云雾
			if rank>=3:
				tier = 3
				clause = 306303
				if same and (tag=="care" and not skill and every(3)):
					if evidence: old_state = state_digest()
					flag("cloud")
					fired()
		"tick":
			# 云雾接力
			if rank>=4:
				tier = 4
				clause = 306400
				if same and (skill):
					if evidence: old_state = state_digest()
					cloud_exit()
					fired()
		"timer":
			# 云雾接力
			if rank>=4:
				tier = 4
				clause = 306401
				if same and (tag=="cloud"):
					if evidence: old_state = state_digest()
					replenish(u,raw)
					fired()


# 灰毫
func _char_431_ashlok(key: String) -> void:
	match key:
		"shot":
			# 炮术研习
			if rank>=2:
				tier = 2
				clause = 307200
				if same and (skill and open_gun()):
					if evidence: old_state = state_digest()
					set_x("widen",.3)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 307300
				if same and (skill and use("shell")):
					if evidence: old_state = state_digest()
					ph(f,60.)
					fired()
			# 安炮
			if rank>=4:
				tier = 4
				clause = 307400
				if same and (skill and post_count(1.)==0 and single()):
					if evidence: old_state = state_digest()
					mark_scout()
					fired()
		"volley":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 307301
				if same and (skill and count_hits()==1 and grounded() and alone(f)):
					if evidence: old_state = state_digest()
					flag("shell")
					fired()
		"timer":
			# 安炮
			if rank>=4:
				tier = 4
				clause = 307401
				if same and (tag=="spot"):
					if evidence: old_state = state_digest()
					spot_again()
					fired()


# 蜜莓
func _char_449_glider(key: String) -> void:
	match key:
		"aura":
			# 集体意识
			if rank>=2:
				tier = 2
				clause = 308200
				if same:
					if evidence: old_state = state_digest()
					share(party("other range !melee"),"hp",10.)
					fired()
		"heal":
			# 精神护理
			if rank>=3:
				tier = 3
				clause = 308300
				if same and (raw>0. and every(3)):
					if evidence: old_state = state_digest()
					honey_pair()
					fired()
		"timer":
			# 精神护理
			if rank>=3:
				tier = 3
				clause = 308301
				if same and (tag=="honey"):
					if evidence: old_state = state_digest()
					clear_fruit()
					fired()
			# 共享护理
			if rank>=4:
				tier = 4
				clause = 308401
				if same and (tag=="honey" and eat(u,"cleared")):
					if evidence: old_state = state_digest()
					both_clean()
					fired()
			# 共享护理
			if rank>=4:
				tier = 4
				clause = 308402
				if same and (tag=="half"):
					if evidence: old_state = state_digest()
					replenish(u,raw)
					fired()
		"resource":
			# 共享护理
			if rank>=4:
				tier = 4
				clause = 308400
				if same and (tag=="cleanse" and x.before>0. and current_strain(u)<=0.):
					if evidence: old_state = state_digest()
					both_clean()
					fired()


# 野鬃
func _char_496_wildmn(key: String) -> void:
	match key:
		"deploy":
			# 一致向前
			if rank>=2:
				tier = 2
				clause = 309200
				if same and (battle()):
					if evidence: old_state = state_digest()
					war["rally"]=true
					fired()
			# 一致向前
			if rank>=2:
				tier = 2
				clause = 309201
				if not same and (role(a,"近卫") and war.get("rally",false)):
					if evidence: old_state = state_digest()
					relay_lance()
					fired()
		"shot":
			# 骑枪刺击
			if rank>=3:
				tier = 3
				clause = 309300
				if same and (contact and once()):
					if evidence: old_state = state_digest()
					alter(65.)
					set_x("twin")
					fired()
		"push":
			# 接棒冲锋
			if rank>=4:
				tier = 4
				clause = 309400
				if same and (skill and raw>.001):
					if evidence: old_state = state_digest()
					lance_help()
					fired()


# 蚀清
func _char_489_serum(key: String) -> void:
	match key:
		"movement":
			# 战术性调整
			if rank>=2:
				tier = 2
				clause = 310200
				if same and (now-float(getv("attack",m.since))>=2.):
					if evidence: old_state = state_digest()
					bonus(x.walk/b.Operators.SP_DISTANCE*.25)
					fired()
		"shot":
			# 战术性调整
			if rank>=2:
				tier = 2
				clause = 310201
				if same:
					if evidence: old_state = state_digest()
					keep("gap",now-float(getv("attack",m.since)))
					keep("attack",now)
					fired(true)
			# 专注力超载
			if rank>=3:
				tier = 3
				clause = 310300
				if same and (float(getv("gap"))>=2.):
					if evidence: old_state = state_digest()
					alter(100. if skill else 160.)
					m["hold_fire"]=now+1.
					fired()
		"volley":
			# 静默窗口
			if rank>=4:
				tier = 4
				clause = 310400
				if same and (skill and float(getv("gap"))>=6. and count_hits()==1):
					if evidence: old_state = state_digest()
					side_silence()
					fired()


# 耶拉
func _char_4013_kjera(key: String) -> void:
	match key:
		"pulse":
			# 低眉
			if rank>=2:
				tier = 2
				clause = 311200
				if same and (tag=="unit"):
					if evidence: old_state = state_digest()
					first_flake()
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 311300
				if same and (tag=="unit"):
					if evidence: old_state = state_digest()
					unit_repeat()
					fired()
			# 低眉结霜
			if rank>=4:
				tier = 4
				clause = 311400
				if same and (skill and tag=="flake"):
					if evidence: old_state = state_digest()
					chill_unit()
					fired()
		"tick":
			# 低眉
			if rank>=2:
				tier = 2
				clause = 311201
				if same:
					if evidence: old_state = state_digest()
					drop_units()
					fired(true)
		"finish":
			# 低眉结霜
			if rank>=4:
				tier = 4
				clause = 311401
				if same:
					if evidence: old_state = state_digest()
					m.erase("second_unit")
					fired(true)


# 极光
func _char_422_aurora(key: String) -> void:
	match key:
		"deploy":
			# 低温休憩
			if rank>=2:
				tier = 2
				clause = 312200
				if same and (m.charge<=.5):
					if evidence: old_state = state_digest()
					m["rest_attack"]=true
					fired()
		"tick":
			# 低温休憩
			if rank>=2:
				tier = 2
				clause = 312201
				if same:
					if evidence: old_state = state_digest()
					freeze_rest()
					dispatch_rest()
					fired()
		"cast":
			# 低温休憩
			if rank>=2:
				tier = 2
				clause = 312202
				if same:
					if evidence: old_state = state_digest()
					dispatch_rest()
					fired()
		"shot":
			# 固守家园
			if rank>=3:
				tier = 3
				clause = 312300
				if same and (use("rested")):
					if evidence: old_state = state_digest()
					issue_rest()
					fired()
		"round":
			# 低温休整
			if rank>=4:
				tier = 4
				clause = 312400
				if same and (x.left==0 and m.charge<=.5):
					if evidence: old_state = state_digest()
					self_life(2.)
					m["rest_attack"]=true
					fired()


# 暮落
func _char_4025_aprot2(key: String) -> void:
	match key:
		"hit":
			# 回忆之地
			if rank>=2:
				tier = 2
				clause = 313200
				if same and (ruins() and battle()):
					if evidence: old_state = state_digest()
					boon("haste",20.,3.)
					fired()
		"shot":
			# 速战速决
			if rank>=3:
				tier = 3
				clause = 313300
				if same and (duel_markers().size()>=2 and delay(2.)):
					if evidence: old_state = state_digest()
					hit_all(duel_markers(),70.)
					fired()
		"volley":
			# 厄运回响
			if rank>=4:
				tier = 4
				clause = 313400
				if same and (skill and streak_resist() and single()):
					if evidence: old_state = state_digest()
					guard(m,99999.,"ar")
					fired()


# 九色鹿
func _char_4019_ncdeer(key: String) -> void:
	match key:
		"aura":
			# 飘渺彩云
			if rank>=2:
				tier = 2
				clause = 314200
				if same:
					if evidence: old_state = state_digest()
					save_shelter()
					fired()
			# 云渡
			if rank>=4:
				tier = 4
				clause = 314400
				if same and (skill):
					if evidence: old_state = state_digest()
					shield_travel()
					fired()
		"deal":
			# 人间降吉
			if rank>=3:
				tier = 3
				clause = 314300
				if same and (x.basic and use("saved")):
					if evidence: old_state = state_digest()
					bonus(power()*.5)
					fired()
		"offer":
			# 人间降吉
			if rank>=3:
				tier = 3
				clause = 314301
				if same and (use("saved")):
					if evidence: old_state = state_digest()
					bonus(power()*.5)
					fired()


# 寒芒克洛丝
func _char_1021_kroos2(key: String) -> void:
	match key:
		"deal":
			# 中的
			if rank>=2:
				tier = 2
				clause = 315200
				if same and (x.basic and roll(20.)):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("critical")
					fired()
		"hit":
			# 中的
			if rank>=2:
				tier = 2
				clause = 315201
				if same and (x.get("critical",false)):
					if evidence: old_state = state_digest()
					stun(f,.2)
					fired()
			# 静默猎手
			if rank>=4:
				tier = 4
				clause = 315401
				if same and (skill and x.get("critical",false) and x.shot.get("opening",false) and x.shot.get("pulse_no",0)==0):
					if evidence: old_state = state_digest()
					m.valid_hits+=1
					fired()
		"aura":
			# 无痕
			if rank>=3:
				tier = 3
				clause = 315300
				if same and (now-float(getv("shot",m.since))>=2.):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
		"shot":
			# 无痕
			if rank>=3:
				tier = 3
				clause = 315301
				if same and (now-float(getv("shot",m.since))>=2.):
					if evidence: old_state = state_digest()
					set_x("quiet")
					fired()
			# 无痕
			if rank>=3:
				tier = 3
				clause = 315302
				if same and (not skill and x.get("quiet",false)):
					if evidence: old_state = state_digest()
					alter(65.)
					set_x("twin")
					fired()
			# 无痕
			if rank>=3:
				tier = 3
				clause = 315303
				if same:
					if evidence: old_state = state_digest()
					keep("shot",now)
					fired(true)
			# 静默猎手
			if rank>=4:
				tier = 4
				clause = 315400
				if same and (skill and single() and x.get("quiet",false)):
					if evidence: old_state = state_digest()
					set_x("opening")
					fired()


# 夜半
func _char_476_blkngt(key: String) -> void:
	match key:
		"petDie":
			# 夜行
			if rank>=2:
				tier = 2
				clause = 316200
				if same and (not x.expired):
					if evidence: old_state = state_digest()
					after(8.,"pulse",o,0.,"waken")
					fired()
			# 守梦
			if rank>=4:
				tier = 4
				clause = 316400
				if same and (skill and not x.expired):
					if evidence: old_state = state_digest()
					good_dream()
					fired()
		"timer":
			# 夜行
			if rank>=2:
				tier = 2
				clause = 316201
				if same and (tag=="waken"):
					if evidence: old_state = state_digest()
					place_beast()
					fired()
		"tick":
			# 半醒
			if rank>=3:
				tier = 3
				clause = 316300
				if same:
					if evidence: old_state = state_digest()
					sleep_beast()
					fired()
		"contactPet":
			# 半醒
			if rank>=3:
				tier = 3
				clause = 316301
				if same:
					if evidence: old_state = state_digest()
					o["still"]=now
					fired()
		"petHurt":
			# 半醒
			if rank>=3:
				tier = 3
				clause = 316302
				if same and (o.get("sleeping",false)):
					if evidence: old_state = state_digest()
					o["sleeping"]=false
					o["still"]=now
					mark(f,"wake")
					fired()
		"pet":
			# 半醒
			if rank>=3:
				tier = 3
				clause = 316303
				if same and (eat(f,"wake")):
					if evidence: old_state = state_digest()
					ph(f,60.)
					fired()


# 夏栎
func _char_492_quercu(key: String) -> void:
	match key:
		"aura":
			# 丛林的荫庇
			if rank>=2:
				tier = 2
				clause = 317200
				if same:
					if evidence: old_state = state_digest()
					shelter_high()
					fired()
		"tick":
			# 大地的慈悲
			if rank>=3:
				tier = 3
				clause = 317300
				if same:
					if evidence: old_state = state_digest()
					switch_high()
					fired()
			# 林荫续航
			if rank>=4:
				tier = 4
				clause = 317401
				if same:
					if evidence: old_state = state_digest()
					high_leave()
					fired(true)
		"heal":
			# 林荫续航
			if rank>=4:
				tier = 4
				clause = 317400
				if same and (before(u)<=.7 and hp(u)>.7):
					if evidence: old_state = state_digest()
					mark(u,"above")
					fired()


# 见行者
func _char_4036_forcer(key: String) -> void:
	match key:
		"deal":
			# 技巧射击
			if rank>=2:
				tier = 2
				clause = 318200
				if same and (p.heavy(f) or p.weight(f)>=3):
					if evidence: old_state = state_digest()
					set_x("pen",25.)
					fired()
		"shot":
			# 护身射击
			if rank>=3:
				tier = 3
				clause = 318300
				if same and (not skill and use("ward")):
					if evidence: old_state = state_digest()
					set_x("ward")
					fired()
		"hit":
			# 护身射击
			if rank>=3:
				tier = 3
				clause = 318301
				if same and (x.get("shot",{}).get("ward",false)):
					if evidence: old_state = state_digest()
					wall_tap()
					fired()
		"volley":
			# 护身射击
			if rank>=3:
				tier = 3
				clause = 318302
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("ward")
					fired()
		"push":
			# 二次借力
			if rank>=4:
				tier = 4
				clause = 318400
				if same and (skill):
					if evidence: old_state = state_digest()
					wall_ripple()
					fired()


# 风丸
func _char_4016_kazema(key: String) -> void:
	match key:
		"switch":
			# 折纸生花
			if rank>=2:
				tier = 2
				clause = 319200
				if same and (tag=="doll"):
					if evidence: old_state = state_digest()
					paper_double()
					fired()
		"shot":
			# 纸艺·迅击
			if rank>=3:
				tier = 3
				clause = 319300
				if same and (contact and use("paper")):
					if evidence: old_state = state_digest()
					alter(170.)
					set_x("paper")
					fired()
		"touch":
			# 纸艺·迅击
			if rank>=3:
				tier = 3
				clause = 319301
				if same and (x.get("shot",{}).get("paper",false)):
					if evidence: old_state = state_digest()
					paper_cost()
					fired()
			# 纸艺·迅击
			if rank>=3:
				tier = 3
				clause = 319302
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("paper")
					fired()
		"lethal":
			# 折纸接替
			if rank>=4:
				tier = 4
				clause = 319400
				if same and (x.hostile and skill and not m.used_puppet and not pets().is_empty()):
					if evidence: old_state = state_digest()
					m["origami"]=pos(pets()[0])
					take_over()
					fired()
