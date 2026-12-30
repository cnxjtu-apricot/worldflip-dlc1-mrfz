extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		176: _char_4058_pepe(key)
		177: _char_4141_marcil(key)
		178: _char_1019_siege2(key)
		179: _char_1502_crosly(key)
		180: _char_4026_vulpis(key)
		181: _char_1038_whitw2(key)
		182: _char_1039_thorn2(key)
		183: _char_1040_blaze2(key)
		184: _char_2026_yu(key)
		185: _char_4010_etlchi(key)
		186: _char_450_necras(key)
		187: _char_4179_monstr(key)
		188: _char_4194_rmixer(key)
		189: _char_4193_lemuen(key)
		190: _char_1041_angel2(key)
		191: _char_1042_phatm2(key)


# 佩佩
func _char_4058_pepe(key: String) -> void:
	match key:
		"aura":
			# 弥漫莲香
			if rank>=2:
				tier = 2
				clause = 176200
				if same:
					if evidence: old_state = state_digest()
					share(party("近卫"),"atk",8.)
					fired()
		"finish":
			# 盖戳解围
			if rank>=3:
				tier = 3
				clause = 176300
				if same:
					if evidence: old_state = state_digest()
					flag("stamp")
					fired()
		"tick":
			# 盖戳解围
			if rank>=3:
				tier = 3
				clause = 176301
				if same and ((condition(m,"stun") or p.status(m,"stun") or condition(m,"freeze")) and use("stamp")):
					if evidence: old_state = state_digest()
					cleanse(m,"stun freeze")
					fired()
		"touch":
			# 共振余震
			if rank>=4:
				tier = 4
				clause = 176400
				if same:
					if evidence: old_state = state_digest()
					after(.4,"pulse",m,40,"hammer")
					fired()
		"timer":
			# 共振余震
			if rank>=4:
				tier = 4
				clause = 176401
				if same and (tag=="hammer"):
					if evidence: old_state = state_digest()
					hammer_wave()
					fired()


# 玛露西尔
func _char_4141_marcil(key: String) -> void:
	match key:
		"tick":
			# 才女的实力
			if rank>=2:
				tier = 2
				clause = 177200
				if same and (not skill and prepared() and m.mana_left>=2. and foes().is_empty() and has_target(patient(999.,{},{},"range"))):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},{},"range"),80)
					m.mana_left-=2.
					m.next_basic=now+p.cycle(m,m.kit)
					fired()
			# 召唤使魔
			if rank>=3:
				tier = 3
				clause = 177301
				if same and (has("familiar") and now>=getv("puff")):
					if evidence: old_state = state_digest()
					familiar()
					keep("puff",now+2.)
					fired()
			# 可靠的同伴
			if rank>=4:
				tier = 4
				clause = 177402
				if same and (hungry()):
					if evidence: old_state = state_digest()
					m.mana_left+=8.
					war["ration"]=true
					fired()
		"cast":
			# 召唤使魔
			if rank>=3:
				tier = 3
				clause = 177300
				if same and (casts==2):
					if evidence: old_state = state_digest()
					flag("familiar")
					keep("puff",now+2.)
					fired()
		"deploy":
			# 可靠的同伴
			if rank>=4:
				tier = 4
				clause = 177400
				if same:
					if evidence: old_state = state_digest()
					m["mana_bonus"]=25.
					fired()
			# 可靠的同伴
			if rank>=4:
				tier = 4
				clause = 177401
				if same and (battle("bonus")):
					if evidence: old_state = state_digest()
					m.mana_left+=25.
					fired()


# 维娜·维多利亚
func _char_1019_siege2(key: String) -> void:
	match key:
		"touch":
			# 重铸晖光
			if rank>=2:
				tier = 2
				clause = 178200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					zone(f,1.,50.,"pure","ground",f)
					fired()
		"movement":
			# 进赴故土
			if rank>=3:
				tier = 3
				clause = 178300
				if same and (raw>0. and party("other",1.).size()>=2 and inc_progress(raw) and delay(4.)):
					if evidence: old_state = state_digest()
					trickle()
					fired()
		"hit":
			# 无拘的锋芒
			if rank>=4:
				tier = 4
				clause = 178400
				if same and (grounded() and once(f)):
					if evidence: old_state = state_digest()
					status(f,"tremble",1.)
					fired()


# 弑君者
func _char_1502_crosly(key: String) -> void:
	match key:
		"finish":
			# 尘烟蔽目
			if rank>=2:
				tier = 2
				clause = 179200
				if same:
					if evidence: old_state = state_digest()
					flag("veil",2.)
					fired()
			# 硝烟震爆
			if rank>=3:
				tier = 3
				clause = 179301
				if same and (not x.early):
					if evidence: old_state = state_digest()
					smoke_bomb()
					fired()
		"incoming":
			# 尘烟蔽目
			if rank>=2:
				tier = 2
				clause = 179201
				if same and (use("veil") and roll(40.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"hurt":
			# 硝烟震爆
			if rank>=3:
				tier = 3
				clause = 179300
				if same and (has_target(f)):
					if evidence: old_state = state_digest()
					mark(f,"danger")
					fired(true)
		"hit":
			# 弑君者威名
			if rank>=4:
				tier = 4
				clause = 179400
				if same and (grounded() and skill and at.distance_to(m.get("site",origin))<=2.*cell and not marked(f,"danger") and eat(f,"assassin")):
					if evidence: old_state = state_digest()
					ph(f,30)
					fired()
			# 弑君者威名
			if rank>=4:
				tier = 4
				clause = 179401
				if same and (grounded() and not marked(f,"danger") and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"assassin")
					fired()


# 忍冬
func _char_4026_vulpis(key: String) -> void:
	match key:
		"touch":
			# 小施惩戒
			if rank>=2:
				tier = 2
				clause = 180200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					hunt_target()
					fired()
			# 坠刃拷问
			if rank>=3:
				tier = 3
				clause = 180300
				if same and (not skill and condition(f,"halt") and delay(2.,f)):
					if evidence: old_state = state_digest()
					status(f,"bind",.6)
					fired()
		"tick":
			# 蓄势
			if rank>=4:
				tier = 4
				clause = 180400
				if same and (now-last_hurt>=4. and period(1.)):
					if evidence: old_state = state_digest()
					self_life(4)
					fired()
		"movement":
			# 蓄势
			if rank>=4:
				tier = 4
				clause = 180401
				if same and (now-last_hurt>=4. and distance_sp(280.) and delay(4.)):
					if evidence: old_state = state_digest()
					sp(lack("team"))
					fired()


# 荒芜拉普兰德
func _char_1038_whitw2(key: String) -> void:
	match key:
		"focus":
			# 慵怠者悲鸣
			if rank>=2:
				tier = 2
				clause = 181200
				if same and (tag=="wolf"):
					if evidence: old_state = state_digest()
					prefer_idle()
					fired(true)
		"tick":
			# 慵怠者悲鸣
			if rank>=2:
				tier = 2
				clause = 181201
				if same and (not skill):
					if evidence: old_state = state_digest()
					extra_wolf()
					fired(true)
		"pulse":
			# 逐猎狂飙
			if rank>=3:
				tier = 3
				clause = 181300
				if same and (tag=="wolf" and delay(3.,o)):
					if evidence: old_state = state_digest()
					status(f,"fear",.6)
					fired()
			# 逐猎狂飙
			if rank>=3:
				tier = 3
				clause = 181301
				if same and (tag=="unit" and val("last"+str(x.index))!=nfoe() and delay(3.,x.index)):
					if evidence: old_state = state_digest()
					status(f,"fear",.6)
					fired()
			# 逐猎狂飙
			if rank>=3:
				tier = 3
				clause = 181302
				if same and (tag=="unit"):
					if evidence: old_state = state_digest()
					put("last"+str(x.index),nfoe())
					fired(true)
		"reserve":
			# 叙拉古的荣幸
			if rank>=4:
				tier = 4
				clause = 181400
				if not same and (matches(a,"siracusa") and battle(a)):
					if evidence: old_state = state_digest()
					reserve_order()
					fired()


# 引星棘刺
func _char_1039_thorn2(key: String) -> void:
	match key:
		"tick":
			# 度算浪波
			if rank>=2:
				tier = 2
				clause = 182200
				if same and (skill and over(1.,true,casts)):
					if evidence: old_state = state_digest()
					heal_vials()
					fired()
			# 解构涌潮
			if rank>=3:
				tier = 3
				clause = 182300
				if same:
					if evidence: old_state = state_digest()
					hard_drug()
					fired(true)
		"aura":
			# 视界
			if rank>=4:
				tier = 4
				clause = 182400
				if same:
					if evidence: old_state = state_digest()
					travelling()
					fired()


# 烛煌
func _char_1040_blaze2(key: String) -> void:
	match key:
		"cast":
			# 炙手之援
			if rank>=2:
				tier = 2
				clause = 183200
				if same:
					if evidence: old_state = state_digest()
					after(1.,"pulse",ally("range other","tank"),40.,"halo",1.,2)
					fired()
		"timer":
			# 炙手之援
			if rank>=2:
				tier = 2
				clause = 183201
				if same and (tag=="halo"):
					if evidence: old_state = state_digest()
					halo(u)
					fired()
			# 沸血燎原
			if rank>=3:
				tier = 3
				clause = 183302
				if same and (tag=="burn"):
					if evidence: old_state = state_digest()
					burn_ground()
					fired()
		"hit":
			# 沸血燎原
			if rank>=3:
				tier = 3
				clause = 183300
				if same and (skill):
					if evidence: old_state = state_digest()
					keep("last_fire",{"at":at})
					fired(true)
		"round":
			# 沸血燎原
			if rank>=3:
				tier = 3
				clause = 183301
				if same and (every(3)):
					if evidence: old_state = state_digest()
					fiery_floor()
					fired()
		"lethal":
			# 绝处重燃
			if rank>=4:
				tier = 4
				clause = 183400
				if same and (not has("burning") and once()):
					if evidence: old_state = state_digest()
					ash_fall()
					fired()
		"tick":
			# 绝处重燃
			if rank>=4:
				tier = 4
				clause = 183401
				if same and (has("burning")):
					if evidence: old_state = state_digest()
					ash_return()
					fired()
		"block":
			# 绝处重燃
			if rank>=4:
				tier = 4
				clause = 183402
				if same and (has("burning") and x.broke):
					if evidence: old_state = state_digest()
					m["exit_due"]=now
					fired()


# 余
func _char_2026_yu(key: String) -> void:
	match key:
		"hurt":
			# 今日做东
			if rank>=2:
				tier = 2
				clause = 184200
				if same and (has_target(f) and delay(1.,f)):
					if evidence: old_state = state_digest()
					element(f,"burn",20.)
					fired()
		"cast":
			# 厚礼上宾
			if rank>=3:
				tier = 3
				clause = 184300
				if same:
					if evidence: old_state = state_digest()
					pull_gate()
					fired()
		"tick":
			# 闲云隐市
			if rank>=4:
				tier = 4
				clause = 184400
				if same and (party().size()>=4 and period(1.)):
					if evidence: old_state = state_digest()
					self_life(1.5)
					replenish(m,m.hp_max*.015)
					fired()


# 隐德来希
func _char_4010_etlchi(key: String) -> void:
	match key:
		"touch":
			# 玫影觅迹
			if rank>=2:
				tier = 2
				clause = 185200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"broken":
			# 绯红壁合
			if rank>=3:
				tier = 3
				clause = 185300
				if same and (tag=="candle" and not x.expired):
					if evidence: old_state = state_digest()
					patch(ally("other !post","near",999.,o),1.,2,30,"ph",.5)
					fired()
		"lethal":
			# 重盈
			if rank>=4:
				tier = 4
				clause = 185400
				if same and (battle("heal")):
					if evidence: old_state = state_digest()
					rescue_hp(40)
					war["resist"]=true
					fired()
		"hurt":
			# 重盈
			if rank>=4:
				tier = 4
				clause = 185401
				if same and (hp(m)<.25 and battle("heal")):
					if evidence: old_state = state_digest()
					self_life(40)
					war["resist"]=true
					fired()
		"incoming":
			# 重盈
			if rank>=4:
				tier = 4
				clause = 185402
				if same and (physical() and war.has("resist")):
					if evidence: old_state = state_digest()
					alter(90)
					fired()


# 死芒
func _char_450_necras(key: String) -> void:
	match key:
		"switch":
			# 噩愿
			if rank>=2:
				tier = 2
				clause = 186200
				if same and (tag=="upgrade" and once(str(o.id)+"/"+str(o.tier))):
					if evidence: old_state = state_digest()
					zone(o,1.,80,"ar")
					fired()
		"kill":
			# 折朽
			if rank>=3:
				tier = 3
				clause = 186300
				if (condition(f,"sleep") and view(f,skill)):
					if evidence: old_state = state_digest()
					servant_call()
					fired()
		"hit":
			# 回光黯淡
			if rank>=4:
				tier = 4
				clause = 186400
				if same and (hp(f)<.5 and has_target(f) and once(f)):
					if evidence: old_state = state_digest()
					unique(f,"prey",2.)
					mark(f,"rush",2.)
					fired()
		"focus":
			# 回光黯淡
			if rank>=4:
				tier = 4
				clause = 186401
				if same and (tag=="pet"):
					if evidence: old_state = state_digest()
					prefer_victim(prior("prey"))
					fired(true)
		"pet":
			# 回光黯淡
			if rank>=4:
				tier = 4
				clause = 186402
				if same and (marked(f,"prey") and eat(f,"rush")):
					if evidence: old_state = state_digest()
					alter(140)
					fired()


# Mon3tr
func _char_4179_monstr(key: String) -> void:
	match key:
		"pulse":
			# 策略，超压链接
			if rank>=2:
				tier = 2
				clause = 187200
				if same and (tag=="care" and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					chain_jump(line_end(),1.,40)
					fired()
			# 策略，超负荷
			if rank>=3:
				tier = 3
				clause = 187300
				if same and (tag=="construct" and raw>0.):
					if evidence: old_state = state_digest()
					chain_jump(o,1.5,35)
					fired()
		"heal":
			# 战术协同
			if rank>=4:
				tier = 4
				clause = 187400
				if same and (raw>0. and not is_same(m,u)):
					if evidence: old_state = state_digest()
					boon("haste",15.,2.)
					buff(u,"haste",15.,2.)
					fired()


# 信仰搅拌机
func _char_4194_rmixer(key: String) -> void:
	match key:
		"touch":
			# 铳骑主考官
			if rank>=2:
				tier = 2
				clause = 188200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					reload_one()
					fired()
		"lethal":
			# 八臂电锯侠
			if rank>=3:
				tier = 3
				clause = 188300
				if same and (skill and m.ammo_left>=10 and single()):
					if evidence: old_state = state_digest()
					m.ammo_left-=10
					m.ammo_spent+=10
					set_x("val",0.)
					fired()
		"tick":
			# 架盾送客仪礼
			if rank>=4:
				tier = 4
				clause = 188400
				if same:
					if evidence: old_state = state_digest()
					standby_guard()
					fired(true)
		"block":
			# 架盾送客仪礼
			if rank>=4:
				tier = 4
				clause = 188401
				if same and (x.broke and use("shielded")):
					if evidence: old_state = state_digest()
					last_strike=now
					fired(true)


# 蕾缪安
func _char_4193_lemuen(key: String) -> void:
	match key:
		"deploy":
			# 重逢问候
			if rank>=2:
				tier = 2
				clause = 189200
				if same:
					if evidence: old_state = state_digest()
					flag("twin")
					fired()
		"cast":
			# 重逢问候
			if rank>=2:
				tier = 2
				clause = 189201
				if same and (m.ammo_left>=5):
					if evidence: old_state = state_digest()
					flag("twin")
					fired()
			# 逃犯引渡手续
			if rank>=4:
				tier = 4
				clause = 189401
				if same and (use("salute")):
					if evidence: old_state = state_digest()
					ready_barrage(1)
					fired()
		"shot":
			# 重逢问候
			if rank>=2:
				tier = 2
				clause = 189202
				if same and (not skill and use("twin")):
					if evidence: old_state = state_digest()
					ph(target("range","near",f),55.)
					fired()
		"tick":
			# 归乡邀约
			if rank>=3:
				tier = 3
				clause = 189300
				if same:
					if evidence: old_state = state_digest()
					wanted()
					fired(true)
			# 逃犯引渡手续
			if rank>=4:
				tier = 4
				clause = 189400
				if same and (now-m.since>=6. and once()):
					if evidence: old_state = state_digest()
					flag("salute")
					fired()
		"deal":
			# 归乡邀约
			if rank>=3:
				tier = 3
				clause = 189301
				if same and (physical() and eat(f,"wanted")):
					if evidence: old_state = state_digest()
					set_x("accurate")
					mark(f,"spent")
					fired()


# 新约能天使
func _char_1041_angel2(key: String) -> void:
	match key:
		"finish":
			# 天空大扫除
			if rank>=2:
				tier = 2
				clause = 190200
				if same and (x.early and m.ammo_left>0):
					if evidence: old_state = state_digest()
					fire_surplus()
					fired()
		"rejoin":
			# 开火成瘾症
			if rank>=3:
				tier = 3
				clause = 190300
				if same and (tag=="airdrop"):
					if evidence: old_state = state_digest()
					shield(m,power()*.4,3.)
					shield(u,power()*.4,3.)
					fired()
		"hit":
			# 铳弹协约
			if rank>=4:
				tier = 4
				clause = 190400
				if teammate() and (x.basic):
					if evidence: old_state = state_digest()
					unique(f,"assist"+key_of(a),1.)
					fired(true)
		"round":
			# 铳弹协约
			if rank>=4:
				tier = 4
				clause = 190401
				if teammate() and (x.left==0 and has_target(prior("assist"+key_of(a))) and delay(.1,a)):
					if evidence: old_state = state_digest()
					dual(prior("assist"+key_of(a)),"ph",30,2 if matches(a,"laterano") else 1)
					fired()


# 酒神
func _char_1042_phatm2(key: String) -> void:
	match key:
		"shot":
			# 暗夜回声
			if rank>=2:
				tier = 2
				clause = 191200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					shock_extra()
					fired()
		"device":
			# 群体性谵妄
			if rank>=3:
				tier = 3
				clause = 191300
				if same and (tag=="cage"):
					if evidence: old_state = state_digest()
					hit_cage()
					fired()
		"tick":
			# 堕梦
			if rank>=4:
				tier = 4
				clause = 191400
				if same:
					if evidence: old_state = state_digest()
					await_cast()
					fired(true)
		"burst":
			# 堕梦
			if rank>=4:
				tier = 4
				clause = 191401
				if (tag=="nerve" and view(f,skill)):
					if evidence: old_state = state_digest()
					status(f,"fatigue",3.,12)
					fired()
