extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		336: _char_4017_puzzle(key)
		337: _char_297_hamoni(key)
		338: _char_4078_bdhkgt(key)
		339: _char_493_firwhl(key)
		340: _char_4083_chimes(key)
		341: _char_1030_noirc2(key)
		342: _char_154_morgan(key)
		343: _char_464_cement(key)
		344: _char_4006_melnte(key)
		345: _char_498_inside(key)
		346: _char_4015_spuria(key)
		347: _char_341_sntlla(key)
		348: _char_4102_threye(key)
		349: _char_4106_bryota(key)
		350: _char_488_buildr(key)
		351: _char_4104_coldst(key)


# 谜图
func _char_4017_puzzle(key: String) -> void:
	match key:
		"deal":
			# 序列
			if rank>=2:
				tier = 2
				clause = 336200
				if same and (hp(f)>=.99999 and battle(f)):
					if evidence: old_state = state_digest()
					alter(120.)
					trickle()
					mark(f,"new")
					fired()
		"touch":
			# 关键线索
			if rank>=3:
				tier = 3
				clause = 336300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("clue")
					fired()
		"shot":
			# 关键线索
			if rank>=3:
				tier = 3
				clause = 336301
				if same and (use("clue")):
					if evidence: old_state = state_digest()
					ph(f,60.)
					sp(ally("team other charge","sp"))
					fired()
		"hit":
			# 首证
			if rank>=4:
				tier = 4
				clause = 336400
				if same and (skill and eat(f,"new")):
					if evidence: old_state = state_digest()
					mark(f,"note")
					fired()
		"aim":
			# 首证
			if rank>=4:
				tier = 4
				clause = 336401
				if same:
					if evidence: old_state = state_digest()
					seek_dot()
					fired()


# 和弦
func _char_297_hamoni(key: String) -> void:
	match key:
		"deal":
			# 不期而至
			if rank>=2:
				tier = 2
				clause = 337200
				if same and (x.basic and p.blocked(f) and round_once()):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
		"pulse":
			# 轻巧舞步
			if rank>=3:
				tier = 3
				clause = 337300
				if same and (tag=="bank" and p.blocked(f) and delay(2.)):
					if evidence: old_state = state_digest()
					alter(55.)
					after(.08,"ar",f,55.)
					fired()
		"touch":
			# 涟漪
			if rank>=4:
				tier = 4
				clause = 337400
				if not same and (skill and view(f,true) and m.bank>0 and single(f)):
					if evidence: old_state = state_digest()
					ar(f,100.)
					m.bank-=1
					fired()


# 截云
func _char_4078_bdhkgt(key: String) -> void:
	match key:
		"deploy":
			# 初出荒野
			if rank>=2:
				tier = 2
				clause = 338200
				if same and (battle()):
					if evidence: old_state = state_digest()
					flag("first")
					fired()
		"volley":
			# 初出荒野
			if rank>=2:
				tier = 2
				clause = 338201
				if same and (not skill and count_hits()>0 and use("first")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
		"tick":
			# 探前路
			if rank>=3:
				tier = 3
				clause = 338300
				if same and (not skill):
					if evidence: old_state = state_digest()
					choose_spin()
					fired(true)
		"shot":
			# 探前路
			if rank>=3:
				tier = 3
				clause = 338301
				if same and (not skill and val("lock")==nfoe() and use("steady")):
					if evidence: old_state = state_digest()
					alter(145.)
					m["cut_seconds"]=.3
					keep("aimed",now)
					fired()
		"finish":
			# 余尘
			if rank>=4:
				tier = 4
				clause = 338400
				if same:
					if evidence: old_state = state_digest()
					spin_back()
					fired()


# 火哨
func _char_493_firwhl(key: String) -> void:
	match key:
		"hit":
			# 进退自如
			if rank>=2:
				tier = 2
				clause = 339200
				if same and (x.basic and main_target() and p.engaged(m)==0 and round_once()):
					if evidence: old_state = state_digest()
					ph(f,30.)
					fired()
			# 野火
			if rank>=3:
				tier = 3
				clause = 339302
				if same and (x.get("shot",{}).get("fire",false) and main_target() and round_once("fire")):
					if evidence: old_state = state_digest()
					launch_wildfire()
					fired()
		"tick":
			# 进退自如
			if rank>=2:
				tier = 2
				clause = 339201
				if same and (p.engaged(m)==0):
					if evidence: old_state = state_digest()
					use("defended")
					fired(true)
		"incoming":
			# 进退自如
			if rank>=2:
				tier = 2
				clause = 339202
				if same and (not arts and p.engaged(m)>0 and not has("defended")):
					if evidence: old_state = state_digest()
					alter(75.)
					flag("defended")
					fired()
		"touch":
			# 野火
			if rank>=3:
				tier = 3
				clause = 339300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("fire")
					fired()
		"shot":
			# 野火
			if rank>=3:
				tier = 3
				clause = 339301
				if same and (use("fire")):
					if evidence: old_state = state_digest()
					set_x("fire")
					fired()
		"push":
			# 带火
			if rank>=4:
				tier = 4
				clause = 339400
				if (not on_blaze(f) and on_blaze(before_spot())):
					if evidence: old_state = state_digest()
					after(1.,"ar",f,30.)
					fired()


# 铎铃
func _char_4083_chimes(key: String) -> void:
	match key:
		"deploy":
			# 走山路
			if rank>=2:
				tier = 2
				clause = 340200
				if same:
					if evidence: old_state = state_digest()
					flag("high")
					flag("keen")
					fired()
		"tick":
			# 走山路
			if rank>=2:
				tier = 2
				clause = 340201
				if same:
					if evidence: old_state = state_digest()
					hold_edge()
					fired(true)
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 340300
				if same and (hp()>.5 and now-last_strike>=1.):
					if evidence: old_state = state_digest()
					flag("edge")
					fired()
		"touch":
			# 走山路
			if rank>=2:
				tier = 2
				clause = 340202
				if same and (hp()>.5 and use("keen")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 340302
				if same and (use("edge")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
		"aim":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 340301
				if same and (has("edge")):
					if evidence: old_state = state_digest()
					focus(aim_for("ground","exit"))
					fired()
		"finish":
			# 提前开山
			if rank>=4:
				tier = 4
				clause = 340400
				if same and (hp()>.5 and x.early):
					if evidence: old_state = state_digest()
					m["keep_edge"]=true
					fired()


# 火龙S黑角
func _char_1030_noirc2(key: String) -> void:
	match key:
		"aura":
			# 坚韧
			if rank>=2:
				tier = 2
				clause = 341200
				if same and (hp()<=.8):
					if evidence: old_state = state_digest()
					fearlessness()
					fired()
		"touch":
			# 居合拔刀气刃斩
			if rank>=3:
				tier = 3
				clause = 341300
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("sheathed",1.)
					m["hold_fire"]=now+1.
					fired()
		"incoming":
			# 居合拔刀气刃斩
			if rank>=3:
				tier = 3
				clause = 341301
				if same and (use("sheathed")):
					if evidence: old_state = state_digest()
					sheath()
					fired()
		"kill":
			# 气刃续斩
			if rank>=4:
				tier = 4
				clause = 341400
				if same and (skill and not m.tracks.is_empty() and m.tracks.front()==nfoe()):
					if evidence: old_state = state_digest()
					next_sword()
					fired()


# 摩根
func _char_154_morgan(key: String) -> void:
	match key:
		"hurt":
			# 沸血先锋
			if rank>=2:
				tier = 2
				clause = 342200
				if same and (hp()<.5 and before()>=.5):
					if evidence: old_state = state_digest()
					flag("hot")
					fired()
		"cast":
			# 沸血先锋
			if rank>=2:
				tier = 2
				clause = 342201
				if same and (hp()<.5):
					if evidence: old_state = state_digest()
					flag("hot")
					fired()
		"touch":
			# 沸血先锋
			if rank>=2:
				tier = 2
				clause = 342202
				if same and (use("hot")):
					if evidence: old_state = state_digest()
					immediate(f,(m.hp_max-m.hp)*.1)
					fired()
			# 街头好手
			if rank>=3:
				tier = 3
				clause = 342301
				if same and (x.get("shot",{}).get("street",false)):
					if evidence: old_state = state_digest()
					street()
					fired()
			# 街头好手
			if rank>=3:
				tier = 3
				clause = 342302
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("street")
					fired()
		"shot":
			# 街头好手
			if rank>=3:
				tier = 3
				clause = 342300
				if same and (contact and use("street")):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("street")
					fired()
		"block":
			# 无畏反击
			if rank>=4:
				tier = 4
				clause = 342400
				if same and (x.broke and once()):
					if evidence: old_state = state_digest()
					flag("wit")
					fired()


# 洋灰
func _char_464_cement(key: String) -> void:
	match key:
		"tick":
			# 图纸校正
			if rank>=2:
				tier = 2
				clause = 343200
				if same and (period(8.)):
					if evidence: old_state = state_digest()
					flag("plate")
					fired()
			# 突破矿层
			if rank>=3:
				tier = 3
				clause = 343300
				if same:
					if evidence: old_state = state_digest()
					travel_counter(560.,"blast")
					fired(true)
		"incoming":
			# 图纸校正
			if rank>=2:
				tier = 2
				clause = 343201
				if same and (not arts and has("plate")):
					if evidence: old_state = state_digest()
					correction()
					fired()
		"shot":
			# 突破矿层
			if rank>=3:
				tier = 3
				clause = 343301
				if same and (contact and take("blast")):
					if evidence: old_state = state_digest()
					set_x("skip")
					zone(f,1.,130.,"ph","ground")
					fired()
		"block":
			# 结构卸力
			if rank>=4:
				tier = 4
				clause = 343400
				if same and (tag=="plate" and x.broke):
					if evidence: old_state = state_digest()
					finish_miner()
					fired()


# 玫拉
func _char_4006_melnte(key: String) -> void:
	match key:
		"hit":
			# 参数校准
			if rank>=2:
				tier = 2
				clause = 344200
				if same and (skill and casts>=2 and main_target() and single()):
					if evidence: old_state = state_digest()
					immediate(f,power()*.3,arts)
					fired()
		"tick":
			# 饱和脉冲
			if rank>=3:
				tier = 3
				clause = 344300
				if same and (over(maxf(.1,m.interval),no_target())):
					if evidence: old_state = state_digest()
					flag("sat")
					fired()
		"shot":
			# 饱和脉冲
			if rank>=3:
				tier = 3
				clause = 344301
				if same and (use("sat")):
					if evidence: old_state = state_digest()
					alter(170.)
					m["add_wait"]=true
					fired()
		"volley":
			# 标尺
			if rank>=4:
				tier = 4
				clause = 344400
				if same and (skill and count_hits()>=3 and battle()):
					if evidence: old_state = state_digest()
					unique(far_hit(),"scale")
					fired()
		"deal":
			# 标尺
			if rank>=4:
				tier = 4
				clause = 344401
				if same and (skill and eat(f,"scale") and range_to(f)>=1.):
					if evidence: old_state = state_digest()
					bonus(power()*.4)
					fired()


# 隐现
func _char_498_inside(key: String) -> void:
	match key:
		"tick":
			# 火力支援
			if rank>=2:
				tier = 2
				clause = 345200
				if same and (now-m.since>=8. and battle()):
					if evidence: old_state = state_digest()
					privilege()
					fired()
		"cast":
			# 火力支援
			if rank>=2:
				tier = 2
				clause = 345201
				if (marked(a,"plus") and a.get("live",{}).has("ammo") and eat(a,"plus")):
					if evidence: old_state = state_digest()
					a.ammo_left+=1
					fired()
		"shot":
			# “不惹麻烦”
			if rank>=3:
				tier = 3
				clause = 345300
				if same and (not skill and take("heavy")):
					if evidence: old_state = state_digest()
					alter(140.)
					fired()
		"volley":
			# “不惹麻烦”
			if rank>=3:
				tier = 3
				clause = 345301
				if same and (not skill and count_hits()>0 and every(4)):
					if evidence: old_state = state_digest()
					inc("heavy",4)
					fired()
		"kill":
			# 传递弹匣
			if rank>=4:
				tier = 4
				clause = 345400
				if same and (skill and m.ammo_left==1 and p.shooter(f)):
					if evidence: old_state = state_digest()
					grant_one()
					fired()


# 空构
func _char_4015_spuria(key: String) -> void:
	match key:
		"shot":
			# 装弹对比实验
			if rank>=2:
				tier = 2
				clause = 346200
				if same and (not skill):
					if evidence: old_state = state_digest()
					experiment()
					fired()
			# 见机行事
			if rank>=3:
				tier = 3
				clause = 346301
				if same and (shot_count<=(2 if m.get("fresh_chamber",true) else 1)):
					if evidence: old_state = state_digest()
					m["cut_seconds"]=.35
					fired()
			# 并行改装
			if rank>=4:
				tier = 4
				clause = 346400
				if not same and (skill and a._serial==m.get("partner_id",-1) and single()):
					if evidence: old_state = state_digest()
					experiment()
					fired()
		"deal":
			# 装弹对比实验
			if rank>=2:
				tier = 2
				clause = 346201
				if same and (x.get("shot",{}).get("pierce",false)):
					if evidence: old_state = state_digest()
					set_x("pen",40.)
					fired()
			# 并行改装
			if rank>=4:
				tier = 4
				clause = 346401
				if not same and (a._serial==m.get("partner_id",-1) and x.shot.get("pierce",false)):
					if evidence: old_state = state_digest()
					set_x("pen",40.)
					fired()
		"hit":
			# 装弹对比实验
			if rank>=2:
				tier = 2
				clause = 346202
				if same and (x.get("shot",{}).get("stun",false)):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
			# 并行改装
			if rank>=4:
				tier = 4
				clause = 346402
				if not same and (a._serial==m.get("partner_id",-1) and x.shot.get("stun",false)):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
		"deploy":
			# 见机行事
			if rank>=3:
				tier = 3
				clause = 346300
				if same:
					if evidence: old_state = state_digest()
					m["fresh_chamber"]=m.next_basic<=now
					early(m,.35)
					fired()


# 寒檀
func _char_341_sntlla(key: String) -> void:
	match key:
		"aura":
			# 生于冰寒
			if rank>=2:
				tier = 2
				clause = 347200
				if same and (now-m.since>=6.):
					if evidence: old_state = state_digest()
					first_frost_guard()
					fired()
		"tick":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 347300
				if same:
					if evidence: old_state = state_digest()
					reward_frost()
					fired()
		"shot":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 347301
				if same and (use("cold")):
					if evidence: old_state = state_digest()
					ar(f,30.)
					fired()
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 347302
				if same:
					if evidence: old_state = state_digest()
					keep("launch",now)
					fired(true)
		"cast":
			# 连霜
			if rank>=4:
				tier = 4
				clause = 347400
				if same:
					if evidence: old_state = state_digest()
					use("ice")
					fired(true)
		"status":
			# 连霜
			if rank>=4:
				tier = 4
				clause = 347401
				if same and (skill and condition(f,"freeze")):
					if evidence: old_state = state_digest()
					keep_ice()
					fired()
		"focus":
			# 连霜
			if rank>=4:
				tier = 4
				clause = 347402
				if same and (skill and tag=="random" and use("ice")):
					if evidence: old_state = state_digest()
					set_x("site",getv("ice"))
					fired()


# 凛视
func _char_4102_threye(key: String) -> void:
	match key:
		"hit":
			# 揭示者
			if rank>=2:
				tier = 2
				clause = 348200
				if same and (battle(f.get("kind",""))):
					if evidence: old_state = state_digest()
					element(f,"necro",30.)
					fired()
		"tick":
			# 我见崩毁之前
			if rank>=3:
				tier = 3
				clause = 348300
				if same:
					if evidence: old_state = state_digest()
					travel_counter(420.,"rites")
					fired(true)
		"shot":
			# 我见崩毁之前
			if rank>=3:
				tier = 3
				clause = 348301
				if same and (not skill and take("rites")):
					if evidence: old_state = state_digest()
					element(f,"necro",50.)
					fired()
			# 揭示终点
			if rank>=4:
				tier = 4
				clause = 348401
				if same and (skill and has_target(target("range !necro_burst","near",f)) and use("turn")):
					if evidence: old_state = state_digest()
					set_x("next_aim",target("range !necro_burst","near",f))
					fired()
		"burst":
			# 揭示终点
			if rank>=4:
				tier = 4
				clause = 348400
				if same and (skill and tag=="necro"):
					if evidence: old_state = state_digest()
					flag("turn")
					fired()


# 苍苔
func _char_4106_bryota(key: String) -> void:
	match key:
		"aura":
			# 量时度力
			if rank>=2:
				tier = 2
				clause = 349200
				if same:
					if evidence: old_state = state_digest()
					armor_swap()
					fired()
		"touch":
			# 强力击·β型
			if rank>=3:
				tier = 3
				clause = 349300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("hammer")
					fired()
		"shot":
			# 强力击·β型
			if rank>=3:
				tier = 3
				clause = 349301
				if same and (contact and use("hammer")):
					if evidence: old_state = state_digest()
					alter(100. if skill else 160.)
					set_x("hammer")
					fired()
		"tick":
			# 交班
			if rank>=4:
				tier = 4
				clause = 349400
				if same:
					if evidence: old_state = state_digest()
					pass_armour()
					fired()


# 青枳
func _char_488_buildr(key: String) -> void:
	match key:
		"aura":
			# 拆迁队守则
			if rank>=2:
				tier = 2
				clause = 350200
				if same and (now-m.since>=6.):
					if evidence: old_state = state_digest()
					aura(m,"hp",10.)
					fired()
		"tick":
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 350300
				if same:
					if evidence: old_state = state_digest()
					prop_up()
					fired()
		"deploy":
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 350301
				if not same and (linked(a)):
					if evidence: old_state = state_digest()
					prop_up()
					fired()
			# 预制工事
			if rank>=4:
				tier = 4
				clause = 350401
				if not same and (war.get("receive",false)):
					if evidence: old_state = state_digest()
					dp(3.)
					war.erase("receive")
					fired()
		"paddle":
			# 预制工事
			if rank>=4:
				tier = 4
				clause = 350400
				if same and (casts>=2 and battle()):
					if evidence: old_state = state_digest()
					war["receive"]=true
					fired()


# 冰酿
func _char_4104_coldst(key: String) -> void:
	match key:
		"shot":
			# 不甘示弱
			if rank>=2:
				tier = 2
				clause = 351200
				if same and (not skill and now-float(getv("last",m.since))>=2.):
					if evidence: old_state = state_digest()
					set_x("use_hit",130.)
					set_x("cold")
					fired()
			# 不甘示弱
			if rank>=2:
				tier = 2
				clause = 351201
				if same:
					if evidence: old_state = state_digest()
					keep("last",now)
					fired(true)
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 351302
				if same and (has_target(prior("spot")) and not marked(f,"spot")):
					if evidence: old_state = state_digest()
					eat(prior("spot"),"spot")
					fired(true)
			# 长等候
			if rank>=4:
				tier = 4
				clause = 351402
				if same and (skill and use("last")):
					if evidence: old_state = state_digest()
					set_x("ice")
					fired()
			# 长等候
			if rank>=4:
				tier = 4
				clause = 351403
				if same:
					if evidence: old_state = state_digest()
					local.erase("empty_clip")
					use("last")
					fired(true)
		"hit":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 351300
				if same and (eat(f,"spot")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 351301
				if same and (before(f)>=.9999 and x.shot.get("cold",false)):
					if evidence: old_state = state_digest()
					unique(f,"spot",2.)
					fired()
		"tick":
			# 长等候
			if rank>=4:
				tier = 4
				clause = 351400
				if same:
					if evidence: old_state = state_digest()
					chill_reserve()
					fired(true)
		"aim":
			# 长等候
			if rank>=4:
				tier = 4
				clause = 351401
				if same and (skill and has("last")):
					if evidence: old_state = state_digest()
					focus(aim_for("","exit"))
					fired()
		"kill":
			# 长等候
			if rank>=4:
				tier = 4
				clause = 351404
				if same and (x.shot.get("ice",false)):
					if evidence: old_state = state_digest()
					halt(close_to(f,1.,"ground"),.5)
					fired()
