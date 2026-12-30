extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		16: _char_284_spot(key)
		17: _char_141_nights(key)
		18: _char_109_fmout(key)
		19: _char_235_jesica(key)
		20: _char_126_shotst(key)
		21: _char_118_yuki(key)
		22: _char_198_blackd(key)
		23: _char_149_scave(key)
		24: _char_290_vigna(key)
		25: _char_130_doberm(key)
		26: _char_289_gyuki(key)
		27: _char_193_frostl(key)
		28: _char_127_estell(key)
		29: _char_185_frncat(key)
		30: _char_237_gravel(key)
		31: _char_236_rope(key)


# 斑点
func _char_284_spot(key: String) -> void:
	match key:
		"heal":
			# 闪避医嘱
			if rank>=2:
				tier = 2
				clause = 16200
				if same:
					if evidence: old_state = state_digest()
					mark(u,"rx",3.)
					fired(true)
		"tick":
			# 闪避医嘱
			if rank>=2:
				tier = 2
				clause = 16201
				if same and (not party("@rx").is_empty()):
					if evidence: old_state = state_digest()
					share_smoke()
					fired()
		"incoming":
			# 闪避医嘱
			if rank>=2:
				tier = 2
				clause = 16202
				if (not arts and marked(a,"smoke") and roll(20)):
					if evidence: old_state = state_digest()
					dodge()
					eat(a,"smoke")
					mark(a,"success",.01)
					fired()
		"dodge":
			# 救护接班
			if rank>=3:
				tier = 3
				clause = 16300
				if (eat(a,"success")):
					if evidence: old_state = state_digest()
					heal(patient(1.,a,a),50)
					fired()
		"finish":
			# 守护还击
			if rank>=4:
				tier = 4
				clause = 16400
				if same:
					if evidence: old_state = state_digest()
					flag("order")
					fired(true)
		"touch":
			# 守护还击
			if rank>=4:
				tier = 4
				clause = 16401
				if same and (use("order") and has_target(recent())):
					if evidence: old_state = state_digest()
					status(select(around(recent(),1.),"near"),"taunt",1.)
					fired()


# 夜烟
func _char_141_nights(key: String) -> void:
	match key:
		"hit":
			# 雾痕
			if rank>=2:
				tier = 2
				clause = 17200
				if same and (f.get("mist_until",0.)>now and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"mist",2.)
					fired()
			# 雾痕
			if rank>=2:
				tier = 2
				clause = 17201
				if teammate() and (arts and eat(f,"mist")):
					if evidence: old_state = state_digest()
					f["mist_until"]=now+1.
					fired()
			# 赤瞳急救
			if rank>=3:
				tier = 3
				clause = 17301
				if same and (skill and arts and has("blood") and single()):
					if evidence: old_state = state_digest()
					restore(m,raw*.1)
					fired()
			# 烟幕移交
			if rank>=4:
				tier = 4
				clause = 17401
				if not same and (arts and eat(f,"spread")):
					if evidence: old_state = state_digest()
					mist(close_to(f))
					fired()
		"tick":
			# 赤瞳急救
			if rank>=3:
				tier = 3
				clause = 17300
				if same and (skill and hp()<.5):
					if evidence: old_state = state_digest()
					flag("blood",.15)
					fired(true)
		"finish":
			# 烟幕移交
			if rank>=4:
				tier = 4
				clause = 17400
				if same and (has_target(target("mist"))):
					if evidence: old_state = state_digest()
					unique(target("mist"),"spread")
					fired()


# 远山
func _char_109_fmout(key: String) -> void:
	match key:
		"deploy":
			# 占卜
			if rank>=2:
				tier = 2
				clause = 18200
				if same and (battle()):
					if evidence: old_state = state_digest()
					roll_sign()
					fired()
		"aura":
			# 占卜
			if rank>=2:
				tier = 2
				clause = 18201
				if same:
					if evidence: old_state = state_digest()
					lend_sign(m)
					fired()
			# 同读一签
			if rank>=4:
				tier = 4
				clause = 18401
				if same and (skill):
					if evidence: old_state = state_digest()
					lend_sign(ward("borrow"))
					fired()
		"tick":
			# 预备咏唱
			if rank>=3:
				tier = 3
				clause = 18300
				if same and (not has("bank") and over(2.9,prepared() and foes().is_empty())):
					if evidence: old_state = state_digest()
					flag("bank")
					fired()
		"volley":
			# 预备咏唱
			if rank>=3:
				tier = 3
				clause = 18301
				if same and (count_hits()>0 and use("bank")):
					if evidence: old_state = state_digest()
					fortune_blast()
					fired()
		"cast":
			# 同读一签
			if rank>=4:
				tier = 4
				clause = 18400
				if same and (has_target(partner())):
					if evidence: old_state = state_digest()
					unique(partner(),"borrow")
					fired()


# 杰西卡
func _char_235_jesica(key: String) -> void:
	match key:
		"body":
			# 强击弹
			if rank>=2:
				tier = 2
				clause = 19200
				if (linked(a) and ball() and every(4)):
					if evidence: old_state = state_digest()
					flag("bullet")
					fired()
		"shot":
			# 强击弹
			if rank>=2:
				tier = 2
				clause = 19201
				if same and (use("bullet")):
					if evidence: old_state = state_digest()
					alter(160)
					fired()
		"dodge":
			# 快速换匣
			if rank>=3:
				tier = 3
				clause = 19300
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					early(m,99.)
					fired()
		"cast":
			# 邻位烟幕
			if rank>=4:
				tier = 4
				clause = 19400
				if same and (has_target(ally("other","near",1.))):
					if evidence: old_state = state_digest()
					unique(ally("other","near",1.),"smog",7.)
					fired()
		"incoming":
			# 邻位烟幕
			if rank>=4:
				tier = 4
				clause = 19401
				if not same and (eat(a,"smog") and roll(75)):
					if evidence: old_state = state_digest()
					dodge()
					fired()


# 流星
func _char_126_shotst(key: String) -> void:
	match key:
		"body":
			# 裂甲箭
			if rank>=2:
				tier = 2
				clause = 20200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("arrow")
					fired(true)
		"hit":
			# 裂甲箭
			if rank>=2:
				tier = 2
				clause = 20201
				if same and (x.basic and use("arrow")):
					if evidence: old_state = state_digest()
					status(f,"reduceArmor",2.,20.)
					fired()
			# 对空接应
			if rank>=3:
				tier = 3
				clause = 20300
				if same and (condition(f,"flying")):
					if evidence: old_state = state_digest()
					unique(f,"air",2.)
					fired()
		"aim":
			# 对空接应
			if rank>=3:
				tier = 3
				clause = 20301
				if (linked(a) and not matches(a,"melee") and has_target(choose_mark("air"))):
					if evidence: old_state = state_digest()
					aim_mark("air",true)
					fired()
		"touch":
			# 碎甲传力
			if rank>=4:
				tier = 4
				clause = 20400
				if teammate() and ((condition(f,"sunder") or condition(f,"reduceArmor")) and single(f)):
					if evidence: old_state = state_digest()
					shard(f)
					fired()


# 白雪
func _char_118_yuki(key: String) -> void:
	match key:
		"shot":
			# 长程投掷
			if rank>=2:
				tier = 2
				clause = 21200
				if same and (not skill):
					if evidence: old_state = state_digest()
					throw_next()
					fired()
		"volley":
			# 重镖压阵
			if rank>=3:
				tier = 3
				clause = 21300
				if same and (count_hits()>=2):
					if evidence: old_state = state_digest()
					halt(select(line_hits(),"exit"),.4)
					fired()
		"hit":
			# 飞镖换手
			if rank>=4:
				tier = 4
				clause = 21400
				if same and (skill and round_once()):
					if evidence: old_state = state_digest()
					mark(f,"ice",1.5)
					fired(true)
		"touch":
			# 飞镖换手
			if rank>=4:
				tier = 4
				clause = 21401
				if not same and (marked(f,"ice") and condition(f,"ice") and eat(f,"ice")):
					if evidence: old_state = state_digest()
					shuriken(f)
					fired()


# 讯使
func _char_198_blackd(key: String) -> void:
	match key:
		"touch":
			# 双敌巡逻
			if rank>=2:
				tier = 2
				clause = 22200
				if same and (has_target(close_to(m,1.,"ground","far")) and around(m,1.,"ground",f).size()>0):
					if evidence: old_state = state_digest()
					status(f,"taunt",2.)
					status(select(around(m,1.,"ground",f)),"taunt",2.)
					fired()
		"rejoin":
			# 投递补给
			if rank>=3:
				tier = 3
				clause = 22300
				if same and (battle(u)):
					if evidence: old_state = state_digest()
					new_sp(u)
					fired(true)
		"deploy":
			# 投递补给
			if rank>=3:
				tier = 3
				clause = 22301
				if not same and (prepped(a)):
					if evidence: old_state = state_digest()
					prepay(a)
					fired()
		"finish":
			# 守线交班
			if rank>=4:
				tier = 4
				clause = 22400
				if same and (has_target(ally("other","low",1.))):
					if evidence: old_state = state_digest()
					guard_one(ally("other","low",1.),40)
					fired()


# 清道夫
func _char_149_scave(key: String) -> void:
	match key:
		"touch":
			# 独行路线
			if rank>=2:
				tier = 2
				clause = 23200
				if same and (marked(f,"lone")):
					if evidence: old_state = state_digest()
					mark(f,"spent",.05)
					eat(f,"lone")
					ph(f,50)
					fired()
			# 独行路线
			if rank>=2:
				tier = 2
				clause = 23201
				if same and (party("other",1.).is_empty() and not marked(f,"spent")):
					if evidence: old_state = state_digest()
					unique(f,"lone",2.)
					fired()
		"tick":
			# 会合点
			if rank>=3:
				tier = 3
				clause = 23300
				if same and (has_target(prior("lone")) and has_target(ally("other","near",1.))):
					if evidence: old_state = state_digest()
					sp(ally("other","near",1.))
					eat(prior("lone"),"lone")
					fired()
		"kill":
			# 清场信号
			if rank>=4:
				tier = 4
				clause = 23400
				if same and (skill and marked(f,"spent") and single()):
					if evidence: old_state = state_digest()
					debt(1.)
					fired()


# 红豆
func _char_290_vigna(key: String) -> void:
	match key:
		"critical":
			# 蛮力透阵
			if rank>=2:
				tier = 2
				clause = 24200
				if same and (has_target(through(f))):
					if evidence: old_state = state_digest()
					ph(through(f),60)
					fired()
		"kill":
			# 战利返还
			if rank>=3:
				tier = 3
				clause = 24300
				if same:
					if evidence: old_state = state_digest()
					flag("order")
					fired(true)
			# 重音落拍
			if rank>=4:
				tier = 4
				clause = 24400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					rebound()
					fired()
		"deploy":
			# 战利返还
			if rank>=3:
				tier = 3
				clause = 24301
				if teammate() and (use("order")):
					if evidence: old_state = state_digest()
					sp(a)
					fired()


# 杜宾
func _char_130_doberm(key: String) -> void:
	match key:
		"body":
			# 鞭梢
			if rank>=2:
				tier = 2
				clause = 25200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("whip")
					fired(true)
		"touch":
			# 鞭梢
			if rank>=2:
				tier = 2
				clause = 25201
				if same and (use("whip")):
					if evidence: old_state = state_digest()
					ph(through(f),50)
					fired()
		"hit":
			# 矫正站位
			if rank>=3:
				tier = 3
				clause = 25300
				if not same and (a.get("rarity",0)==3 and near(a,1.) and matches(a,"front") and delay(2.)):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
		"kill":
			# 毕业考
			if rank>=4:
				tier = 4
				clause = 25400
				if not same and (skill and a.get("rarity",0)==3 and single()):
					if evidence: old_state = state_digest()
					refund()
					guard_one(a,30)
					fired()


# 缠丸
func _char_289_gyuki(key: String) -> void:
	match key:
		"hurt":
			# 回身调息
			if rank>=2:
				tier = 2
				clause = 26200
				if same and (hp()>0. and hp()<.5 and battle()):
					if evidence: old_state = state_digest()
					self_life(15)
					fired()
			# 血刃还击
			if rank>=3:
				tier = 3
				clause = 26300
				if same and (skill and has_target(f) and single()):
					if evidence: old_state = state_digest()
					unique(f,"wound",2.)
					fired()
		"touch":
			# 血刃还击
			if rank>=3:
				tier = 3
				clause = 26301
				if same and (marked(f,"wound")):
					if evidence: old_state = state_digest()
					mark_left(f,"wound",3)
					ph(f,70)
					fired()
		"kill":
			# 收势缠伤
			if rank>=4:
				tier = 4
				clause = 26400
				if same and (marked(f,"creditwound")):
					if evidence: old_state = state_digest()
					self_life(getv("creditwound"))
					fired()
			# 收势缠伤
			if rank>=4:
				tier = 4
				clause = 26401
				if same and (marked(f,"wound")):
					if evidence: old_state = state_digest()
					self_life(stored("wound",f)*3)
					eat(f,"wound")
					fired()


# 霜叶
func _char_193_frostl(key: String) -> void:
	match key:
		"tick":
			# 寒霜掩护
			if rank>=2:
				tier = 2
				clause = 27200
				if same and (prepared() and not engaged() and has_target(ahead(2.)) and delay(1.5)):
					if evidence: old_state = state_digest()
					idle_fire(2.,1.5,80,"ph","snare",1.,25)
					fired()
			# 联手截击
			if rank>=4:
				tier = 4
				clause = 27401
				if same and (local.has("zones")):
					if evidence: old_state = state_digest()
					fields()
					fired(true)
		"hit":
			# 霜痕
			if rank>=3:
				tier = 3
				clause = 27300
				if same and (marked(f,"snare") and delay(3.,f)):
					if evidence: old_state = state_digest()
					status(f,"bind",.5)
					mark(f,"bind",.5)
					fired()
			# 霜痕
			if rank>=3:
				tier = 3
				clause = 27301
				if same and (skill):
					if evidence: old_state = state_digest()
					mark(f,"snare",1.)
					fired(true)
		"touch":
			# 联手截击
			if rank>=4:
				tier = 4
				clause = 27400
				if not same and (eat(f,"bind")):
					if evidence: old_state = state_digest()
					area_mark(at,.5,2.,"snare",.25,20)
					fired()


# 艾丝黛尔
func _char_127_estell(key: String) -> void:
	match key:
		"kill":
			# 近身收割
			if rank>=2:
				tier = 2
				clause = 28200
				if (near(f,1.) and hp()>=.999):
					if evidence: old_state = state_digest()
					flag("full")
					fired()
		"hurt":
			# 近身收割
			if rank>=2:
				tier = 2
				clause = 28201
				if same and (hp()>0. and use("full")):
					if evidence: old_state = state_digest()
					self_life(6)
					fired()
			# 舍身换位
			if rank>=4:
				tier = 4
				clause = 28400
				if same and (skill and hp()<.5 and single()):
					if evidence: old_state = state_digest()
					taunts(1.,2.)
					fired()
		"volley":
			# 破阵
			if rank>=3:
				tier = 3
				clause = 28300
				if same and (x.contact and count_hits()>=2):
					if evidence: old_state = state_digest()
					inflict(line_hits().slice(0,2),"halt",.5)
					fired()


# 慕斯
func _char_185_frncat(key: String) -> void:
	match key:
		"body":
			# 挠伤
			if rank>=2:
				tier = 2
				clause = 29200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("claw")
					fired(true)
		"touch":
			# 挠伤
			if rank>=2:
				tier = 2
				clause = 29201
				if same and (not skill and use("claw")):
					if evidence: old_state = state_digest()
					status(f,"weaken",3.,20)
					mark(f,"scratch",3.)
					fired()
			# 双爪刻印
			if rank>=3:
				tier = 3
				clause = 29301
				if not same and (eat(f,"double") and condition(f,"weaken")):
					if evidence: old_state = state_digest()
					longer(f,"weaken",2.)
					mark(f,"scratch",time_left(f,"weaken"))
					fired()
		"next":
			# 双爪刻印
			if rank>=3:
				tier = 3
				clause = 29300
				if same and (tag=="repeat"):
					if evidence: old_state = state_digest()
					mark(f,"double",2.)
					fired()
		"hurt":
			# 护爪
			if rank>=4:
				tier = 4
				clause = 29400
				if same and (skill and marked(f,"scratch") and single()):
					if evidence: old_state = state_digest()
					guard(m,2.,"ph")
					fired()


# 砾
func _char_237_gravel(key: String) -> void:
	match key:
		"incoming":
			# 影袭迎击
			if rank>=2:
				tier = 2
				clause = 30200
				if same and (not arts and once()):
					if evidence: old_state = state_digest()
					lower(m.def)
					fired()
			# 小个子掩护
			if rank>=3:
				tier = 3
				clause = 30300
				if not same and (not arts and near(a,1.) and a.hp_max<m.hp_max and m.shield>0. and once(a)):
					if evidence: old_state = state_digest()
					pass_shell()
					fired()
		"block":
			# 鼠群余护
			if rank>=4:
				tier = 4
				clause = 30400
				if same and (x.broke and now-modval("shield_from")<4. and once()):
					if evidence: old_state = state_digest()
					taunts(1.,1.)
					fired()


# 暗索
func _char_236_rope(key: String) -> void:
	match key:
		"body":
			# 单钩
			if rank>=2:
				tier = 2
				clause = 31200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("hook")
					fired(true)
		"aim":
			# 单钩
			if rank>=2:
				tier = 2
				clause = 31201
				if same and (not skill and has("hook")):
					if evidence: old_state = state_digest()
					focus(aim_for("ground","near"))
					fired()
			# 听声避击
			if rank>=3:
				tier = 3
				clause = 31301
				if same and (not skill and has("hook") and has("back")):
					if evidence: old_state = state_digest()
					focus(aim_for("ground","far"),3.)
					fired()
		"hit":
			# 单钩
			if rank>=2:
				tier = 2
				clause = 31202
				if same and (not skill and use("hook")):
					if evidence: old_state = state_digest()
					push(f,-.5)
					fired()
			# 双钩止步
			if rank>=4:
				tier = 4
				clause = 31400
				if same and (skill and not has("pulled")):
					if evidence: old_state = state_digest()
					unique(f,"rope",.5)
					flag("pulled",.5)
					fired(true)
			# 双钩止步
			if rank>=4:
				tier = 4
				clause = 31401
				if same and (skill and has_target(prior("rope")) and not marked(f,"rope") and near(f,.8,prior("rope")) and single()):
					if evidence: old_state = state_digest()
					halt(f,.6)
					halt(prior("rope"),.6)
					fired()
		"dodge":
			# 听声避击
			if rank>=3:
				tier = 3
				clause = 31300
				if same:
					if evidence: old_state = state_digest()
					flag("back",2.)
					fired()
