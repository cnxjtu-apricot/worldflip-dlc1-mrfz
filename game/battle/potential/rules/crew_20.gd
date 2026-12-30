extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		320: _char_4045_heidi(key)
		321: _char_4040_rockr(key)
		322: _char_433_windft(key)
		323: _char_4043_erato(key)
		324: _char_4047_pianst(key)
		325: _char_1024_hbisc2(key)
		326: _char_135_halo(key)
		327: _char_1027_greyy2(key)
		328: _char_4054_malist(key)
		329: _char_497_ctable(key)
		330: _char_4032_provs(key)
		331: _char_4066_highmo(key)
		332: _char_157_dagda(key)
		333: _char_4071_peper(key)
		334: _char_466_qanik(key)
		335: _char_4014_lunacu(key)


# 海蒂
func _char_4045_heidi(key: String) -> void:
	match key:
		"hurt":
			# 机敏的反抗者
			if rank>=2:
				tier = 2
				clause = 320200
				if not same and (not skill and view(a) and once(a)):
					if evidence: old_state = state_digest()
					buff(a,"def",10.,1.)
					fired()
		"deal":
			# 机敏的反抗者
			if rank>=2:
				tier = 2
				clause = 320201
				if not same and (skill and view(a,true) and single(a)):
					if evidence: old_state = state_digest()
					alter(110.)
					fired()
		"cast":
			# 虚构故事·怒士
			if rank>=3:
				tier = 3
				clause = 320300
				if same:
					if evidence: old_state = state_digest()
					trade_contact()
					fired()
		"hit":
			# 虚构故事·怒士
			if rank>=3:
				tier = 3
				clause = 320301
				if not same and (eat(a,"tell")):
					if evidence: old_state = state_digest()
					immediate(f,power()*.35,arts)
					fired()
		"finish":
			# 故事余音
			if rank>=4:
				tier = 4
				clause = 320400
				if same:
					if evidence: old_state = state_digest()
					book_end()
					fired()
		"aura":
			# 故事余音
			if rank>=4:
				tier = 4
				clause = 320401
				if same and (not skill):
					if evidence: old_state = state_digest()
					keep_contact()
					fired()


# 洛洛
func _char_4040_rockr(key: String) -> void:
	match key:
		"tick":
			# 立于磐石
			if rank>=2:
				tier = 2
				clause = 321200
				if same and (val("rock")<3 and period(5.)):
					if evidence: old_state = state_digest()
					inc("rock",3)
					fired()
		"aura":
			# 立于磐石
			if rank>=2:
				tier = 2
				clause = 321201
				if same and (val("rock")>0):
					if evidence: old_state = state_digest()
					aura(m,"atk",val("rock")*3.)
					fired()
		"pulse":
			# 战术咏唱·γ型
			if rank>=3:
				tier = 3
				clause = 321300
				if same and (tag=="unit" and val("rock")==3 and take("rock")):
					if evidence: old_state = state_digest()
					m["cut_seconds"]=.4
					fired()
		"cast":
			# 提前收束
			if rank>=4:
				tier = 4
				clause = 321400
				if same:
					if evidence: old_state = state_digest()
					m["relay_cut"]=true
					fired()
		"finish":
			# 提前收束
			if rank>=4:
				tier = 4
				clause = 321401
				if same:
					if evidence: old_state = state_digest()
					m.erase("relay_cut")
					fired()


# 掠风
func _char_433_windft(key: String) -> void:
	match key:
		"deploy":
			# 共进
			if rank>=2:
				tier = 2
				clause = 322200
				if same:
					if evidence: old_state = state_digest()
					m["two_cells"]=true
					fired()
		"touch":
			# 此身为筑
			if rank>=3:
				tier = 3
				clause = 322300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("cell")
					fired()
		"shot":
			# 此身为筑
			if rank>=3:
				tier = 3
				clause = 322301
				if same and (contact and use("cell")):
					if evidence: old_state = state_digest()
					cell_charge()
					fired()
		"finish":
			# 换电
			if rank>=4:
				tier = 4
				clause = 322400
				if same:
					if evidence: old_state = state_digest()
					rewire_cell()
					fired()


# 埃拉托
func _char_4043_erato(key: String) -> void:
	match key:
		"deploy":
			# 琴音入梦
			if rank>=2:
				tier = 2
				clause = 323200
				if same:
					if evidence: old_state = state_digest()
					m["dream_contact"]=true
					fired()
		"deal":
			# 琴音入梦
			if rank>=2:
				tier = 2
				clause = 323201
				if same and (condition(f,"sleep")):
					if evidence: old_state = state_digest()
					set_x("pen",40.)
					fired()
		"shot":
			# 安眠旋律
			if rank>=3:
				tier = 3
				clause = 323300
				if same and (not skill and use("song")):
					if evidence: old_state = state_digest()
					status(f,"sleep",1.)
					alter(140.)
					fired()
		"volley":
			# 安眠旋律
			if rank>=3:
				tier = 3
				clause = 323301
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("song")
					fired()
		"hit":
			# 伴奏
			if rank>=4:
				tier = 4
				clause = 323400
				if same and (skill and single() and condition(f,"sleep")):
					if evidence: old_state = state_digest()
					mark(f,"echo")
					fired()
		"tick":
			# 伴奏
			if rank>=4:
				tier = 4
				clause = 323401
				if same:
					if evidence: old_state = state_digest()
					sleepy_song()
					fired()


# 车尔尼
func _char_4047_pianst(key: String) -> void:
	match key:
		"hurt":
			# 回声
			if rank>=2:
				tier = 2
				clause = 324200
				if same and (arts and has_target(f)):
					if evidence: old_state = state_digest()
					ar(f,60.)
					fired()
			# 纷飞十指
			if rank>=3:
				tier = 3
				clause = 324300
				if same and (arts and has_target(f)):
					if evidence: old_state = state_digest()
					flag("chord")
					fired()
			# 对答
			if rank>=4:
				tier = 4
				clause = 324400
				if same and (skill and arts and has_target(f) and single()):
					if evidence: old_state = state_digest()
					unique(f,"echo")
					per_cast["record"]=true
					fired()
		"touch":
			# 纷飞十指
			if rank>=3:
				tier = 3
				clause = 324301
				if same and (not skill and use("chord")):
					if evidence: old_state = state_digest()
					ar(f,40.)
					boon("res",10.,2.)
					fired()
		"finish":
			# 对答
			if rank>=4:
				tier = 4
				clause = 324401
				if same and (per_cast.has("record") and near(prior("echo"),2.) and has_target(prior("echo"))):
					if evidence: old_state = state_digest()
					ar(prior("echo"),190.+m.echo_count*20.)
					fired()


# 濯尘芙蓉
func _char_1024_hbisc2(key: String) -> void:
	match key:
		"hit":
			# 朝开夕落
			if rank>=2:
				tier = 2
				clause = 325200
				if same and (not skill and x.basic):
					if evidence: old_state = state_digest()
					status(f,"vulnArts",2.,10.)
					mark(f,"sick",2.)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 325300
				if not same and (arts and marked(f,"sick") and delay(3.,f)):
					if evidence: old_state = state_digest()
					flag("aid")
					fired()
		"offer":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 325301
				if same and (use("aid")):
					if evidence: old_state = state_digest()
					bonus(power()*.4)
					fired()
		"supply":
			# 双生花
			if rank>=4:
				tier = 4
				clause = 325400
				if same and (skill and x.has("list")):
					if evidence: old_state = state_digest()
					care_neighbour()
					fired()


# 星源
func _char_135_halo(key: String) -> void:
	match key:
		"tick":
			# 科研热忱
			if rank>=2:
				tier = 2
				clause = 326200
				if same and (val("study")<3 and period(5.)):
					if evidence: old_state = state_digest()
					inc("study",3)
					fired()
		"aura":
			# 科研热忱
			if rank>=2:
				tier = 2
				clause = 326201
				if same and (val("study")>0):
					if evidence: old_state = state_digest()
					aura(m,"haste",4.*val("study"))
					fired()
		"shot":
			# 双端导流
			if rank>=3:
				tier = 3
				clause = 326300
				if same and (not skill and has("coil") and has_target(target("range","near",f)) and use("coil")):
					if evidence: old_state = state_digest()
					twin_coil()
					fired()
		"volley":
			# 双端导流
			if rank>=3:
				tier = 3
				clause = 326301
				if same and (not skill and val("study")>=3 and every(3)):
					if evidence: old_state = state_digest()
					flag("coil")
					fired()
			# 交点
			if rank>=4:
				tier = 4
				clause = 326401
				if same and (skill):
					if evidence: old_state = state_digest()
					arc_end()
					fired()
		"hit":
			# 交点
			if rank>=4:
				tier = 4
				clause = 326400
				if same and (skill):
					if evidence: old_state = state_digest()
					arc_track()
					fired(true)


# 承曦格雷伊
func _char_1027_greyy2(key: String) -> void:
	match key:
		"hit":
			# 窃光链缚
			if rank>=2:
				tier = 2
				clause = 327200
				if same and (not skill and x.basic and not x.shot.has(key_of(f)) and roll(40.)):
					if evidence: old_state = state_digest()
					halt(f,.7)
					mark(f,"touched",.7)
					fired()
			# 窃光链缚
			if rank>=2:
				tier = 2
				clause = 327201
				if same and (x.basic):
					if evidence: old_state = state_digest()
					x.shot[key_of(f)]=true
					fired(true)
		"volley":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 327300
				if same and (not skill and condition(f,"halt") and cycle_target("slow",2)):
					if evidence: old_state = state_digest()
					early(m,.35)
					flag("fast")
					fired()
		"shot":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 327301
				if same and (not skill and use("fast")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
		"tick":
			# 电场捕捉
			if rank>=4:
				tier = 4
				clause = 327400
				if same and (skill):
					if evidence: old_state = state_digest()
					speed_bolt()
					fired()


# 至简
func _char_4054_malist(key: String) -> void:
	match key:
		"deal":
			# 忽有所悟
			if rank>=2:
				tier = 2
				clause = 328200
				if same and (x.basic and roll(25.)):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("lucky")
					fired()
		"hit":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 328300
				if same and (x.get("lucky",false) and x.boosted and round_once()):
					if evidence: old_state = state_digest()
					flag("tick")
					fired()
			# 独具慧眼
			if rank>=4:
				tier = 4
				clause = 328400
				if same and (x.boosted and x.get("lucky",false) and x.shot.get("pulse_no",0)==0 and not x.shot.get("transfer",false) and not around(f,1.,"",f).is_empty()):
					if evidence: old_state = state_digest()
					x.shot["shift"]=select(around(f,1.,"",f),"near",at).id
					x.shot["transfer"]=true
					fired()
		"volley":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 328301
				if same and (x.boosted and use("tick")):
					if evidence: old_state = state_digest()
					early(m,.5)
					fired()


# 晓歌
func _char_497_ctable(key: String) -> void:
	match key:
		"aura":
			# 万全
			if rank>=2:
				tier = 2
				clause = 329200
				if same and (not engaged()):
					if evidence: old_state = state_digest()
					aura(m,"haste",12.)
					fired()
		"touch":
			# 万全
			if rank>=2:
				tier = 2
				clause = 329201
				if same and (m.meet.get(nfoe(),0.)>now and delay(.5,f)):
					if evidence: old_state = state_digest()
					ph(f,40.)
					fired()
			# 观火
			if rank>=3:
				tier = 3
				clause = 329300
				if same and (inc("intel",4)==3):
					if evidence: old_state = state_digest()
					sp(ally("team other charge","sp"))
					fired()
		"hit":
			# 隐蔽补给
			if rank>=4:
				tier = 4
				clause = 329400
				if same and (skill and x.basic and m.get("ammo_spent",0)==0 and single() and killed):
					if evidence: old_state = state_digest()
					sp(ally("team other charge","sp"))
					fired()


# 但书
func _char_4032_provs(key: String) -> void:
	match key:
		"deploy":
			# 卡西米尔法律专精
			if rank>=2:
				tier = 2
				clause = 330200
				if same:
					if evidence: old_state = state_digest()
					friend_law()
					fired()
		"tick":
			# 纠纷起诉
			if rank>=3:
				tier = 3
				clause = 330300
				if same:
					if evidence: old_state = state_digest()
					travel_counter(420.,"case")
					fired(true)
		"shot":
			# 纠纷起诉
			if rank>=3:
				tier = 3
				clause = 330301
				if same and (not skill and take("case")):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("case")
					fired()
		"status":
			# 纠纷起诉
			if rank>=3:
				tier = 3
				clause = 330302
				if same and (not skill and p_status_shot("case")):
					if evidence: old_state = state_digest()
					longer(f,"halt",.4)
					fired()
		"touch":
			# 协同举证
			if rank>=4:
				tier = 4
				clause = 330400
				if not same and (skill and marked(a,"law") and condition(f,"silence") and single()):
					if evidence: old_state = state_digest()
					longer(f,"silence",.5)
					fired()


# 海沫
func _char_4066_highmo(key: String) -> void:
	match key:
		"volley":
			# 收割，给养
			if rank>=2:
				tier = 2
				clause = 331200
				if same and (contact and count_hits()>0):
					if evidence: old_state = state_digest()
					replenish(m,power()*.15*mini(2,count_hits()))
					fired()
		"touch":
			# 回首，断舍
			if rank>=3:
				tier = 3
				clause = 331300
				if same and (every(4)):
					if evidence: old_state = state_digest()
					after(.1,"pulse",f,60.,"again")
					fired()
			# 残波
			if rank>=4:
				tier = 4
				clause = 331401
				if same and (use("clear")):
					if evidence: old_state = state_digest()
					replenish(m,power()*.15)
					fired()
		"timer":
			# 回首，断舍
			if rank>=3:
				tier = 3
				clause = 331301
				if same and (tag=="again"):
					if evidence: old_state = state_digest()
					reap_again()
					fired()
		"kill":
			# 残波
			if rank>=4:
				tier = 4
				clause = 331400
				if not same and (skill and near(f,1.)):
					if evidence: old_state = state_digest()
					flag("clear")
					fired()


# 达格达
func _char_157_dagda(key: String) -> void:
	match key:
		"kill":
			# 帮派精神
			if rank>=2:
				tier = 2
				clause = 332200
				if (not party("glasgow",1.,f).is_empty()):
					if evidence: old_state = state_digest()
					inc("gang",3)
					fired()
		"critical":
			# 帮派精神
			if rank>=2:
				tier = 2
				clause = 332201
				if same and (val("gang")>0):
					if evidence: old_state = state_digest()
					ph(f,val("gang")*10.)
					flag("crit",.05)
					put("gang",0)
					fired()
			# 街头应援
			if rank>=4:
				tier = 4
				clause = 332400
				if same and (skill and use("crit")):
					if evidence: old_state = state_digest()
					guard(ally("other glasgow","near",1.),99999.,"ph",30.)
					fired()
		"touch":
			# 反制技巧
			if rank>=3:
				tier = 3
				clause = 332300
				if same and (use("upper")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
			# 反制技巧
			if rank>=3:
				tier = 3
				clause = 332301
				if same and (every(2)):
					if evidence: old_state = state_digest()
					flag("block")
					fired()
		"incoming":
			# 反制技巧
			if rank>=3:
				tier = 3
				clause = 332302
				if same and (not arts and use("block")):
					if evidence: old_state = state_digest()
					alter(50.)
					flag("upper")
					fired()


# 明椒
func _char_4071_peper(key: String) -> void:
	match key:
		"deploy":
			# 重点关照
			if rank>=2:
				tier = 2
				clause = 333200
				if same:
					if evidence: old_state = state_digest()
					m["care_talent"]=true
					fired()
		"heal":
			# 重点关照
			if rank>=2:
				tier = 2
				clause = 333201
				if same and (before(u)<.4 and delay(.05,u)):
					if evidence: old_state = state_digest()
					heal(u,25.)
					fired()
			# 掩护作战·γ型
			if rank>=3:
				tier = 3
				clause = 333300
				if same and (before(u)<.4):
					if evidence: old_state = state_digest()
					mark(u,"injured_before",.04)
					fired(true)
		"pulse":
			# 掩护作战·γ型
			if rank>=3:
				tier = 3
				clause = 333301
				if same and (tag=="care" and count_hits()>0):
					if evidence: old_state = state_digest()
					chain_clinic()
					fired()
			# 照看队尾
			if rank>=4:
				tier = 4
				clause = 333400
				if same and (skill and tag=="care" and count_hits()>0 and hp(line_hits().back())<.4):
					if evidence: old_state = state_digest()
					after(1.,"heal",line_hits().back(),75.)
					fired()
		"tick":
			# 掩护作战·γ型
			if rank>=3:
				tier = 3
				clause = 333302
				if same:
					if evidence: old_state = state_digest()
					visit_care()
					fired(true)


# 雪绒
func _char_466_qanik(key: String) -> void:
	match key:
		"aura":
			# 冰原生存
			if rank>=2:
				tier = 2
				clause = 334200
				if same:
					if evidence: old_state = state_digest()
					share(foes("range flying"),"arts",15.)
					fired()
		"tick":
			# 冻风
			if rank>=3:
				tier = 3
				clause = 334300
				if same:
					if evidence: old_state = state_digest()
					see_air()
					fired()
		"aim":
			# 空中瞄点
			if rank>=4:
				tier = 4
				clause = 334400
				if not same and (role(a,"速射手") and has_target(aim_for("lift"))):
					if evidence: old_state = state_digest()
					focus(aim_for("lift"),2.)
					fired()


# 子月
func _char_4014_lunacu(key: String) -> void:
	match key:
		"aura":
			# 荒野本能
			if rank>=2:
				tier = 2
				clause = 335200
				if same and (not skill and not engaged()):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
			# 再伏
			if rank>=4:
				tier = 4
				clause = 335401
				if same and (has("cloak")):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
		"cast":
			# 荒野本能
			if rank>=2:
				tier = 2
				clause = 335201
				if same:
					if evidence: old_state = state_digest()
					m.next_basic=maxf(now,m.get("weapon_return",now))
					fired()
		"tick":
			# 狩猎时刻
			if rank>=3:
				tier = 3
				clause = 335300
				if same and (over(1.,p.untargetable(m))):
					if evidence: old_state = state_digest()
					flag("hunt")
					fired()
		"shot":
			# 狩猎时刻
			if rank>=3:
				tier = 3
				clause = 335301
				if same and (has("hunt") and (skill or not p.untargetable(m)) and use("hunt")):
					if evidence: old_state = state_digest()
					alter(150.)
					fired()
			# 再伏
			if rank>=4:
				tier = 4
				clause = 335402
				if same:
					if evidence: old_state = state_digest()
					use("cloak")
					fired(true)
		"finish":
			# 再伏
			if rank>=4:
				tier = 4
				clause = 335400
				if same and (p.status(m,"hidden")):
					if evidence: old_state = state_digest()
					flag("cloak")
					fired()
