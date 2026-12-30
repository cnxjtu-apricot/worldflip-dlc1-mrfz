extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		224: _char_106_franka(key)
		225: _char_155_tiger(key)
		226: _char_140_whitew(key)
		227: _char_143_ghost(key)
		228: _char_129_bluep(key)
		229: _char_204_platnm(key)
		230: _char_219_meteo(key)
		231: _char_002_amiya(key)
		232: _char_166_skfire(key)
		233: _char_242_otter(key)
		234: _char_108_silent(key)
		235: _char_171_bldsk(key)
		236: _char_148_nearl(key)
		237: _char_144_red(key)
		238: _char_107_liskam(key)
		239: _char_201_moeshd(key)


# 芙兰卡
func _char_106_franka(key: String) -> void:
	match key:
		"deal":
			# 铝热剑
			if rank>=2:
				tier = 2
				clause = 224200
				if same and (contact and not skill and roll(20.)):
					if evidence: old_state = state_digest()
					set_x("pen",100.)
					fired()
			# 热切口
			if rank>=4:
				tier = 4
				clause = 224401
				if teammate() and (contact and eat(f,"exposed")):
					if evidence: old_state = state_digest()
					set_x("pen",100.)
					fired()
		"touch":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 224300
				if same and (use("supplement")):
					if evidence: old_state = state_digest()
					after(.12,"ph",f,35.)
					fired()
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 224301
				if same and (x.get("pen",0.)>=100. or m.get("piercing",false)):
					if evidence: old_state = state_digest()
					flag("supplement")
					fired()
			# 热切口
			if rank>=4:
				tier = 4
				clause = 224400
				if same and (skill and m.get("piercing",false)):
					if evidence: old_state = state_digest()
					mark(f,"exposed",1.)
					fired()


# 因陀罗
func _char_155_tiger(key: String) -> void:
	match key:
		"incoming":
			# 虎拳迅击
			if rank>=2:
				tier = 2
				clause = 225200
				if same and (not arts and near(f,1.) and roll(30.)):
					if evidence: old_state = state_digest()
					dodge()
					flag("tiger")
					fired()
		"deal":
			# 虎拳迅击
			if rank>=2:
				tier = 2
				clause = 225201
				if same and (contact and use("tiger")):
					if evidence: old_state = state_digest()
					alter(200.)
					fired()
			# 碎甲拳
			if rank>=3:
				tier = 3
				clause = 225300
				if same and (contact and use("break")):
					if evidence: old_state = state_digest()
					set_x("pen",45.)
					fired()
		"touch":
			# 碎甲拳
			if rank>=3:
				tier = 3
				clause = 225301
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					flag("break")
					fired()
		"heal":
			# 回气拳
			if rank>=4:
				tier = 4
				clause = 225400
				if same and (skill and owner_is(u) and spill()>0. and battle()):
					if evidence: old_state = state_digest()
					flag("excess")
					fired()
		"finish":
			# 回气拳
			if rank>=4:
				tier = 4
				clause = 225401
				if same and (use("excess")):
					if evidence: old_state = state_digest()
					flag("tiger")
					fired()


# 拉普兰德
func _char_140_whitew(key: String) -> void:
	match key:
		"touch":
			# 精神摧毁
			if rank>=2:
				tier = 2
				clause = 226200
				if same and (not skill):
					if evidence: old_state = state_digest()
					status(f,"silence",2.)
					fired()
		"paddle":
			# 日晷
			if rank>=3:
				tier = 3
				clause = 226300
				if same:
					if evidence: old_state = state_digest()
					flag("float")
					keep("rise",now)
					fired(true)
		"deploy":
			# 日晷
			if rank>=3:
				tier = 3
				clause = 226301
				if same:
					if evidence: old_state = state_digest()
					flag("float")
					keep("rise",now)
					fired(true)
		"incoming":
			# 日晷
			if rank>=3:
				tier = 3
				clause = 226302
				if same and (not arts and now-float(getv("rise"))>=2. and use("float") and roll(30.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"hit":
			# 双狼封口
			if rank>=4:
				tier = 4
				clause = 226400
				if same and (skill and arts):
					if evidence: old_state = state_digest()
					status(f,"silence",2.)
					fired()


# 幽灵鲨
func _char_143_ghost(key: String) -> void:
	match key:
		"tick":
			# 深海再生力
			if rank>=2:
				tier = 2
				clause = 227200
				if same and (period(1.) and injured(m)):
					if evidence: old_state = state_digest()
					self_life(2)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 227301
				if same:
					if evidence: old_state = state_digest()
					punch_ready()
					fired(true)
		"deploy":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 227300
				if same:
					if evidence: old_state = state_digest()
					flag("fresh")
					fired(true)
		"hurt":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 227302
				if same:
					if evidence: old_state = state_digest()
					punch_ready()
					fired(true)
		"deal":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 227303
				if same and (not skill and contact and use("cut")):
					if evidence: old_state = state_digest()
					alter(160.)
					fired()
		"lethal":
			# 绝境再生
			if rank>=4:
				tier = 4
				clause = 227400
				if same and (skill and x.hostile and single()):
					if evidence: old_state = state_digest()
					flag("last")
					fired()
		"finish":
			# 绝境再生
			if rank>=4:
				tier = 4
				clause = 227401
				if same and (use("last")):
					if evidence: old_state = state_digest()
					self_life(8)
					fired()


# 蓝毒
func _char_129_bluep(key: String) -> void:
	match key:
		"touch":
			# 二重射击
			if rank>=2:
				tier = 2
				clause = 228200
				if teammate() and (not skill and every(3)):
					if evidence: old_state = state_digest()
					flag("fork")
					fired()
			# 续毒标记
			if rank>=4:
				tier = 4
				clause = 228401
				if teammate() and (eat(f,"toxic")):
					if evidence: old_state = state_digest()
					venom_again()
					fired()
		"shot":
			# 二重射击
			if rank>=2:
				tier = 2
				clause = 228201
				if same and (not skill and use("fork")):
					if evidence: old_state = state_digest()
					set_x("extra",1)
					alter(130.)
					fired()
		"volley":
			# 主目标补射
			if rank>=3:
				tier = 3
				clause = 228300
				if same and (skill and has_target(f)):
					if evidence: old_state = state_digest()
					ph(f,130.)
					fired()
		"hit":
			# 续毒标记
			if rank>=4:
				tier = 4
				clause = 228400
				if same and (x.basic and own_dot(f)):
					if evidence: old_state = state_digest()
					mark(f,"toxic",3.)
					fired()


# 白金
func _char_204_platnm(key: String) -> void:
	match key:
		"shot":
			# 蓄力攻击
			if rank>=2:
				tier = 2
				clause = 229200
				if same:
					if evidence: old_state = state_digest()
					white_arrow()
					fired()
		"kill":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 229300
				if same and (x.get("shot",{}).get("full_draw",false)):
					if evidence: old_state = state_digest()
					flag("finish")
					fired()
		"aim":
			# 远端狙击
			if rank>=4:
				tier = 4
				clause = 229400
				if same and (skill and ready_archer()):
					if evidence: old_state = state_digest()
					far_arrow()
					fired()


# 陨星
func _char_219_meteo(key: String) -> void:
	match key:
		"shot":
			# 爆破附着改装
			if rank>=2:
				tier = 2
				clause = 230200
				if same and (roll(30.)):
					if evidence: old_state = state_digest()
					alter(160.)
					fired()
			# 霰射弹头
			if rank>=3:
				tier = 3
				clause = 230301
				if same and (not skill and use("wide")):
					if evidence: old_state = state_digest()
					set_x("radius",1.5)
					fired()
		"touch":
			# 霰射弹头
			if rank>=3:
				tier = 3
				clause = 230300
				if teammate() and (every(3)):
					if evidence: old_state = state_digest()
					flag("wide")
					fired()
			# 破甲接力
			if rank>=4:
				tier = 4
				clause = 230401
				if not same and (condition(f,"shred") and eat(f,"shred")):
					if evidence: old_state = state_digest()
					f.shred_t+=1.
					fired()
		"blast":
			# 破甲接力
			if rank>=4:
				tier = 4
				clause = 230400
				if same and (skill):
					if evidence: old_state = state_digest()
					flag_armour()
					fired()


# 阿米娅
func _char_002_amiya(key: String) -> void:
	match key:
		"volley":
			# 情绪吸收
			if rank>=2:
				tier = 2
				clause = 231200
				if same and (not skill and count_hits()>0):
					if evidence: old_state = state_digest()
					trickle(3 if x.kills>0 else 1)
					fired()
			# 战术咏唱·γ型
			if rank>=3:
				tier = 3
				clause = 231300
				if same and (not skill and count_hits()>0 and cycle_target("target",2)):
					if evidence: old_state = state_digest()
					early(m,.3)
					fired()
		"kill":
			# 情绪残响
			if rank>=4:
				tier = 4
				clause = 231400
				if same and (skill):
					if evidence: old_state = state_digest()
					inc("samples",2)
					fired()
		"finish":
			# 情绪残响
			if rank>=4:
				tier = 4
				clause = 231401
				if same and (val("samples")>0):
					if evidence: old_state = state_digest()
					refund(val("samples"))
					put("samples",0)
					fired()


# 天火
func _char_166_skfire(key: String) -> void:
	match key:
		"deal":
			# 法术狙击
			if rank>=2:
				tier = 2
				clause = 232200
				if (arts and p.blocked(f)):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
		"blast":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 232300
				if same and (not skill and use("shard")):
					if evidence: old_state = state_digest()
					zone({"at":at},1.,40.,"ar")
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 232301
				if same and (not skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					flag("shard")
					fired()
		"hit":
			# 拦路落石
			if rank>=4:
				tier = 4
				clause = 232400
				if same and (skill and p.blocked(f) and round_once(f)):
					if evidence: old_state = state_digest()
					status(f,"bind",.5)
					fired()


# 梅尔
func _char_242_otter(key: String) -> void:
	match key:
		"contactPet":
			# 机械水獭
			if rank>=2:
				tier = 2
				clause = 233200
				if same and (grounded()):
					if evidence: old_state = state_digest()
					status(f,"fatigue",2.,25.)
					fired()
		"deathPrep":
			# 迷惑装置
			if rank>=3:
				tier = 3
				clause = 233300
				if same and (once(o) and roll(25.)):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
		"blast":
			# 回收再投
			if rank>=4:
				tier = 4
				clause = 233400
				if same and (tag=="otter" and count_hits()>0 and single()):
					if evidence: old_state = state_digest()
					new_pet(pos(o),100.,2)
					fired()


# 赫默
func _char_108_silent(key: String) -> void:
	match key:
		"aura":
			# 强化注射
			if rank>=2:
				tier = 2
				clause = 234200
				if same:
					if evidence: old_state = state_digest()
					share(party("医疗"),"haste",12.)
					fired()
		"offer":
			# 治疗强化·γ型
			if rank>=3:
				tier = 3
				clause = 234300
				if same and (use("boost")):
					if evidence: old_state = state_digest()
					set_x("val",power()*1.7)
					fired()
		"heal":
			# 治疗强化·γ型
			if rank>=3:
				tier = 3
				clause = 234301
				if same and (not skill and x.before<u.hp_max*.5 and hp(u)>=.5):
					if evidence: old_state = state_digest()
					flag("boost")
					fired()
		"device":
			# 流动病房
			if rank>=4:
				tier = 4
				clause = 234400
				if same and (tag=="drone"):
					if evidence: old_state = state_digest()
					fly_drone()
					fired()
		"tick":
			# 流动病房
			if rank>=4:
				tier = 4
				clause = 234401
				if same:
					if evidence: old_state = state_digest()
					move_drones()
					fired(true)


# 华法琳
func _char_171_bldsk(key: String) -> void:
	match key:
		"kill":
			# 血液样本回收
			if rank>=2:
				tier = 2
				clause = 235200
				if (view(f) and once(f)):
					if evidence: old_state = state_digest()
					trickle()
					sp(ally("range other charge","random"))
					fired()
		"heal":
			# 紧急包扎
			if rank>=3:
				tier = 3
				clause = 235300
				if same and (x.before<u.hp_max*.5 and val("ready")<=0):
					if evidence: old_state = state_digest()
					life(u,10)
					put("ready",3)
					fired()
		"pulse":
			# 紧急包扎
			if rank>=3:
				tier = 3
				clause = 235301
				if same and (tag=="care" and val("ready")>0):
					if evidence: old_state = state_digest()
					take("ready")
					fired()
		"tick":
			# 配型
			if rank>=4:
				tier = 4
				clause = 235400
				if same and (skill):
					if evidence: old_state = state_digest()
					shock_stitch()
					fired(true)


# 临光
func _char_148_nearl(key: String) -> void:
	match key:
		"aura":
			# 天马光环
			if rank>=2:
				tier = 2
				clause = 236200
				if same:
					if evidence: old_state = state_digest()
					share(party(),"careIn",10.)
					fired()
		"shot":
			# 急救
			if rank>=3:
				tier = 3
				clause = 236300
				if same and (not skill and contact):
					if evidence: old_state = state_digest()
					first_aid_instead()
					fired()
		"cast":
			# 逆行救援
			if rank>=4:
				tier = 4
				clause = 236400
				if same:
					if evidence: old_state = state_digest()
					heal(ally("heal","low",1.5),150.)
					fired()


# 红
func _char_144_red(key: String) -> void:
	match key:
		"deal":
			# 刺骨
			if rank>=2:
				tier = 2
				clause = 237200
				if same and (contact and p.heavy(f)):
					if evidence: old_state = state_digest()
					set_x("floor",30.)
					fired()
		"deploy":
			# 处决模式
			if rank>=3:
				tier = 3
				clause = 237300
				if same:
					if evidence: old_state = state_digest()
					boon("dodge",40.,3.)
					boon("evade",40.,3.)
					fired()
		"cast":
			# 定点切入
			if rank>=4:
				tier = 4
				clause = 237400
				if same and (arrivals>1):
					if evidence: old_state = state_digest()
					pick_leap()
					fired()


# 雷蛇
func _char_107_liskam(key: String) -> void:
	match key:
		"hurt":
			# 战术供电
			if rank>=2:
				tier = 2
				clause = 238200
				if same and (raw>0.):
					if evidence: old_state = state_digest()
					sp(ally("other charge","random",1.))
					fired()
		"tick":
			# 充能防御
			if rank>=3:
				tier = 3
				clause = 238300
				if same:
					if evidence: old_state = state_digest()
					electric_reserve()
					fired(true)
		"sp":
			# 充能防御
			if rank>=3:
				tier = 3
				clause = 238301
				if same and (m.charge>=1.):
					if evidence: old_state = state_digest()
					electric_reserve()
					fired()
		"cast":
			# 充能防御
			if rank>=3:
				tier = 3
				clause = 238302
				if same:
					if evidence: old_state = state_digest()
					use("charged")
					fired(true)
		"deploy":
			# 哨戒探照
			if rank>=4:
				tier = 4
				clause = 238400
				if same:
					if evidence: old_state = state_digest()
					m["detector_front"]=true
					fired()


# 可颂
func _char_201_moeshd(key: String) -> void:
	match key:
		"incoming":
			# 奇迹力场
			if rank>=2:
				tier = 2
				clause = 239200
				if ((same or near(a,1.)) and roll(20. if same else 10.)):
					if evidence: old_state = state_digest()
					dodge()
					set_x("barrier")
					fired()
			# 护航锤
			if rank>=4:
				tier = 4
				clause = 239401
				if (eat(a,"magnet") and roll(10.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"dodge":
			# 自动防御
			if rank>=3:
				tier = 3
				clause = 239300
				if (x.get("barrier",false)):
					if evidence: old_state = state_digest()
					buff(a,"def",40.,2.)
					fired()
		"push":
			# 护航锤
			if rank>=4:
				tier = 4
				clause = 239400
				if same and (skill):
					if evidence: old_state = state_digest()
					crossed_lead()
					fired()
