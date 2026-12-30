extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		0: _char_123_fang(key)
		1: _char_240_wyvern(key)
		2: _char_192_falco(key)
		3: _char_208_melan(key)
		4: _char_209_ardign(key)
		5: _char_122_beagle(key)
		6: _char_124_kroos(key)
		7: _char_211_adnach(key)
		8: _char_121_lava(key)
		9: _char_120_hibisc(key)
		10: _char_212_ansel(key)
		11: _char_210_stward(key)
		12: _char_278_orchid(key)
		13: _char_282_catap(key)
		14: _char_283_midn(key)
		15: _char_281_popka(key)


# 芬
func _char_123_fang(key: String) -> void:
	match key:
		"deploy":
			# 廉价先遣
			if rank>=2:
				tier = 2
				clause = 200
				if not same and (battle()):
					if evidence: old_state = state_digest()
					sp(a)
					fired()
			# 报到号令
			if rank>=3:
				tier = 3
				clause = 300
				if not same and (battle()):
					if evidence: old_state = state_digest()
					trickle()
					fired()
			# 二次先遣
			if rank>=4:
				tier = 4
				clause = 400
				if same and (arrivals==2 and b.command_saved and battle()):
					if evidence: old_state = state_digest()
					claim_order()
					fired()
		"cast":
			# 二次先遣
			if rank>=4:
				tier = 4
				clause = 401
				if same and (arrivals>=2 and b.command_saved and battle()):
					if evidence: old_state = state_digest()
					claim_order()
					fired()
		"death":
			# 二次先遣
			if rank>=4:
				tier = 4
				clause = 402
				if same and (war.get("order",false) and battle("spent")):
					if evidence: old_state = state_digest()
					haste_return(3.)
					fired()


# 香草
func _char_240_wyvern(key: String) -> void:
	match key:
		"body":
			# 枪尖先行
			if rank>=2:
				tier = 2
				clause = 1200
				if same and (grounded() and once()):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
			# 轮替执勤
			if rank>=4:
				tier = 4
				clause = 1401
				if same and (war.get("second",0)==arrivals and grounded() and once()):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
		"deploy":
			# 援护入队
			if rank>=3:
				tier = 3
				clause = 1300
				if teammate() and (skill and single()):
					if evidence: old_state = state_digest()
					guard(a,4.,"ph")
					fired()
		"cast":
			# 轮替执勤
			if rank>=4:
				tier = 4
				clause = 1400
				if same and (x.get("afford",false) and battle()):
					if evidence: old_state = state_digest()
					war["second"]=arrivals+1
					fired(true)


# 翎羽
func _char_192_falco(key: String) -> void:
	match key:
		"kill":
			# 终结回收
			if rank>=2:
				tier = 2
				clause = 2200
				if same:
					if evidence: old_state = state_digest()
					flag("advance")
					fired()
		"deploy":
			# 终结回收
			if rank>=2:
				tier = 2
				clause = 2201
				if teammate() and (use("advance")):
					if evidence: old_state = state_digest()
					sp(a)
					fired()
		"death":
			# 退守整备
			if rank>=3:
				tier = 3
				clause = 2300
				if same and (battle() and use("advance")):
					if evidence: old_state = state_digest()
					sp(partner("charge","sp"))
					fired()
		"cast":
			# 俯冲追刺
			if rank>=4:
				tier = 4
				clause = 2400
				if same and (has_target(ahead(1.))):
					if evidence: old_state = state_digest()
					ph(ahead(1.),100)
					fired()


# 玫兰莎
func _char_208_melan(key: String) -> void:
	match key:
		"deal":
			# 单挑
			if rank>=2:
				tier = 2
				clause = 3200
				if same and (contact and alone(f)):
					if evidence: old_state = state_digest()
					boost_hit(30)
					mark(f,"lone")
					fired()
		"hit":
			# 单挑
			if rank>=2:
				tier = 2
				clause = 3201
				if same and (marked(f,"lone") and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"duel")
					fired(true)
			# 赴约
			if rank>=3:
				tier = 3
				clause = 3301
				if same and (marked(f,"duel")):
					if evidence: old_state = state_digest()
					eat(f,"duel")
					fired(true)
		"touch":
			# 赴约
			if rank>=3:
				tier = 3
				clause = 3300
				if same and (marked(f,"old")):
					if evidence: old_state = state_digest()
					halt(f,.4)
					eat(f,"old")
					fired()
			# 迎战
			if rank>=4:
				tier = 4
				clause = 3401
				if same and (skill and marked(f,"hold")):
					if evidence: old_state = state_digest()
					halt(f,.4)
					mark(f,"lone")
					fired()
		"body":
			# 赴约
			if rank>=3:
				tier = 3
				clause = 3302
				if same and (marked(f,"lone")):
					if evidence: old_state = state_digest()
					mark(f,"old")
					eat(f,"lone")
					fired(true)
		"cast":
			# 迎战
			if rank>=4:
				tier = 4
				clause = 3400
				if same and (has_target(prior("lone"))):
					if evidence: old_state = state_digest()
					unique(prior("lone"),"hold")
					fired()


# 卡缇
func _char_209_ardign(key: String) -> void:
	match key:
		"heal":
			# 回盾
			if rank>=2:
				tier = 2
				clause = 4200
				if same and (owner_is(u) and spill()>0.):
					if evidence: old_state = state_digest()
					shield(m,minf(spill(),m.hp_max*.1),99999.,"ph",1)
					fired()
		"block":
			# 交接
			if rank>=3:
				tier = 3
				clause = 4300
				if same and (not arts and owner_is(u) and has_target(ally("other","low",1.)) and delay(4.)):
					if evidence: old_state = state_digest()
					shield(ally("other","low",1.),minf(raw,m.hp_max*.05),99999.,"ph",1)
					fired()
		"hurt":
			# 返场包扎
			if rank>=4:
				tier = 4
				clause = 4400
				if same and (arrivals==2 and hp()>0. and once()):
					if evidence: old_state = state_digest()
					self_life(10)
					fired()


# 米格鲁
func _char_122_beagle(key: String) -> void:
	match key:
		"touch":
			# 拦住第二人
			if rank>=2:
				tier = 2
				clause = 5200
				if same and (skill and has_target(close_to(f,.7,"ground"))):
					if evidence: old_state = state_digest()
					status(close_to(f,.7,"ground"),"taunt",maxf(.1,m.active_until-now))
					fired()
		"tick":
			# 预备盾
			if rank>=3:
				tier = 3
				clause = 5300
				if same and (not skill and now-last_physical>=1.5 and not has("brace")):
					if evidence: old_state = state_digest()
					flag("brace")
					fired()
		"incoming":
			# 预备盾
			if rank>=3:
				tier = 3
				clause = 5301
				if same and (not arts and use("brace")):
					if evidence: old_state = state_digest()
					lower(m.def)
					last_physical=now
					flag("blocked",.01)
					fired()
			# 掩护尾员
			if rank>=4:
				tier = 4
				clause = 5400
				if same and (not arts and use("blocked")):
					if evidence: old_state = state_digest()
					guard_one(ally("other","near",1.),50,2.)
					fired()


# 克洛丝
func _char_124_kroos(key: String) -> void:
	match key:
		"shot":
			# 要害瞄准
			if rank>=2:
				tier = 2
				clause = 6200
				if same and (roll(20)):
					if evidence: old_state = state_digest()
					alter(150)
					set_x("critical")
					fired()
			# 接箭
			if rank>=3:
				tier = 3
				clause = 6300
				if same and (x.boosted):
					if evidence: old_state = state_digest()
					set_x("retarget")
					fired(true)
			# 掩护射位
			if rank>=4:
				tier = 4
				clause = 6401
				if same and (eat(f,"scope") and not x.has("critical")):
					if evidence: old_state = state_digest()
					alter(150)
					set_x("critical")
					fired()
		"retarget":
			# 接箭
			if rank>=3:
				tier = 3
				clause = 6301
				if same:
					if evidence: old_state = state_digest()
					mark(f,"follow",.12)
					fired()
		"body":
			# 掩护射位
			if rank>=4:
				tier = 4
				clause = 6400
				if (linked(a) and ball() and view(f)):
					if evidence: old_state = state_digest()
					mark(f,"scope",1.)
					fired()


# 安德切尔
func _char_211_adnach(key: String) -> void:
	match key:
		"hit":
			# 点名
			if rank>=2:
				tier = 2
				clause = 7200
				if same and (condition(f,"ranged")):
					if evidence: old_state = state_digest()
					unique(f,"sight",2.)
					fired()
		"aim":
			# 同队集火
			if rank>=3:
				tier = 3
				clause = 7300
				if (linked(a) and role(a,"狙击") and has_target(choose_mark("sight"))):
					if evidence: old_state = state_digest()
					aim_mark("sight",true)
					fired()
		"cast":
			# 压制射击
			if rank>=4:
				tier = 4
				clause = 7400
				if same and (seen(prior("sight"))):
					if evidence: old_state = state_digest()
					ph(prior("sight"),75)
					fired()


# 炎熔
func _char_121_lava(key: String) -> void:
	match key:
		"deploy":
			# 首轮咏唱
			if rank>=2:
				tier = 2
				clause = 8200
				if same and (arrivals==1):
					if evidence: old_state = state_digest()
					flag("first")
					fired()
		"tick":
			# 首轮咏唱
			if rank>=2:
				tier = 2
				clause = 8201
				if same and (has("first") and can_act() and has_target(target()) and use("first")):
					if evidence: old_state = state_digest()
					strike_again("splash")
					fired()
			# 返场火花
			if rank>=4:
				tier = 4
				clause = 8401
				if same and (war.get("again",0)==arrivals and has_target(target()) and once()):
					if evidence: old_state = state_digest()
					strike_again("splash",50)
					fired()
		"volley":
			# 爆点接力
			if rank>=3:
				tier = 3
				clause = 8300
				if same and (count_hits()>=2 and has_target(partner("术师")) and delay(3.)):
					if evidence: old_state = state_digest()
					early(partner("术师"),.5)
					fired()
		"death":
			# 返场火花
			if rank>=4:
				tier = 4
				clause = 8400
				if same and (battle()):
					if evidence: old_state = state_digest()
					war["again"]=arrivals+1
					fired(true)


# 芙蓉
func _char_120_hibisc(key: String) -> void:
	match key:
		"heal":
			# 复诊
			if rank>=2:
				tier = 2
				clause = 9200
				if same and (not owner_is(u) and injured(u)):
					if evidence: old_state = state_digest()
					after(2.,"heal",u,25.,"",0.,1,"visit")
					fired()
			# 备用营养餐
			if rank>=3:
				tier = 3
				clause = 9301
				if same and (not owner_is(u) and not marked(u,"meal") and use("meal")):
					if evidence: old_state = state_digest()
					mark(u,"meal")
					fired()
		"tick":
			# 备用营养餐
			if rank>=3:
				tier = 3
				clause = 9300
				if same and (not has("meal") and over(2.85,can_act() and injured_allies().is_empty())):
					if evidence: old_state = state_digest()
					flag("meal")
					fired()
			# 返场巡诊
			if rank>=4:
				tier = 4
				clause = 9401
				if same and (can_act() and has_target(ally("@walk range heal"))):
					if evidence: old_state = state_digest()
					extra_care(ally("@walk range heal"))
					fired()
		"hurt":
			# 备用营养餐
			if rank>=3:
				tier = 3
				clause = 9302
				if not same and (hp(a)>0. and eat(a,"meal")):
					if evidence: old_state = state_digest()
					heal(a,40)
					fired()
		"deploy":
			# 返场巡诊
			if rank>=4:
				tier = 4
				clause = 9400
				if not same and (not fresh(a) and battle()):
					if evidence: old_state = state_digest()
					mark(a,"walk")
					fired()


# 安赛尔
func _char_212_ansel(key: String) -> void:
	match key:
		"heal":
			# 复选
			if rank>=2:
				tier = 2
				clause = 10200
				if same and (raw>0. and inc("counter",3)>=3 and has_target(patient(999.,{},u,"range"))):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},u,"range"),50)
					put("counter",0)
					fired()
			# 远端会诊
			if rank>=3:
				tier = 3
				clause = 10300
				if same and (skill and not view(u) and single()):
					if evidence: old_state = state_digest()
					after(2.,"heal",u,30)
					fired()
		"finish":
			# 交班
			if rank>=4:
				tier = 4
				clause = 10400
				if same and (val("counter")>0):
					if evidence: old_state = state_digest()
					put("counter",3)
					fired()


# 史都华德
func _char_210_stward(key: String) -> void:
	match key:
		"hit":
			# 问甲
			if rank>=2:
				tier = 2
				clause = 11200
				if same and (not strong() and is_same(f,target("range","def"))):
					if evidence: old_state = state_digest()
					unique(f,"armor",2.)
					fired()
			# 联合破甲
			if rank>=3:
				tier = 3
				clause = 11301
				if (linked(a) and role(a,"术师") and (not same or strong()) and eat(f,"armor")):
					if evidence: old_state = state_digest()
					refund()
					mark(f,"broke",.01)
					fired()
		"aim":
			# 联合破甲
			if rank>=3:
				tier = 3
				clause = 11300
				if (linked(a) and role(a,"术师") and has_target(choose_mark("armor"))):
					if evidence: old_state = state_digest()
					aim_mark("armor")
					fired()
		"kill":
			# 穿隙
			if rank>=4:
				tier = 4
				clause = 11400
				if same and (strong() and marked(f,"broke") and single()):
					if evidence: old_state = state_digest()
					ar(ahead(1.,2.,f,"","def"),50)
					fired()


# 梓兰
func _char_278_orchid(key: String) -> void:
	match key:
		"hit":
			# 接力减速
			if rank>=2:
				tier = 2
				clause = 12200
				if same and (last_enemy!=nfoe() and has_target(last())):
					if evidence: old_state = state_digest()
					halt(last(),.4)
					mark(last(),"slow",.4)
					fired()
			# 接力减速
			if rank>=2:
				tier = 2
				clause = 12201
				if same:
					if evidence: old_state = state_digest()
					mark(f,"slow",.4)
					fired(true)
		"tick":
			# 观测施法
			if rank>=3:
				tier = 3
				clause = 12300
				if same and (not foes("@slow !range").is_empty() and delay(3.)):
					if evidence: old_state = state_digest()
					early(m,99.)
					fired()
		"touch":
			# 协调拦截
			if rank>=4:
				tier = 4
				clause = 12400
				if not same and (eat(f,"slow") and condition(f,"halt")):
					if evidence: old_state = state_digest()
					longer(f,"halt",.3)
					fired()


# 空爆
func _char_282_catap(key: String) -> void:
	match key:
		"volley":
			# 多目标装药
			if rank>=2:
				tier = 2
				clause = 13200
				if same and (use("fuse") and not f.is_empty()):
					if evidence: old_state = state_digest()
					splash(.7,40)
					fired()
			# 多目标装药
			if rank>=2:
				tier = 2
				clause = 13201
				if same and (count_hits()>=2):
					if evidence: old_state = state_digest()
					flag("fuse")
					fired()
			# 单兵定点
			if rank>=4:
				tier = 4
				clause = 13400
				if same and (skill and count_hits()==1):
					if evidence: old_state = state_digest()
					flag("fuse")
					fired()
		"hit":
			# 引导轰击
			if rank>=3:
				tier = 3
				clause = 13300
				if same and (main_target() and marked(f,"previous")):
					if evidence: old_state = state_digest()
					mark(f,"primer",2.)
					fired()
			# 引导轰击
			if rank>=3:
				tier = 3
				clause = 13301
				if same and (main_target()):
					if evidence: old_state = state_digest()
					unique(f,"previous")
					fired(true)
		"touch":
			# 引导轰击
			if rank>=3:
				tier = 3
				clause = 13302
				if not same and (eat(f,"primer")):
					if evidence: old_state = state_digest()
					splash(.8,40)
					fired()


# 月见夜
func _char_283_midn(key: String) -> void:
	match key:
		"tick":
			# 远招
			if rank>=2:
				tier = 2
				clause = 14200
				if same and (prepared() and not skill and not engaged() and (has_target(ahead(2.,1.,{},"ground")) or rank>=4 and has_target(ahead(2.)))):
					if evidence: old_state = state_digest()
					broadside()
					fired()
		"touch":
			# 远近相接
			if rank>=3:
				tier = 3
				clause = 14300
				if same and (eat(f,"lance")):
					if evidence: old_state = state_digest()
					ar(f,50)
					fired()
		"aim":
			# 掩护空路
			if rank>=4:
				tier = 4
				clause = 14400
				if same and (skill and has_target(aim_for("flying"))):
					if evidence: old_state = state_digest()
					focus(aim_for("flying"))
					fired()


# 泡普卡
func _char_281_popka(key: String) -> void:
	match key:
		"volley":
			# 拖锯
			if rank>=2:
				tier = 2
				clause = 15200
				if same and (count_hits()>=2):
					if evidence: old_state = state_digest()
					halt(far_hit(),.6)
					fired()
			# 护住握柄
			if rank>=3:
				tier = 3
				clause = 15300
				if same and (count_hits()>=2):
					if evidence: old_state = state_digest()
					flag("brace")
					fired()
			# 收锯
			if rank>=4:
				tier = 4
				clause = 15401
				if same and (x.contact and use("return") and count_hits()==1):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
		"incoming":
			# 护住握柄
			if rank>=3:
				tier = 3
				clause = 15301
				if same and (not arts and use("brace")):
					if evidence: old_state = state_digest()
					alter(50)
					fired()
		"finish":
			# 收锯
			if rank>=4:
				tier = 4
				clause = 15400
				if same:
					if evidence: old_state = state_digest()
					flag("return")
					fired(true)
