extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		272: _char_378_asbest(key)
		273: _char_343_tknogi(key)
		274: _char_405_absin(key)
		275: _char_373_lionhd(key)
		276: _char_345_folnic(key)
		277: _char_294_ayer(key)
		278: _char_336_folivo(key)
		279: _char_344_beewax(key)
		280: _char_349_chiave(key)
		281: _char_218_cuttle(key)
		282: _char_411_tomimi(key)
		283: _char_415_flint(key)
		284: _char_388_mint(key)
		285: _char_365_aprl(key)
		286: _char_265_sophia(key)
		287: _char_346_aosta(key)


# 石棉
func _char_378_asbest(key: String) -> void:
	match key:
		"hurt":
			# 湿润皮肤
			if rank>=2:
				tier = 2
				clause = 272200
				if same and (arts and raw>0.):
					if evidence: old_state = state_digest()
					trickle()
					fired()
			# 固守模式
			if rank>=3:
				tier = 3
				clause = 272301
				if same and (arts and every(2)):
					if evidence: old_state = state_digest()
					flag("layer")
					fired()
			# 湿式回路
			if rank>=4:
				tier = 4
				clause = 272400
				if same and (skill and arts and single()):
					if evidence: old_state = state_digest()
					flag("after")
					fired()
		"incoming":
			# 固守模式
			if rank>=3:
				tier = 3
				clause = 272300
				if same and (arts and use("layer")):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
		"finish":
			# 湿式回路
			if rank>=4:
				tier = 4
				clause = 272401
				if same and (use("after")):
					if evidence: old_state = state_digest()
					refund(1.)
					fired()


# 月禾
func _char_343_tknogi(key: String) -> void:
	match key:
		"aura":
			# 祝
			if rank>=2:
				tier = 2
				clause = 273200
				if same:
					if evidence: old_state = state_digest()
					partner_cover()
					fired()
		"tick":
			# 迹无
			if rank>=3:
				tier = 3
				clause = 273300
				if same:
					if evidence: old_state = state_digest()
					escort_reveal()
					fired(true)
			# 庇护余温
			if rank>=4:
				tier = 4
				clause = 273401
				if same and (skill):
					if evidence: old_state = state_digest()
					sustain_ally()
					fired(true)
		"cast":
			# 庇护余温
			if rank>=4:
				tier = 4
				clause = 273400
				if same:
					if evidence: old_state = state_digest()
					sustain_ally()
					fired()


# 苦艾
func _char_405_absin(key: String) -> void:
	match key:
		"deal":
			# 执法者
			if rank>=2:
				tier = 2
				clause = 274200
				if same and (eat(f,"order")):
					if evidence: old_state = state_digest()
					alter(130.)
					set_x("used")
					fired()
		"hit":
			# 执法者
			if rank>=2:
				tier = 2
				clause = 274201
				if same and (hp(f)<.4 and not x.get("used",false)):
					if evidence: old_state = state_digest()
					mark(f,"order")
					fired()
		"aim":
			# 执法模式
			if rank>=3:
				tier = 3
				clause = 274300
				if same and (x.list.size()>=2):
					if evidence: old_state = state_digest()
					focus(aim_for("","low"))
					fired()
		"shot":
			# 执法模式
			if rank>=3:
				tier = 3
				clause = 274301
				if same and (cycle_target("hunt",2)):
					if evidence: old_state = state_digest()
					ar(f,40.)
					fired()
			# 追缉
			if rank>=4:
				tier = 4
				clause = 274400
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("retarget")
					fired()


# 莱恩哈特
func _char_373_lionhd(key: String) -> void:
	match key:
		"tick":
			# 破片杀伤
			if rank>=2:
				tier = 2
				clause = 275200
				if same and (not has("frag") and foes().size()>=3):
					if evidence: old_state = state_digest()
					flag("frag")
					fired()
		"blast":
			# 破片杀伤
			if rank>=2:
				tier = 2
				clause = 275201
				if same and (not skill and use("frag")):
					if evidence: old_state = state_digest()
					ar(through(f),40)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 275300
				if same and (count_hits()==1):
					if evidence: old_state = state_digest()
					inc("single",2)
					fired()
		"shot":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 275301
				if same and (not skill and val("single")>=2):
					if evidence: old_state = state_digest()
					put("single",0)
					set_x("radius",1.5)
					fired()
		"cast":
			# 破片导爆
			if rank>=4:
				tier = 4
				clause = 275400
				if same and (foes().size()>=3 and battle()):
					if evidence: old_state = state_digest()
					zone(foes()[2],.6,50.,"ar")
					fired()


# 亚叶
func _char_345_folnic(key: String) -> void:
	match key:
		"resource":
			# 药物阻断技巧
			if rank>=2:
				tier = 2
				clause = 276200
				if (tag=="terrain" and eat(a,"gear")):
					if evidence: old_state = state_digest()
					alter(50.)
					fired()
			# 药物阻断技巧
			if rank>=2:
				tier = 2
				clause = 276201
				if same and (tag=="terrain"):
					if evidence: old_state = state_digest()
					mark(m,"gear",2.)
					mark(ally("other","near",1.),"gear",2.)
					fired()
		"tick":
			# 最大剂量输注
			if rank>=3:
				tier = 3
				clause = 276300
				if same and (not skill):
					if evidence: old_state = state_digest()
					save_dose()
					fired(true)
		"shot":
			# 逆向给药
			if rank>=4:
				tier = 4
				clause = 276400
				if same and (skill and not per_cast.has("swapped")):
					if evidence: old_state = state_digest()
					healing_blast()
					fired()


# 断崖
func _char_294_ayer(key: String) -> void:
	match key:
		"volley":
			# 索敌援助
			if rank>=2:
				tier = 2
				clause = 277200
				if not same and (near(a,1.) and not a.get("field_active",false) and count_hits()>0 and delay(1.,a)):
					if evidence: old_state = state_digest()
					early(a,.15)
					fired()
		"touch":
			# 多导向散射弹丸
			if rank>=3:
				tier = 3
				clause = 277300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("triple")
					fired()
		"shot":
			# 多导向散射弹丸
			if rank>=3:
				tier = 3
				clause = 277301
				if same and (not skill and has("triple")):
					if evidence: old_state = state_digest()
					third_arts()
					fired()
		"hit":
			# 交叉导刃
			if rank>=4:
				tier = 4
				clause = 277400
				if same and (skill):
					if evidence: old_state = state_digest()
					close_three()
					fired()


# 稀音
func _char_336_folivo(key: String) -> void:
	match key:
		"deploy":
			# 摄影小队
			if rank>=2:
				tier = 2
				clause = 278200
				if same and (battle()):
					if evidence: old_state = state_digest()
					new_pet(p.landing(m),100.,2)
					fired()
		"tick":
			# 保护色隐蔽
			if rank>=3:
				tier = 3
				clause = 278300
				if same:
					if evidence: old_state = state_digest()
					camera()
					fired(true)
			# 随车取景
			if rank>=4:
				tier = 4
				clause = 278400
				if same:
					if evidence: old_state = state_digest()
					hitch()
					fired(true)
		"petHurt":
			# 保护色隐蔽
			if rank>=3:
				tier = 3
				clause = 278301
				if same:
					if evidence: old_state = state_digest()
					o["hidden_t"]=0.
					o["last_active"]=now
					fired()
		"pet":
			# 保护色隐蔽
			if rank>=3:
				tier = 3
				clause = 278302
				if same:
					if evidence: old_state = state_digest()
					o["hidden_t"]=0.
					o["last_active"]=now
					fired()
		"paddle":
			# 随车取景
			if rank>=4:
				tier = 4
				clause = 278401
				if teammate():
					if evidence: old_state = state_digest()
					unhitch()
					fired()


# 蜜蜡
func _char_344_beewax(key: String) -> void:
	match key:
		"tick":
			# 沙原的庇护
			if rank>=2:
				tier = 2
				clause = 279200
				if same and (not skill and now-last_strike>=1. and period(1.)):
					if evidence: old_state = state_digest()
					self_life(2)
					flag("rest")
					fired()
		"cast":
			# 沙暴扩散
			if rank>=3:
				tier = 3
				clause = 279300
				if same and (use("rest")):
					if evidence: old_state = state_digest()
					stretch_arc()
					fired()
		"broken":
			# 沙原回庇
			if rank>=4:
				tier = 4
				clause = 279400
				if same and (tag=="tower"):
					if evidence: old_state = state_digest()
					life(ally("heal","low",1.,o),4.)
					fired()


# 贾维
func _char_349_chiave(key: String) -> void:
	match key:
		"death":
			# 技工专长
			if rank>=2:
				tier = 2
				clause = 280200
				if not same and (robot(a) and battle(a)):
					if evidence: old_state = state_digest()
					haste_return(4.)
					fired()
		"deploy":
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 280300
				if same and (battle()):
					if evidence: old_state = state_digest()
					helper_charge()
					fired()
		"hit":
			# 机修接应
			if rank>=4:
				tier = 4
				clause = 280400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					mechanic_return()
					fired()


# 安哲拉
func _char_218_cuttle(key: String) -> void:
	match key:
		"hit":
			# 深海直觉
			if rank>=2:
				tier = 2
				clause = 281200
				if same and (delay(2.,f)):
					if evidence: old_state = state_digest()
					hunters_follow()
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 281300
				if not same and (matches(a,"abyss")):
					if evidence: old_state = state_digest()
					mark(f,"wound",2.)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 281301
				if same and (eat(f,"wound")):
					if evidence: old_state = state_digest()
					ph(f,50)
					fired()
			# 猎群接力
			if rank>=4:
				tier = 4
				clause = 281400
				if same and (x.before>=f.hp_max*.5 and hp(f)<.5):
					if evidence: old_state = state_digest()
					mark(f,"below",2.)
					fired()
		"aim":
			# 深海直觉
			if rank>=2:
				tier = 2
				clause = 281201
				if teammate() and (matches(a,"abyss") and marked(a,"follow") and has_target(choose_mark("hunter"))):
					if evidence: old_state = state_digest()
					aim_mark("hunter")
					eat(a,"follow")
					fired()
		"touch":
			# 猎群接力
			if rank>=4:
				tier = 4
				clause = 281401
				if not same and (eat(f,"below")):
					if evidence: old_state = state_digest()
					slow(f,30.,1.)
					fired()


# 特米米
func _char_411_tomimi(key: String) -> void:
	match key:
		"cast":
			# 荒野法术
			if rank>=2:
				tier = 2
				clause = 282200
				if same:
					if evidence: old_state = state_digest()
					unique(target("ground base"),"first")
					fired()
		"tick":
			# 荒野法术
			if rank>=2:
				tier = 2
				clause = 282201
				if same and (skill and has_target(prior("first")) and near(prior("first"),1.) and (pos(prior("first"))-origin).dot(face)>=0. and single()):
					if evidence: old_state = state_digest()
					ph(prior("first"),50.)
					fired()
		"hit":
			# 部族技艺
			if rank>=3:
				tier = 3
				clause = 282300
				if same and (skill and eat(f,"staff")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
			# 部族技艺
			if rank>=3:
				tier = 3
				clause = 282301
				if same and (skill and cycle_target("hit",2)):
					if evidence: old_state = state_digest()
					unique(f,"staff")
					fired()
			# 部族技艺
			if rank>=3:
				tier = 3
				clause = 282302
				if same and (skill and has_target(prior("staff")) and not marked(f,"staff")):
					if evidence: old_state = state_digest()
					eat(prior("staff"),"staff")
					fired()
		"aim":
			# 近身护援
			if rank>=4:
				tier = 4
				clause = 282400
				if same and (skill):
					if evidence: old_state = state_digest()
					timi_priority()
					fired()


# 燧石
func _char_415_flint(key: String) -> void:
	match key:
		"hit":
			# 身轻无痕
			if rank>=2:
				tier = 2
				clause = 283200
				if same and (grounded() and (not p.blocked(f) or f.get("contact_owner",-1)==serial and not f.get("met_before",false))):
					if evidence: old_state = state_digest()
					mark(f,"light",1.)
					fired()
		"touch":
			# 身轻无痕
			if rank>=2:
				tier = 2
				clause = 283201
				if teammate() and (eat(f,"light")):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
			# 不息
			if rank>=3:
				tier = 3
				clause = 283300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("push")
					fired()
			# 不息
			if rank>=3:
				tier = 3
				clause = 283302
				if same and (x.get("knock",false)):
					if evidence: old_state = state_digest()
					toward_gate(f,.5)
					halt(f,.4)
					fired()
		"deal":
			# 不息
			if rank>=3:
				tier = 3
				clause = 283301
				if same and (contact and use("push")):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("knock")
					fired()
			# 闪身
			if rank>=4:
				tier = 4
				clause = 283402
				if same and (contact and nfoe()!=val("except") and use("reload")):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("knock")
					fired()
		"status":
			# 闪身
			if rank>=4:
				tier = 4
				clause = 283400
				if same and (skill and condition(f,"halt")):
					if evidence: old_state = state_digest()
					mark(f,"contact")
					fired()
		"tick":
			# 闪身
			if rank>=4:
				tier = 4
				clause = 283401
				if same and (skill):
					if evidence: old_state = state_digest()
					store_launch()
					fired(true)


# 薄绿
func _char_388_mint(key: String) -> void:
	match key:
		"aura":
			# 地质学者
			if rank>=2:
				tier = 2
				clause = 284200
				if same and (not skill):
					if evidence: old_state = state_digest()
					share(party("other",1.),"guard",10.)
					fired()
		"cast":
			# 地质学者
			if rank>=2:
				tier = 2
				clause = 284201
				if same:
					if evidence: old_state = state_digest()
					boon("quiet",1.,1.)
					fired()
		"tick":
			# 风语
			if rank>=3:
				tier = 3
				clause = 284300
				if same and (skill):
					if evidence: old_state = state_digest()
					summon_wind()
					fired(true)
		"push":
			# 涡心
			if rank>=4:
				tier = 4
				clause = 284400
				if same and (skill and x.pull):
					if evidence: old_state = state_digest()
					inc("tugs"+key_of(f))
					fired()
		"finish":
			# 涡心
			if rank>=4:
				tier = 4
				clause = 284401
				if same:
					if evidence: old_state = state_digest()
					return_storm()
					fired()


# 四月
func _char_365_aprl(key: String) -> void:
	match key:
		"death":
			# 熟练猎手
			if rank>=2:
				tier = 2
				clause = 285200
				if same and (battle()):
					if evidence: old_state = state_digest()
					haste_return(4.)
					keep("faded",true)
					fired()
		"deploy":
			# 熟练猎手
			if rank>=2:
				tier = 2
				clause = 285201
				if same and (arrivals>1 and not no_target()):
					if evidence: old_state = state_digest()
					m.next_basic=now
					fired()
			# 换位潜伏
			if rank>=4:
				tier = 4
				clause = 285400
				if same and (high):
					if evidence: old_state = state_digest()
					m["post_relay"]=true
					fired()
		"tick":
			# 精准射击
			if rank>=3:
				tier = 3
				clause = 285300
				if same and (over(1.,no_target())):
					if evidence: old_state = state_digest()
					flag("sniper")
					fired()
		"deal":
			# 精准射击
			if rank>=3:
				tier = 3
				clause = 285301
				if same and (x.basic and use("sniper")):
					if evidence: old_state = state_digest()
					alter(150.)
					fired()
		"switch":
			# 换位潜伏
			if rank>=4:
				tier = 4
				clause = 285401
				if same and (tag=="march"):
					if evidence: old_state = state_digest()
					p.apply(m,"hidden",maxf(0.,m.active_until-now))
					fired()


# 鞭刃
func _char_265_sophia(key: String) -> void:
	match key:
		"tick":
			# 责骂
			if rank>=2:
				tier = 2
				clause = 286200
				if same:
					if evidence: old_state = state_digest()
					more_guards()
					fired(true)
			# 激励艺术
			if rank>=3:
				tier = 3
				clause = 286300
				if same:
					if evidence: old_state = state_digest()
					echo_guards()
					fired(true)
			# 接队整列
			if rank>=4:
				tier = 4
				clause = 286401
				if same and (has("assist")):
					if evidence: old_state = state_digest()
					coach_path()
					fired(true)
		"volley":
			# 接队整列
			if rank>=4:
				tier = 4
				clause = 286400
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					flag("assist",2.)
					fired()


# 奥斯塔
func _char_346_aosta(key: String) -> void:
	match key:
		"hit":
			# 尖钉
			if rank>=2:
				tier = 2
				clause = 287200
				if same and (not skill and not p.blocked(f)):
					if evidence: old_state = state_digest()
					p.poison(m,f,{"dot":15.,"time":3.},raw)
					fired()
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 287300
				if same and (x.basic and own_dot(f) and at_interval("dot",2) and round_once()):
					if evidence: old_state = state_digest()
					early(m,.3)
					ar(f,30. if skill else 15.)
					fired()
		"status":
			# 补钉
			if rank>=4:
				tier = 4
				clause = 287400
				if same and (skill and condition(f,"bind")):
					if evidence: old_state = state_digest()
					mark(f,"nailed",.6)
					fired()
		"touch":
			# 补钉
			if rank>=4:
				tier = 4
				clause = 287401
				if not same and (eat(f,"nailed") and own_dot(f)):
					if evidence: old_state = state_digest()
					venom_again()
					fired()
