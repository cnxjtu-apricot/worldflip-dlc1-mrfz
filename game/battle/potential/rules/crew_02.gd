extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		32: _char_117_myrrh(key)
		33: _char_187_ccheal(key)
		34: _char_181_flower(key)
		35: _char_199_yak(key)
		36: _char_150_snakek(key)
		37: _char_196_sunbr(key)
		38: _char_110_deepcl(key)
		39: _char_183_skgoat(key)
		40: _char_277_sqrrel(key)
		41: _char_137_brownb(key)
		42: _char_253_greyy(key)
		43: _char_298_susuro(key)
		44: _char_151_myrtle(key)
		45: _char_260_durnar(key)
		46: _char_190_clour(key)
		47: _char_355_ethan(key)


# 末药
func _char_117_myrrh(key: String) -> void:
	match key:
		"heal":
			# 急救储备
			if rank>=2:
				tier = 2
				clause = 32200
				if same and (arrivals==1 and now==m.since and not owner_is(u) and spill()>getv("over")):
					if evidence: old_state = state_digest()
					keep("over",spill())
					unique(u,"first")
					fired(true)
			# 双人担架
			if rank>=3:
				tier = 3
				clause = 32300
				if same and (normal() and raw>0. and every(3)):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},u,"range"),50)
					fired()
			# 医疗交接
			if rank>=4:
				tier = 4
				clause = 32400
				if same and (skill and raw>0.):
					if evidence: old_state = state_digest()
					mark(u,"pair",1.)
					flag("paired",1.,now)
					fired(true)
		"hurt":
			# 急救储备
			if rank>=2:
				tier = 2
				clause = 32201
				if not same and (hp(a)>0. and eat(a,"first")):
					if evidence: old_state = state_digest()
					heal(a,25)
					fired()
		"tick":
			# 医疗交接
			if rank>=4:
				tier = 4
				clause = 32401
				if same and (party("@pair").size()>=2 and not party("@pair !range").is_empty()):
					if evidence: old_state = state_digest()
					recipe("pair")
					fired()


# 嘉维尔
func _char_187_ccheal(key: String) -> void:
	match key:
		"heal":
			# 随队药膏
			if rank>=2:
				tier = 2
				clause = 33200
				if same and (not skill and raw>0. and every(3)):
					if evidence: old_state = state_digest()
					after(2.,"heal",u,40)
					fired()
		"deploy":
			# 医护集结
			if rank>=3:
				tier = 3
				clause = 33300
				if same and (battle()):
					if evidence: old_state = state_digest()
					share_guard("other 医疗",2.)
					fired()
		"cure":
			# 再生接应
			if rank>=4:
				tier = 4
				clause = 33400
				if same and (skill and before()<.5 and hp(u)>=.5 and single(u)):
					if evidence: old_state = state_digest()
					heal(patient(1.,u,u),30)
					fired()


# 调香师
func _char_181_flower(key: String) -> void:
	match key:
		"heal":
			# 安抚余香
			if rank>=2:
				tier = 2
				clause = 34200
				if same and (not owner_is(u)):
					if evidence: old_state = state_digest()
					mark(u,"scent")
					fired(true)
			# 预调药液
			if rank>=3:
				tier = 3
				clause = 34301
				if same and (not skill and raw>0. and use("liquid")):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},u,"range"),50)
					fired()
			# 香气留驻
			if rank>=4:
				tier = 4
				clause = 34400
				if same and (not owner_is(u)):
					if evidence: old_state = state_digest()
					mark(u,"cared")
					fired(true)
		"tick":
			# 安抚余香
			if rank>=2:
				tier = 2
				clause = 34201
				if same and (not party("@scent !range").is_empty()):
					if evidence: old_state = state_digest()
					meals("scent")
					fired()
			# 预调药液
			if rank>=3:
				tier = 3
				clause = 34300
				if same and (over(m.interval,party("heal").is_empty())):
					if evidence: old_state = state_digest()
					flag("liquid")
					fired()
		"finish":
			# 香气留驻
			if rank>=4:
				tier = 4
				clause = 34401
				if same and (has_target(ally("@cared"))):
					if evidence: old_state = state_digest()
					after(1.,"pulse",ally("@cared"),20,"spa",1.,3)
					fired()
		"timer":
			# 香气留驻
			if rank>=4:
				tier = 4
				clause = 34402
				if same and (tag=="spa" and has_target(u)):
					if evidence: old_state = state_digest()
					heal(patient(1.,u),20)
					fired()


# 角峰
func _char_199_yak(key: String) -> void:
	match key:
		"tick":
			# 体能储备
			if rank>=2:
				tier = 2
				clause = 35200
				if same and (over(1.,held() and hp()<.5) and battle()):
					if evidence: old_state = state_digest()
					self_life(12)
					fired()
			# 隔寒
			if rank>=4:
				tier = 4
				clause = 35400
				if same and (skill and slowed(m) and single()):
					if evidence: old_state = state_digest()
					shake(m)
					unique(ally(),"ward")
					fired()
			# 隔寒
			if rank>=4:
				tier = 4
				clause = 35401
				if same and (has_target(ward("ward")) and slowed(ward("ward"))):
					if evidence: old_state = state_digest()
					shake(ward("ward"))
					eat(ward("ward"),"ward")
					fired()
		"hurt":
			# 护送
			if rank>=3:
				tier = 3
				clause = 35300
				if same and (arts):
					if evidence: old_state = state_digest()
					guard(ally("other","near",1.),3.,"ar",50)
					fired()


# 蛇屠箱
func _char_150_snakek(key: String) -> void:
	match key:
		"tick":
			# 藏壳
			if rank>=2:
				tier = 2
				clause = 36200
				if same and (over(1.,held())):
					if evidence: old_state = state_digest()
					flag("shell",2.)
					fired()
		"incoming":
			# 藏壳
			if rank>=2:
				tier = 2
				clause = 36201
				if same and (not arts and use("shell")):
					if evidence: old_state = state_digest()
					alter(50)
					fired()
			# 龟壳掩护
			if rank>=3:
				tier = 3
				clause = 36301
				if not same and (not arts and eat(a,"intercept")):
					if evidence: old_state = state_digest()
					take_on(m)
					fired()
		"cast":
			# 龟壳掩护
			if rank>=3:
				tier = 3
				clause = 36300
				if same and (has_target(ally("other","near",.8))):
					if evidence: old_state = state_digest()
					unique(ally("other","near",.8),"intercept")
					fired()
		"finish":
			# 舒展
			if rank>=4:
				tier = 4
				clause = 36400
				if same and (hp()>=.999):
					if evidence: old_state = state_digest()
					inflict(around(m,.8,"ground"),"halt",.5)
					fired()


# 古米
func _char_196_sunbr(key: String) -> void:
	match key:
		"touch":
			# 备用军粮
			if rank>=2:
				tier = 2
				clause = 37200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("food")
					fired()
		"tick":
			# 备用军粮
			if rank>=2:
				tier = 2
				clause = 37201
				if same and (has("food") and hp(ally("other heal","low",1.))<.5 and has_target(ally("other heal","low",1.))):
					if evidence: old_state = state_digest()
					heal(ally("other heal","low",1.),70)
					use("food")
					fired()
		"critical":
			# 平锅止步
			if rank>=3:
				tier = 3
				clause = 37300
				if same and (condition(f,"stun")):
					if evidence: old_state = state_digest()
					unique(ally("other heal"),"table",3.)
					fired()
		"supply":
			# 平锅止步
			if rank>=3:
				tier = 3
				clause = 37301
				if same and (has_target(ward("table")) and x.list.has(ward("table"))):
					if evidence: old_state = state_digest()
					favor(ward("table"))
					eat(ward("table"),"table")
					fired()
		"heal":
			# 热食分享
			if rank>=4:
				tier = 4
				clause = 37400
				if same and (skill and spill()>0.):
					if evidence: old_state = state_digest()
					restore(patient(1.,u,u),minf(spill(),(raw+spill())*.5))
					fired()


# 深海色
func _char_110_deepcl(key: String) -> void:
	match key:
		"petDie":
			# 触手交替
			if rank>=2:
				tier = 2
				clause = 38200
				if same and (not x.get("expired",false) and battle()):
					if evidence: old_state = state_digest()
					new_pet(at+face.orthogonal()*cell*.5,50)
					fired()
		"petHurt":
			# 触腕回缩
			if rank>=3:
				tier = 3
				clause = 38300
				if same:
					if evidence: old_state = state_digest()
					mark(o,"wound")
					fired(true)
		"pet":
			# 触腕回缩
			if rank>=3:
				tier = 3
				clause = 38301
				if same and (marked(o,"wound") and delay(3.,o) and eat(o,"wound")):
					if evidence: old_state = state_digest()
					pet_restore(o,6)
					fired()
		"dodge":
			# 幻影诱敌
			if rank>=4:
				tier = 4
				clause = 38400
				if not same and (skill and has_target(f) and not nearest_pet(a).is_empty()):
					if evidence: old_state = state_digest()
					redirect_pet(a)
					fired()


# 地灵
func _char_183_skgoat(key: String) -> void:
	match key:
		"status":
			# 地脉余痕
			if rank>=2:
				tier = 2
				clause = 39200
				if same and (condition(f,"halt") and cycle_target("slow",2)):
					if evidence: old_state = state_digest()
					snare_field(at,.5,2.,"snare",1.,30)
					fired()
		"tick":
			# 地脉余痕
			if rank>=2:
				tier = 2
				clause = 39201
				if same and (local.has("traps")):
					if evidence: old_state = state_digest()
					trap_tick()
					fired(true)
		"hit":
			# 标点
			if rank>=3:
				tier = 3
				clause = 39300
				if same and (not skill and condition(f,"halt") and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"point",2.)
					fired()
		"touch":
			# 标点
			if rank>=3:
				tier = 3
				clause = 39301
				if teammate() and (eat(f,"point")):
					if evidence: old_state = state_digest()
					halt(f,.4)
					fired()
		"volley":
			# 流沙合围
			if rank>=4:
				tier = 4
				clause = 39400
				if same and (skill and all_shots().size()>=3 and single()):
					if evidence: old_state = state_digest()
					status(select(all_shots(),"exit"),"bind",.7)
					fired()


# 阿消
func _char_277_sqrrel(key: String) -> void:
	match key:
		"body":
			# 蒸汽泵
			if rank>=2:
				tier = 2
				clause = 40200
				if (linked(a) and ball() and every(3)):
					if evidence: old_state = state_digest()
					flag("hose")
					fired(true)
		"hit":
			# 蒸汽泵
			if rank>=2:
				tier = 2
				clause = 40201
				if same and (tag=="水流" and main_target() and use("hose")):
					if evidence: old_state = state_digest()
					challenge(f,.5,.5 if rank>=4 else 0.)
					fired()
		"hurt":
			# 耐热材质
			if rank>=3:
				tier = 3
				clause = 40300
				if same and (arts and delay(4.)):
					if evidence: old_state = state_digest()
					guard(m,99999.,"ar",50)
					fired()
		"push":
			# 折返水墙
			if rank>=4:
				tier = 4
				clause = 40400
				if same and (x.wall and single(f)):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()


# 猎蜂
func _char_137_brownb(key: String) -> void:
	match key:
		"hit":
			# 步伐闪避
			if rank>=2:
				tier = 2
				clause = 41200
				if same and (cycle_target("two",2)):
					if evidence: old_state = state_digest()
					flag("evade")
					fired()
			# 守擂
			if rank>=3:
				tier = 3
				clause = 41302
				if same and (not marked(f,"chain") and has_target(prior("chain"))):
					if evidence: old_state = state_digest()
					eat(prior("chain"),"chain")
					fired(true)
		"incoming":
			# 步伐闪避
			if rank>=2:
				tier = 2
				clause = 41201
				if same and (not arts and use("evade") and roll(20)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"status":
			# 守擂
			if rank>=3:
				tier = 3
				clause = 41300
				if same and (m.same_hits>=4):
					if evidence: old_state = state_digest()
					unique(f,"chain",2.)
					fired()
		"shot":
			# 守擂
			if rank>=3:
				tier = 3
				clause = 41301
				if same and (marked(f,"chain")):
					if evidence: old_state = state_digest()
					give_move(f,5)
					fired()
			# 组合拳
			if rank>=4:
				tier = 4
				clause = 41401
				if same and (use("pass")):
					if evidence: old_state = state_digest()
					give_move(f,2)
					fired()
		"kill":
			# 组合拳
			if rank>=4:
				tier = 4
				clause = 41400
				if same and (skill and (marked(f,"chain") or m.same_hits>=4) and single()):
					if evidence: old_state = state_digest()
					flag("pass")
					fired()


# 格雷伊
func _char_253_greyy(key: String) -> void:
	match key:
		"volley":
			# 触电地面
			if rank>=2:
				tier = 2
				clause = 42200
				if same and (choose_pair(line_hits(),"halt").size()>=2):
					if evidence: old_state = state_digest()
					snare_field(at,1.,1.,"halt",.4,1.,99)
					fired()
		"tick":
			# 触电地面
			if rank>=2:
				tier = 2
				clause = 42201
				if same and (local.has("traps")):
					if evidence: old_state = state_digest()
					trap_tick()
					fired(true)
		"hit":
			# 急速咏唱
			if rank>=3:
				tier = 3
				clause = 42300
				if same and (condition(f,"halt") and cycle_target("zap",2)):
					if evidence: old_state = state_digest()
					accelerate(m)
					fired()
		"touch":
			# 余电接续
			if rank>=4:
				tier = 4
				clause = 42400
				if not same and (local.has("traps")):
					if evidence: old_state = state_digest()
					add_field_time(f)
					fired()


# 苏苏洛
func _char_298_susuro(key: String) -> void:
	match key:
		"heal":
			# 轻装急救
			if rank>=2:
				tier = 2
				clause = 43200
				if same and (not owner_is(u) and u.get("cost",99)<=10 and battle(u)):
					if evidence: old_state = state_digest()
					after(2.,"heal",u,30)
					fired()
			# 预处理
			if rank>=3:
				tier = 3
				clause = 43300
				if same and (not skill and last_patient==u._serial and hp(u)<.5 and delay(4.)):
					if evidence: old_state = state_digest()
					heal(u,50)
					fired()
		"finish":
			# 最后一包
			if rank>=4:
				tier = 4
				clause = 43400
				if same and (casts==2 and has_target(injured_other())):
					if evidence: old_state = state_digest()
					unique(injured_other(),"last")
					fired()
		"hurt":
			# 最后一包
			if rank>=4:
				tier = 4
				clause = 43401
				if not same and (hp(a)>0. and eat(a,"last")):
					if evidence: old_state = state_digest()
					heal(a,100)
					fired()


# 桃金娘
func _char_151_myrtle(key: String) -> void:
	match key:
		"tick":
			# 先锋急行
			if rank>=2:
				tier = 2
				clause = 44200
				if same:
					if evidence: old_state = state_digest()
					follow_vanguard()
					fired()
			# 旗语接力
			if rank>=3:
				tier = 3
				clause = 44300
				if same and (war.get("count",0)<2 and not war.get("flag",false) and over(1.,held())):
					if evidence: old_state = state_digest()
					war["flag"]=true
					fired()
			# 护旗一息
			if rank>=4:
				tier = 4
				clause = 44401
				if same and (skill and not party("@wing").is_empty()):
					if evidence: old_state = state_digest()
					flags()
					fired(true)
		"deploy":
			# 旗语接力
			if rank>=3:
				tier = 3
				clause = 44301
				if not same and (war.get("flag",false)):
					if evidence: old_state = state_digest()
					sp(a)
					war["flag"]=false
					war["count"]=war.get("count",0)+1
					fired()
		"heal":
			# 护旗一息
			if rank>=4:
				tier = 4
				clause = 44400
				if same and (skill and last_patient==u._serial):
					if evidence: old_state = state_digest()
					mark(u,"wing",2.)
					fired()
		"incoming":
			# 护旗一息
			if rank>=4:
				tier = 4
				clause = 44402
				if not same and (not arts and eat(a,"wing")):
					if evidence: old_state = state_digest()
					alter(50)
					fired()


# 坚雷
func _char_260_durnar(key: String) -> void:
	match key:
		"touch":
			# 起盾
			if rank>=2:
				tier = 2
				clause = 45200
				if same and (not marked(f,"first") and has("once") and once()):
					if evidence: old_state = state_digest()
					flag("brace",4.)
					fired()
			# 起盾
			if rank>=2:
				tier = 2
				clause = 45201
				if same and (not has("once")):
					if evidence: old_state = state_digest()
					flag("once")
					mark(f,"first")
					fired(true)
			# 破盾反刺
			if rank>=3:
				tier = 3
				clause = 45300
				if same and (use("reply")):
					if evidence: old_state = state_digest()
					ar(f,50)
					fired()
			# 协同接敌
			if rank>=4:
				tier = 4
				clause = 45400
				if not same and (near(f,.8)):
					if evidence: old_state = state_digest()
					mark(f,"meet",1.)
					fired()
		"incoming":
			# 起盾
			if rank>=2:
				tier = 2
				clause = 45202
				if same and (not arts and use("brace")):
					if evidence: old_state = state_digest()
					alter(50)
					flag("reply")
					fired()
		"aim":
			# 协同接敌
			if rank>=4:
				tier = 4
				clause = 45401
				if same and (skill and has_target(choose_mark("meet"))):
					if evidence: old_state = state_digest()
					aim_mark("meet")
					fired()


# 红云
func _char_190_clour(key: String) -> void:
	match key:
		"hit":
			# 猎迹
			if rank>=2:
				tier = 2
				clause = 46200
				if same:
					if evidence: old_state = state_digest()
					record_duo("hunt")
					fired()
		"aim":
			# 猎迹
			if rank>=2:
				tier = 2
				clause = 46201
				if teammate() and (not matches(a,"melee") and has_target(choose_mark("hunt"))):
					if evidence: old_state = state_digest()
					aim_mark("hunt",true)
					fired()
		"tick":
			# 疾行备弦
			if rank>=3:
				tier = 3
				clause = 46300
				if same and (not has("spare") and walked(2.,foes().is_empty())):
					if evidence: old_state = state_digest()
					flag("spare")
					fired()
			# 疾行备弦
			if rank>=3:
				tier = 3
				clause = 46301
				if same and (has("spare") and not foes().is_empty() and use("spare")):
					if evidence: old_state = state_digest()
					early(m,99.)
					fired()
		"shot":
			# 双弦收束
			if rank>=4:
				tier = 4
				clause = 46400
				if same and (skill and foes().size()==1 and eat(f,"hunt")):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()


# 伊桑
func _char_355_ethan(key: String) -> void:
	match key:
		"touch":
			# 回旋余音
			if rank>=2:
				tier = 2
				clause = 47200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					dot(f,3,20,"ar",1.,"echo"+key_of(f))
					fired()
			# 缠绕交接
			if rank>=3:
				tier = 3
				clause = 47301
				if not same and (condition(f,"bind") and eat(f,"net")):
					if evidence: old_state = state_digest()
					longer(f,"bind",.4)
					fired()
		"status":
			# 缠绕交接
			if rank>=3:
				tier = 3
				clause = 47300
				if same and (condition(f,"bind")):
					if evidence: old_state = state_digest()
					mark(f,"net",time_left(f,"bind"))
					fired(true)
		"volley":
			# 十字路口
			if rank>=4:
				tier = 4
				clause = 47400
				if same and (choose_pair(line_hits(),"bind").size()>=2):
					if evidence: old_state = state_digest()
					snare_field(midpoint(choose_pair(line_hits(),"bind")),.6,1.,"bind",.5)
					fired()
		"tick":
			# 十字路口
			if rank>=4:
				tier = 4
				clause = 47401
				if same and (local.has("traps")):
					if evidence: old_state = state_digest()
					trap_tick()
					fired(true)
