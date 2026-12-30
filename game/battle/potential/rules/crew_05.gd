extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		80: _char_112_siege(key)
		81: _char_134_ifrit(key)
		82: _char_180_amgoat(key)
		83: _char_291_aglina(key)
		84: _char_147_shining(key)
		85: _char_179_cgbird(key)
		86: _char_136_hsguma(key)
		87: _char_202_demkni(key)
		88: _char_172_svrash(key)
		89: _char_263_skadi(key)
		90: _char_010_chen(key)
		91: _char_340_shwaz(key)
		92: _char_188_helage(key)
		93: _char_248_mgllan(key)
		94: _char_213_mostma(key)
		95: _char_017_huang(key)


# 推进之王
func _char_112_siege(key: String) -> void:
	match key:
		"paddle":
			# 冲锋号令·γ型
			if rank>=2:
				tier = 2
				clause = 80200
				if same and (delay(4.)):
					if evidence: old_state = state_digest()
					sp(ally("team 先锋","random"))
					fired()
		"volley":
			# 碎颅击
			if rank>=3:
				tier = 3
				clause = 80300
				if same and (count_hits()==1 and grounded() and delay(2.)):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
		"kill":
			# 粉碎
			if rank>=4:
				tier = 4
				clause = 80400
				if not same and (grounded() and near(f,1.) and once(f)):
					if evidence: old_state = state_digest()
					trickle()
					fired()


# 伊芙利特
func _char_134_ifrit(key: String) -> void:
	match key:
		"tick":
			# 狂热
			if rank>=2:
				tier = 2
				clause = 81200
				if same:
					if evidence: old_state = state_digest()
					time_in_view(2.,50)
					fired()
			# 莱茵回路
			if rank>=4:
				tier = 4
				clause = 81400
				if same and (period(6.) and not skill and not m.casting):
					if evidence: old_state = state_digest()
					trickle()
					fired()
		"volley":
			# 炎爆
			if rank>=3:
				tier = 3
				clause = 81300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					dot(f,3,30)
					status(f,"reduceArmor",3.,15.)
					fired()


# 艾雅法拉
func _char_180_amgoat(key: String) -> void:
	match key:
		"aura":
			# 炎息
			if rank>=2:
				tier = 2
				clause = 82200
				if same:
					if evidence: old_state = state_digest()
					share(party("术师"),"atk",10)
					fired()
		"shot":
			# 点燃
			if rank>=3:
				tier = 3
				clause = 82300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					flag("ignite",.2)
					fired()
		"deal":
			# 点燃
			if rank>=3:
				tier = 3
				clause = 82301
				if same and (x.basic and use("ignite")):
					if evidence: old_state = state_digest()
					drop_ignition(f)
					mark(f,"lit",.01)
					fired()
			# 熔岩蚀抗
			if rank>=4:
				tier = 4
				clause = 82400
				if same and (marked(f,"lit")):
					if evidence: old_state = state_digest()
					status(f,"reduceRes",3.,20.)
					eat(f,"lit")
					fired()


# 安洁莉娜
func _char_291_aglina(key: String) -> void:
	match key:
		"tick":
			# 秘杖·速充模式
			if rank>=2:
				tier = 2
				clause = 83200
				if same:
					if evidence: old_state = state_digest()
					ready_away()
					fired()
		"deal":
			# 秘杖·微粒模式
			if rank>=3:
				tier = 3
				clause = 83300
				if same and (skill and x.basic and single()):
					if evidence: old_state = state_digest()
					alter(40)
					ar(f,68)
					ar(f,68)
					fired()
		"aura":
			# 兼职工作
			if rank>=4:
				tier = 4
				clause = 83400
				if same and (not skill and not m.casting):
					if evidence: old_state = state_digest()
					share(party(),"regen",1)
					fired()


# 闪灵
func _char_147_shining(key: String) -> void:
	match key:
		"heal":
			# 信条
			if rank>=2:
				tier = 2
				clause = 84200
				if same and (before()<.5 and delay(4.)):
					if evidence: old_state = state_digest()
					heal(u,40)
					fired()
			# 自动掩护
			if rank>=3:
				tier = 3
				clause = 84300
				if same and (raw>0. and every(3)):
					if evidence: old_state = state_digest()
					shield(u,power()*.35,3.,"ph")
					fired()
		"hurt":
			# 法典
			if rank>=4:
				tier = 4
				clause = 84400
				if not same and (not arts and a._serial!=last_patient and view(a,skill) and delay(3.)):
					if evidence: old_state = state_digest()
					early(m,.4)
					fired()


# 夜莺
func _char_179_cgbird(key: String) -> void:
	match key:
		"pulse":
			# 治疗强化·γ型
			if rank>=2:
				tier = 2
				clause = 85200
				if same and (tag=="care" and count_hits()>=3 and delay(2.)):
					if evidence: old_state = state_digest()
					heal(select(line_hits(),"low"),35)
					fired()
			# 法术护盾
			if rank>=3:
				tier = 3
				clause = 85300
				if same and (tag=="care" and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					protect(line_hits(),50.,3.,"ar")
					fired()
		"cast":
			# 转瞬即逝的幻影
			if rank>=4:
				tier = 4
				clause = 85400
				if same and (battle()):
					if evidence: old_state = state_digest()
					watcher()
					fired()


# 星熊
func _char_136_hsguma(key: String) -> void:
	match key:
		"volley":
			# 战意
			if rank>=2:
				tier = 2
				clause = 86200
				if same and (x.contact and count_hits()>=2 and delay(5.)):
					if evidence: old_state = state_digest()
					guard(m,2.,"ph")
					fired()
		"hurt":
			# 荆棘
			if rank>=3:
				tier = 3
				clause = 86300
				if same and (has_target(f) and delay(1.,f)):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"block":
			# 特种作战策略
			if rank>=4:
				tier = 4
				clause = 86400
				if same and (has_target(ally("other 重装","near",1.)) and delay(3.)):
					if evidence: old_state = state_digest()
					armor(ally("other 重装","near",1.),5.,2.,"ph")
					fired()


# 塞雷娅
func _char_202_demkni(key: String) -> void:
	match key:
		"tick":
			# 急救
			if rank>=2:
				tier = 2
				clause = 87200
				if same and (period(3.)):
					if evidence: old_state = state_digest()
					hold("kit",2)
					fired()
			# 急救
			if rank>=2:
				tier = 2
				clause = 87201
				if same and (val("kit")>0 and has_target(patient(2.,m,m)) and hp(patient(2.,m,m))<.5 and take("kit")):
					if evidence: old_state = state_digest()
					triage(patient(2.,m,m),80)
					fired()
		"touch":
			# 药物配置
			if rank>=3:
				tier = 3
				clause = 87300
				if same and (not skill and party("heal",2.).size()>=2 and delay(4.)):
					if evidence: old_state = state_digest()
					medic_wave()
					fired()
		"heal":
			# 精神回复
			if rank>=4:
				tier = 4
				clause = 87400
				if same and (raw>0. and delay(1.,"sp"+key_of(u))):
					if evidence: old_state = state_digest()
					pay_sp(u)
					fired()


# 银灰
func _char_172_svrash(key: String) -> void:
	match key:
		"deploy":
			# 鹰眼视觉
			if rank>=2:
				tier = 2
				clause = 88200
				if same:
					if evidence: old_state = state_digest()
					m["eagle"]=true
					fired()
		"deal":
			# 强力击
			if rank>=3:
				tier = 3
				clause = 88300
				if same and (contact and not skill and use("charge")):
					if evidence: old_state = state_digest()
					alter(180)
					flag("skip",.02)
					fired()
		"touch":
			# 强力击
			if rank>=3:
				tier = 3
				clause = 88301
				if same and (not skill and not use("skip") and every(3)):
					if evidence: old_state = state_digest()
					flag("charge")
					fired()
		"tick":
			# 雪境休整
			if rank>=4:
				tier = 4
				clause = 88400
				if same:
					if evidence: old_state = state_digest()
					crouch()
					fired()


# 斯卡蒂
func _char_263_skadi(key: String) -> void:
	match key:
		"paddle":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 89200
				if same:
					if evidence: old_state = state_digest()
					inc("flight")
					fired(true)
		"touch":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 89201
				if same and (marked(f,"duel") and once(str(val("flight"))+key_of(f))):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 89202
				if same:
					if evidence: old_state = state_digest()
					mark(f,"duel")
					fired(true)
		"body":
			# 跃浪击
			if rank>=3:
				tier = 3
				clause = 89300
				if same and (once()):
					if evidence: old_state = state_digest()
					ph(f,120)
					fired()
		"death":
			# 迅捷出击
			if rank>=4:
				tier = 4
				clause = 89400
				if same and (battle()):
					if evidence: old_state = state_digest()
					set_x("factor",.75)
					fired()


# 陈
func _char_010_chen(key: String) -> void:
	match key:
		"touch":
			# 鞘击
			if rank>=2:
				tier = 2
				clause = 90200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
		"kill":
			# 赤霄·绝影
			if rank>=3:
				tier = 3
				clause = 90300
				if same and (skill and has_target(close_to(f)) and single()):
					if evidence: old_state = state_digest()
					ph(close_to(f),40)
					ph(close_to(f),40)
					fired()
		"volley":
			# 持刀格斗术
			if rank>=4:
				tier = 4
				clause = 90400
				if same and (x.contact and not skill):
					if evidence: old_state = state_digest()
					boon("dodge",15,3.,1)
					fired()


# 黑
func _char_340_shwaz(key: String) -> void:
	match key:
		"shot":
			# 强弩
			if rank>=2:
				tier = 2
				clause = 91200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					m["break_plate"]=true
					fired()
			# 暮眼锐瞳
			if rank>=3:
				tier = 3
				clause = 91301
				if same and (has("over")):
					if evidence: old_state = state_digest()
					set_scheme()
					fired()
			# 交叉火力
			if rank>=4:
				tier = 4
				clause = 91400
				if not same and (role(a,"狙击")):
					if evidence: old_state = state_digest()
					mark(f,"lock",.5)
					fired(true)
			# 交叉火力
			if rank>=4:
				tier = 4
				clause = 91401
				if same and (marked(f,"lock") and delay(3.,f)):
					if evidence: old_state = state_digest()
					mark(f,"pair",2.)
					fired()
		"status":
			# 暮眼锐瞳
			if rank>=3:
				tier = 3
				clause = 91300
				if same and (condition(f,"reduceArmor") and cycle_target("plate",2)):
					if evidence: old_state = state_digest()
					flag("over")
					unique(f,"original")
					fired()
		"deal":
			# 交叉火力
			if rank>=4:
				tier = 4
				clause = 91402
				if (role(a,"狙击") and marked(f,"pair")):
					if evidence: old_state = state_digest()
					alter(108)
					fired()


# 赫拉格
func _char_188_helage(key: String) -> void:
	match key:
		"touch":
			# 新月
			if rank>=2:
				tier = 2
				clause = 92200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					ph(f,70)
					fired()
		"hit":
			# 弦月
			if rank>=3:
				tier = 3
				clause = 92300
				if same and (hp()<.5 and last_enemy==nfoe() and delay(4.)):
					if evidence: old_state = state_digest()
					guard(m,99999.,"ph")
					fired()
		"tick":
			# 运筹帷幄
			if rank>=4:
				tier = 4
				clause = 92400
				if same and (over(1.,not engaged())):
					if evidence: old_state = state_digest()
					self_life(3)
					fired()


# 麦哲伦
func _char_248_mgllan(key: String) -> void:
	match key:
		"tick":
			# 高效制冷模块
			if rank>=2:
				tier = 2
				clause = 93200
				if same and (not pets().is_empty()):
					if evidence: old_state = state_digest()
					relay_drone()
					fired()
		"exec":
			# 激光开采模块
			if rank>=3:
				tier = 3
				clause = 93300
				if same and (tag=="pet"):
					if evidence: old_state = state_digest()
					mark(o,"blast")
					fired()
		"pet":
			# 激光开采模块
			if rank>=3:
				tier = 3
				clause = 93301
				if same and (eat(o,"blast")):
					if evidence: old_state = state_digest()
					zone(f,1.,60,"ar")
					fired()
			# 光学折射配件
			if rank>=4:
				tier = 4
				clause = 93401
				if same and (o.get("hidden_t",0.)>now):
					if evidence: old_state = state_digest()
					o["hidden_t"]=now
					fired()
		"spawn":
			# 光学折射配件
			if rank>=4:
				tier = 4
				clause = 93400
				if same and (pet_trial()):
					if evidence: old_state = state_digest()
					o["hidden_t"]=now+3.
					fired()


# 莫斯提马
func _char_213_mostma(key: String) -> void:
	match key:
		"hit":
			# 攻击力强化·γ型
			if rank>=2:
				tier = 2
				clause = 94200
				if same and (skill and arts and condition(f,"stun") and single()):
					if evidence: old_state = state_digest()
					arrest()
					fired()
		"tick":
			# 攻击力强化·γ型
			if rank>=2:
				tier = 2
				clause = 94201
				if same and (not foes("@time !stun").is_empty()):
					if evidence: old_state = state_digest()
					ar(target("@time !stun"),50)
					eat(prior("time"),"time")
					fired()
			# 序时之匙
			if rank>=3:
				tier = 3
				clause = 94301
				if same and (not foes("@warp !stun").is_empty()):
					if evidence: old_state = state_digest()
					reset_warp()
					fired()
		"aura":
			# 序时之匙
			if rank>=3:
				tier = 3
				clause = 94300
				if same and (skill):
					if evidence: old_state = state_digest()
					tag_each(foes("range stun"),"warp")
					fired()
			# 主观缓时
			if rank>=4:
				tier = 4
				clause = 94400
				if same:
					if evidence: old_state = state_digest()
					pulse_cold()
					fired()


# 煌
func _char_017_huang(key: String) -> void:
	match key:
		"touch":
			# 强力击·γ型
			if rank>=2:
				tier = 2
				clause = 95200
				if same and (at_interval("tear",3)):
					if evidence: old_state = state_digest()
					ph(f,80)
					fired()
		"body":
			# 沸腾爆裂
			if rank>=3:
				tier = 3
				clause = 95300
				if same and (once(f) and every(3)):
					if evidence: old_state = state_digest()
					patch(f,1.,1,70,"ph",.4)
					fired()
		"tick":
			# 严酷训练
			if rank>=4:
				tier = 4
				clause = 95400
				if same and (now-m.since>=5. and (condition(m,"stun") or condition(m,"freeze"))):
					if evidence: old_state = state_digest()
					target_guard(m)
					fired()
