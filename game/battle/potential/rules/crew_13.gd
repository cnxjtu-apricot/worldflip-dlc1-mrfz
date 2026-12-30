extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		208: _char_4228_closur(key)
		209: _char_1052_kalts2(key)
		210: _char_1048_orchd2(key)
		211: _char_4229_aphris(key)
		212: _char_4230_mcnist(key)
		213: _char_4235_thumpy(key)
		214: _char_1015_aglna2(key)
		215: _char_4217_makoto(key)
		216: _char_4231_clemnt(key)
		217: _char_4246_dminon(key)
		218: _char_4244_tocka(key)
		219: _char_4247_oxi(key)
		220: _char_4152_morphs(key)
		221: _char_128_plosis(key)
		222: _char_115_headbr(key)
		223: _char_102_texas(key)


# 可露希尔
func _char_4228_closur(key: String) -> void:
	match key:
		"cast":
			# 递归策略
			if rank>=2:
				tier = 2
				clause = 208200
				if same:
					if evidence: old_state = state_digest()
					tag_each(pets(),"pet_shield",99999.)
					fired(true)
		"deathPrep":
			# 递归策略
			if rank>=2:
				tier = 2
				clause = 208201
				if same and (eat(o,"pet_shield")):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
		"volley":
			# 模型扩展
			if rank>=3:
				tier = 3
				clause = 208300
				if same and (not skill and count_hits()>0):
					if evidence: old_state = state_digest()
					reinforce()
					fired()
		"castReady":
			# 极限调度
			if rank>=4:
				tier = 4
				clause = 208400
				if not same and (can_lend(a)):
					if evidence: old_state = state_digest()
					lend(a)
					fired()


# 凯尔希·思衡托
func _char_1052_kalts2(key: String) -> void:
	match key:
		"tick":
			# 应急肃正防线
			if rank>=2:
				tier = 2
				clause = 209200
				if same:
					if evidence: old_state = state_digest()
					when_airborne()
					fired(true)
			# 医者丰碑
			if rank>=4:
				tier = 4
				clause = 209400
				if same:
					if evidence: old_state = state_digest()
					first_guard()
					fired(true)
		"shot":
			# 应急肃正防线
			if rank>=2:
				tier = 2
				clause = 209201
				if not same and (condition(f,"flying") and eat(a,"extra")):
					if evidence: old_state = state_digest()
					set_x("bonus_air",1)
					fired()
		"heal":
			# 保护性拒止
			if rank>=3:
				tier = 3
				clause = 209300
				if same and (raw>0. and every(3)):
					if evidence: old_state = state_digest()
					medical_strike()
					fired()


# 焰狐龙梓兰
func _char_1048_orchd2(key: String) -> void:
	match key:
		"cast":
			# 刚射
			if rank>=2:
				tier = 2
				clause = 210200
				if same and (m.charge>=1.):
					if evidence: old_state = state_digest()
					first_arrow()
					fired()
		"finish":
			# 飞翔瞪射
			if rank>=3:
				tier = 3
				clause = 210300
				if same and (high and not x.early):
					if evidence: old_state = state_digest()
					flag("takeoff",.8)
					after(.8,"pulse",m,50.,"land")
					fired()
		"aura":
			# 飞翔瞪射
			if rank>=3:
				tier = 3
				clause = 210301
				if same and (has("takeoff")):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
		"timer":
			# 飞翔瞪射
			if rank>=3:
				tier = 3
				clause = 210302
				if same and (tag=="land"):
					if evidence: old_state = state_digest()
					zone(m,1.,50,"ph","ground")
					fired()
		"leave":
			# 翔虫机动
			if rank>=4:
				tier = 4
				clause = 210400
				if same:
					if evidence: old_state = state_digest()
					war["beacon"]=origin
					fired()
			# 翔虫机动
			if rank>=4:
				tier = 4
				clause = 210402
				if same and (x.manual):
					if evidence: old_state = state_digest()
					m["fast_rejoin"]=3.
					fired()
		"death":
			# 翔虫机动
			if rank>=4:
				tier = 4
				clause = 210401
				if same:
					if evidence: old_state = state_digest()
					haste_return(3.)
					fired()
		"deploy":
			# 翔虫机动
			if rank>=4:
				tier = 4
				clause = 210403
				if same and (war.has("beacon") and origin.distance_to(war.beacon)<=cell):
					if evidence: old_state = state_digest()
					m["reach_next"]=true
					flag("reach",3.)
					fired()
		"tick":
			# 翔虫机动
			if rank>=4:
				tier = 4
				clause = 210404
				if same and (m.get("reach_next",false) and not has("reach")):
					if evidence: old_state = state_digest()
					m["reach_next"]=false
					fired()


# 谬因
func _char_4229_aphris(key: String) -> void:
	match key:
		"device":
			# 连续映射
			if rank>=2:
				tier = 2
				clause = 211200
				if same and (tag=="prism" and battle()):
					if evidence: old_state = state_digest()
					o.until=now+99999.
					fired()
		"deploy":
			# 临界瞬爆
			if rank>=3:
				tier = 3
				clause = 211300
				if same:
					if evidence: old_state = state_digest()
					m["redirect_beam"]=true
					fired()
		"deal":
			# 取样优化
			if rank>=4:
				tier = 4
				clause = 211400
				if not same and (arts and view(a,skill) and through_prism()):
					if evidence: old_state = state_digest()
					set_x("res_pen",10.)
					fired()


# 机械师
func _char_4230_mcnist(key: String) -> void:
	match key:
		"touch":
			# 聚类分析
			if rank>=2:
				tier = 2
				clause = 212200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					patch(f,.6,3,30,"ph",.1)
					fired()
		"block":
			# 协防术式
			if rank>=3:
				tier = 3
				clause = 212300
				if same and (x.broke):
					if evidence: old_state = state_digest()
					shock_shell(u)
					fired()
		"deploy":
			# 生命方程
			if rank>=4:
				tier = 4
				clause = 212400
				if same:
					if evidence: old_state = state_digest()
					shield(m,m.hp_max*.2,99999.,"shell")
					fired()
		"spawn":
			# 生命方程
			if rank>=4:
				tier = 4
				clause = 212401
				if same and (tag=="pet"):
					if evidence: old_state = state_digest()
					keep("cap"+key_of(o),m.hp_max*.2)
					fired()
		"deathPrep":
			# 生命方程
			if rank>=4:
				tier = 4
				clause = 212402
				if same and (getv("cap"+key_of(o))>0.):
					if evidence: old_state = state_digest()
					shell_pet()
					fired()


# 珊比
func _char_4235_thumpy(key: String) -> void:
	match key:
		"touch":
			# “还不走？”
			if rank>=2:
				tier = 2
				clause = 213200
				if same:
					if evidence: old_state = state_digest()
					together()
					fired()
		"finish":
			# “慢慢走~”
			if rank>=3:
				tier = 3
				clause = 213300
				if same:
					if evidence: old_state = state_digest()
					snare_field(origin+face*cell,1.,2.,"halt",.5,1.,99,false)
					fired()
		"tick":
			# “慢慢走~”
			if rank>=3:
				tier = 3
				clause = 213301
				if same and (local.has("traps")):
					if evidence: old_state = state_digest()
					trap_tick()
					fired(true)
		"hit":
			# 坚硬脚板
			if rank>=4:
				tier = 4
				clause = 213400
				if same:
					if evidence: old_state = state_digest()
					mark(f,"acid")
					fired(true)
		"burst":
			# 坚硬脚板
			if rank>=4:
				tier = 4
				clause = 213401
				if (tag=="corrosion" and marked(f,"acid")):
					if evidence: old_state = state_digest()
					inc("def",10)
					shield(m,m.hp_max*.05)
					fired()
		"aura":
			# 坚硬脚板
			if rank>=4:
				tier = 4
				clause = 213402
				if same and (val("def")>0):
					if evidence: old_state = state_digest()
					aura(m,"def",val("def")*2.)
					fired()


# 予愿安洁莉娜
func _char_1015_aglna2(key: String) -> void:
	match key:
		"deploy":
			# 极速送达
			if rank>=2:
				tier = 2
				clause = 214200
				if same:
					if evidence: old_state = state_digest()
					p.apply(m,"lift",1.)
					fired()
			# 重力自定义
			if rank>=3:
				tier = 3
				clause = 214300
				if same and (once()):
					if evidence: old_state = state_digest()
					liftoff()
					fired()
		"shot":
			# 极速送达
			if rank>=2:
				tier = 2
				clause = 214201
				if same and (once()):
					if evidence: old_state = state_digest()
					ph(target("","near",f),50.)
					fired()
		"hit":
			# 天穹间的舞步
			if rank>=4:
				tier = 4
				clause = 214400
				if (p.flying(f) and (p.profile(a).has("fly") or condition(a,"lift")) and near(f,1.,a) and not marked(a,"stop")):
					if evidence: old_state = state_digest()
					intercept_start()
					fired()
		"tick":
			# 天穹间的舞步
			if rank>=4:
				tier = 4
				clause = 214401
				if same:
					if evidence: old_state = state_digest()
					intercept_heal()
					fired(true)


# 结城理
func _char_4217_makoto(key: String) -> void:
	match key:
		"offer":
			# 俄耳甫斯的竖琴
			if rank>=2:
				tier = 2
				clause = 215200
				if same and (skill and hp(u)<.5):
					if evidence: old_state = state_digest()
					set_x("val",power()*.9)
					fired()
		"hit":
			# 塔纳托斯的囚锁
			if rank>=3:
				tier = 3
				clause = 215300
				if same and (not skill and once(str(casts)+key_of(f)) and roll(35.)):
					if evidence: old_state = state_digest()
					status(f,"fear",.7)
					fired()
		"finish":
			# S.E.E.S.队长
			if rank>=4:
				tier = 4
				clause = 215400
				if same:
					if evidence: old_state = state_digest()
					farewell()
					fired()


# 克莱门莎
func _char_4231_clemnt(key: String) -> void:
	match key:
		"touch":
			# 冲蚀
			if rank>=2:
				tier = 2
				clause = 216200
				if same and (physical() and every(3)):
					if evidence: old_state = state_digest()
					p.element(m,f,"corrosion",raw*.2)
					fired()
		"burst":
			# 风暴潮
			if rank>=3:
				tier = 3
				clause = 216300
				if (tag=="corrosion"):
					if evidence: old_state = state_digest()
					ph(through(f,2.),70)
					fired()
		"incoming":
			# 习得性防御
			if rank>=4:
				tier = 4
				clause = 216400
				if same and (has_target(f) and (at-origin).dot(face)>=0.):
					if evidence: old_state = state_digest()
					alter(60 if sea_enemy(f) else 75)
					fired()


# 国度
func _char_4246_dminon(key: String) -> void:
	match key:
		"tick":
			# 停步
			if rank>=2:
				tier = 2
				clause = 217200
				if same:
					if evidence: old_state = state_digest()
					homeland()
					fired(true)
		"finish":
			# 停步
			if rank>=2:
				tier = 2
				clause = 217201
				if same:
					if evidence: old_state = state_digest()
					inc("country")
					fired()
		"escape":
			# 受戮
			if rank>=3:
				tier = 3
				clause = 217300
				if (tag=="evade" and p.on_land(m,at) and delay(3.,f)):
					if evidence: old_state = state_digest()
					set_x("accurate")
					fired()
		"leave":
			# 此身为界
			if rank>=4:
				tier = 4
				clause = 217400
				if same:
					if evidence: old_state = state_digest()
					last_land()
					fired()


# 冻河
func _char_4244_tocka(key: String) -> void:
	match key:
		"resource":
			# 一无所有之人
			if rank>=2:
				tier = 2
				clause = 218200
				if same and (tag=="partner"):
					if evidence: old_state = state_digest()
					unique(u,"ward")
					fired()
			# 意欲呼啸之心
			if rank>=3:
				tier = 3
				clause = 218300
				if same and (tag=="partner" and x.transfer and u.charge>=1.):
					if evidence: old_state = state_digest()
					unique(u,"auto")
					fired()
			# 雪的印痕
			if rank>=4:
				tier = 4
				clause = 218400
				if same and (tag=="partner"):
					if evidence: old_state = state_digest()
					flag("wave")
					fired()
		"incoming":
			# 一无所有之人
			if rank>=2:
				tier = 2
				clause = 218201
				if not same and (eat(a,"ward")):
					if evidence: old_state = state_digest()
					shield(a,power()*.8,2.)
					fired()
		"volley":
			# 意欲呼啸之心
			if rank>=3:
				tier = 3
				clause = 218301
				if not same and (count_hits()>0 and eat(a,"auto") and b.assist and a.charge>=1.):
					if evidence: old_state = state_digest()
					a["auto_once"]=true
					fired()
			# 雪的印痕
			if rank>=4:
				tier = 4
				clause = 218401
				if same and (not skill and count_hits()>0 and use("wave")):
					if evidence: old_state = state_digest()
					zone(f,1.,60.)
					status(f,"weaken",2.,15.)
					fired()


# 塔露拉
func _char_4247_oxi(key: String) -> void:
	match key:
		"touch":
			# 照霎白夜
			if rank>=2:
				tier = 2
				clause = 219200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					zone(f,1.,50.,"ar","",f)
					status(f,"fear",.6)
					fired()
		"incoming":
			# 阂断骤雪
			if rank>=3:
				tier = 3
				clause = 219300
				if same and (skill and has_target(f) and single()):
					if evidence: old_state = state_digest()
					ember_hurt()
					fired()
		"burst":
			# 我即火焰
			if rank>=4:
				tier = 4
				clause = 219400
				if (tag=="burn"):
					if evidence: old_state = state_digest()
					mark(f,"burn",3.)
					fired()
		"tick":
			# 我即火焰
			if rank>=4:
				tier = 4
				clause = 219401
				if same:
					if evidence: old_state = state_digest()
					wake_fire()
					fired(true)


# 莫菲丝
func _char_4152_morphs(key: String) -> void:
	match key:
		"exec":
			# 群星高高挂
			if rank>=2:
				tier = 2
				clause = 220200
				if same and (tag=="sacrifice"):
					if evidence: old_state = state_digest()
					inc("star",8)
					fired()
		"hit":
			# 群星高高挂
			if rank>=2:
				tier = 2
				clause = 220201
				if same and (not skill and arts and x.basic and take("star")):
					if evidence: old_state = state_digest()
					zone(f,1.,50,"ar")
					fired()
		"pet":
			# 闹钟静悄悄
			if rank>=3:
				tier = 3
				clause = 220300
				if same and (delay(2.,key_of(o)+"/"+key_of(f)) and roll(20.)):
					if evidence: old_state = state_digest()
					status(f,"sleep",.8)
					fired()
		"petDie":
			# 碰碰撞圆舞曲
			if rank>=4:
				tier = 4
				clause = 220400
				if same and (not x.expired):
					if evidence: old_state = state_digest()
					servant_hit(select(around(o,1.5),"near",pos(o)))
					fired()
		"timer":
			# 碰碰撞圆舞曲
			if rank>=4:
				tier = 4
				clause = 220401
				if same and (tag=="ram"):
					if evidence: old_state = state_digest()
					ram_attack()
					fired()
		"deal":
			# 碰碰撞圆舞曲
			if rank>=4:
				tier = 4
				clause = 220402
				if same and (arts and marked(f,"ram")):
					if evidence: old_state = state_digest()
					set_x("res_pen",val("ram"+key_of(f)))
					fired()


# 白面鸮
func _char_128_plosis(key: String) -> void:
	match key:
		"tick":
			# 技力光环
			if rank>=2:
				tier = 2
				clause = 221200
				if same:
					if evidence: old_state = state_digest()
					owl_mileage()
					fired(true)
			# 交接输液
			if rank>=4:
				tier = 4
				clause = 221401
				if same and (skill):
					if evidence: old_state = state_digest()
					owl_track()
					fired(true)
		"pulse":
			# 治疗强化·γ型
			if rank>=3:
				tier = 3
				clause = 221300
				if same and (tag=="care" and has("heal")):
					if evidence: old_state = state_digest()
					before_shot()
					fired()
			# 治疗强化·γ型
			if rank>=3:
				tier = 3
				clause = 221301
				if same and (tag=="care" and count_hits()>=2):
					if evidence: old_state = state_digest()
					flag("heal")
					fired()
		"cast":
			# 交接输液
			if rank>=4:
				tier = 4
				clause = 221400
				if same:
					if evidence: old_state = state_digest()
					owl_track()
					fired()


# 凛冬
func _char_115_headbr(key: String) -> void:
	match key:
		"deploy":
			# 冲锋领袖
			if rank>=2:
				tier = 2
				clause = 222200
				if (linked(a) and role(a,"先锋")):
					if evidence: old_state = state_digest()
					first_march()
					fired()
		"touch":
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 222300
				if same and (every(3)):
					if evidence: old_state = state_digest()
					dp(3.)
					fired()
		"kill":
			# 接力号令
			if rank>=4:
				tier = 4
				clause = 222400
				if (skill and linked(a) and role(a,"先锋") and single()):
					if evidence: old_state = state_digest()
					unique(a,"gift")
					fired()
		"sp":
			# 接力号令
			if rank>=4:
				tier = 4
				clause = 222401
				if (marked(a,"gift") and eat(a,"gift")):
					if evidence: old_state = state_digest()
					gift_next()
					fired()


# 德克萨斯
func _char_102_texas(key: String) -> void:
	match key:
		"deploy":
			# 战术快递
			if rank>=2:
				tier = 2
				clause = 223200
				if same and (battle()):
					if evidence: old_state = state_digest()
					sp(partner("charge","sp"),2.)
					fired()
		"paddle":
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 223300
				if same and (battle()):
					if evidence: old_state = state_digest()
					dp(3.)
					fired()
		"cast":
			# 第二阵雨
			if rank>=4:
				tier = 4
				clause = 223400
				if same:
					if evidence: old_state = state_digest()
					flag("rain",.14)
					fired(true)
		"hit":
			# 第二阵雨
			if rank>=4:
				tier = 4
				clause = 223401
				if same and (has("rain") and arts):
					if evidence: old_state = state_digest()
					mark(f,"rain",.25)
					fired(true)
		"pulse":
			# 第二阵雨
			if rank>=4:
				tier = 4
				clause = 223402
				if same and (tag=="rain"):
					if evidence: old_state = state_digest()
					edge_rain()
					fired()
