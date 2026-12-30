extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		384: _char_4164_tecno(key)
		385: _char_4172_xingzh(key)
		386: _char_4052_surfer(key)
		387: _char_4173_nowell(key)
		388: _char_4177_brigid(key)
		389: _char_4171_wulfen(key)
		390: _char_4178_alanna(key)
		391: _char_4187_graceb(key)
		392: _char_4198_christ(key)
		393: _char_4191_tippi(key)
		394: _char_4196_reckpr(key)
		395: _char_4199_makiri(key)
		396: _char_4203_kichi(key)
		397: _char_4185_amoris(key)
		398: _char_4186_tmoris(key)
		399: _char_4183_mortis(key)


# 特克诺
func _char_4164_tecno(key: String) -> void:
	match key:
		"kill":
			# 即兴制偶
			if rank>=2:
				tier = 2
				clause = 384200
				if not same and (grounded() and view(f,skill) and once(f)):
					if evidence: old_state = state_digest()
					painted_ally()
					fired()
		"contactPet":
			# 关节锁定
			if rank>=3:
				tier = 3
				clause = 384300
				if same and (once(o)):
					if evidence: old_state = state_digest()
					gift_puppet()
					fired()
		"deathPrep":
			# 关节锁定
			if rank>=3:
				tier = 3
				clause = 384301
				if same and (o.get("doll_guard",0.)>0.):
					if evidence: old_state = state_digest()
					lower(o.doll_guard)
					o.doll_guard=maxf(0.,o.doll_guard-raw)
					fired()
		"pet":
			# 谢幕
			if rank>=4:
				tier = 4
				clause = 384400
				if same and (skill):
					if evidence: old_state = state_digest()
					o["remembered"]=nfoe()
					fired()
		"finish":
			# 谢幕
			if rank>=4:
				tier = 4
				clause = 384401
				if same:
					if evidence: old_state = state_digest()
					order_puppet()
					fired()


# 行箸
func _char_4172_xingzh(key: String) -> void:
	match key:
		"aura":
			# 同路之谊
			if rank>=2:
				tier = 2
				clause = 385200
				if same:
					if evidence: old_state = state_digest()
					share(best_pair(),"guard",12.)
					fired()
		"pulse":
			# 盈帙满笥
			if rank>=3:
				tier = 3
				clause = 385300
				if same and (tag=="care" and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("feast")
					fired()
			# 同桌
			if rank>=4:
				tier = 4
				clause = 385400
				if same and (tag=="care" and count_hits()==1):
					if evidence: old_state = state_digest()
					reserve_meal()
					fired()
		"supply":
			# 盈帙满笥
			if rank>=3:
				tier = 3
				clause = 385301
				if same and (x.has("list") and use("feast")):
					if evidence: old_state = state_digest()
					m["care_group"]=true
					fired()
		"tick":
			# 同桌
			if rank>=4:
				tier = 4
				clause = 385401
				if same and (skill):
					if evidence: old_state = state_digest()
					deliver_meal()
					fired(true)


# 寻澜
func _char_4052_surfer(key: String) -> void:
	match key:
		"deploy":
			# 独自远走
			if rank>=2:
				tier = 2
				clause = 386200
				if same and (arrivals==1 and party("other",1.).is_empty()):
					if evidence: old_state = state_digest()
					flag("empty")
					fired()
			# 独自远走
			if rank>=2:
				tier = 2
				clause = 386201
				if not same and (linked(a) and use("empty")):
					if evidence: old_state = state_digest()
					sp(a)
					fired()
		"touch":
			# 探寻
			if rank>=3:
				tier = 3
				clause = 386300
				if same and (once()):
					if evidence: old_state = state_digest()
					sp(ally("team other charge","sp"))
					fired()
		"incoming":
			# 借甲反弹
			if rank>=4:
				tier = 4
				clause = 386400
				if teammate() and (skill and not arts and m.stolen_def>=1. and single()):
					if evidence: old_state = state_digest()
					protect_front()
					fired()


# 诺威尔
func _char_4173_nowell(key: String) -> void:
	match key:
		"heal":
			# 精准配镜
			if rank>=2:
				tier = 2
				clause = 387200
				if same and (not skill and p.impaired(u) and raw>0.):
					if evidence: old_state = state_digest()
					unique(u,"priority")
					fired()
			# 疗程交接
			if rank>=4:
				tier = 4
				clause = 387401
				if same and (skill and p.impaired(u)):
					if evidence: old_state = state_digest()
					mark(u,"ail")
					fired()
		"supply":
			# 精准配镜
			if rank>=2:
				tier = 2
				clause = 387201
				if same and (not skill and x.has("list")):
					if evidence: old_state = state_digest()
					use_cream()
					fired()
			# 步履不停
			if rank>=3:
				tier = 3
				clause = 387301
				if same and (not skill and x.has("list")):
					if evidence: old_state = state_digest()
					reassign_call()
					fired()
			# 疗程交接
			if rank>=4:
				tier = 4
				clause = 387400
				if same and (tag=="treatment"):
					if evidence: old_state = state_digest()
					alternate_pulse()
					fired()
		"tick":
			# 步履不停
			if rank>=3:
				tier = 3
				clause = 387300
				if same:
					if evidence: old_state = state_digest()
					urgent_call()
					fired(true)


# 水灯心
func _char_4177_brigid(key: String) -> void:
	match key:
		"hit":
			# 结绳老手
			if rank>=2:
				tier = 2
				clause = 388200
				if same and (not has("ready") and every(20)):
					if evidence: old_state = state_digest()
					flag("ready")
					fired()
		"incoming":
			# 结绳老手
			if rank>=2:
				tier = 2
				clause = 388201
				if same and (not arts and use("ready") and roll(35.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"kill":
			# 所熟知的
			if rank>=3:
				tier = 3
				clause = 388300
				if same and (x.basic and main_target() and not x.shot.get("attached",false)):
					if evidence: old_state = state_digest()
					ph(select(around(f,1.,"",f),"near",at),55.)
					fired()
		"shot":
			# 所熟知的
			if rank>=3:
				tier = 3
				clause = 388301
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("attached")
					fired()
		"retarget":
			# 松绳
			if rank>=4:
				tier = 4
				clause = 388400
				if same and (tag=="blade"):
					if evidence: old_state = state_digest()
					wheel_stop()
					fired()


# 钼铅
func _char_4171_wulfen(key: String) -> void:
	match key:
		"deploy":
			# 探险家的口袋
			if rank>=2:
				tier = 2
				clause = 389200
				if same:
					if evidence: old_state = state_digest()
					m["ore_stock"]=0
					fired()
		"return":
			# 探险家的口袋
			if rank>=2:
				tier = 2
				clause = 389201
				if same and (tag=="ore" and o.ready>now and m.get("ore_stock",0)<4 and once()):
					if evidence: old_state = state_digest()
					return_ore()
					fired()
		"blast":
			# “驱兽专用”
			if rank>=3:
				tier = 3
				clause = 389300
				if same and (tag=="mine" and o.get("ore_first",false) and has_target(f)):
					if evidence: old_state = state_digest()
					stun(f,.6)
					fired()
		"switch":
			# 错峰起爆
			if rank>=4:
				tier = 4
				clause = 389400
				if same and (tag=="ore"):
					if evidence: old_state = state_digest()
					ore_signal()
					fired()
		"tick":
			# 错峰起爆
			if rank>=4:
				tier = 4
				clause = 389401
				if same:
					if evidence: old_state = state_digest()
					ore_enter()
					fired(true)


# 阿兰娜
func _char_4178_alanna(key: String) -> void:
	match key:
		"deploy":
			# 临时改装
			if rank>=2:
				tier = 2
				clause = 390200
				if same:
					if evidence: old_state = state_digest()
					choose_fitting()
					fired()
		"supply":
			# 临时改装
			if rank>=2:
				tier = 2
				clause = 390201
				if same and (tag=="fitting"):
					if evidence: old_state = state_digest()
					manual_fitting()
					fired()
		"finish":
			# 临时改装
			if rank>=2:
				tier = 2
				clause = 390202
				if same:
					if evidence: old_state = state_digest()
					reload_fitting()
					fired()
		"deal":
			# 临时改装
			if rank>=2:
				tier = 2
				clause = 390203
				if (x.basic and is_same(a,carrier())):
					if evidence: old_state = state_digest()
					set_x("flat_pen",3. if skill else 2.)
					fired()
		"hit":
			# 气动增压
			if rank>=3:
				tier = 3
				clause = 390300
				if (is_same(a,carrier()) and f.armor>0. and not has("lengthened")):
					if evidence: old_state = state_digest()
					flag("lengthened")
					adjust_tool()
					fired()
		"leave":
			# 现场转装
			if rank>=4:
				tier = 4
				clause = 390400
				if not same and (skill and is_same(a,carrier())):
					if evidence: old_state = state_digest()
					send_tool()
					fired()


# 聆音
func _char_4187_graceb(key: String) -> void:
	match key:
		"kill":
			# 趁势怜悯
			if rank>=2:
				tier = 2
				clause = 391200
				if same and (condition(f,"nerve_burst")):
					if evidence: old_state = state_digest()
					flag("hunt")
					keep("quarry",nfoe())
					fired()
		"touch":
			# 趁势怜悯
			if rank>=2:
				tier = 2
				clause = 391201
				if same and (not skill and getv("quarry",-1)!=nfoe() and use("hunt")):
					if evidence: old_state = state_digest()
					element(f,"nerve",25.)
					fired()
		"paddle":
			# 开颅挽歌
			if rank>=3:
				tier = 3
				clause = 391300
				if same:
					if evidence: old_state = state_digest()
					reset_route()
					fired(true)
		"shot":
			# 开颅挽歌
			if rank>=3:
				tier = 3
				clause = 391301
				if same and (not skill and contact):
					if evidence: old_state = state_digest()
					hunt_slash()
					fired()
		"hit":
			# 开颅挽歌
			if rank>=3:
				tier = 3
				clause = 391302
				if same and (x.shot.get("nerves",false)):
					if evidence: old_state = state_digest()
					element(f,"nerve",25.)
					fired()
		"burst":
			# 同归弥撒
			if rank>=4:
				tier = 4
				clause = 391400
				if not same and (tag=="nerve"):
					if evidence: old_state = state_digest()
					record_hunt()
					fired()


# Miss.Christine
func _char_4198_christ(key: String) -> void:
	match key:
		"burst":
			# 诱人美馔
			if rank>=2:
				tier = 2
				clause = 392200
				if (tag=="nerve" and view(f,skill) and delay(2.99,f)):
					if evidence: old_state = state_digest()
					nerve_fire()
					fired()
		"shot":
			# 自由用餐礼仪
			if rank>=3:
				tier = 3
				clause = 392300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					set_x("extra",1)
					set_x("double")
					fired()
			# 正餐
			if rank>=4:
				tier = 4
				clause = 392401
				if same and (not skill and x.get("double",false) and has_target(prior("spirit"))):
					if evidence: old_state = state_digest()
					set_x("next_aim",prior("spirit"))
					fired()
		"hit":
			# 自由用餐礼仪
			if rank>=3:
				tier = 3
				clause = 392301
				if same and (x.shot.get("double",false)):
					if evidence: old_state = state_digest()
					element(f,"nerve",25.)
					fired()
			# 正餐
			if rank>=4:
				tier = 4
				clause = 392400
				if same and (skill and tag=="元素" and condition(f,"nerve_burst")):
					if evidence: old_state = state_digest()
					fired_spirit()
					fired()


# 蒂比
func _char_4191_tippi(key: String) -> void:
	match key:
		"tick":
			# 片场工作指南
			if rank>=2:
				tier = 2
				clause = 393200
				if same:
					if evidence: old_state = state_digest()
					pilot_step()
					fired(true)
		"switch":
			# 片场工作指南
			if rank>=2:
				tier = 2
				clause = 393201
				if same and (tag=="intercept" and has("stored")):
					if evidence: old_state = state_digest()
					set_x("go",false)
					fired()
			# 紧急候场
			if rank>=4:
				tier = 4
				clause = 393400
				if same and (tag=="intercept" and has("stored")):
					if evidence: old_state = state_digest()
					reserve_pilot()
					fired()
		"incoming":
			# 片场工作指南
			if rank>=2:
				tier = 2
				clause = 393202
				if same and (has_target(f)):
					if evidence: old_state = state_digest()
					take_flight()
					fired()
		"shot":
			# 专业喷绘技巧
			if rank>=3:
				tier = 3
				clause = 393300
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					paint_tip()
					fired()
		"aim":
			# 专业喷绘技巧
			if rank>=3:
				tier = 3
				clause = 393301
				if same and (skill):
					if evidence: old_state = state_digest()
					keep_paint()
					fired()
		"finish":
			# 紧急候场
			if rank>=4:
				tier = 4
				clause = 393401
				if same and (has("saved")):
					if evidence: old_state = state_digest()
					flag("stored")
					fired()


# 录武官
func _char_4196_reckpr(key: String) -> void:
	match key:
		"cast":
			# 学成于聚
			if rank>=2:
				tier = 2
				clause = 394200
				if not same and (view(a) and once(str(a._serial)+":"+str(a.get("ability_stamp",0)))):
					if evidence: old_state = state_digest()
					trickle()
					fired()
			# 传授关窍
			if rank>=4:
				tier = 4
				clause = 394400
				if not same and (condition(a,"charm") and a.get("charm_caster",-1)==serial and delay(1.,a)):
					if evidence: old_state = state_digest()
					lend_charm()
					fired()
		"pulse":
			# 触类旁通
			if rank>=3:
				tier = 3
				clause = 394300
				if same and (tag=="care" and not skill and every(3)):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},u,"range"),60.)
					fired()


# 松桐
func _char_4199_makiri(key: String) -> void:
	match key:
		"tick":
			# 慢手有筹
			if rank>=2:
				tier = 2
				clause = 395200
				if same and (now-m.since>=15. and battle()):
					if evidence: old_state = state_digest()
					war["reform"]=true
					fired()
		"deal":
			# 慢手有筹
			if rank>=2:
				tier = 2
				clause = 395201
				if (war.get("reform",false) and x.basic and a.get("class","") in ["重装","辅助"] and battle(a)):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
		"cast":
			# 入场安排
			if rank>=3:
				tier = 3
				clause = 395300
				if same:
					if evidence: old_state = state_digest()
					record_order()
					fired()
		"deploy":
			# 入场安排
			if rank>=3:
				tier = 3
				clause = 395301
				if not same and (val("loan:"+key_of(a))>0):
					if evidence: old_state = state_digest()
					carry_ticket()
					fired()
			# 残局
			if rank>=4:
				tier = 4
				clause = 395400
				if not same and (skill and a.get("commission",0.)>0.):
					if evidence: old_state = state_digest()
					deliver_order()
					fired()
		"supply":
			# 残局
			if rank>=4:
				tier = 4
				clause = 395401
				if same and (tag=="commission"):
					if evidence: old_state = state_digest()
					next_commission()
					fired()


# 吉星
func _char_4203_kichi(key: String) -> void:
	match key:
		"kill":
			# 好运连击！
			if rank>=2:
				tier = 2
				clause = 396200
				if same:
					if evidence: old_state = state_digest()
					record_roll()
					fired()
		"cast":
			# 好运连击！
			if rank>=2:
				tier = 2
				clause = 396201
				if same:
					if evidence: old_state = state_digest()
					begin_roll()
					fired()
		"finish":
			# 好运连击！
			if rank>=2:
				tier = 2
				clause = 396202
				if same:
					if evidence: old_state = state_digest()
					war["roll"]=int(m.get("rotation",0))
					fired()
		"volley":
			# 欢迎您来！
			if rank>=3:
				tier = 3
				clause = 396300
				if same:
					if evidence: old_state = state_digest()
					pop_note()
					fired(true)
		"hit":
			# 欢迎您来！
			if rank>=3:
				tier = 3
				clause = 396301
				if same and (x.basic and main_target() and use("scatter")):
					if evidence: old_state = state_digest()
					splash(1.,100.,"ph")
					fired()
			# 三轮齐备
			if rank>=4:
				tier = 4
				clause = 396400
				if not same:
					if evidence: old_state = state_digest()
					keep("other:"+key_of(f),a._serial)
					fired(true)
		"status":
			# 三轮齐备
			if rank>=4:
				tier = 4
				clause = 396401
				if same and (skill and raw>0.):
					if evidence: old_state = state_digest()
					give_luck()
					fired()


# 祐天寺若麦
func _char_4185_amoris(key: String) -> void:
	match key:
		"hit":
			# 双利手
			if rank>=2:
				tier = 2
				clause = 397200
				if same and (x.basic and contact):
					if evidence: old_state = state_digest()
					clock_beat()
					fired(true)
			# 合奏强拍
			if rank>=4:
				tier = 4
				clause = 397400
				if same and (skill and x.basic):
					if evidence: old_state = state_digest()
					eighth()
					fired()
		"paddle":
			# 如焰般热烈
			if rank>=3:
				tier = 3
				clause = 397300
				if same:
					if evidence: old_state = state_digest()
					use("ornament")
					fired(true)
		"touch":
			# 如焰般热烈
			if rank>=3:
				tier = 3
				clause = 397301
				if same and (not skill and not has("ornament")):
					if evidence: old_state = state_digest()
					flag("ornament")
					recoil_pair()
					fired()


# 八幡海铃
func _char_4186_tmoris(key: String) -> void:
	match key:
		"hit":
			# 应召而至
			if rank>=2:
				tier = 2
				clause = 398200
				if same and (x.basic and round_once(f) and roll(40. if skill else 20.)):
					if evidence: old_state = state_digest()
					chord_hit()
					fired()
		"cast":
			# 颤栗之弦
			if rank>=3:
				tier = 3
				clause = 398300
				if not same and (matches(a,"mujica")):
					if evidence: old_state = state_digest()
					five_notes()
					fired()
			# 恐惧合奏
			if rank>=4:
				tier = 4
				clause = 398400
				if same:
					if evidence: old_state = state_digest()
					fright()
					fired()
		"status":
			# 恐惧合奏
			if rank>=4:
				tier = 4
				clause = 398401
				if same and (skill and marked(f,"fear") and condition(f,"halt") and single(f)):
					if evidence: old_state = state_digest()
					fever()
					fired()


# 若叶睦
func _char_4183_mortis(key: String) -> void:
	match key:
		"switch":
			# 另一个“她”
			if rank>=2:
				tier = 2
				clause = 399200
				if same and (tag=="doll"):
					if evidence: old_state = state_digest()
					m.doll_until=now+4.
					fired()
			# 多首野兽
			if rank>=3:
				tier = 3
				clause = 399300
				if same and (tag=="doll" and has_target(ally("other","near",1.))):
					if evidence: old_state = state_digest()
					take_aim()
					fired()
			# 代价与替身
			if rank>=4:
				tier = 4
				clause = 399400
				if same and (tag=="doll" and m.get("recoiling",false) and single()):
					if evidence: old_state = state_digest()
					take_aim()
					fever()
					fired()
		"volley":
			# 另一个“她”
			if rank>=2:
				tier = 2
				clause = 399201
				if not same and (m.doll_until>now and matches(a,"mujica") and count_hits()>0 and roll(20.)):
					if evidence: old_state = state_digest()
					m.doll_until=maxf(now,m.doll_until-.5)
					fired()
