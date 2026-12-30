extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		352: _char_4105_almond(key)
		353: _char_4110_delphn(key)
		354: _char_494_vendla(key)
		355: _char_499_kaitou(key)
		356: _char_4109_baslin(key)
		357: _char_4114_harold(key)
		358: _char_194_leto(key)
		359: _char_4081_warmy(key)
		360: _char_4119_wanqin(key)
		361: _char_4122_grabds(key)
		362: _char_4023_rfalcn(key)
		363: _char_4126_fuze(key)
		364: _char_4124_iana(key)
		365: _char_4125_rdoc(key)
		366: _char_4131_odda(key)
		367: _char_446_aroma(key)


# 杏仁
func _char_4105_almond(key: String) -> void:
	match key:
		"finish":
			# 工程背包
			if rank>=2:
				tier = 2
				clause = 352200
				if same and (not x.early and battle("finish")):
					if evidence: old_state = state_digest()
					refund(2.)
					fired()
			# 背包回收
			if rank>=4:
				tier = 4
				clause = 352402
				if same:
					if evidence: old_state = state_digest()
					local.erase("hook")
					fired(true)
		"tick":
			# 磁力抓取
			if rank>=3:
				tier = 3
				clause = 352300
				if same:
					if evidence: old_state = state_digest()
					travel_counter(420.,"claw")
					fired(true)
			# 背包回收
			if rank>=4:
				tier = 4
				clause = 352401
				if same and (skill):
					if evidence: old_state = state_digest()
					close_grapple()
					fired(true)
		"shot":
			# 磁力抓取
			if rank>=3:
				tier = 3
				clause = 352301
				if same and (grounded() and not p.boss(f) and p.weight(f)<=3 and take("claw")):
					if evidence: old_state = state_digest()
					push(f,-.7)
					ph(f,120.)
					fired()
			# 背包回收
			if rank>=4:
				tier = 4
				clause = 352400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					put("hook",nfoe())
					fired()


# 戴菲恩
func _char_4110_delphn(key: String) -> void:
	match key:
		"deal":
			# 濯洗剑锋
			if rank>=2:
				tier = 2
				clause = 353200
				if same and (x.basic and arts and x.shot.id!=getv("note:"+key_of(f),-1) and eat(f,"note")):
					if evidence: old_state = state_digest()
					bonus(power()*.4)
					fired()
		"hit":
			# 濯洗剑锋
			if rank>=2:
				tier = 2
				clause = 353201
				if same and (x.basic and before(f)>.8 and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"note",3.5)
					keep("note:"+key_of(f),x.shot.id)
					fired()
		"pulse":
			# “贯注”
			if rank>=3:
				tier = 3
				clause = 353300
				if same and (tag=="bank" and x.index==0 and m.bank>=2):
					if evidence: old_state = state_digest()
					alter(55.)
					after(.1,"ar",f,55.)
					fired()
		"tick":
			# 剑锋留痕
			if rank>=4:
				tier = 4
				clause = 353400
				if same and (skill):
					if evidence: old_state = state_digest()
					chase_half()
					fired()


# 刺玫
func _char_494_vendla(key: String) -> void:
	match key:
		"aura":
			# 土壤基肥改良
			if rank>=2:
				tier = 2
				clause = 354200
				if same:
					if evidence: old_state = state_digest()
					aura(briar_best(),"careIn",15.)
					fired()
		"heal":
			# 战术咏唱·γ型
			if rank>=3:
				tier = 3
				clause = 354300
				if same and (raw>0. and last_patient>=0 and u._serial!=last_patient):
					if evidence: old_state = state_digest()
					early(m,.4)
					flag("eased")
					fired()
		"shot":
			# 战术咏唱·γ型
			if rank>=3:
				tier = 3
				clause = 354301
				if same and (use("eased")):
					if evidence: old_state = state_digest()
					keep("fired",now)
					fired(true)
		"tick":
			# 定向庇荫
			if rank>=4:
				tier = 4
				clause = 354400
				if same and (skill):
					if evidence: old_state = state_digest()
					after_briar()
					fired(true)
		"hurt":
			# 定向庇荫
			if rank>=4:
				tier = 4
				clause = 354401
				if not same and (skill and marked(f,"thorn_"+key_of(a)) and eat(a,"last_briar")):
					if evidence: old_state = state_digest()
					restore(a,ar(f,30.)*.5)
					fired()


# 折光
func _char_499_kaitou(key: String) -> void:
	match key:
		"tick":
			# 预先告知
			if rank>=2:
				tier = 2
				clause = 355200
				if same:
					if evidence: old_state = state_digest()
					handle_burst("necro")
					fired(true)
		"hit":
			# 预先告知
			if rank>=2:
				tier = 2
				clause = 355201
				if same and (arts and eat(f,"aimed")):
					if evidence: old_state = state_digest()
					element_shot(f,50.)
					fired()
			# 镭射穿凿
			if rank>=3:
				tier = 3
				clause = 355300
				if same and (arts and use("laser")):
					if evidence: old_state = state_digest()
					laser()
					fired()
			# 镭射穿凿
			if rank>=3:
				tier = 3
				clause = 355301
				if same and (arts and every(3)):
					if evidence: old_state = state_digest()
					flag("laser")
					fired()
		"volley":
			# 折射点
			if rank>=4:
				tier = 4
				clause = 355400
				if same and (skill):
					if evidence: old_state = state_digest()
					reserve_target()
					fired()
		"aim":
			# 折射点
			if rank>=4:
				tier = 4
				clause = 355401
				if same and (skill):
					if evidence: old_state = state_digest()
					aim_mark("beam",true)
					fired()


# 深律
func _char_4109_baslin(key: String) -> void:
	match key:
		"incoming":
			# 威权教诲
			if rank>=2:
				tier = 2
				clause = 356200
				if (arts and near(a,1.) and not party("other",1.).is_empty() and delay(3.,a)):
					if evidence: old_state = state_digest()
					alter(80.)
					fired()
		"tick":
			# 急救
			if rank>=3:
				tier = 3
				clause = 356300
				if same:
					if evidence: old_state = state_digest()
					sea_first_aid()
					fired()
			# 护送
			if rank>=4:
				tier = 4
				clause = 356400
				if same and (skill):
					if evidence: old_state = state_digest()
					move_foam()
					fired()


# 哈洛德
func _char_4114_harold(key: String) -> void:
	match key:
		"resource":
			# 我即军营
			if rank>=2:
				tier = 2
				clause = 357200
				if (tag=="ailment" and current_strain(a)>a.hp_max*.5 and view(a,skill) and delay(3.,a)):
					if evidence: old_state = state_digest()
					alter(70.)
					fired()
			# 治疗强化·γ型
			if rank>=3:
				tier = 3
				clause = 357300
				if same and (tag=="cleanse"):
					if evidence: old_state = state_digest()
					consecutive_cleansing()
					fired()
			# 复诊标记
			if rank>=4:
				tier = 4
				clause = 357400
				if same and (tag=="cleanse" and x.before>u.hp_max*.5 and current_strain(u)<=u.hp_max*.5):
					if evidence: old_state = state_digest()
					buff(u,"element",30.,1.)
					fired()


# 烈夏
func _char_194_leto(key: String) -> void:
	match key:
		"cast":
			# 快点快点！
			if rank>=2:
				tier = 2
				clause = 358200
				if same:
					if evidence: old_state = state_digest()
					call_students()
					fired()
			# 响应
			if rank>=4:
				tier = 4
				clause = 358400
				if not same and (skill and matches(a,"school") and single()):
					if evidence: old_state = state_digest()
					flag("answered")
					fired()
		"shot":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 358300
				if same and (contact and use("rally")):
					if evidence: old_state = state_digest()
					ph(f,30.)
					after(.1,"ph",f,30.)
					fired()
		"touch":
			# 迅捷打击·γ型
			if rank>=3:
				tier = 3
				clause = 358301
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("rally")
					fired()
		"finish":
			# 响应
			if rank>=4:
				tier = 4
				clause = 358401
				if same and (use("answered")):
					if evidence: old_state = state_digest()
					refund()
					fired()


# 温米
func _char_4081_warmy(key: String) -> void:
	match key:
		"tick":
			# 难免会溢锅
			if rank>=2:
				tier = 2
				clause = 359200
				if same:
					if evidence: old_state = state_digest()
					handle_burst("burn",true)
					fired()
		"hit":
			# 炎炎火焰
			if rank>=3:
				tier = 3
				clause = 359300
				if same and (arts and x.basic and main_target() and use("heat") and eat(f,"heating")):
					if evidence: old_state = state_digest()
					element(f,"burn",30.)
					fired()
			# 余热
			if rank>=4:
				tier = 4
				clause = 359400
				if same and (full_cast() and eat(f,"fresh")):
					if evidence: old_state = state_digest()
					element(close_to(f),"burn",15.)
					fired()
		"volley":
			# 炎炎火焰
			if rank>=3:
				tier = 3
				clause = 359301
				if same and (count_hits()>0 and cycle_target("ready",2)):
					if evidence: old_state = state_digest()
					early(m,.25)
					flag("heat")
					unique(f,"heating")
					fired()


# 万顷
func _char_4119_wanqin(key: String) -> void:
	match key:
		"aura":
			# 看天时
			if rank>=2:
				tier = 2
				clause = 360200
				if same:
					if evidence: old_state = state_digest()
					direction_hp()
					fired()
			# 顺风旗
			if rank>=4:
				tier = 4
				clause = 360400
				if same:
					if evidence: old_state = state_digest()
					wind_leave()
					fired()
		"tick":
			# 支援号令·γ型
			if rank>=3:
				tier = 3
				clause = 360300
				if same:
					if evidence: old_state = state_digest()
					flag_help()
					fired()


# 小满
func _char_4122_grabds(key: String) -> void:
	match key:
		"status":
			# 好好听话
			if rank>=2:
				tier = 2
				clause = 361200
				if same and (f.get("animal",false) and condition(f,"halt")):
					if evidence: old_state = state_digest()
					longer(f,"halt",.4)
					fired()
			# 唤醒曲
			if rank>=4:
				tier = 4
				clause = 361402
				if (not condition(f,"sleep") and condition(f,"halt") and eat(f,"awake")):
					if evidence: old_state = state_digest()
					longer(f,"halt",.5)
					fired()
		"shot":
			# 竹笛飞声
			if rank>=3:
				tier = 3
				clause = 361300
				if same and (not skill and use("flute")):
					if evidence: old_state = state_digest()
					set_x("extra",1)
					fired()
		"volley":
			# 竹笛飞声
			if rank>=3:
				tier = 3
				clause = 361301
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("flute")
					fired()
		"cast":
			# 唤醒曲
			if rank>=4:
				tier = 4
				clause = 361400
				if same:
					if evidence: old_state = state_digest()
					tag_each(foes("range"),"drowsy",1.7)
					fired()
		"tick":
			# 唤醒曲
			if rank>=4:
				tier = 4
				clause = 361401
				if same:
					if evidence: old_state = state_digest()
					find_drowsy()
					fired(true)


# 红隼
func _char_4023_rfalcn(key: String) -> void:
	match key:
		"deal":
			# 蛮力重击
			if rank>=2:
				tier = 2
				clause = 362200
				if same and (contact and not skill and round_once() and roll(20.)):
					if evidence: old_state = state_digest()
					alter(140.)
					set_x("heavy")
					fired()
		"hit":
			# 蛮力重击
			if rank>=2:
				tier = 2
				clause = 362201
				if same and (x.get("heavy",false)):
					if evidence: old_state = state_digest()
					halt(f,.3)
					fired()
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 362300
				if same and (x.get("heavy",false)):
					if evidence: old_state = state_digest()
					heavy_cry()
					fired()
		"critical":
			# 蛮力重击
			if rank>=2:
				tier = 2
				clause = 362202
				if same and (skill):
					if evidence: old_state = state_digest()
					halt(f,.3)
					fired()
			# 冲锋号令·γ型
			if rank>=3:
				tier = 3
				clause = 362301
				if same and (skill):
					if evidence: old_state = state_digest()
					heavy_cry()
					fired()
			# 重击点名
			if rank>=4:
				tier = 4
				clause = 362400
				if same and (skill and f.hp<=0.):
					if evidence: old_state = state_digest()
					cry_beam()
					fired()


# 导火索
func _char_4126_fuze(key: String) -> void:
	match key:
		"incoming":
			# 防弹护盾
			if rank>=2:
				tier = 2
				clause = 363200
				if same and (not arts and p.shooter(f) and roll(25.)):
					if evidence: old_state = state_digest()
					dodge()
					set_x("shielded")
					fired()
			# 火力侦察
			if rank>=3:
				tier = 3
				clause = 363300
				if same and (x.get("shielded",false) and p.line_of(m,origin,face,at-face*cell,m.kit) and delay(2.)):
					if evidence: old_state = state_digest()
					ph(f,55.)
					after(.1,"ph",f,55.)
					fired()
		"cast":
			# 台后定点
			if rank>=4:
				tier = 4
				clause = 363400
				if same and (once()):
					if evidence: old_state = state_digest()
					keep("spot",site())
					flag("site",1.)
					tag_each(around(site(),1.,"ground"),"last_in")
					fired()
		"tick":
			# 台后定点
			if rank>=4:
				tier = 4
				clause = 363401
				if same:
					if evidence: old_state = state_digest()
					first_entry()
					fired(true)


# 双月
func _char_4124_iana(key: String) -> void:
	match key:
		"petHurt":
			# 双子分身复制器
			if rank>=2:
				tier = 2
				clause = 364200
				if same and (o.get("hologram",false) and has_target(f)):
					if evidence: old_state = state_digest()
					status(f,"reveal",2.)
					status(f,"fragile",2.,15.)
					o["hp"]=0.
					fired()
			# 幻影诡雷
			if rank>=3:
				tier = 3
				clause = 364300
				if same and (o.get("hologram",false) and has_target(f)):
					if evidence: old_state = state_digest()
					zone(f,1.,140.,"ph","ground")
					fired()
		"cast":
			# 幻影引爆
			if rank>=4:
				tier = 4
				clause = 364400
				if same:
					if evidence: old_state = state_digest()
					wire_ghost()
					fired()
		"tick":
			# 幻影引爆
			if rank>=4:
				tier = 4
				clause = 364401
				if same and (has("mine")):
					if evidence: old_state = state_digest()
					await_ghost()
					fired()


# 医生
func _char_4125_rdoc(key: String) -> void:
	match key:
		"hurt":
			# 军医
			if rank>=2:
				tier = 2
				clause = 365200
				if same and (hp()<.5 and before()>=.5):
					if evidence: old_state = state_digest()
					flag("ammo")
					fired()
			# 以暴制暴
			if rank>=3:
				tier = 3
				clause = 365300
				if same and (hp()>0. and hp()<.3 and before()>=.3 and war.get("life",0)<2):
					if evidence: old_state = state_digest()
					heal(m,100.)
					flag("burst")
					war["life"]=war.get("life",0)+1
					fired()
		"deal":
			# 军医
			if rank>=2:
				tier = 2
				clause = 365201
				if same and (use("ammo")):
					if evidence: old_state = state_digest()
					set_x("pen",25.)
					fired()
		"shot":
			# 以暴制暴
			if rank>=3:
				tier = 3
				clause = 365301
				if same and (use("burst")):
					if evidence: old_state = state_digest()
					set_x("triple")
					set_x("use_hit",45.)
					fired()
		"heal":
			# 急救缓冲
			if rank>=4:
				tier = 4
				clause = 365400
				if same and (spill()>0.):
					if evidence: old_state = state_digest()
					injection()
					fired()


# 奥达
func _char_4131_odda(key: String) -> void:
	match key:
		"hit":
			# 落锤
			if rank>=2:
				tier = 2
				clause = 366200
				if same and (not arts and round_once(f) and every(10)):
					if evidence: old_state = state_digest()
					flag("hammer")
					fired()
			# 回落锻打
			if rank>=4:
				tier = 4
				clause = 366401
				if same and (not p.flying(f) and eat(f,"lifted")):
					if evidence: old_state = state_digest()
					ph(f,40.)
					fired()
		"shot":
			# 落锤
			if rank>=2:
				tier = 2
				clause = 366201
				if same and (contact and use("hammer")):
					if evidence: old_state = state_digest()
					toward_gate(f,.5)
					fired()
			# 火花溅射
			if rank>=3:
				tier = 3
				clause = 366300
				if same and (contact and every(3)):
					if evidence: old_state = state_digest()
					set_x("widen",.5)
					set_x("big")
					fired()
		"deal":
			# 火花溅射
			if rank>=3:
				tier = 3
				clause = 366301
				if same and (main_target() and x.shot.get("big",false)):
					if evidence: old_state = state_digest()
					set_x("val",power()*1.4)
					fired()
		"status":
			# 回落锻打
			if rank>=4:
				tier = 4
				clause = 366400
				if same and (x.secondary and condition(f,"lift")):
					if evidence: old_state = state_digest()
					mark(f,"lifted")
					fired()


# 阿罗玛
func _char_446_aroma(key: String) -> void:
	match key:
		"hit":
			# 起泡性能测试
			if rank>=2:
				tier = 2
				clause = 367200
				if same and (x.basic and once(f)):
					if evidence: old_state = state_digest()
					beast_hit()
					fired()
			# 强效清洁
			if rank>=3:
				tier = 3
				clause = 367302
				if same and (x.shot.get("broom",false) and p.flying(f)):
					if evidence: old_state = state_digest()
					ar(f,50.)
					fired()
			# 泡沫落点
			if rank>=4:
				tier = 4
				clause = 367400
				if same and (marked(f,"lifted") and once(f)):
					if evidence: old_state = state_digest()
					after(.73,"pulse",f,80.,"drop")
					fired()
		"volley":
			# 强效清洁
			if rank>=3:
				tier = 3
				clause = 367300
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("broom")
					fired()
		"shot":
			# 强效清洁
			if rank>=3:
				tier = 3
				clause = 367301
				if same and (not skill and use("broom")):
					if evidence: old_state = state_digest()
					alter(130.)
					set_x("broom")
					fired()
		"timer":
			# 泡沫落点
			if rank>=4:
				tier = 4
				clause = 367401
				if same and (tag=="drop"):
					if evidence: old_state = state_digest()
					aerial_hit()
					fired()
