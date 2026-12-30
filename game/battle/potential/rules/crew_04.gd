extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		64: _char_484_robrta(key)
		65: _char_4004_pudd(key)
		66: _char_4041_chnut(key)
		67: _char_4067_lolxh(key)
		68: _char_4062_totter(key)
		69: _char_4063_quartz(key)
		70: _char_491_humus(key)
		71: _char_4107_vrdant(key)
		72: _char_4100_caper(key)
		73: _char_4130_luton(key)
		74: _char_4165_ctrail(key)
		75: _char_445_wscoot(key)
		76: _char_4208_wintim(key)
		77: _char_4051_akkord(key)
		78: _char_4170_hdbell(key)
		79: _char_103_angel(key)


# 罗比菈塔
func _char_484_robrta(key: String) -> void:
	match key:
		"block":
			# 应急上妆
			if rank>=2:
				tier = 2
				clause = 64200
				if same and (x.broke and o.get("kind","")=="gear" and once(o)):
					if evidence: old_state = state_digest()
					buff(u,"def",50.,1.)
					fired()
		"tick":
			# 补妆
			if rank>=3:
				tier = 3
				clause = 64300
				if same and (not pets("gear").is_empty()):
					if evidence: old_state = state_digest()
					remake()
					fired()
		"finish":
			# 收工校准
			if rank>=4:
				tier = 4
				clause = 64400
				if same and (pets("gear").size()>=3):
					if evidence: old_state = state_digest()
					refill()
					fired()


# 布丁
func _char_4004_pudd(key: String) -> void:
	match key:
		"tick":
			# 咏唱预备
			if rank>=2:
				tier = 2
				clause = 65200
				if same and (over(2.,can_act() and foes().is_empty())):
					if evidence: old_state = state_digest()
					flag("energy")
					fired()
		"hit":
			# 咏唱预备
			if rank>=2:
				tier = 2
				clause = 65201
				if same and (not skill and use("energy")):
					if evidence: old_state = state_digest()
					after(.2,"ar",close_to(f,1.5),50)
					fired()
		"next":
			# 闭合电路
			if rank>=3:
				tier = 3
				clause = 65300
				if same and (tag=="bounce" and has_target(p.enemy(x.prev))):
					if evidence: old_state = state_digest()
					start_chase(f,p.enemy(x.prev))
					fired()
		"touch":
			# 闭合电路
			if rank>=3:
				tier = 3
				clause = 65301
				if teammate() and (eat(f,"return")):
					if evidence: old_state = state_digest()
					discharge()
					fired()
		"volley":
			# 电磁留痕
			if rank>=4:
				tier = 4
				clause = 65400
				if same and (not skill and count_hits()>=m.kit.chain):
					if evidence: old_state = state_digest()
					after(.5,"state",line_end(),1.,"halt")
					fired()


# 褐果
func _char_4041_chnut(key: String) -> void:
	match key:
		"heal":
			# 积微
			if rank>=2:
				tier = 2
				clause = 66200
				if same and (use("extra")):
					if evidence: old_state = state_digest()
					replenish(u,power()*.4)
					fired()
			# 积微
			if rank>=2:
				tier = 2
				clause = 66201
				if same and (not skill and raw>0. and every(3)):
					if evidence: old_state = state_digest()
					flag("extra")
					fired()
		"resource":
			# 稳足
			if rank>=3:
				tier = 3
				clause = 66300
				if same and (tag=="cleanse" and x.before>0. and not u.has("post_id") and u.get("strain",0.)<=0. and delay(4.,u)):
					if evidence: old_state = state_digest()
					mark(u,"clean",1.)
					fired()
			# 稳足
			if rank>=3:
				tier = 3
				clause = 66301
				if (tag=="ailment" and eat(a,"clean")):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
			# 余波转诊
			if rank>=4:
				tier = 4
				clause = 66400
				if same and (tag=="cleanse" and use("pass")):
					if evidence: old_state = state_digest()
					replenish(strained(u),raw)
					fired()
			# 余波转诊
			if rank>=4:
				tier = 4
				clause = 66401
				if same and (tag=="cleanse" and same_patient(u,3) and u.get("strain",0.)<=0.):
					if evidence: old_state = state_digest()
					flag("pass")
					fired()


# 罗小黑
func _char_4067_lolxh(key: String) -> void:
	match key:
		"tick":
			# 尾影潜行
			if rank>=2:
				tier = 2
				clause = 67200
				if same and (not skill and over(1.5,not engaged()) and not has("stealth")):
					if evidence: old_state = state_digest()
					flag("stealth")
					fired()
		"aura":
			# 尾影潜行
			if rank>=2:
				tier = 2
				clause = 67201
				if same and (has("stealth")):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1)
					fired()
		"shot":
			# 尾影潜行
			if rank>=2:
				tier = 2
				clause = 67202
				if same and (use("stealth")):
					if evidence: old_state = state_digest()
					flag("spent",.1)
					fired(true)
		"cast":
			# 尾影潜行
			if rank>=2:
				tier = 2
				clause = 67203
				if same and (use("stealth")):
					if evidence: old_state = state_digest()
					flag("spent",.1)
					fired(true)
		"kill":
			# 交付尾刀
			if rank>=3:
				tier = 3
				clause = 67300
				if not same and (condition(f,"mercy") and f.get("mercy_id",-1)==serial):
					if evidence: old_state = state_digest()
					mark(a,"aid",2.)
					fired()
		"aim":
			# 交付尾刀
			if rank>=3:
				tier = 3
				clause = 67301
				if not same and (marked(a,"aid") and has_target(aim_for("mercy"))):
					if evidence: old_state = state_digest()
					focus(aim_for("mercy"))
					eat(a,"aid")
					fired()
		"hit":
			# 裂刃印
			if rank>=4:
				tier = 4
				clause = 67400
				if same and (skill and hp(f)<.5):
					if evidence: old_state = state_digest()
					mark(f,"finish")
					fired()
		"deal":
			# 裂刃印
			if rank>=4:
				tier = 4
				clause = 67401
				if not same and (contact and eat(f,"finish")):
					if evidence: old_state = state_digest()
					set_x("pen",20.)
					fired()


# 铅踝
func _char_4062_totter(key: String) -> void:
	match key:
		"body":
			# 贯日
			if rank>=2:
				tier = 2
				clause = 68200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("charged")
					fired()
		"hit":
			# 贯日
			if rank>=2:
				tier = 2
				clause = 68201
				if same and (not skill and use("charged")):
					if evidence: old_state = state_digest()
					ph(through(f,1.5),50)
					fired()
			# 见影
			if rank>=3:
				tier = 3
				clause = 68300
				if same and (condition(f,"hidden")):
					if evidence: old_state = state_digest()
					status(f,"reveal",1.)
					fired()
		"volley":
			# 破虹定位
			if rank>=4:
				tier = 4
				clause = 68400
				if same and (skill and count_hits()==1):
					if evidence: old_state = state_digest()
					mark_zone(f)
					fired()
		"tick":
			# 破虹定位
			if rank>=4:
				tier = 4
				clause = 68401
				if same and (has_target(scoped())):
					if evidence: old_state = state_digest()
					ph(scoped(),50)
					use("crosshair")
					fired()


# 石英
func _char_4063_quartz(key: String) -> void:
	match key:
		"volley":
			# 重击侧援
			if rank>=2:
				tier = 2
				clause = 69200
				if same and (count_hits()>=2):
					if evidence: old_state = state_digest()
					halt(select(line_hits(),"exit"),.4)
					fired()
		"hurt":
			# 荒道强韧
			if rank>=3:
				tier = 3
				clause = 69300
				if same and (hp()<=.25 and hp()>0. and battle()):
					if evidence: old_state = state_digest()
					guard_one(m)
					fired()
		"status":
			# 搏命追击
			if rank>=4:
				tier = 4
				clause = 69400
				if same and (skill and condition(f,"stun")):
					if evidence: old_state = state_digest()
					mark(f,"more",time_left(f,"stun"))
					fired()
		"touch":
			# 搏命追击
			if rank>=4:
				tier = 4
				clause = 69401
				if teammate() and (eat(f,"more") and condition(f,"stun")):
					if evidence: old_state = state_digest()
					longer(f,"stun",.3)
					fired()


# 休谟斯
func _char_491_humus(key: String) -> void:
	match key:
		"volley":
			# 切割储存
			if rank>=2:
				tier = 2
				clause = 70200
				if same and (count_hits()>0 and use("extra")):
					if evidence: old_state = state_digest()
					self_life(mini(3,count_hits())*1.5)
					fired()
			# 连续处理
			if rank>=4:
				tier = 4
				clause = 70401
				if same and (skill and count_hits()>=3 and has("spare")):
					if evidence: old_state = state_digest()
					flag("break")
					fired()
		"touch":
			# 切割储存
			if rank>=2:
				tier = 2
				clause = 70201
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("extra")
					fired()
			# 连续处理
			if rank>=4:
				tier = 4
				clause = 70402
				if same and (use("break")):
					if evidence: old_state = state_digest()
					blocked_hit()
					fired()
		"block":
			# 回收余盾
			if rank>=3:
				tier = 3
				clause = 70300
				if same and (owner_is(u) and x.broke):
					if evidence: old_state = state_digest()
					shield(ally("other","low",1.),power()*.3,3.)
					fired()
		"cure":
			# 连续处理
			if rank>=4:
				tier = 4
				clause = 70400
				if same and (skill and spill()>0.):
					if evidence: old_state = state_digest()
					flag("spare",.01)
					fired(true)


# 维荻
func _char_4107_vrdant(key: String) -> void:
	match key:
		"switch":
			# 苍翠庇护
			if rank>=2:
				tier = 2
				clause = 71200
				if same and (tag=="doll"):
					if evidence: old_state = state_digest()
					guard(m,2.,"ph")
					fired()
			# 残藤
			if rank>=4:
				tier = 4
				clause = 71400
				if same and (tag=="doll" and x.get("skill",false)):
					if evidence: old_state = state_digest()
					snare_field(origin,1.,2.,"halt",.5,1.,99)
					fired()
		"tick":
			# 回生
			if rank>=3:
				tier = 3
				clause = 71300
				if same and (modval("doll_until")>now and over(2.,now-last_hurt>=dt)):
					if evidence: old_state = state_digest()
					flag("rest")
					fired()
			# 残藤
			if rank>=4:
				tier = 4
				clause = 71401
				if same and (local.has("traps")):
					if evidence: old_state = state_digest()
					trap_tick()
					fired(true)
		"hurt":
			# 回生
			if rank>=3:
				tier = 3
				clause = 71301
				if same and (hp()>0. and use("rest")):
					if evidence: old_state = state_digest()
					self_life(5)
					fired()


# 跃跃
func _char_4100_caper(key: String) -> void:
	match key:
		"body":
			# 强击回旋
			if rank>=2:
				tier = 2
				clause = 72200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("heavy")
					fired()
		"deal":
			# 强击回旋
			if rank>=2:
				tier = 2
				clause = 72201
				if same and (x.basic and use("heavy")):
					if evidence: old_state = state_digest()
					alter(150)
					fired()
		"critical":
			# 戏耍折返
			if rank>=3:
				tier = 3
				clause = 72300
				if same:
					if evidence: old_state = state_digest()
					flag("back"+str(b.potential.volleys.get(serial,{}).get("id",0)),1.)
					fired()
		"return":
			# 戏耍折返
			if rank>=3:
				tier = 3
				clause = 72301
				if same and (tag=="back" and use("back"+str(x.get("token",0)))):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
		"shot":
			# 双镖接棒
			if rank>=4:
				tier = 4
				clause = 72400
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("retarget")
					set_x("nearby",1.)
					fired()


# 露托
func _char_4130_luton(key: String) -> void:
	match key:
		"body":
			# 强磁锤
			if rank>=2:
				tier = 2
				clause = 73200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("impact")
					fired()
		"touch":
			# 强磁锤
			if rank>=2:
				tier = 2
				clause = 73201
				if same and (use("impact")):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
			# 磁极留印
			if rank>=4:
				tier = 4
				clause = 73401
				if not same and (eat(f,"magnet")):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"return":
			# 濒危自救
			if rank>=3:
				tier = 3
				clause = 73300
				if same and (tag=="kill" and hp()<.5):
					if evidence: old_state = state_digest()
					flag("shield")
					fired()
		"incoming":
			# 濒危自救
			if rank>=3:
				tier = 3
				clause = 73301
				if same and (use("shield")):
					if evidence: old_state = state_digest()
					alter(75)
					fired()
		"push":
			# 磁极留印
			if rank>=4:
				tier = 4
				clause = 73400
				if same and (skill and x.pull and every(2,str(casts)+key_of(f))):
					if evidence: old_state = state_digest()
					mark(f,"magnet",2.)
					fired()


# 云迹
func _char_4165_ctrail(key: String) -> void:
	match key:
		"hurt":
			# 紧急脱离
			if rank>=2:
				tier = 2
				clause = 74200
				if same and (not skill and has_target(f) and not condition(f,"ranged") and battle()):
					if evidence: old_state = state_digest()
					p.apply(m,"airborne",1.)
					fired()
		"hit":
			# 扰流
			if rank>=3:
				tier = 3
				clause = 74300
				if same and ((skill or condition(m,"airborne")) and condition(f,"flying")):
					if evidence: old_state = state_digest()
					mark(f,"air",2.)
					fired()
			# 扰流
			if rank>=3:
				tier = 3
				clause = 74301
				if teammate() and (not contact and eat(f,"air")):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"finish":
			# 安全着陆
			if rank>=4:
				tier = 4
				clause = 74400
				if same and (has_target(ally("other","near",1.))):
					if evidence: old_state = state_digest()
					guard_one(ally("other","near",1.),40,3.)
					fired()


# 骋风
func _char_445_wscoot(key: String) -> void:
	match key:
		"hurt":
			# 守势
			if rank>=2:
				tier = 2
				clause = 75200
				if same and (not skill and not arts and once(casts)):
					if evidence: old_state = state_digest()
					guard_one(m,40)
					fired()
		"tick":
			# 伺敌引锋
			if rank>=3:
				tier = 3
				clause = 75300
				if same and (not skill and modval("blade_charge")>=100. and has_target(close_to(m)) and once(casts)):
					if evidence: old_state = state_digest()
					unique(close_to(m),"full",2.)
					fired()
		"aim":
			# 伺敌引锋
			if rank>=3:
				tier = 3
				clause = 75301
				if same and (skill and has_target(choose_mark("full")) and single("aim")):
					if evidence: old_state = state_digest()
					aim_mark("full")
					fired()
		"hit":
			# 伺敌引锋
			if rank>=3:
				tier = 3
				clause = 75302
				if same and (skill and eat(f,"full")):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
			# 无虚发
			if rank>=4:
				tier = 4
				clause = 75400
				if same and (skill and f.get("evasion",0.)>0. and single(f)):
					if evidence: old_state = state_digest()
					status(f,"reveal",1.)
					status(f,"exposed",1.)
					fired()


# 冬时
func _char_4208_wintim(key: String) -> void:
	match key:
		"body":
			# 数据笔记
			if rank>=2:
				tier = 2
				clause = 76200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("memo")
					fired()
		"touch":
			# 数据笔记
			if rank>=2:
				tier = 2
				clause = 76201
				if same and (use("memo")):
					if evidence: old_state = state_digest()
					sp(ally("other","near",999.,f))
					fired()
			# 追因
			if rank>=4:
				tier = 4
				clause = 76401
				if not same and (eat(f,"print")):
					if evidence: old_state = state_digest()
					push(f,.4)
					fired()
		"tick":
			# 重开记录
			if rank>=3:
				tier = 3
				clause = 76300
				if same and (m.get("hurt_once",false) and now-last_hurt>=2. and once()):
					if evidence: old_state = state_digest()
					bodyguard()
					fired()
		"hit":
			# 追因
			if rank>=4:
				tier = 4
				clause = 76400
				if same and (skill and grounded() and condition(f,"halt") and every(2,f)):
					if evidence: old_state = state_digest()
					mark(f,"print",2.)
					fired()


# 协律
func _char_4051_akkord(key: String) -> void:
	match key:
		"volley":
			# 反拍
			if rank>=2:
				tier = 2
				clause = 77200
				if same and (count_hits()>0 and cycle_target("pair",2)):
					if evidence: old_state = state_digest()
					flag("tune")
					fired()
		"shot":
			# 反拍
			if rank>=2:
				tier = 2
				clause = 77201
				if same and (use("tune")):
					if evidence: old_state = state_digest()
					splash(.6,30,"ar")
					fired()
		"tick":
			# 合奏
			if rank>=3:
				tier = 3
				clause = 77300
				if same:
					if evidence: old_state = state_digest()
					beat()
					fired()
		"hit":
			# 合奏
			if rank>=3:
				tier = 3
				clause = 77301
				if not same and (eat(a,"beat")):
					if evidence: old_state = state_digest()
					zone(a,.6,35,"ar")
					mark(a,"echo")
					fired()
		"finish":
			# 尾奏
			if rank>=4:
				tier = 4
				clause = 77400
				if same and (has_target(ally("other @echo"))):
					if evidence: old_state = state_digest()
					zone(ally("other @echo","front"),.6,50,"ar")
					fired()


# 行铃
func _char_4170_hdbell(key: String) -> void:
	match key:
		"body":
			# 花椰菜冲击
			if rank>=2:
				tier = 2
				clause = 78200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("lunch")
					fired()
		"hit":
			# 花椰菜冲击
			if rank>=2:
				tier = 2
				clause = 78201
				if same and (skill and grounded() and use("lunch")):
					if evidence: old_state = state_digest()
					push(f,.5)
					fired()
			# 让路
			if rank>=3:
				tier = 3
				clause = 78300
				if same and (skill and grounded() and not engaged() and round_once()):
					if evidence: old_state = state_digest()
					mark(f,"line",2.)
					fired()
		"touch":
			# 让路
			if rank>=3:
				tier = 3
				clause = 78301
				if teammate() and (eat(f,"line")):
					if evidence: old_state = state_digest()
					flag("mile")
					fired()
		"shot":
			# 让路
			if rank>=3:
				tier = 3
				clause = 78302
				if same and (skill and use("mile")):
					if evidence: old_state = state_digest()
					set_x("travel",1)
					fired()
		"deal":
			# 让路
			if rank>=3:
				tier = 3
				clause = 78303
				if same and (skill and x.get("shot",{}).get("travel",0)==1 and range_to(f)<4.):
					if evidence: old_state = state_digest()
					boost_hit(12)
					fired()
		"volley":
			# 拼盘分送
			if rank>=4:
				tier = 4
				clause = 78400
				if same and (skill and has_target(ally_in_path())):
					if evidence: old_state = state_digest()
					unique(ally_in_path(),"food")
					fired()
		"hurt":
			# 拼盘分送
			if rank>=4:
				tier = 4
				clause = 78401
				if not same and (hp(a)>0. and eat(a,"food")):
					if evidence: old_state = state_digest()
					heal(a,30)
					fired()


# 能天使
func _char_103_angel(key: String) -> void:
	match key:
		"volley":
			# 冲锋模式
			if rank>=2:
				tier = 2
				clause = 79200
				if same and (count_hits()>0 and cycle_target("triple",3)):
					if evidence: old_state = state_digest()
					ph(f,40)
					ph(f,40)
					fired()
		"shot":
			# 扫射模式
			if rank>=3:
				tier = 3
				clause = 79300
				if same:
					if evidence: old_state = state_digest()
					tag_choice()
					fired()
		"deploy":
			# 天使的祝福
			if rank>=4:
				tier = 4
				clause = 79400
				if same:
					if evidence: old_state = state_digest()
					war.erase("pair")
					fired(true)
			# 天使的祝福
			if rank>=4:
				tier = 4
				clause = 79401
				if same and (has_target(ally())):
					if evidence: old_state = state_digest()
					credit(ally("other","random"),"pair")
					fired()
		"aura":
			# 天使的祝福
			if rank>=4:
				tier = 4
				clause = 79402
				if same:
					if evidence: old_state = state_digest()
					spirit()
					fired()
