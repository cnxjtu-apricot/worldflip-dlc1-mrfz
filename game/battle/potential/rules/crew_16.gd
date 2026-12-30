extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		256: _char_131_flameb(key)
		257: _char_279_excu(key)
		258: _char_275_breeze(key)
		259: _char_325_bison(key)
		260: _char_243_waaifu(key)
		261: _char_261_sddrag(key)
		262: _char_356_broca(key)
		263: _char_367_swllow(key)
		264: _char_383_snsant(key)
		265: _char_226_hmau(key)
		266: _char_306_leizi(key)
		267: _char_252_bibeak(key)
		268: _char_379_sesa(key)
		269: _char_333_sidero(key)
		270: _char_254_vodfox(key)
		271: _char_401_elysm(key)


# 炎客
func _char_131_flameb(key: String) -> void:
	match key:
		"kill":
			# 血戮
			if rank>=2:
				tier = 2
				clause = 256200
				if same:
					if evidence: old_state = state_digest()
					war["life"]=mini(8,war.get("life",0)+1)
					fired()
		"aura":
			# 血戮
			if rank>=2:
				tier = 2
				clause = 256201
				if same and (war.get("life",0)>0):
					if evidence: old_state = state_digest()
					aura(m,"hp",war.life*2.)
					fired()
		"deal":
			# 歃血
			if rank>=3:
				tier = 3
				clause = 256300
				if same and (contact and every(3)):
					if evidence: old_state = state_digest()
					set_x("feed")
					alter(190.)
					fired()
		"touch":
			# 歃血
			if rank>=3:
				tier = 3
				clause = 256301
				if same and (x.get("feed",false)):
					if evidence: old_state = state_digest()
					hunger_cut()
					fired()
			# 血契
			if rank>=4:
				tier = 4
				clause = 256400
				if same and (skill and killed and x.get("feed",false) and float(getv("excess"))>0.):
					if evidence: old_state = state_digest()
					shield(m,minf(getv("excess"),m.hp_max*.05))
					fired()


# 送葬人
func _char_279_excu(key: String) -> void:
	match key:
		"deal":
			# 终结改装
			if rank>=2:
				tier = 2
				clause = 257200
				if same and (not skill and physical() and x.basic):
					if evidence: old_state = state_digest()
					set_x("flat_pen",4.)
					fired()
		"shot":
			# 铳口收束
			if rank>=3:
				tier = 3
				clause = 257300
				if same and (use("wide")):
					if evidence: old_state = state_digest()
					set_x("close_range")
					fired()
		"volley":
			# 铳口收束
			if rank>=3:
				tier = 3
				clause = 257301
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("wide")
					fired()
		"kill":
			# 双重收束
			if rank>=4:
				tier = 4
				clause = 257400
				if same and (skill and front_line(f,1.) and x.get("shot",{}).get("pulse_no",0)==0 and round_once()):
					if evidence: old_state = state_digest()
					second_bullet()
					fired()


# 微风
func _char_275_breeze(key: String) -> void:
	match key:
		"aura":
			# 医疗班保护
			if rank>=2:
				tier = 2
				clause = 258200
				if same and (skill):
					if evidence: old_state = state_digest()
					share(supports(),"resilience",1.)
					fired()
		"offer":
			# 集束疗法
			if rank>=3:
				tier = 3
				clause = 258300
				if same and (not skill and party("range heal").size()==1 and val("cool")<=0):
					if evidence: old_state = state_digest()
					set_x("val",power()*1.6)
					put("cool",3)
					fired()
		"pulse":
			# 集束疗法
			if rank>=3:
				tier = 3
				clause = 258301
				if same and (tag=="care" and val("cool")>0):
					if evidence: old_state = state_digest()
					take("cool")
					fired()
			# 交叉救护
			if rank>=4:
				tier = 4
				clause = 258400
				if same and (tag=="splash"):
					if evidence: old_state = state_digest()
					splash_care()
					fired()


# 拜松
func _char_325_bison(key: String) -> void:
	match key:
		"aura":
			# 交叉掩护
			if rank>=2:
				tier = 2
				clause = 259200
				if same:
					if evidence: old_state = state_digest()
					aura(back_ally(),"defFlat",2.)
					fired()
		"paddle":
			# 防御力强化·γ型
			if rank>=3:
				tier = 3
				clause = 259300
				if same:
					if evidence: old_state = state_digest()
					flag("resist")
					fired()
		"incoming":
			# 防御力强化·γ型
			if rank>=3:
				tier = 3
				clause = 259301
				if same and (not arts and not f.is_empty() and use("resist")):
					if evidence: old_state = state_digest()
					lower(m.def*.6)
					fired()
			# 随队屏障
			if rank>=4:
				tier = 4
				clause = 259400
				if not same and (skill and not f.is_empty() and not x.get("splash",false) and is_same(a,back_ally()) and single()):
					if evidence: old_state = state_digest()
					take_on(m)
					fired()


# 槐琥
func _char_243_waaifu(key: String) -> void:
	match key:
		"deal":
			# 红眉咏春
			if rank>=2:
				tier = 2
				clause = 260200
				if same and (not skill and contact and roll(20.)):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("force")
					fired()
			# 截技
			if rank>=4:
				tier = 4
				clause = 260400
				if same and (skill and not f.get("locked",{}).is_empty() and not p.boss(f)):
					if evidence: old_state = state_digest()
					flag("deny")
					fired()
		"touch":
			# 红眉咏春
			if rank>=2:
				tier = 2
				clause = 260201
				if same and (x.get("force",false)):
					if evidence: old_state = state_digest()
					toward_gate(f,.3)
					fired()
			# 寸劲
			if rank>=3:
				tier = 3
				clause = 260300
				if same and (not skill and once()):
					if evidence: old_state = state_digest()
					status(f,"weaken",2.,30.)
					fired()
		"death":
			# 截技
			if rank>=4:
				tier = 4
				clause = 260401
				if same and (use("deny")):
					if evidence: old_state = state_digest()
					haste_return(2.)
					fired()
		"leave":
			# 截技
			if rank>=4:
				tier = 4
				clause = 260402
				if same and (x.manual and use("deny")):
					if evidence: old_state = state_digest()
					m["fast_rejoin"]=2.
					fired()


# 苇草
func _char_261_sddrag(key: String) -> void:
	match key:
		"incoming":
			# 枯法之血
			if rank>=2:
				tier = 2
				clause = 261200
				if same and (arts and has_target(f) and eat(f,"blood")):
					if evidence: old_state = state_digest()
					alter(50.)
					fired()
			# 枯法之血
			if rank>=2:
				tier = 2
				clause = 261201
				if same and (arts and has_target(f) and not has_target(prior("blood")) and once(f)):
					if evidence: old_state = state_digest()
					unique(f,"blood")
					fired()
		"touch":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 261300
				if same and (cycle_target("spark",3)):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()
			# 余烬引路
			if rank>=4:
				tier = 4
				clause = 261401
				if not same and (has("voucher")):
					if evidence: old_state = state_digest()
					blast_voucher()
					fired()
		"kill":
			# 余烬引路
			if rank>=4:
				tier = 4
				clause = 261400
				if same and (skill):
					if evidence: old_state = state_digest()
					flag("voucher")
					keep("location",at)
					fired()


# 布洛卡
func _char_356_broca(key: String) -> void:
	match key:
		"touch":
			# 钻头强化
			if rank>=2:
				tier = 2
				clause = 262200
				if same and (use("follow")):
					if evidence: old_state = state_digest()
					ph(f,100.)
					ph(through(f,.8),100.)
					fired()
			# 通电
			if rank>=3:
				tier = 3
				clause = 262300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("charged")
					fired()
		"volley":
			# 钻头强化
			if rank>=2:
				tier = 2
				clause = 262201
				if same and (count_hits()>=2 and blocked_count()>=2):
					if evidence: old_state = state_digest()
					flag("follow",1.)
					fired()
			# 双钻回路
			if rank>=4:
				tier = 4
				clause = 262400
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					two_halt()
					fired()
		"deal":
			# 通电
			if rank>=3:
				tier = 3
				clause = 262301
				if same and (not skill and contact and main_target() and has("charged")):
					if evidence: old_state = state_digest()
					discharge_vessel()
					fired()


# 灰喉
func _char_367_swllow(key: String) -> void:
	match key:
		"shot":
			# 顺风
			if rank>=2:
				tier = 2
				clause = 263200
				if same and (not skill and use("early")):
					if evidence: old_state = state_digest()
					set_x("fast")
					fired()
			# 飞羽
			if rank>=3:
				tier = 3
				clause = 263301
				if same and (not skill and take("feathers")):
					if evidence: old_state = state_digest()
					set_x("twin")
					alter(65.)
					fired()
			# 顺风换靶
			if rank>=4:
				tier = 4
				clause = 263400
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("retarget")
					fired()
		"deal":
			# 顺风
			if rank>=2:
				tier = 2
				clause = 263201
				if same and (not skill and x.basic and roll(15.)):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("crit")
					fired()
		"hit":
			# 顺风
			if rank>=2:
				tier = 2
				clause = 263202
				if same and (x.get("crit",false) and not x.shot.get("fast",false)):
					if evidence: old_state = state_digest()
					flag("early")
					fast_wait()
					fired()
		"tick":
			# 飞羽
			if rank>=3:
				tier = 3
				clause = 263300
				if same:
					if evidence: old_state = state_digest()
					travel_counter(420.,"feathers")
					fired(true)


# 雪雉
func _char_383_snsant(key: String) -> void:
	match key:
		"hit":
			# 捕虫专家
			if rank>=2:
				tier = 2
				clause = 264200
				if same and (infected(f)):
					if evidence: old_state = state_digest()
					push(f,-.5)
					status(f,"silence",2.)
					fired()
			# 倒刺钩爪
			if rank>=3:
				tier = 3
				clause = 264300
				if same and (use("barb")):
					if evidence: old_state = state_digest()
					toward_gate(f,.8)
					halt(f,.5)
					fired()
		"volley":
			# 倒刺钩爪
			if rank>=3:
				tier = 3
				clause = 264301
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("barb")
					fired()
		"blast":
			# 封网
			if rank>=4:
				tier = 4
				clause = 264400
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					barb()
					fired()


# 吽
func _char_226_hmau(key: String) -> void:
	match key:
		"tick":
			# 门神
			if rank>=2:
				tier = 2
				clause = 265200
				if same and (has_target(ally("post back","near",1.))):
					if evidence: old_state = state_digest()
					mark(ally("post back","near",1.),"door")
					fired(true)
		"heal":
			# 门神
			if rank>=2:
				tier = 2
				clause = 265201
				if same and (raw>0. and eat(u,"door")):
					if evidence: old_state = state_digest()
					heal(u,40.)
					fired()
			# 后卫照应
			if rank>=4:
				tier = 4
				clause = 265400
				if same and (skill and matches(u,"post back") and near(u,1.)):
					if evidence: old_state = state_digest()
					flag("prefer",1.)
					fired()
		"hurt":
			# 反制治疗
			if rank>=3:
				tier = 3
				clause = 265300
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("counter")
					fired()
		"touch":
			# 反制治疗
			if rank>=3:
				tier = 3
				clause = 265301
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("counter")
					fired()
		"shot":
			# 反制治疗
			if rank>=3:
				tier = 3
				clause = 265302
				if same and (has("counter")):
					if evidence: old_state = state_digest()
					gate_heal()
					fired()
		"supply":
			# 后卫照应
			if rank>=4:
				tier = 4
				clause = 265401
				if same and (x.has("list") and has_target(ally("back post heal","low",1.))):
					if evidence: old_state = state_digest()
					prefer_gate()
					fired()


# 惊蛰
func _char_306_leizi(key: String) -> void:
	match key:
		"hit":
			# 通流无阻
			if rank>=2:
				tier = 2
				clause = 266200
				if same and (not p.blocked(f)):
					if evidence: old_state = state_digest()
					mark(f,"conduct",1.)
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 266302
				if same and (use("strong")):
					if evidence: old_state = state_digest()
					ar(f,80.)
					fired()
		"touch":
			# 通流无阻
			if rank>=2:
				tier = 2
				clause = 266201
				if not same and (eat(f,"conduct")):
					if evidence: old_state = state_digest()
					ar(f,40.)
					fired()
		"volley":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 266300
				if same and (count_hits()<3):
					if evidence: old_state = state_digest()
					put("high",0)
					fired(true)
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 266301
				if same and (count_hits()>=3 and inc("high")>=2):
					if evidence: old_state = state_digest()
					flag("strong")
					put("high",0)
					fired()
		"shot":
			# 电流绕行
			if rank>=4:
				tier = 4
				clause = 266400
				if same and (skill and not p.blocked(f)):
					if evidence: old_state = state_digest()
					set_x("jump",.5)
					fired()


# 柏喙
func _char_252_bibeak(key: String) -> void:
	match key:
		"kill":
			# 摄魂
			if rank>=2:
				tier = 2
				clause = 267200
				if same:
					if evidence: old_state = state_digest()
					inc("fencing",3)
					fired()
			# 连羽
			if rank>=4:
				tier = 4
				clause = 267400
				if same and (skill):
					if evidence: old_state = state_digest()
					flag("needle")
					fired()
		"aura":
			# 摄魂
			if rank>=2:
				tier = 2
				clause = 267201
				if same and (val("fencing")>0):
					if evidence: old_state = state_digest()
					aura(m,"haste",4.*val("fencing"))
					fired()
		"touch":
			# 飞针剑羽
			if rank>=3:
				tier = 3
				clause = 267300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("blade")
					fired()
			# 连羽
			if rank>=4:
				tier = 4
				clause = 267401
				if same and (not skill and use("needle")):
					if evidence: old_state = state_digest()
					fallen_needle()
					fired()
		"body":
			# 飞针剑羽
			if rank>=3:
				tier = 3
				clause = 267301
				if same and (use("blade")):
					if evidence: old_state = state_digest()
					ar(ahead(2.,1.,f),100.)
					fired()


# 慑砂
func _char_379_sesa(key: String) -> void:
	match key:
		"touch":
			# 弱点拆解
			if rank>=2:
				tier = 2
				clause = 268200
				if not same and (grounded()):
					if evidence: old_state = state_digest()
					mark(f,"weak",1.)
					fired()
		"deal":
			# 弱点拆解
			if rank>=2:
				tier = 2
				clause = 268201
				if not same and (physical() and eat(f,"weak")):
					if evidence: old_state = state_digest()
					alter(115.)
					mark(f,"found",.03)
					fired()
		"blast":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 268300
				if same and (use("mortar")):
					if evidence: old_state = state_digest()
					after(.4,"pulse",f,50.,"mortar")
					fired()
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 268302
				if same and (count_hits()>=2):
					if evidence: old_state = state_digest()
					mine_order()
					fired()
		"timer":
			# 攻击力强化·γ型
			if rank>=3:
				tier = 3
				clause = 268301
				if same and (tag=="mortar"):
					if evidence: old_state = state_digest()
					zone(site_point(),.8,50.,"ph","ground")
					fired()
		"shot":
			# 拆线
			if rank>=4:
				tier = 4
				clause = 268400
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("proximity")
					fired()


# 铸铁
func _char_333_sidero(key: String) -> void:
	match key:
		"kill":
			# 佣兵之韧
			if rank>=2:
				tier = 2
				clause = 269200
				if same:
					if evidence: old_state = state_digest()
					inc("count",3)
					fired()
			# 生命回复·γ型
			if rank>=3:
				tier = 3
				clause = 269301
				if same and (every(2)):
					if evidence: old_state = state_digest()
					flag("ready")
					fired()
			# 破浪脱困
			if rank>=4:
				tier = 4
				clause = 269400
				if same and (skill and (condition(m,"cold") or condition(m,"snare")) and single()):
					if evidence: old_state = state_digest()
					cleanse(m,"cold snare")
					fired()
		"aura":
			# 佣兵之韧
			if rank>=2:
				tier = 2
				clause = 269201
				if same and (val("count")>=3):
					if evidence: old_state = state_digest()
					aura(m,"resilience",1.)
					fired()
		"deploy":
			# 生命回复·γ型
			if rank>=3:
				tier = 3
				clause = 269300
				if same:
					if evidence: old_state = state_digest()
					flag("ready")
					fired(true)
		"hurt":
			# 生命回复·γ型
			if rank>=3:
				tier = 3
				clause = 269302
				if same and (hp()>.0 and hp()<.5 and use("ready")):
					if evidence: old_state = state_digest()
					self_life(20)
					fired()


# 巫恋
func _char_254_vodfox(key: String) -> void:
	match key:
		"deal":
			# 溃败暗示
			if rank>=2:
				tier = 2
				clause = 270200
				if (hp(f)<.4 and view(f)):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
			# 残血诅咒
			if rank>=4:
				tier = 4
				clause = 270400
				if (skill and hp(f)<.4 and not view(f) and near(f,1.5,site())):
					if evidence: old_state = state_digest()
					alter(115.)
					fired()
		"tick":
			# 病入膏肓
			if rank>=3:
				tier = 3
				clause = 270300
				if same:
					if evidence: old_state = state_digest()
					cat_view()
					fired(true)
		"hit":
			# 病入膏肓
			if rank>=3:
				tier = 3
				clause = 270301
				if (eat(f,"cat")):
					if evidence: old_state = state_digest()
					ar(f,20.)
					fired()


# 极境
func _char_401_elysm(key: String) -> void:
	match key:
		"cast":
			# 狙击支援
			if rank>=2:
				tier = 2
				clause = 271200
				if same:
					if evidence: old_state = state_digest()
					signal_marksmen()
					fired()
		"tick":
			# 支援号令·γ型
			if rank>=3:
				tier = 3
				clause = 271300
				if same and (war.get("broadcast",0)<2 and over(1.,held())):
					if evidence: old_state = state_digest()
					drone_signal()
					fired()
		"status":
			# 射击指引
			if rank>=4:
				tier = 4
				clause = 271400
				if same and (condition(f,"reveal")):
					if evidence: old_state = state_digest()
					mark(f,"signal",5.)
					fired()
		"aim":
			# 射击指引
			if rank>=4:
				tier = 4
				clause = 271401
				if teammate() and (role(a,"狙击")):
					if evidence: old_state = state_digest()
					focus(aim_for("@signal","exit"),2.)
					fired()
