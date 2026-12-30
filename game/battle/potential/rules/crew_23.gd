extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		368: _char_1036_fang2(key)
		369: _char_1037_amiya3(key)
		370: _char_4137_udflow(key)
		371: _char_4079_haini(key)
		372: _char_4147_mitm(key)
		373: _char_4151_tinman(key)
		374: _char_4139_papyrs(key)
		375: _char_4140_lasher(key)
		376: _char_4143_sensi(key)
		377: _char_4144_chilc(key)
		378: _char_4142_laios(key)
		379: _char_4162_cathy(key)
		380: _char_487_bobb(key)
		381: _char_4148_philae(key)
		382: _char_4155_talr(key)
		383: _char_4163_rosesa(key)


# 历阵锐枪芬
func _char_1036_fang2(key: String) -> void:
	match key:
		"deploy":
			# 轻装上阵
			if rank>=2:
				tier = 2
				clause = 368200
				if same and (battle()):
					if evidence: old_state = state_digest()
					dp()
					fired()
			# 轻装换防
			if rank>=4:
				tier = 4
				clause = 368400
				if not same and (skill and linked(a) and matches(a,"melee") and single()):
					if evidence: old_state = state_digest()
					mark(a,"front")
					fired()
		"leave":
			# 轻装上阵
			if rank>=2:
				tier = 2
				clause = 368201
				if same and (battle("relay")):
					if evidence: old_state = state_digest()
					store_relay()
					fired()
		"touch":
			# 贯敌刺枪
			if rank>=3:
				tier = 3
				clause = 368300
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("point")
					fired()
			# 轻装换防
			if rank>=4:
				tier = 4
				clause = 368401
				if not same and (eat(a,"front")):
					if evidence: old_state = state_digest()
					ph(f,37.5)
					after(.09,"ph",f,37.5)
					fired()
		"shot":
			# 贯敌刺枪
			if rank>=3:
				tier = 3
				clause = 368301
				if same and (contact and use("point")):
					if evidence: old_state = state_digest()
					set_x("twin")
					set_x("point")
					alter(75.)
					fired()
		"kill":
			# 贯敌刺枪
			if rank>=3:
				tier = 3
				clause = 368302
				if same and (x.shot.get("point",false) and round_once()):
					if evidence: old_state = state_digest()
					sp(ally("team other charge","sp"))
					fired()


# 阿米娅(医疗)
func _char_1037_amiya3(key: String) -> void:
	match key:
		"cast":
			# 诚挚期许
			if rank>=2:
				tier = 2
				clause = 369200
				if same:
					if evidence: old_state = state_digest()
					tag_each(party(),"care")
					fired()
		"hurt":
			# 诚挚期许
			if rank>=2:
				tier = 2
				clause = 369201
				if (hp(a)>0. and eat(a,"care")):
					if evidence: old_state = state_digest()
					after(1.,"life",a,3.)
					fired()
		"volley":
			# 哀恸共情
			if rank>=3:
				tier = 3
				clause = 369300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					heal_all(party("heal",1.),30.)
					fired()
		"supply":
			# 共情余响
			if rank>=4:
				tier = 4
				clause = 369400
				if same and (skill and x.has("list")):
					if evidence: old_state = state_digest()
					additional_care()
					fired()


# 深巡
func _char_4137_udflow(key: String) -> void:
	match key:
		"hit":
			# 细胞活性抑制剂
			if rank>=2:
				tier = 2
				clause = 370200
				if same and (x.basic):
					if evidence: old_state = state_digest()
					fin_spike()
					fired()
		"deal":
			# 侵袭破坏应对
			if rank>=3:
				tier = 3
				clause = 370300
				if same and (has("bladestrain"+key_of(f))):
					if evidence: old_state = state_digest()
					unique(f,"guard")
					fired()
		"incoming":
			# 侵袭破坏应对
			if rank>=3:
				tier = 3
				clause = 370301
				if same and (eat(f,"guard")):
					if evidence: old_state = state_digest()
					alter(50.)
					fired()
		"volley":
			# 鳍刺扩毒
			if rank>=4:
				tier = 4
				clause = 370400
				if same and (skill and count_hits()>=3):
					if evidence: old_state = state_digest()
					fast_fin()
					fired()


# 海霓
func _char_4079_haini(key: String) -> void:
	match key:
		"aura":
			# 测绘器材的奇用
			if rank>=2:
				tier = 2
				clause = 371200
				if same:
					if evidence: old_state = state_digest()
					color_wave()
					fired()
		"volley":
			# 迷惑性洋流图
			if rank>=3:
				tier = 3
				clause = 371300
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("sea")
					fired()
		"shot":
			# 迷惑性洋流图
			if rank>=3:
				tier = 3
				clause = 371301
				if same and (use("sea")):
					if evidence: old_state = state_digest()
					set_x("extra",2 if skill else 3)
					alter(80.)
					fired()
		"tick":
			# 沿岸标记
			if rank>=4:
				tier = 4
				clause = 371400
				if same:
					if evidence: old_state = state_digest()
					base_trail()
					fired(true)
		"deal":
			# 沿岸标记
			if rank>=4:
				tier = 4
				clause = 371401
				if not same and (contact and eat(f,"dye")):
					if evidence: old_state = state_digest()
					alter(100.+getv("coat:"+key_of(f),12.))
					fired()


# 渡桥
func _char_4147_mitm(key: String) -> void:
	match key:
		"petDie":
			# 废品战车
			if rank>=2:
				tier = 2
				clause = 372200
				if same and (not x.expired):
					if evidence: old_state = state_digest()
					fresh_tank()
					fired()
		"touch":
			# 遥控解体
			if rank>=3:
				tier = 3
				clause = 372300
				if (linked(a)):
					if evidence: old_state = state_digest()
					trigger_armour()
					fired()
		"switch":
			# 残骸定位
			if rank>=4:
				tier = 4
				clause = 372400
				if same and (tag=="rebuild"):
					if evidence: old_state = state_digest()
					rebuild_old()
					fired()


# 锡人
func _char_4151_tinman(key: String) -> void:
	match key:
		"deploy":
			# “在路上”
			if rank>=2:
				tier = 2
				clause = 373200
				if same and (battle()):
					if evidence: old_state = state_digest()
					join_others()
					fired()
		"volley":
			# “老科利”
			if rank>=3:
				tier = 3
				clause = 373300
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					slow_zone()
					fired()
		"tick":
			# “老科利”
			if rank>=3:
				tier = 3
				clause = 373301
				if same and (has("unit")):
					if evidence: old_state = state_digest()
					inflict(around(getv("panel"),1.,"ground"),"weaken",.12,15.)
					fired(true)
		"timer":
			# “老科利”
			if rank>=3:
				tier = 3
				clause = 373302
				if same and (tag=="tick"):
					if evidence: old_state = state_digest()
					stronger_unit()
					fired()
		"cast":
			# 炼金衔接
			if rank>=4:
				tier = 4
				clause = 373400
				if same and (has("unit") and near(getv("panel"),2.5,site())):
					if evidence: old_state = state_digest()
					flag("together",3.)
					fired()


# 莎草
func _char_4139_papyrs(key: String) -> void:
	match key:
		"heal":
			# 博览古卷
			if rank>=2:
				tier = 2
				clause = 374200
				if same and (raw>0.):
					if evidence: old_state = state_digest()
					strongest_shield()
					fired()
		"supply":
			# 巧思乍现
			if rank>=3:
				tier = 3
				clause = 374300
				if same and (x.has("list") and take("cream")):
					if evidence: old_state = state_digest()
					flag("double",.03)
					fired()
		"offer":
			# 巧思乍现
			if rank>=3:
				tier = 3
				clause = 374301
				if same and (has("double")):
					if evidence: old_state = state_digest()
					alter(140.)
					fired()
		"pulse":
			# 巧思乍现
			if rank>=3:
				tier = 3
				clause = 374302
				if same and (tag=="care" and not skill and every(3)):
					if evidence: old_state = state_digest()
					inc("cream",2)
					fired()
			# 末端屏障
			if rank>=4:
				tier = 4
				clause = 374400
				if same and (tag=="care" and count_hits()>0):
					if evidence: old_state = state_digest()
					keep_tail()
					fired()


# 衡沙
func _char_4140_lasher(key: String) -> void:
	match key:
		"deploy":
			# 工匠遗训
			if rank>=2:
				tier = 2
				clause = 375200
				if same:
					if evidence: old_state = state_digest()
					after(.08,"pulse",m,0.,"bird")
					fired()
		"timer":
			# 工匠遗训
			if rank>=2:
				tier = 2
				clause = 375201
				if same and (tag=="bird" and pets().size()<2):
					if evidence: old_state = state_digest()
					new_pet(p.landing(m,1.,1),100.,2)
					fired()
		"deal":
			# 工匠遗训
			if rank>=2:
				tier = 2
				clause = 375202
				if same and (f.get("mechanical",false)):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
		"pet":
			# 上紧发条
			if rank>=3:
				tier = 3
				clause = 375300
				if same:
					if evidence: old_state = state_digest()
					mark(f,"watch"+key_of(o),1.)
					clockwork()
					fired()
			# 勘验机械
			if rank>=4:
				tier = 4
				clause = 375400
				if same and (f.get("mechanical",false)):
					if evidence: old_state = state_digest()
					turn_bird()
					fired()
		"hit":
			# 上紧发条
			if rank>=3:
				tier = 3
				clause = 375301
				if same and (x.basic):
					if evidence: old_state = state_digest()
					mark(f,"master",1.)
					clockwork()
					fired()


# 森西
func _char_4143_sensi(key: String) -> void:
	match key:
		"hurt":
			# 十年魔物餐经验
			if rank>=2:
				tier = 2
				clause = 376200
				if same and (not arts):
					if evidence: old_state = state_digest()
					flag("pot")
					fired()
		"block":
			# 十年魔物餐经验
			if rank>=2:
				tier = 2
				clause = 376201
				if same and (not arts):
					if evidence: old_state = state_digest()
					flag("pot")
					fired()
		"heal":
			# 十年魔物餐经验
			if rank>=2:
				tier = 2
				clause = 376202
				if same and (not is_same(u,m) and raw>0. and use("pot")):
					if evidence: old_state = state_digest()
					heal(u,40.)
					fired()
		"touch":
			# 单人份料理
			if rank>=3:
				tier = 3
				clause = 376300
				if same and (every(3)):
					if evidence: old_state = state_digest()
					put("meal")
					fired()
		"tick":
			# 单人份料理
			if rank>=3:
				tier = 3
				clause = 376301
				if same and (not skill and val("meal")>0):
					if evidence: old_state = state_digest()
					prep_dinner()
					fired()
		"timer":
			# 单人份料理
			if rank>=3:
				tier = 3
				clause = 376302
				if same and (tag=="dinner"):
					if evidence: old_state = state_digest()
					heal(u,120.)
					dinner_bonus(u)
					fired()
		"finish":
			# 单人份
			if rank>=4:
				tier = 4
				clause = 376400
				if same and (party("other",1.5).size()==1):
					if evidence: old_state = state_digest()
					dinner_bonus(ally("other","near",1.5))
					fired()


# 齐尔查克
func _char_4144_chilc(key: String) -> void:
	match key:
		"resource":
			# 敏锐的五感
			if rank>=2:
				tier = 2
				clause = 377200
				if ((tag=="terrain" or tag=="ailment" and x.get("terrain",false)) and arrivals==1 and now<m.since+4. and near(a,1.)):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
			# 避险交接
			if rank>=4:
				tier = 4
				clause = 377401
				if not same and ((tag=="terrain" or tag=="ailment" and x.get("terrain",false)) and marked(a,"safe")):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
		"tick":
			# 开锁工具
			if rank>=3:
				tier = 3
				clause = 377300
				if same and (over(1.,held()) and battle()):
					if evidence: old_state = state_digest()
					unlock_cache()
					fired()
		"timer":
			# 开锁工具
			if rank>=3:
				tier = 3
				clause = 377301
				if same and (tag=="cache"):
					if evidence: old_state = state_digest()
					sp(ally("other team charge","sp"),b.rng.randi_range(1,3))
					fired()
		"dodge":
			# 避险交接
			if rank>=4:
				tier = 4
				clause = 377400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					mark(ally("other","near",1.),"safe",2.)
					fired()


# 莱欧斯
func _char_4142_laios(key: String) -> void:
	match key:
		"kill":
			# 迷宫魔物专家
			if rank>=2:
				tier = 2
				clause = 378200
				if same:
					if evidence: old_state = state_digest()
					war["read"+f.kind]=true
					fired()
			# 猎物笔记
			if rank>=4:
				tier = 4
				clause = 378400
				if same and (m.get("finishing",false)):
					if evidence: old_state = state_digest()
					field_notes()
					fired()
		"deal":
			# 迷宫魔物专家
			if rank>=2:
				tier = 2
				clause = 378201
				if same and (war.get("read"+f.kind,false)):
					if evidence: old_state = state_digest()
					set_x("pen",30.)
					fired()
			# 猎物笔记
			if rank>=4:
				tier = 4
				clause = 378401
				if not same and (contact and eat(a,"borrow")):
					if evidence: old_state = state_digest()
					read_note()
					fired()
		"tick":
			# 胆小剑助
			if rank>=3:
				tier = 3
				clause = 378300
				if same:
					if evidence: old_state = state_digest()
					retain_plate()
					fired(true)
		"touch":
			# 胆小剑助
			if rank>=3:
				tier = 3
				clause = 378301
				if same and (use("plate")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					keep("plate_at",now+2.)
					fired()


# 凯瑟琳
func _char_4162_cathy(key: String) -> void:
	match key:
		"tick":
			# 定向支援信号
			if rank>=2:
				tier = 2
				clause = 379200
				if same:
					if evidence: old_state = state_digest()
					refill_magnet()
					fired(true)
		"block":
			# 岁月锻打
			if rank>=3:
				tier = 3
				clause = 379300
				if not same and (is_same(a,magnet()) and x.get("complete",not x.broke) and once()):
					if evidence: old_state = state_digest()
					twin_gift()
					fired()
		"hit":
			# 岁月锻打
			if rank>=3:
				tier = 3
				clause = 379301
				if (x.basic and eat(a,"charge")):
					if evidence: old_state = state_digest()
					gift_charge()
					fired()
		"deploy":
			# 换线维修
			if rank>=4:
				tier = 4
				clause = 379400
				if same:
					if evidence: old_state = state_digest()
					flag("share_beacon")
					fired()


# 波卜
func _char_487_bobb(key: String) -> void:
	match key:
		"hit":
			# 焦点诱导
			if rank>=2:
				tier = 2
				clause = 380200
				if same and (once(f)):
					if evidence: old_state = state_digest()
					mark(f,"magnetic")
					after(1.,"pulse",f,15.,"burn",1.,3)
					fired()
			# 非和平劝说
			if rank>=3:
				tier = 3
				clause = 380303
				if same and (x.shot.get("extra_flame",false)):
					if evidence: old_state = state_digest()
					element(f,"burn",60.)
					fired()
		"timer":
			# 焦点诱导
			if rank>=2:
				tier = 2
				clause = 380201
				if same and (tag=="burn"):
					if evidence: old_state = state_digest()
					element(f,"burn",15.)
					fired()
		"volley":
			# 非和平劝说
			if rank>=3:
				tier = 3
				clause = 380300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("ember")
					fired()
		"aim":
			# 非和平劝说
			if rank>=3:
				tier = 3
				clause = 380301
				if same and (not skill and has("ember")):
					if evidence: old_state = state_digest()
					focus(aim_for("!burn_burst"))
					fired()
		"shot":
			# 非和平劝说
			if rank>=3:
				tier = 3
				clause = 380302
				if same and (not skill and use("ember")):
					if evidence: old_state = state_digest()
					set_x("extra_flame")
					alter(130.)
					fired()
		"tick":
			# 封锁出口
			if rank>=4:
				tier = 4
				clause = 380400
				if same and (skill):
					if evidence: old_state = state_digest()
					heat_trail()
					fired(true)


# 菲莱
func _char_4148_philae(key: String) -> void:
	match key:
		"resource":
			# 神河谕使
			if rank>=2:
				tier = 2
				clause = 381200
				if same and (tag=="ailment" and x.get("element",x.get("key","strain"))=="necro"):
					if evidence: old_state = state_digest()
					alter(90.)
					fired()
			# 神河谕使
			if rank>=2:
				tier = 2
				clause = 381201
				if same and (tag=="ailment" and x.get("element",x.get("key","strain"))=="necro" and delay(1.,f)):
					if evidence: old_state = state_digest()
					trickle()
					fired()
			# 灵河护佑
			if rank>=3:
				tier = 3
				clause = 381300
				if same and (tag=="ailment"):
					if evidence: old_state = state_digest()
					lose_elements()
					fired()
			# 护佑回路
			if rank>=4:
				tier = 4
				clause = 381400
				if same and (skill and tag=="ailment" and raw>0. and single()):
					if evidence: old_state = state_digest()
					set_curse(.05)
					fired()


# 裁度
func _char_4155_talr(key: String) -> void:
	match key:
		"hit":
			# 谨慎择客
			if rank>=2:
				tier = 2
				clause = 382200
				if same and (m.meet.get(nfoe(),0.)<=now):
					if evidence: old_state = state_digest()
					mark(f,"thread",2.)
					fired()
			# 量身
			if rank>=4:
				tier = 4
				clause = 382400
				if same and (skill):
					if evidence: old_state = state_digest()
					mark(f,"hem",3.2)
					fired()
		"touch":
			# 谨慎择客
			if rank>=2:
				tier = 2
				clause = 382201
				if not same and (eat(f,"thread")):
					if evidence: old_state = state_digest()
					ph(f,35.)
					fired()
			# 量衣尺
			if rank>=3:
				tier = 3
				clause = 382301
				if same:
					if evidence: old_state = state_digest()
					use("size")
					keep("ruler",now+2.)
					fired(true)
		"tick":
			# 量衣尺
			if rank>=3:
				tier = 3
				clause = 382300
				if same:
					if evidence: old_state = state_digest()
					use_ruler()
					fired(true)
		"finish":
			# 量身
			if rank>=4:
				tier = 4
				clause = 382401
				if same:
					if evidence: old_state = state_digest()
					bind_tail()
					fired()


# 瑰盐
func _char_4163_rosesa(key: String) -> void:
	match key:
		"aura":
			# 最好的草药医生
			if rank>=2:
				tier = 2
				clause = 383200
				if same:
					if evidence: old_state = state_digest()
					share(party("range"),"careIn",10.)
					fired()
		"offer":
			# 最好的草药医生
			if rank>=2:
				tier = 2
				clause = 383201
				if same:
					if evidence: old_state = state_digest()
					alter(95.)
					fired()
			# 上佳的应急药呀
			if rank>=3:
				tier = 3
				clause = 383300
				if same and (injured(u) and use("pill")):
					if evidence: old_state = state_digest()
					alter(150.)
					fired()
			# 草药回访
			if rank>=4:
				tier = 4
				clause = 383401
				if same and (has_target(ward("due"))):
					if evidence: old_state = state_digest()
					pay_share()
					fired()
		"heal":
			# 上佳的应急药呀
			if rank>=3:
				tier = 3
				clause = 383301
				if same and (raw>0. and every(3)):
					if evidence: old_state = state_digest()
					flag("pill")
					fired()
		"tick":
			# 草药回访
			if rank>=4:
				tier = 4
				clause = 383400
				if same:
					if evidence: old_state = state_digest()
					settle_later()
					fired(true)
		"timer":
			# 草药回访
			if rank>=4:
				tier = 4
				clause = 383402
				if same and (tag=="due" and eat(u,"due")):
					if evidence: old_state = state_digest()
					heal(u,50.)
					fired()
