extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		144: _char_4065_judge(key)
		145: _char_1028_texas2(key)
		146: _char_1020_reed2(key)
		147: _char_4080_lin(key)
		148: _char_2024_chyue(key)
		149: _char_4082_qiubai(key)
		150: _char_1029_yato2(key)
		151: _char_4087_ines(key)
		152: _char_1031_slent2(key)
		153: _char_4027_heyak(key)
		154: _char_249_mlyss(key)
		155: _char_1032_excu2(key)
		156: _char_2012_typhon(key)
		157: _char_1033_swire2(key)
		158: _char_1016_agoat2(key)
		159: _char_1034_jesca2(key)


# 斥罪
func _char_4065_judge(key: String) -> void:
	match key:
		"tick":
			# 一锤定音
			if rank>=2:
				tier = 2
				clause = 144200
				if same and (m.charge>=1. and once(casts)):
					if evidence: old_state = state_digest()
					flag("strike")
					fired()
		"cast":
			# 一锤定音
			if rank>=2:
				tier = 2
				clause = 144201
				if same and (once(casts-1)):
					if evidence: old_state = state_digest()
					flag("strike")
					fired()
		"touch":
			# 一锤定音
			if rank>=2:
				tier = 2
				clause = 144202
				if same and (use("strike")):
					if evidence: old_state = state_digest()
					ar(f,60)
					stun(f,.5)
					fired()
		"block":
			# 坚心苦修
			if rank>=3:
				tier = 3
				clause = 144300
				if same and (is_same(m,u) and delay(1.)):
					if evidence: old_state = state_digest()
					zone(m,1.,50,"ar","ground")
					fired()
		"targeted":
			# 荆棘环身
			if rank>=4:
				tier = 4
				clause = 144400
				if same and (m.get("shield",0.)>0. and has_target(f)):
					if evidence: old_state = state_digest()
					ar(f,50)
					fired()


# 缄默德克萨斯
func _char_1028_texas2(key: String) -> void:
	match key:
		"body":
			# 细雨无声
			if rank>=2:
				tier = 2
				clause = 145200
				if same and (once()):
					if evidence: old_state = state_digest()
					status(f,"silence",2.)
					dot(f,2,30)
					fired()
		"pulse":
			# 阵雨连绵
			if rank>=3:
				tier = 3
				clause = 145300
				if same and (tag=="initial" and single(f)):
					if evidence: old_state = state_digest()
					status(f,"flatRes",2.,10.)
					fired()
		"kill":
			# 德克萨斯剑术
			if rank>=4:
				tier = 4
				clause = 145400
				if same:
					if evidence: old_state = state_digest()
					flag("kill")
					fired()
		"incoming":
			# 德克萨斯剑术
			if rank>=4:
				tier = 4
				clause = 145401
				if same and (not has("kill")):
					if evidence: old_state = state_digest()
					alter(80)
					fired()
		"aura":
			# 德克萨斯剑术
			if rank>=4:
				tier = 4
				clause = 145402
				if same and (not has("kill")):
					if evidence: old_state = state_digest()
					aura(m,"haste",8)
					fired()


# 焰影苇草
func _char_1020_reed2(key: String) -> void:
	match key:
		"heal":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 146200
				if same and (raw>0. and same_patient(u,2)):
					if evidence: old_state = state_digest()
					accelerate(m)
					fired()
			# 枯荣共息
			if rank>=3:
				tier = 3
				clause = 146300
				if same and (raw>0. and delay(2.)):
					if evidence: old_state = state_digest()
					kindle(u)
					fired()
			# 映耀
			if rank>=4:
				tier = 4
				clause = 146400
				if same and (not skill and not is_same(u,m)):
					if evidence: old_state = state_digest()
					restore(m,raw*.5)
					fired()
		"tick":
			# 枯荣共息
			if rank>=3:
				tier = 3
				clause = 146301
				if same and (local.has("sparks")):
					if evidence: old_state = state_digest()
					ignite()
					fired(true)


# 林
func _char_4080_lin(key: String) -> void:
	match key:
		"tick":
			# 玲珑
			if rank>=2:
				tier = 2
				clause = 147200
				if same and (m.glass_at>now):
					if evidence: old_state = state_digest()
					flag("broken")
					fired(true)
			# 玲珑
			if rank>=2:
				tier = 2
				clause = 147201
				if same and (m.glass_at<=now and use("broken")):
					if evidence: old_state = state_digest()
					flag("wall")
					fired()
		"shot":
			# 玲珑
			if rank>=2:
				tier = 2
				clause = 147202
				if same and (use("wall")):
					if evidence: old_state = state_digest()
					set_x("shard")
					fired(true)
		"hit":
			# 玲珑
			if rank>=2:
				tier = 2
				clause = 147203
				if same and (arts and x.get("shot",{}).get("shard",false)):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"cast":
			# 荫庇
			if rank>=3:
				tier = 3
				clause = 147300
				if same:
					if evidence: old_state = state_digest()
					guard_glass(ally("other","low",1.))
					fired()
		"incoming":
			# 荫庇
			if rank>=3:
				tier = 3
				clause = 147301
				if not same and (marked(a,"glass") and raw<=power()*.3 and eat(a,"glass")):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"targeted":
			# 韬光
			if rank>=4:
				tier = 4
				clause = 147400
				if same and (has_target(f) and roll(50.)):
					if evidence: old_state = state_digest()
					trickle()
					fired()


# 重岳
func _char_2024_chyue(key: String) -> void:
	match key:
		"touch":
			# 冲盈
			if rank>=2:
				tier = 2
				clause = 148200
				if same:
					if evidence: old_state = state_digest()
					streak_punch()
					fired()
			# 拂尘
			if rank>=3:
				tier = 3
				clause = 148300
				if same and (condition(f,"crack") and delay(2.)):
					if evidence: old_state = state_digest()
					status(f,"lift",.5)
					fired()
		"kill":
			# 万象为宾
			if rank>=4:
				tier = 4
				clause = 148400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					refund(2.)
					fired()


# 仇白
func _char_4082_qiubai(key: String) -> void:
	match key:
		"touch":
			# 留羽
			if rank>=2:
				tier = 2
				clause = 149200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					status(f,"bind",1.)
					after(1.,"pulse",f,40,"shatter")
					fired()
			# 承影
			if rank>=3:
				tier = 3
				clause = 149300
				if same and (condition(f,"halt")):
					if evidence: old_state = state_digest()
					halt(in_column(),.4)
					fired()
		"timer":
			# 留羽
			if rank>=2:
				tier = 2
				clause = 149201
				if same and (tag=="shatter"):
					if evidence: old_state = state_digest()
					zone(f if not f.is_empty() else {"at":at},.75,40,"ar")
					fired()
		"hit":
			# 落英
			if rank>=4:
				tier = 4
				clause = 149400
				if same and (((contact and main_target()) or skill) and round_once(f) and roll(20.)):
					if evidence: old_state = state_digest()
					status(f,"bind",.7)
					fired()


# 麒麟R夜刀
func _char_1029_yato2(key: String) -> void:
	match key:
		"touch":
			# 鬼人化
			if rank>=2:
				tier = 2
				clause = 150200
				if same and (inc("pair")<=2):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
		"finish":
			# 乱舞
			if rank>=3:
				tier = 3
				clause = 150300
				if same and (not x.early and single()):
					if evidence: old_state = state_digest()
					dual(select(around(m,.7,"ground"),"near"),"ph",35,3,.08)
					fired()
			# 鬼人强化状态
			if rank>=4:
				tier = 4
				clause = 150401
				if same and (not x.early and local.has("launch")):
					if evidence: old_state = state_digest()
					ar(on_line(local.launch,origin),40)
					fired()
		"cast":
			# 鬼人强化状态
			if rank>=4:
				tier = 4
				clause = 150400
				if same:
					if evidence: old_state = state_digest()
					keep("launch",origin)
					fired(true)


# 伊内丝
func _char_4087_ines(key: String) -> void:
	match key:
		"touch":
			# 淬影突袭
			if rank>=2:
				tier = 2
				clause = 151200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					dot(f,2,25)
					fired()
		"leave":
			# 独影归途
			if rank>=3:
				tier = 3
				clause = 151300
				if same:
					if evidence: old_state = state_digest()
					b.potential.place_echo(m,origin,face,false,true)
					fired()
			# 影哨
			if rank>=4:
				tier = 4
				clause = 151401
				if same:
					if evidence: old_state = state_digest()
					b.potential.place_echo(m,origin,face,true,true)
					fired()
		"deploy":
			# 独影归途
			if rank>=3:
				tier = 3
				clause = 151301
				if same and (arrivals>1):
					if evidence: old_state = state_digest()
					b.potential.place_echo(m,origin,face,false,true)
					fired()
		"tick":
			# 影哨
			if rank>=4:
				tier = 4
				clause = 151400
				if same:
					if evidence: old_state = state_digest()
					b.potential.reveal_echo({"at":origin,"face":face,"wide":true,"disc":0.})
					fired()


# 淬羽赫默
func _char_1031_slent2(key: String) -> void:
	match key:
		"heal":
			# 进取之心
			if rank>=2:
				tier = 2
				clause = 152200
				if same and (before(u)<.5 and delay(3.)):
					if evidence: old_state = state_digest()
					accelerate(u)
					fired()
		"tick":
			# 俯瞰视界
			if rank>=3:
				tier = 3
				clause = 152300
				if same:
					if evidence: old_state = state_digest()
					shelter_exit()
					fired(true)
			# 丰润羽翼
			if rank>=4:
				tier = 4
				clause = 152400
				if same and (period(1.)):
					if evidence: old_state = state_digest()
					light_care()
					fired()
		"aura":
			# 俯瞰视界
			if rank>=3:
				tier = 3
				clause = 152301
				if same and (has("refuge")):
					if evidence: old_state = state_digest()
					rescue_aura()
					fired()


# 霍尔海雅
func _char_4027_heyak(key: String) -> void:
	match key:
		"aim":
			# 但为求索
			if rank>=2:
				tier = 2
				clause = 153200
				if same and (not skill and val("twice")==2):
					if evidence: old_state = state_digest()
					focus(select(choose_pair(x.list,"lift")))
					fired()
		"shot":
			# 但为求索
			if rank>=2:
				tier = 2
				clause = 153201
				if same and (not skill and inc("twice")==3):
					if evidence: old_state = state_digest()
					alter(60)
					set_x("pair")
					put("twice",0)
					fired()
		"hit":
			# 但为求索
			if rank>=2:
				tier = 2
				clause = 153202
				if same and (x.get("shot",{}).get("pair",false)):
					if evidence: old_state = state_digest()
					after(.1,"ar",f,60)
					fired()
		"status":
			# 群星逶迤
			if rank>=3:
				tier = 3
				clause = 153300
				if same and (condition(f,"lift") and delay(2.,f)):
					if evidence: old_state = state_digest()
					after(.15,"ar",f,60)
					fired()
		"tick":
			# 曾有羽翼
			if rank>=4:
				tier = 4
				clause = 153400
				if same:
					if evidence: old_state = state_digest()
					lighter()
					fired(true)


# 缪尔赛思
func _char_249_mlyss(key: String) -> void:
	match key:
		"spawn":
			# 渐进性润化
			if rank>=2:
				tier = 2
				clause = 154200
				if same and (o.has("donor") and once()):
					if evidence: old_state = state_digest()
					copied_charge()
					fired()
		"petHurt":
			# 生态耦合
			if rank>=3:
				tier = 3
				clause = 154300
				if same and (not o.get("ranged",false)):
					if evidence: old_state = state_digest()
					mark(o,"water",2.)
					keep("plate"+key_of(o),power()*.5)
					fired()
		"deathPrep":
			# 生态耦合
			if rank>=3:
				tier = 3
				clause = 154301
				if same and (marked(o,"water")):
					if evidence: old_state = state_digest()
					pet_armour()
					fired()
		"pet":
			# 生态耦合
			if rank>=3:
				tier = 3
				clause = 154302
				if same and (o.get("ranged",false) and delay(4.,o)):
					if evidence: old_state = state_digest()
					alter(60)
					after(.1,"ar" if o.get("arts",false) else "ph",f,raw*60./power())
					fired()
		"reserve":
			# 开源节流
			if rank>=4:
				tier = 4
				clause = 154400
				if not same and (matches(a,"rhine") and battle(a)):
					if evidence: old_state = state_digest()
					p.grant(a,1. if war.has("first") else 2.)
					war["first"]=true
					fired()


# 圣约送葬人
func _char_1032_excu2(key: String) -> void:
	match key:
		"tick":
			# 遗嘱执行
			if rank>=2:
				tier = 2
				clause = 155200
				if same and (over(1.,around(m,1.,"ground").is_empty())):
					if evidence: old_state = state_digest()
					flag("reach")
					fired()
		"touch":
			# 遗嘱执行
			if rank>=2:
				tier = 2
				clause = 155201
				if same and (use("reach")):
					if evidence: old_state = state_digest()
					ph(through(f,1.,1.,"ground"),100.)
					fired()
		"dodge":
			# 近身铳斗
			if rank>=3:
				tier = 3
				clause = 155300
				if same and (skill and once("round"+str(m.get("ammo_spent",0)))):
					if evidence: old_state = state_digest()
					ammo()
					fired()
		"cast":
			# 铳弹共感
			if rank>=4:
				tier = 4
				clause = 155400
				if same:
					if evidence: old_state = state_digest()
					reload_crew()
					fired()


# 提丰
func _char_2012_typhon(key: String) -> void:
	match key:
		"volley":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 156200
				if same and (count_hits()>0 and cycle_target("rain",3)):
					if evidence: old_state = state_digest()
					accelerate(m)
					fired()
		"tick":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 156201
				if same and (not still_tracked("rain")):
					if evidence: old_state = state_digest()
					put(name_key("rain")+"n",0)
					fired(true)
		"kill":
			# 冰原秩序
			if rank>=3:
				tier = 3
				clause = 156300
				if same and (f.id in m.get("tracks",[])):
					if evidence: old_state = state_digest()
					rain_rescue(close_to(f,1.5))
					fired()
		"deal":
			# 重如沼泥
			if rank>=4:
				tier = 4
				clause = 156400
				if same and (skill and single(f)):
					if evidence: old_state = state_digest()
					alter(130)
					halt(f,1.)
					fired()


# 琳琅诗怀雅
func _char_1033_swire2(key: String) -> void:
	match key:
		"tick":
			# 仗义疏财
			if rank>=2:
				tier = 2
				clause = 157200
				if same and (m.coins>=1 and has_target(patient(1.,m,m)) and hp(patient(1.,m,m))<.5 and delay(2.)):
					if evidence: old_state = state_digest()
					heal(patient(1.,m,m),100)
					m.coins-=1
					fired()
			# “见面礼”
			if rank>=3:
				tier = 3
				clause = 157301
				if same and (local.has("gifts")):
					if evidence: old_state = state_digest()
					open_gifts()
					fired(true)
		"resource":
			# “见面礼”
			if rank>=3:
				tier = 3
				clause = 157300
				if same and (tag=="coin" and every(3)):
					if evidence: old_state = state_digest()
					gift_coin()
					fired()
		"lethal":
			# 破财消灾
			if rank>=4:
				tier = 4
				clause = 157400
				if same and (x.hostile and m.coins>=int(war.get("cost",2))):
					if evidence: old_state = state_digest()
					coin_revive()
					fired()


# 纯烬艾雅法拉
func _char_1016_agoat2(key: String) -> void:
	match key:
		"heal":
			# 无声润物
			if rank>=2:
				tier = 2
				clause = 158200
				if same and (not skill and raw>0. and delay(.1)):
					if evidence: old_state = state_digest()
					replenish(strained(u),power()*.25)
					fired()
		"pulse":
			# 云霭荫佑
			if rank>=3:
				tier = 3
				clause = 158300
				if same and (tag=="care" and every(3)):
					if evidence: old_state = state_digest()
					clean_cover(strained(),"buffer",50.,3.)
					fired()
		"resource":
			# 云霭荫佑
			if rank>=3:
				tier = 3
				clause = 158301
				if (tag=="ailment" and marked(a,"buffer")):
					if evidence: old_state = state_digest()
					save_element("buffer")
					fired()
			# 火山灰疗愈
			if rank>=4:
				tier = 4
				clause = 158401
				if (tag=="ailment" and marked(a,"film")):
					if evidence: old_state = state_digest()
					save_element("film")
					fired()
		"tick":
			# 火山灰疗愈
			if rank>=4:
				tier = 4
				clause = 158400
				if same:
					if evidence: old_state = state_digest()
					cover_entry()
					fired(true)


# 涤火杰西卡
func _char_1034_jesca2(key: String) -> void:
	match key:
		"device":
			# 坚守阵线
			if rank>=2:
				tier = 2
				clause = 159200
				if same and (tag=="mobile"):
					if evidence: old_state = state_digest()
					o["forward"]=face
					fired(true)
			# 掩蔽护卫
			if rank>=3:
				tier = 3
				clause = 159300
				if same and (tag=="mobile"):
					if evidence: old_state = state_digest()
					flag("shield_fire")
					fired(true)
		"incoming":
			# 坚守阵线
			if rank>=2:
				tier = 2
				clause = 159201
				if same and (not arts and shield_front() and once()):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
		"shot":
			# 掩蔽护卫
			if rank>=3:
				tier = 3
				clause = 159301
				if same and (contact and not pet("mobile").is_empty() and use("shield_fire")):
					if evidence: old_state = state_digest()
					set_x("skip")
					shield_fire()
					fired()
		"targeted":
			# 蓄能释放
			if rank>=4:
				tier = 4
				clause = 159400
				if same and (shield_front() and roll(50.)):
					if evidence: old_state = state_digest()
					trickle()
					fired()
