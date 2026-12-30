extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		160: _char_4088_hodrer(key)
		161: _char_4011_lessng(key)
		162: _char_4098_vvana(key)
		163: _char_245_cello(key)
		164: _char_4116_blkkgt(key)
		165: _char_4117_ray(key)
		166: _char_4121_zuole(key)
		167: _char_2025_shu(key)
		168: _char_4123_ela(key)
		169: _char_4132_ascln(key)
		170: _char_4134_cetsyr(key)
		171: _char_4133_logos(key)
		172: _char_1035_wisdel(key)
		173: _char_4145_ulpia(key)
		174: _char_4146_nymph(key)
		175: _char_4138_narant(key)


# 赫德雷
func _char_4088_hodrer(key: String) -> void:
	match key:
		"touch":
			# 重锋不熄
			if rank>=2:
				tier = 2
				clause = 160200
				if same and (not skill and cycle_target("third",3)):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
			# 余烬重荷
			if rank>=3:
				tier = 3
				clause = 160300
				if same and (hp(m)<.5 and has_target(close_to(f,.8,"ground")) and delay(2.)):
					if evidence: old_state = state_digest()
					ph(close_to(f,.8,"ground"),100)
					fired()
		"aura":
			# 余火之氅
			if rank>=4:
				tier = 4
				clause = 160400
				if same and (not party("back team other",1.).is_empty()):
					if evidence: old_state = state_digest()
					aura(m,"guard",15)
					share(party("back team other",1.),"guard",15)
					fired()


# 止颂
func _char_4011_lessng(key: String) -> void:
	match key:
		"touch":
			# 强力击·γ型
			if rank>=2:
				tier = 2
				clause = 161200
				if same and (alone(f) and eat(f,"keen")):
					if evidence: old_state = state_digest()
					ph(f,80)
					fired()
			# 强力击·γ型
			if rank>=2:
				tier = 2
				clause = 161201
				if same and (cycle_target("edge",3)):
					if evidence: old_state = state_digest()
					unique(f,"keen")
					fired()
			# 痛楚砺刃
			if rank>=4:
				tier = 4
				clause = 161401
				if same and (use("stone")):
					if evidence: old_state = state_digest()
					immediate(f,getv("stone"))
					fired()
		"hurt":
			# 虔修对决
			if rank>=3:
				tier = 3
				clause = 161300
				if same and (has_target(f) and alone(f) and not marked(f,"duel")):
					if evidence: old_state = state_digest()
					mark(f,"duel")
					flag("return")
					fired()
			# 痛楚砺刃
			if rank>=4:
				tier = 4
				clause = 161400
				if same and (has_target(f)):
					if evidence: old_state = state_digest()
					keep("stone",minf(raw*.2,power()*.6))
					flag("stone")
					fired()
		"tick":
			# 虔修对决
			if rank>=3:
				tier = 3
				clause = 161301
				if same:
					if evidence: old_state = state_digest()
					release_duel()
					fired(true)
		"shot":
			# 虔修对决
			if rank>=3:
				tier = 3
				clause = 161302
				if same and (contact and use("return")):
					if evidence: old_state = state_digest()
					alter(65)
					after(.12,"ph",f,65)
					fired()


# 薇薇安娜
func _char_4098_vvana(key: String) -> void:
	match key:
		"touch":
			# 光影迅捷剑
			if rank>=2:
				tier = 2
				clause = 162200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					after(.09,"pulse",f,30,"candle")
					after(.18,"pulse",f,30,"candle2")
					fired()
		"timer":
			# 光影迅捷剑
			if rank>=2:
				tier = 2
				clause = 162201
				if same and (tag in ["candle","candle2"]):
					if evidence: old_state = state_digest()
					ar(f,30)
					fired()
			# 烛燃影息
			if rank>=3:
				tier = 3
				clause = 162300
				if same and (tag=="candle2" and has_target(f)):
					if evidence: old_state = state_digest()
					boon("haste",10,2.)
					status(f,"fatigue",2.,10)
					fired()
		"hit":
			# 烛燃影息
			if rank>=3:
				tier = 3
				clause = 162301
				if same and (x.basic and not x.shot.is_empty() and x.shot.get("blade",-1)==nfoe()):
					if evidence: old_state = state_digest()
					boon("haste",10,2.)
					status(f,"fatigue",2.,10)
					fired()
			# 烛燃影息
			if rank>=3:
				tier = 3
				clause = 162302
				if same and (x.basic and not x.shot.is_empty()):
					if evidence: old_state = state_digest()
					x.shot["blade"]=nfoe()
					fired(true)
			# 散华
			if rank>=4:
				tier = 4
				clause = 162400
				if same and (condition(f,"elite") and not has("ward") and roll(36. if skill else 18.)):
					if evidence: old_state = state_digest()
					flag("ward")
					fired()
		"incoming":
			# 散华
			if rank>=4:
				tier = 4
				clause = 162401
				if same and (has_target(f) and not p.shooter(f) and use("ward")):
					if evidence: old_state = state_digest()
					dodge()
					fired()


# 塑心
func _char_245_cello(key: String) -> void:
	match key:
		"element":
			# “黄金的狂喜”
			if rank>=2:
				tier = 2
				clause = 163200
				if same and (tag=="necro"):
					if evidence: old_state = state_digest()
					mark(f,"decay",1.1)
					keep("amount"+key_of(f),raw)
					fired(true)
			# 精神逆构
			if rank>=4:
				tier = 4
				clause = 163401
				if (tag=="necro" and marked(f,"inverse") and view(f,skill)):
					if evidence: old_state = state_digest()
					alter(120)
					fired()
		"tick":
			# “黄金的狂喜”
			if rank>=2:
				tier = 2
				clause = 163201
				if same:
					if evidence: old_state = state_digest()
					end_sorrow()
					fired(true)
			# 精神逆构
			if rank>=4:
				tier = 4
				clause = 163400
				if same:
					if evidence: old_state = state_digest()
					linger()
					fired(true)
		"burst":
			# “安魂的弥撒”
			if rank>=3:
				tier = 3
				clause = 163300
				if same and (tag=="necro" and view(f,skill) and once(f)):
					if evidence: old_state = state_digest()
					element(close_to(f),"necro",30)
					fired()


# 锏
func _char_4116_blkkgt(key: String) -> void:
	match key:
		"touch":
			# 纯粹的武力
			if rank>=2:
				tier = 2
				clause = 164200
				if same and (cycle_target("cut",3)):
					if evidence: old_state = state_digest()
					extra_crit(f)
					fired()
			# 无声的嘲笑
			if rank>=3:
				tier = 3
				clause = 164301
				if same and (use("pull")):
					if evidence: old_state = state_digest()
					push(f,-.5)
					fired()
		"dodge":
			# 无声的嘲笑
			if rank>=3:
				tier = 3
				clause = 164300
				if same:
					if evidence: old_state = state_digest()
					flag("pull",2.)
					fired()
		"deal":
			# 活着的传奇
			if rank>=4:
				tier = 4
				clause = 164400
				if same and (condition(f,"stun")):
					if evidence: old_state = state_digest()
					set_x("pen",25)
					fired()
		"kill":
			# 活着的传奇
			if rank>=4:
				tier = 4
				clause = 164401
				if same and (condition(f,"stun") and delay(2.)):
					if evidence: old_state = state_digest()
					stun(close_to(f),.4)
					fired()


# 莱伊
func _char_4117_ray(key: String) -> void:
	match key:
		"shot":
			# 脱身矢
			if rank>=2:
				tier = 2
				clause = 165200
				if same and (m.clips==1):
					if evidence: old_state = state_digest()
					set_x("clip")
					fired(true)
			# 入神
			if rank>=4:
				tier = 4
				clause = 165400
				if same:
					if evidence: old_state = state_digest()
					build_focus()
					fired()
		"hit":
			# 脱身矢
			if rank>=2:
				tier = 2
				clause = 165201
				if same and (grounded() and x.get("shot",{}).get("clip",false)):
					if evidence: old_state = state_digest()
					push(f,.5,9)
					fired()
			# 广域警觉
			if rank>=3:
				tier = 3
				clause = 165300
				if same and (x.basic and not nearest_pet(f,1.).is_empty() and round_once()):
					if evidence: old_state = state_digest()
					inc("shells",2)
					fired()
			# 入神
			if rank>=4:
				tier = 4
				clause = 165401
				if same and (x.basic and main_target() and round_once()):
					if evidence: old_state = state_digest()
					gain_focus()
					fired()
		"petDie":
			# 广域警觉
			if rank>=3:
				tier = 3
				clause = 165301
				if same and (val("shells")>0):
					if evidence: old_state = state_digest()
					m.clips=mini(3,m.clips+val("shells"))
					put("shells",0)
					fired()


# 左乐
func _char_4121_zuole(key: String) -> void:
	match key:
		"touch":
			# 破虏
			if rank>=2:
				tier = 2
				clause = 166200
				if same and (not skill and hp(m)<.5 and every(3)):
					if evidence: old_state = state_digest()
					dual(f,"ph",40)
					fired()
			# 守正自明
			if rank>=4:
				tier = 4
				clause = 166400
				if same and (roll(70 if hp(m)<.5 else 20)):
					if evidence: old_state = state_digest()
					trickle()
					fired()
		"cast":
			# 行险
			if rank>=3:
				tier = 3
				clause = 166300
				if same and (hp(m)>.5):
					if evidence: old_state = state_digest()
					cost_shield(10,3.)
					fired()


# 黍
func _char_2025_shu(key: String) -> void:
	match key:
		"hurt":
			# 化被草木
			if rank>=2:
				tier = 2
				clause = 167200
				if (before(a)>=.5 and hp(a)<.5 and p.in_patch(m,pos(a),"garden") and delay(3.)):
					if evidence: old_state = state_digest()
					heal(a,100)
					fired()
		"tick":
			# 嘉禾盈仓
			if rank>=3:
				tier = 3
				clause = 167300
				if same:
					if evidence: old_state = state_digest()
					ripe()
					fired(true)
		"offer":
			# 嘉禾盈仓
			if rank>=3:
				tier = 3
				clause = 167301
				if same and (has("pair")):
					if evidence: old_state = state_digest()
					garden_pair()
					fired()
		"deploy":
			# 天有四时
			if rank>=4:
				tier = 4
				clause = 167400
				if evidence: old_state = state_digest()
				diversity()
				fired()
		"touch":
			# 天有四时
			if rank>=4:
				tier = 4
				clause = 167401
				if (eat(a,"harvest")):
					if evidence: old_state = state_digest()
					accelerate(a)
					fired()


# 艾拉
func _char_4123_ela(key: String) -> void:
	match key:
		"blast":
			# 眩目阻滞
			if rank>=2:
				tier = 2
				clause = 168200
				if same and (tag=="mine"):
					if evidence: old_state = state_digest()
					shock_wave()
					fired()
		"incoming":
			# 眩目阻滞
			if rank>=2:
				tier = 2
				clause = 168201
				if not same and (marked(f,"blind") and roll(25.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"hit":
			# 震荡坚守
			if rank>=3:
				tier = 3
				clause = 168300
				if same and (skill and condition(f,"halt") and eat(f,"stun")):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
		"shot":
			# “正中靶心”
			if rank>=4:
				tier = 4
				clause = 168400
				if same and (condition(f,"mined") or roll(30.)):
					if evidence: old_state = state_digest()
					set_x("val",150.)
					set_x("critical")
					fired()


# 阿斯卡纶
func _char_4132_ascln(key: String) -> void:
	match key:
		"touch":
			# 追袭
			if rank>=2:
				tier = 2
				clause = 169200
				if same and (not skill and cycle_target("pursue",2)):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
			# 噬光残影
			if rank>=4:
				tier = 4
				clause = 169401
				if same and (use("pursuit")):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
		"kill":
			# 恩赐
			if rank>=3:
				tier = 3
				clause = 169300
				if (grounded() and own_dot(f)):
					if evidence: old_state = state_digest()
					inherit_poison()
					fired()
		"tick":
			# 噬光残影
			if rank>=4:
				tier = 4
				clause = 169400
				if same:
					if evidence: old_state = state_digest()
					by_post()
					fired(true)


# 魔王
func _char_4134_cetsyr(key: String) -> void:
	match key:
		"pulse":
			# 往昔萦绕身旁
			if rank>=2:
				tier = 2
				clause = 170200
				if same and (tag=="mote" and not has("dust") and now-m.since>=2. and delay(3.)):
					if evidence: old_state = state_digest()
					alter(50)
					fired()
			# 往昔萦绕身旁
			if rank>=2:
				tier = 2
				clause = 170201
				if same and (tag=="mote"):
					if evidence: old_state = state_digest()
					flag("dust",2.)
					fired(true)
			# 明日渺远不及
			if rank>=3:
				tier = 3
				clause = 170300
				if same and (tag=="mote" and injured(u)):
					if evidence: old_state = state_digest()
					mark(u,"mote")
					fired()
		"hit":
			# 明日渺远不及
			if rank>=3:
				tier = 3
				clause = 170301
				if not same and (eat(a,"mote")):
					if evidence: old_state = state_digest()
					ph(f,25)
					fired()
		"hurt":
			# 魔王残响
			if rank>=4:
				tier = 4
				clause = 170400
				if not same and (f.get("sarkaz",f.get("kind","")=="caster") and delay(3.)):
					if evidence: old_state = state_digest()
					p.apply(a,"motes",3.)
					heal(a,15.)
					fired()


# 逻各斯
func _char_4133_logos(key: String) -> void:
	match key:
		"hit":
			# 殁亡
			if rank>=2:
				tier = 2
				clause = 171200
				if same and (has_target(f) and not condition(f,"elite") and f.hp<power()*.3 and delay(2.)):
					if evidence: old_state = state_digest()
					finish_last()
					fired()
			# 剜魂具辞
			if rank>=4:
				tier = 4
				clause = 171400
				if same and (arts):
					if evidence: old_state = state_digest()
					status(f,"flatRes",2.,10)
					mark(f,"seal",2.)
					fired()
			# 剜魂具辞
			if rank>=4:
				tier = 4
				clause = 171401
				if not same and (arts and eat(f,"seal")):
					if evidence: old_state = state_digest()
					ar(f,15)
					fired()
		"volley":
			# 提喻
			if rank>=3:
				tier = 3
				clause = 171300
				if same and (count_hits()>0 and cycle_target("lock",3)):
					if evidence: old_state = state_digest()
					after(.5,"pulse",f,25,"bind",.5,2)
					mark(f,"lock",1.1)
					fired()
		"tick":
			# 提喻
			if rank>=3:
				tier = 3
				clause = 171301
				if same and (has_target(prior("lock")) and not view(prior("lock"),skill)):
					if evidence: old_state = state_digest()
					eat(prior("lock"),"lock")
					fired(true)
		"timer":
			# 提喻
			if rank>=3:
				tier = 3
				clause = 171302
				if same and (tag=="bind" and marked(f,"lock") and view(f,skill)):
					if evidence: old_state = state_digest()
					ar(f,25)
					fired()


# 维什戴尔
func _char_1035_wisdel(key: String) -> void:
	match key:
		"volley":
			# 定点清算
			if rank>=2:
				tier = 2
				clause = 172200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					zone(f,1.,60.)
					inflict(around(f,1.),"stun",.4)
					fired()
		"round":
			# 饱和复仇
			if rank>=3:
				tier = 3
				clause = 172300
				if same and (x.left==0):
					if evidence: old_state = state_digest()
					send_ghosts()
					fired()
		"deploy":
			# 死魂灵的余息
			if rank>=4:
				tier = 4
				clause = 172400
				if same:
					if evidence: old_state = state_digest()
					new_pet(origin+face*.55*cell,100.,3)
					fired()
		"aura":
			# 死魂灵的余息
			if rank>=4:
				tier = 4
				clause = 172401
				if same and (not engaged() and around(m,.75,"ground").is_empty() and not nearest_pet(m,1.).is_empty()):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()


# 乌尔比安
func _char_4145_ulpia(key: String) -> void:
	match key:
		"kill":
			# 血脉的哺养
			if rank>=2:
				tier = 2
				clause = 173200
				if same:
					if evidence: old_state = state_digest()
					war["blood"]=mini(4,int(war.get("blood",0))+1)
					fired()
		"aura":
			# 血脉的哺养
			if rank>=2:
				tier = 2
				clause = 173201
				if same and (war.get("blood",0)>0):
					if evidence: old_state = state_digest()
					blood_stat([m])
					fired()
			# 深海协同
			if rank>=4:
				tier = 4
				clause = 173400
				if same and (war.get("blood",0)>0):
					if evidence: old_state = state_digest()
					blood_stat(party("other abyss"),.5)
					fired()
		"death":
			# 血脉的哺养
			if rank>=2:
				tier = 2
				clause = 173202
				if same:
					if evidence: old_state = state_digest()
					war["blood"]=0
					fired()
		"touch":
			# 牵锚
			if rank>=3:
				tier = 3
				clause = 173300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					anchor_reel()
					fired()
		"shot":
			# 深海协同
			if rank>=4:
				tier = 4
				clause = 173401
				if same and (not skill and war.get("blood",0)==4):
					if evidence: old_state = state_digest()
					set_x("extra",1)
					fired()


# 妮芙
func _char_4146_nymph(key: String) -> void:
	match key:
		"hit":
			# 笞心击
			if rank>=2:
				tier = 2
				clause = 174200
				if same and (not skill and x.basic and arts and not condition(f,"necro_burst") and round_once()):
					if evidence: old_state = state_digest()
					p.element(m,f,"necro",raw*.1)
					fired()
		"burst":
			# 怵然震爆
			if rank>=3:
				tier = 3
				clause = 174300
				if same and (tag=="necro" and once(f)):
					if evidence: old_state = state_digest()
					inflict(around(f,1.),"fear",.7)
					fired()
			# 窥心钥
			if rank>=4:
				tier = 4
				clause = 174400
				if (tag=="necro" and view(f,skill) and once(f)):
					if evidence: old_state = state_digest()
					inc("third",3)
					fired()
		"volley":
			# 窥心钥
			if rank>=4:
				tier = 4
				clause = 174401
				if same and (val("third")>=3):
					if evidence: old_state = state_digest()
					choose_third()
					fired()


# 娜仁图亚
func _char_4138_narant(key: String) -> void:
	match key:
		"hit":
			# 我见，我得
			if rank>=2:
				tier = 2
				clause = 175200
				if same and (x.basic and main_target() and round_once() and val("trade")<3 and f.attack>=1. and f.armor>=1.):
					if evidence: old_state = state_digest()
					steal_pair()
					fired()
		"aura":
			# 我见，我得
			if rank>=2:
				tier = 2
				clause = 175201
				if same and (val("trade")>0):
					if evidence: old_state = state_digest()
					aura(m,"inspire",val("trade"))
					aura(m,"defFlat",val("trade"))
					fired()
			# 婀娜虚影
			if rank>=4:
				tier = 4
				clause = 175400
				if same:
					if evidence: old_state = state_digest()
					square_blind()
					fired(true)
		"leave":
			# 我见，我得
			if rank>=2:
				tier = 2
				clause = 175202
				if same:
					if evidence: old_state = state_digest()
					restore_pair()
					fired()
		"volley":
			# 返刃穿线
			if rank>=3:
				tier = 3
				clause = 175300
				if same and (not skill and count_hits()>0):
					if evidence: old_state = state_digest()
					after(clampf(range_to(f)/6.,.18,.85),"pulse",{"at":at},nfoe(),"return")
					fired()
		"timer":
			# 返刃穿线
			if rank>=3:
				tier = 3
				clause = 175301
				if same and (tag=="return"):
					if evidence: old_state = state_digest()
					return_cut(at,int(raw))
					fired()
