extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		192: _char_1043_leizi2(key)
		193: _char_4195_radian(key)
		194: _char_4202_haruka(key)
		195: _char_1044_hsgma2(key)
		196: _char_4182_oblvns(key)
		197: _char_4204_mantra(key)
		198: _char_1047_halo2(key)
		199: _char_1046_sbell2(key)
		200: _char_1045_svash2(key)
		201: _char_4212_nasti(key)
		202: _char_4056_titi(key)
		203: _char_1050_chen3(key)
		204: _char_2027_wang(key)
		205: _char_4037_demetr(key)
		206: _char_1051_headb2(key)
		207: _char_4226_veen(key)


# 司霆惊蛰
func _char_1043_leizi2(key: String) -> void:
	match key:
		"tick":
			# 浩气长存
			if rank>=2:
				tier = 2
				clause = 192200
				if same and (m.blade_charge>=100. and not skill):
					if evidence: old_state = state_digest()
					flag("full")
					fired()
		"cast":
			# 浩气长存
			if rank>=2:
				tier = 2
				clause = 192201
				if same and (m.blade_charge>=100.):
					if evidence: old_state = state_digest()
					flag("full")
					fired()
			# 追责
			if rank>=4:
				tier = 4
				clause = 192400
				if same:
					if evidence: old_state = state_digest()
					hit_all(foes("range ground"),80,"ar")
					inflict(foes("range ground"),"tremble",.7)
					fired()
		"touch":
			# 浩气长存
			if rank>=2:
				tier = 2
				clause = 192202
				if same and (use("full")):
					if evidence: old_state = state_digest()
					side_slash()
					fired()
		"pulse":
			# 正霆摄威
			if rank>=3:
				tier = 3
				clause = 192300
				if same and (tag=="current" and skill and single(f)):
					if evidence: old_state = state_digest()
					inc("thunder",3)
					fired()
		"finish":
			# 正霆摄威
			if rank>=3:
				tier = 3
				clause = 192301
				if same and (val("thunder")>0):
					if evidence: old_state = state_digest()
					call_thunder()
					fired()


# 电弧
func _char_4195_radian(key: String) -> void:
	match key:
		"spawn":
			# 律动线
			if rank>=2:
				tier = 2
				clause = 193200
				if same and (tag=="pet"):
					if evidence: old_state = state_digest()
					mark(o,"water",3.)
					keep("plate"+key_of(o),o.max_hp*.3)
					fired()
		"deathPrep":
			# 律动线
			if rank>=2:
				tier = 2
				clause = 193201
				if same and (marked(o,"water")):
					if evidence: old_state = state_digest()
					pet_armour()
					fired()
		"pet":
			# 环形鳞地
			if rank>=3:
				tier = 3
				clause = 193300
				if same and (skill and delay(3.,o)):
					if evidence: old_state = state_digest()
					ph(select(around(o,3.,"",f),"near",pos(o)),50)
					fired()
		"tick":
			# 加油~
			if rank>=4:
				tier = 4
				clause = 193400
				if same:
					if evidence: old_state = state_digest()
					pet_boosts()
					fired(true)


# 遥
func _char_4202_haruka(key: String) -> void:
	match key:
		"block":
			# 夜啼彩羽
			if rank>=2:
				tier = 2
				clause = 194200
				if same and (tag=="bubble" and not x.get("transfer",false)):
					if evidence: old_state = state_digest()
					lend_bubble(u)
					fired()
			# 扶摇花火
			if rank>=4:
				tier = 4
				clause = 194400
				if same and (tag=="bubble"):
					if evidence: old_state = state_digest()
					heal(u,25)
					fired()
		"heal":
			# 幽隙栖萤
			if rank>=3:
				tier = 3
				clause = 194300
				if same and (raw>0. and u.has("bubble_guard") and delay(2.)):
					if evidence: old_state = state_digest()
					immediate(select(around(u,1.),"near",pos(u)),raw*.5,true)
					fired()


# 斩业星熊
func _char_1044_hsgma2(key: String) -> void:
	match key:
		"hurt":
			# 恶业苦果
			if rank>=2:
				tier = 2
				clause = 195200
				if same and (has_target(f) and delay(1.,f)):
					if evidence: old_state = state_digest()
					ar(f,40)
					fired()
			# 鬼之架势
			if rank>=4:
				tier = 4
				clause = 195400
				if same and (before(m)>=.5 and hp(m)<.5):
					if evidence: old_state = state_digest()
					inc("plate",2)
					fired()
			# 鬼之架势
			if rank>=4:
				tier = 4
				clause = 195401
				if same and (before(m)>=.3 and hp(m)<.3):
					if evidence: old_state = state_digest()
					inc("plate",2)
					fired()
		"touch":
			# 无始无明
			if rank>=3:
				tier = 3
				clause = 195300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					turn_shield()
					fired()
		"incoming":
			# 鬼之架势
			if rank>=4:
				tier = 4
				clause = 195402
				if same and (arts and take("plate")):
					if evidence: old_state = state_digest()
					alter(75)
					fired()


# 丰川祥子
func _char_4182_oblvns(key: String) -> void:
	match key:
		"touch":
			# 新月的苏醒
			if rank>=2:
				tier = 2
				clause = 196200
				if same and (not skill and every(4)):
					if evidence: old_state = state_digest()
					melody()
					fired()
		"pulse":
			# 满月的舞会
			if rank>=3:
				tier = 3
				clause = 196300
				if same and (tag=="note" and not arts and once("piano"+str(x.token))):
					if evidence: old_state = state_digest()
					ph(through(f),25.)
					fired()
			# 满月的舞会
			if rank>=3:
				tier = 3
				clause = 196301
				if same and (tag=="note" and arts and once("organ"+str(x.token))):
					if evidence: old_state = state_digest()
					ar(close_to(f,999.),25.)
					fired()
		"deploy":
			# 毋畏遗忘
			if rank>=4:
				tier = 4
				clause = 196400
				if same:
					if evidence: old_state = state_digest()
					m["joined_music"]=true
					fired()
		"hit":
			# 毋畏遗忘
			if rank>=4:
				tier = 4
				clause = 196401
				if same and (delay(2.)):
					if evidence: old_state = state_digest()
					fever(1)
					fired()


# 真言
func _char_4204_mantra(key: String) -> void:
	match key:
		"hit":
			# 共鸣溃缩
			if rank>=2:
				tier = 2
				clause = 197200
				if same and (not skill and condition(f,"nerve_burst") and delay(1.,f)):
					if evidence: old_state = state_digest()
					p.strike(m,f,power()*.35,"元素",origin)
					fired()
		"volley":
			# 意识联协
			if rank>=3:
				tier = 3
				clause = 197300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					pass_spark()
					fired()
		"tick":
			# 全局洞悉
			if rank>=4:
				tier = 4
				clause = 197400
				if same:
					if evidence: old_state = state_digest()
					watch_gate()
					fired(true)


# 溯光星源
func _char_1047_halo2(key: String) -> void:
	match key:
		"volley":
			# 星图闪烁
			if rank>=2:
				tier = 2
				clause = 198200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					two_hops()
					fired()
		"status":
			# 星束引力
			if rank>=3:
				tier = 3
				clause = 198300
				if same and (condition(f,"halt") and is_same(f,target("range","far")) and delay(3.,f)):
					if evidence: old_state = state_digest()
					halt(f,1.)
					fired()
		"tick":
			# 能源解析
			if rank>=4:
				tier = 4
				clause = 198400
				if same:
					if evidence: old_state = state_digest()
					data_model()
					fired(true)
		"aura":
			# 能源解析
			if rank>=4:
				tier = 4
				clause = 198401
				if same:
					if evidence: old_state = state_digest()
					model_aura()
					fired(true)


# 圣聆初雪
func _char_1046_sbell2(key: String) -> void:
	match key:
		"tick":
			# 铃音吹雪
			if rank>=2:
				tier = 2
				clause = 199200
				if same and (not pets("snow").is_empty()):
					if evidence: old_state = state_digest()
					snow_leave()
					fired(true)
		"pulse":
			# 群山俯首
			if rank>=3:
				tier = 3
				clause = 199300
				if same and (tag=="snow"):
					if evidence: old_state = state_digest()
					move_to_snow()
					fired()
		"targeted":
			# 圣山的祝福
			if rank>=4:
				tier = 4
				clause = 199400
				if same and (has_target(f)):
					if evidence: old_state = state_digest()
					status(f,"cold",.6)
					fired()
		"lethal":
			# 圣山的祝福
			if rank>=4:
				tier = 4
				clause = 199401
				if same and (battle()):
					if evidence: old_state = state_digest()
					ice_rebirth()
					fired()


# 凛御银灰
func _char_1045_svash2(key: String) -> void:
	match key:
		"cast":
			# 周旋的谋略
			if rank>=2:
				tier = 2
				clause = 200200
				if same and (not b.recovering.is_empty()):
					if evidence: old_state = state_digest()
					winter_eye()
					fired()
		"volley":
			# 御敌的锋锐
			if rank>=3:
				tier = 3
				clause = 200300
				if same and (skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					status(far_hit(),"cold",1.)
					mark(far_hit(),"snow")
					fired()
		"tick":
			# 御敌的锋锐
			if rank>=3:
				tier = 3
				clause = 200301
				if same:
					if evidence: old_state = state_digest()
					winter_reveal()
					fired(true)
			# 雪境先驱
			if rank>=4:
				tier = 4
				clause = 200400
				if same:
					if evidence: old_state = state_digest()
					winter_protection()
					fired(true)


# 娜斯提
func _char_4212_nasti(key: String) -> void:
	match key:
		"tick":
			# “拱卫”
			if rank>=2:
				tier = 2
				clause = 201200
				if same and (not pets("platform").is_empty()):
					if evidence: old_state = state_digest()
					tower_staff()
					fired(true)
			# 注意安全
			if rank>=4:
				tier = 4
				clause = 201400
				if same:
					if evidence: old_state = state_digest()
					archers()
					fired(true)
		"pulse":
			# “执行”
			if rank>=3:
				tier = 3
				clause = 201300
				if same and (tag=="repair" and every(3,o)):
					if evidence: old_state = state_digest()
					sp(u)
					fired()
		"aura":
			# 注意安全
			if rank>=4:
				tier = 4
				clause = 201401
				if same and (has("ranged")):
					if evidence: old_state = state_digest()
					aura(m,"guard",15)
					share(party("post"),"guard",15)
					fired()


# 缇缇
func _char_4056_titi(key: String) -> void:
	match key:
		"hit":
			# 缓蚀
			if rank>=2:
				tier = 2
				clause = 202200
				if same and (not skill and not condition(f,"sleep") and roll(20.)):
					if evidence: old_state = state_digest()
					status(f,"sleep",.6)
					fired()
			# 勇气的报偿
			if rank>=4:
				tier = 4
				clause = 202401
				if not same and (about_awake(f)):
					if evidence: old_state = state_digest()
					accelerate(a)
					fired()
		"hurt":
			# 封护
			if rank>=3:
				tier = 3
				clause = 202300
				if not same and (hp(a)>0. and before(a)>=.25 and hp(a)<.25 and near(a,1.5) and delay(4.,a)):
					if evidence: old_state = state_digest()
					sleep_recover()
					fired()
		"heal":
			# 勇气的报偿
			if rank>=4:
				tier = 4
				clause = 202400
				if not same and (raw>0. and about_awake(u)):
					if evidence: old_state = state_digest()
					accelerate(a)
					fired()


# 赤刃明霄陈
func _char_1050_chen3(key: String) -> void:
	match key:
		"shot":
			# 赤霄·奔夜
			if rank>=2:
				tier = 2
				clause = 203200
				if same and (contact and cycle_target("pair",3)):
					if evidence: old_state = state_digest()
					alter(60)
					set_x("pair")
					fired()
		"deal":
			# 赤霄·奔夜
			if rank>=2:
				tier = 2
				clause = 203201
				if same and (x.get("shot",{}).get("pair",false) and main_target()):
					if evidence: old_state = state_digest()
					set_x("arts",true)
					fired()
		"touch":
			# 赤霄·奔夜
			if rank>=2:
				tier = 2
				clause = 203202
				if same and (x.get("shot",{}).get("pair",false)):
					if evidence: old_state = state_digest()
					after(.1,"ar",f,60)
					status(f,"silence",1.)
					fired()
		"exec":
			# 赤霄·绝影-驰
			if rank>=3:
				tier = 3
				clause = 203300
				if same and (tag=="wave" and single()):
					if evidence: old_state = state_digest()
					turn_wave()
					fired()
		"tick":
			# 寒暑觉知
			if rank>=4:
				tier = 4
				clause = 203400
				if same and (now-last_hurt>=3. and delay(3.)):
					if evidence: old_state = state_digest()
					heal(m,b.rng.randf_range(30.,100.))
					flag("dodge")
					fired()
		"incoming":
			# 寒暑觉知
			if rank>=4:
				tier = 4
				clause = 203401
				if same and (use("dodge")):
					if evidence: old_state = state_digest()
					dodge()
					fired()


# 望
func _char_2027_wang(key: String) -> void:
	match key:
		"blast":
			# 取势
			if rank>=2:
				tier = 2
				clause = 204200
				if same and (tag=="mine" and count_hits()>0):
					if evidence: old_state = state_digest()
					halt(f,.6)
					dot(f,2,20)
					fired()
		"pulse":
			# 连星
			if rank>=3:
				tier = 3
				clause = 204300
				if same and (tag=="chess"):
					if evidence: old_state = state_digest()
					chess_ray()
					fired()
			# 料敌机先
			if rank>=4:
				tier = 4
				clause = 204400
				if same and (tag=="chess"):
					if evidence: old_state = state_digest()
					chess_res()
					fired()


# 贝洛内
func _char_4037_demetr(key: String) -> void:
	match key:
		"shot":
			# 家主的余裕
			if rank>=2:
				tier = 2
				clause = 205200
				if same and (contact and every(3)):
					if evidence: old_state = state_digest()
					alter(60)
					set_x("punch")
					fired()
		"touch":
			# 家主的余裕
			if rank>=2:
				tier = 2
				clause = 205201
				if same and (x.get("shot",{}).get("punch",false)):
					if evidence: old_state = state_digest()
					after(.09,"pulse",f,0.,"punch")
					fired()
			# 军师的手段
			if rank>=3:
				tier = 3
				clause = 205300
				if same and (not skill and around(f,1.,"",f).size()>=2):
					if evidence: old_state = state_digest()
					ph(close_to(f),50)
					fired()
		"timer":
			# 家主的余裕
			if rank>=2:
				tier = 2
				clause = 205202
				if same and (tag=="punch"):
					if evidence: old_state = state_digest()
					follow_def()
					fired()
		"incoming":
			# 街头直觉
			if rank>=4:
				tier = 4
				clause = 205400
				if same and (roll(80. if arrivals==1 and now-m.since<=2. and once() else 30.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()


# 怒潮凛冬
func _char_1051_headb2(key: String) -> void:
	match key:
		"pulse":
			# 誓不低头
			if rank>=2:
				tier = 2
				clause = 206200
				if same and (tag=="resonance" and delay(.04,x.post)):
					if evidence: old_state = state_digest()
					ph(select(line_hits(),"near"),50)
					fired()
			# 绝不罢休
			if rank>=3:
				tier = 3
				clause = 206300
				if same and (tag=="resonance" and delay(2.)):
					if evidence: old_state = state_digest()
					refund()
					fired()
			# 万众巨潮
			if rank>=4:
				tier = 4
				clause = 206400
				if same and (tag=="resonance" and skill):
					if evidence: old_state = state_digest()
					ripple()
					fired(true)
		"hit":
			# 万众巨潮
			if rank>=4:
				tier = 4
				clause = 206401
				if not same and (marked(f,"wave")):
					if evidence: old_state = state_digest()
					buff(a,"atk",20. if matches(a,"school") else 10.,2.)
					buff(a,"def",20. if matches(a,"school") else 10.,2.)
					fired()


# 维伊
func _char_4226_veen(key: String) -> void:
	match key:
		"pulse":
			# “自呼号生发”
			if rank>=2:
				tier = 2
				clause = 207200
				if same and (tag in ["bank","transpose"] and x.index==0):
					if evidence: old_state = state_digest()
					accelerate(m)
					fired()
			# “以鲜血洗去”
			if rank>=3:
				tier = 3
				clause = 207300
				if same and (tag in ["bank","transpose"]):
					if evidence: old_state = state_digest()
					bank_steps(int(raw) if tag=="transpose" else 1)
					fired()
			# 战争技艺
			if rank>=4:
				tier = 4
				clause = 207400
				if same and (tag=="transpose" and raw>=3):
					if evidence: old_state = state_digest()
					flag("trans",.15)
					fired(true)
		"hit":
			# “以鲜血洗去”
			if rank>=3:
				tier = 3
				clause = 207301
				if same and (has("full") and not skill and use("full")):
					if evidence: old_state = state_digest()
					ar(target("range","near",f),50)
					put("token",0)
					fired()
			# 战争技艺
			if rank>=4:
				tier = 4
				clause = 207401
				if same and (arts and x.basic):
					if evidence: old_state = state_digest()
					store_volts()
					fired()
		"aim":
			# 战争技艺
			if rank>=4:
				tier = 4
				clause = 207402
				if same:
					if evidence: old_state = state_digest()
					focus(select(x.list.filter(func(v):return not marked(v,"shock")),"near"))
					fired()
