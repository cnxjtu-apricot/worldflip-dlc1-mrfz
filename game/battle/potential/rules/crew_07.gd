extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		112: _char_332_archet(key)
		113: _char_362_saga(key)
		114: _char_2015_dusk(key)
		115: _char_456_ash(key)
		116: _char_472_pasngr(key)
		117: _char_474_glady(key)
		118: _char_003_kalts(key)
		119: _char_1012_skadi2(key)
		120: _char_426_billro(key)
		121: _char_485_pallas(key)
		122: _char_437_mizuki(key)
		123: _char_1013_chen2(key)
		124: _char_479_sleach(key)
		125: _char_430_fartth(key)
		126: _char_420_flamtl(key)
		127: _char_1014_nearl2(key)


# 空弦
func _char_332_archet(key: String) -> void:
	match key:
		"volley":
			# 箭矢·散逸
			if rank>=2:
				tier = 2
				clause = 112200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					twin_arrow()
					fired()
			# 箭矢·追猎
			if rank>=3:
				tier = 3
				clause = 112300
				if same and (use("extra_split")):
					if evidence: old_state = state_digest()
					flag("bounced",.02)
					fired()
		"deploy":
			# 铁弦
			if rank>=4:
				tier = 4
				clause = 112400
				if same:
					if evidence: old_state = state_digest()
					guard(m)
					fired()
		"block":
			# 铁弦
			if rank>=4:
				tier = 4
				clause = 112401
				if same and (x.broke and once()):
					if evidence: old_state = state_digest()
					trickle(2)
					fired()


# 嵯峨
func _char_362_saga(key: String) -> void:
	match key:
		"exec":
			# 冲锋号令·γ型
			if rank>=2:
				tier = 2
				clause = 113200
				if same and (tag=="mercy"):
					if evidence: old_state = state_digest()
					flag("assist")
					fired()
		"deploy":
			# 冲锋号令·γ型
			if rank>=2:
				tier = 2
				clause = 113201
				if teammate() and (p.ready_for_sp(a) and use("assist")):
					if evidence: old_state = state_digest()
					sp(a)
					fired()
		"touch":
			# 怒目
			if rank>=3:
				tier = 3
				clause = 113300
				if same and (before()<.5 and delay(2.,f)):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"hurt":
			# 清明
			if rank>=4:
				tier = 4
				clause = 113400
				if same and (hp()<.4 and hp()>0. and battle()):
					if evidence: old_state = state_digest()
					ticks(m,3,5,1.,true)
					boon("dodge",50,3.)
					fired()


# 夕
func _char_2015_dusk(key: String) -> void:
	match key:
		"volley":
			# 工笔入化
			if rank>=2:
				tier = 2
				clause = 114200
				if same and (count_hits()>0 and cycle_target("paint",2)):
					if evidence: old_state = state_digest()
					flag("spread")
					fired()
			# 泼墨淋漓
			if rank>=3:
				tier = 3
				clause = 114300
				if same and (count_hits()>=2 and hp(select(line_hits(),"low"))<.5):
					if evidence: old_state = state_digest()
					ar(select(line_hits(),"low"),40)
					fired()
		"shot":
			# 工笔入化
			if rank>=2:
				tier = 2
				clause = 114201
				if same and (use("spread")):
					if evidence: old_state = state_digest()
					set_x("radius",1.5)
					fired()
		"hit":
			# 点睛
			if rank>=4:
				tier = 4
				clause = 114400
				if same and (once()):
					if evidence: old_state = state_digest()
					summon_ink(f)
					fired()


# 灰烬
func _char_456_ash(key: String) -> void:
	match key:
		"round":
			# 支援射击
			if rank>=2:
				tier = 2
				clause = 115200
				if same and (x.left==0):
					if evidence: old_state = state_digest()
					flag("double")
					fired()
		"shot":
			# 支援射击
			if rank>=2:
				tier = 2
				clause = 115201
				if same and (not skill and use("double")):
					if evidence: old_state = state_digest()
					alter(65)
					after(.09,"ph",f,65)
					fired()
		"blast":
			# 攻坚榴弹
			if rank>=3:
				tier = 3
				clause = 115300
				if same and (tag=="flash"):
					if evidence: old_state = state_digest()
					flash_at_post()
					fired()
		"deploy":
			# 突击手
			if rank>=4:
				tier = 4
				clause = 115400
				if same and (battle()):
					if evidence: old_state = state_digest()
					trickle(3)
					fired()
		"death":
			# 突击手
			if rank>=4:
				tier = 4
				clause = 115401
				if same and (battle("quick")):
					if evidence: old_state = state_digest()
					haste_return(1.)
					fired()
		"leave":
			# 突击手
			if rank>=4:
				tier = 4
				clause = 115402
				if same and (x.manual and battle("quick")):
					if evidence: old_state = state_digest()
					m["fast_rejoin"]=1.
					fired()


# 异客
func _char_472_pasngr(key: String) -> void:
	match key:
		"volley":
			# 电能之触
			if rank>=2:
				tier = 2
				clause = 116200
				if same and (not skill and count_hits()>0):
					if evidence: old_state = state_digest()
					halt(line_end(),.6)
					fired()
			# 聚焦指令
			if rank>=3:
				tier = 3
				clause = 116300
				if same and (not skill and count_hits()>0 and cycle_target("pair",2)):
					if evidence: old_state = state_digest()
					rebound_link()
					fired()
		"tick":
			# 孤卒
			if rank>=4:
				tier = 4
				clause = 116400
				if same and (over(1.,around(m,1.).is_empty())):
					if evidence: old_state = state_digest()
					flag("charge")
					fired()
		"hit":
			# 孤卒
			if rank>=4:
				tier = 4
				clause = 116401
				if same and (arts and use("charge")):
					if evidence: old_state = state_digest()
					ar(f,40)
					fired()


# 歌蕾蒂娅
func _char_474_glady(key: String) -> void:
	match key:
		"volley":
			# 缺水的大洋裂断
			if rank>=2:
				tier = 2
				clause = 117200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					drag(f,.6)
					fired()
		"hit":
			# 缺水的掌握怒海
			if rank>=3:
				tier = 3
				clause = 117300
				if same and (not skill and main_target() and p.blocked(f)):
					if evidence: old_state = state_digest()
					drag(close_to(f,1.,"ground blocked"),.4)
					fired()
		"push":
			# 弱肉强食
			if rank>=4:
				tier = 4
				clause = 117400
				if same and (x.pull and raw>0. and p.weight(f)<=3 and delay(1.,"drag"+key_of(f))):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()


# 凯尔希
func _char_003_kalts(key: String) -> void:
	match key:
		"deathPrep":
			# 指令，结构加固
			if rank>=2:
				tier = 2
				clause = 118200
				if same and (not arts and near(o,1.) and delay(4.,o)):
					if evidence: old_state = state_digest()
					lower(power()*.5)
					fired()
		"supply":
			# 指令，战术协同
			if rank>=3:
				tier = 3
				clause = 118300
				if same and (tag=="pet" and raw>0.):
					if evidence: old_state = state_digest()
					mark(o,"wide")
					fired()
		"pet":
			# 指令，战术协同
			if rank>=3:
				tier = 3
				clause = 118301
				if same and (not skill and eat(o,"wide")):
					if evidence: old_state = state_digest()
					hit_all(around(o,1.,"ground",f),o.get("dmg",160),"ph",2)
					fired()
		"petDie":
			# 不毁重构
			if rank>=4:
				tier = 4
				clause = 118400
				if same and (o.get("fallen",false)):
					if evidence: old_state = state_digest()
					zone(o,1.5,150,"pure")
					inflict(around(o,1.5),"stun",.8)
					fired()


# 浊心斯卡蒂
func _char_1012_skadi2(key: String) -> void:
	match key:
		"hurt":
			# 同归殊途之吟
			if rank>=2:
				tier = 2
				clause = 119200
				if not same and (hp(a)<.5 and before(a)>=.5 and view(a,skill) and battle()):
					if evidence: old_state = state_digest()
					mark(a,"share",2.)
					fired()
		"incoming":
			# 同归殊途之吟
			if rank>=2:
				tier = 2
				clause = 119201
				if not same and (marked(a,"share")):
					if evidence: old_state = state_digest()
					share_loss(25)
					fired()
		"aura":
			# 同葬无光之愿
			if rank>=3:
				tier = 3
				clause = 119300
				if same:
					if evidence: old_state = state_digest()
					tide_bonus()
					fired()
		"tick":
			# 捕食习性
			if rank>=4:
				tier = 4
				clause = 119400
				if same:
					if evidence: old_state = state_digest()
					tide_song()
					fired()


# 卡涅利安
func _char_426_billro(key: String) -> void:
	match key:
		"hit":
			# 沙暴守卫
			if rank>=2:
				tier = 2
				clause = 120200
				if same and (skill and full_cast() and single()):
					if evidence: old_state = state_digest()
					boon("def",50,2.)
					boon("res",10,2.)
					fired()
		"volley":
			# 沙缚镣锁
			if rank>=3:
				tier = 3
				clause = 120300
				if same and (skill and full_cast() and count_hits()>0 and single()):
					if evidence: old_state = state_digest()
					inflict(line_hits(),"bind",.6)
					fired()
		"movement":
			# 蓄势待发
			if rank>=4:
				tier = 4
				clause = 120400
				if same and (m.charge+raw/m.sp_cost>=1.):
					if evidence: old_state = state_digest()
					reserve_walk()
					fired()
		"cast":
			# 蓄势待发
			if rank>=4:
				tier = 4
				clause = 120401
				if same and (full_cast()):
					if evidence: old_state = state_digest()
					keep("walk",0.)
					fired(true)


# 帕拉斯
func _char_485_pallas(key: String) -> void:
	match key:
		"touch":
			# 胜利的连击
			if rank>=2:
				tier = 2
				clause = 121200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					ph(f,70)
					fired()
			# 女神的振奋
			if rank>=4:
				tier = 4
				clause = 121400
				if same:
					if evidence: old_state = state_digest()
					paladin()
					fired()
		"hit":
			# 信念的长鞭
			if rank>=3:
				tier = 3
				clause = 121300
				if same and (not main_target() and front_line(f,1.) and not p.blocked(f) and delay(2.,f)):
					if evidence: old_state = state_digest()
					stun(f,.4)
					fired()


# 水月
func _char_437_mizuki(key: String) -> void:
	match key:
		"body":
			# 唤醒
			if rank>=2:
				tier = 2
				clause = 122200
				if same:
					if evidence: old_state = state_digest()
					hold("stack",3)
					fired(true)
		"hit":
			# 唤醒
			if rank>=2:
				tier = 2
				clause = 122201
				if same and (not skill and f.get("contact_owner",serial)==serial and take("stack",3)):
					if evidence: old_state = state_digest()
					ar(f,50)
					fired()
		"pulse":
			# 囚徒困境
			if rank>=3:
				tier = 3
				clause = 122300
				if same and (tag=="trauma" and delay(2.,f)):
					if evidence: old_state = state_digest()
					status(f,"bind",.5)
					fired()
			# 反移情
			if rank>=4:
				tier = 4
				clause = 122402
				if same and (tag=="trauma" and eat(f,"prefer")):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
		"tick":
			# 反移情
			if rank>=4:
				tier = 4
				clause = 122400
				if same:
					if evidence: old_state = state_digest()
					scan_low()
					fired()
		"focus":
			# 反移情
			if rank>=4:
				tier = 4
				clause = 122401
				if same and (tag=="trauma" and has_target(choose_mark("prefer"))):
					if evidence: old_state = state_digest()
					favor(choose_mark("prefer"))
					fired()


# 假日威龙陈
func _char_1013_chen2(key: String) -> void:
	match key:
		"shot":
			# 高压冲击
			if rank>=2:
				tier = 2
				clause = 123200
				if same and (skill and modval("ammo_left")<=4. and single()):
					if evidence: old_state = state_digest()
					set_x("close")
					fired()
		"deal":
			# 高压冲击
			if rank>=2:
				tier = 2
				clause = 123201
				if same and (x.get("shot",{}).get("close",false) and range_to(f)>1.5):
					if evidence: old_state = state_digest()
					alter(150)
					fired()
		"volley":
			# “堇青之夜”
			if rank>=3:
				tier = 3
				clause = 123300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					area_mark(at,.75,2.,"snare",.25,25)
					fired()
		"tick":
			# “堇青之夜”
			if rank>=3:
				tier = 3
				clause = 123301
				if same and (local.has("zones")):
					if evidence: old_state = state_digest()
					fields()
					fired(true)
			# 假日余韵
			if rank>=4:
				tier = 4
				clause = 123400
				if same and (skill and water() and modval("ammo_left")<m.move.ammo and single()):
					if evidence: old_state = state_digest()
					ammo(2)
					fired()


# 琴柳
func _char_479_sleach(key: String) -> void:
	match key:
		"tick":
			# 支援号令·γ型
			if rank>=2:
				tier = 2
				clause = 124200
				if same and (skill and now-m.activated>=2. and has_target(lack("range")) and single()):
					if evidence: old_state = state_digest()
					sp(lack("range"))
					fired()
		"finish":
			# 信仰传承
			if rank>=3:
				tier = 3
				clause = 124300
				if same and (has_target(patient(1.,site()))):
					if evidence: old_state = state_digest()
					heal_guard(patient(1.,site()))
					fired()
		"deploy":
			# 精神感召
			if rank>=4:
				tier = 4
				clause = 124400
				if not same and (battle()):
					if evidence: old_state = state_digest()
					sp(a)
					fired()


# 远牙
func _char_430_fartth(key: String) -> void:
	match key:
		"volley":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 125200
				if same and (condition(f,"elite") and cycle_target("sniper",2)):
					if evidence: old_state = state_digest()
					rebound()
					fired()
		"touch":
			# 同盟支援
			if rank>=3:
				tier = 3
				clause = 125300
				if not same and (not view(f) and delay(3.)):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"aura":
			# 屏息
			if rank>=4:
				tier = 4
				clause = 125400
				if same and (skill):
					if evidence: old_state = state_digest()
					aura(m,"quiet",1)
					aura(m,"accurate",1)
					fired()


# 焰尾
func _char_420_flamtl(key: String) -> void:
	match key:
		"finish":
			# 迅敏直觉
			if rank>=2:
				tier = 2
				clause = 126200
				if same:
					if evidence: old_state = state_digest()
					boon("dodge",100,3.,1)
					fired()
		"dodge":
			# “红松林”
			if rank>=3:
				tier = 3
				clause = 126300
				if same and (has_target(ally("other","low",1.))):
					if evidence: old_state = state_digest()
					buff(ally("other","low",1.),"dodge",25,2.,1)
					fired()
			# 红松骑士团团长
			if rank>=4:
				tier = 4
				clause = 126400
				if same and (has_target(ally("other horse"))):
					if evidence: old_state = state_digest()
					buff(ally("other horse"),"dodge",50,2.,1)
					fired()


# 耀骑士临光
func _char_1014_nearl2(key: String) -> void:
	match key:
		"touch":
			# 灿焰长刃
			if rank>=2:
				tier = 2
				clause = 127200
				if same and (use("sun")):
					if evidence: old_state = state_digest()
					ph(through(f),100)
					fired()
			# 灿焰长刃
			if rank>=2:
				tier = 2
				clause = 127201
				if same and (cycle_target("sun",2)):
					if evidence: old_state = state_digest()
					flag("sun")
					fired()
			# 破晓
			if rank>=4:
				tier = 4
				clause = 127401
				if same and (eat(f,"sun")):
					if evidence: old_state = state_digest()
					status(f,"reduceArmor",2.,20)
					fired()
		"deploy":
			# 逐夜烁光
			if rank>=3:
				tier = 3
				clause = 127300
				if same and (arrivals==2):
					if evidence: old_state = state_digest()
					guard(m,3.,"any",100,2)
					fired()
		"tick":
			# 破晓
			if rank>=4:
				tier = 4
				clause = 127400
				if same and (skill):
					if evidence: old_state = state_digest()
					tag_sun()
					fired()
