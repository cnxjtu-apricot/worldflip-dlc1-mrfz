extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		240: _char_163_hpsts(key)
		241: _char_145_prove(key)
		242: _char_158_milu(key)
		243: _char_173_slchan(key)
		244: _char_174_slbell(key)
		245: _char_195_glassb(key)
		246: _char_101_sora(key)
		247: _char_215_mantic(key)
		248: _char_241_panda(key)
		249: _char_230_savage(key)
		250: _char_164_nightm(key)
		251: _char_220_grani(key)
		252: _char_308_swire(key)
		253: _char_348_ceylon(key)
		254: _char_326_glacus(key)
		255: _char_274_astesi(key)


# 火神
func _char_163_hpsts(key: String) -> void:
	match key:
		"tick":
			# 自我防护
			if rank>=2:
				tier = 2
				clause = 240200
				if same and (skill and over(1.,true,casts)):
					if evidence: old_state = state_digest()
					self_life(4)
					fired()
			# 坚守模式
			if rank>=3:
				tier = 3
				clause = 240300
				if same and (over(1.,held())):
					if evidence: old_state = state_digest()
					self_life(4)
					fired()
		"incoming":
			# 自我防护
			if rank>=2:
				tier = 2
				clause = 240201
				if same and (skill and not arts and near(f,1.) and roll(25.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"cast":
			# 锻造余热
			if rank>=4:
				tier = 4
				clause = 240400
				if same:
					if evidence: old_state = state_digest()
					put("hammer",0)
					fired(true)
		"volley":
			# 锻造余热
			if rank>=4:
				tier = 4
				clause = 240401
				if same and (skill and count_hits()>=2 and inc("hammer")>=2):
					if evidence: old_state = state_digest()
					flag("return")
					fired()
			# 锻造余热
			if rank>=4:
				tier = 4
				clause = 240402
				if same and (skill and count_hits()<2):
					if evidence: old_state = state_digest()
					put("hammer",0)
					fired(true)
		"finish":
			# 锻造余热
			if rank>=4:
				tier = 4
				clause = 240403
				if same and (use("return")):
					if evidence: old_state = state_digest()
					self_life(4)
					fired()


# 普罗旺斯
func _char_145_prove(key: String) -> void:
	match key:
		"shot":
			# 狩猎箭头
			if rank>=2:
				tier = 2
				clause = 241200
				if same and (not skill and roll(50. if front_line(f,1.) else 20.)):
					if evidence: old_state = state_digest()
					alter(180.)
					fired()
		"hit":
			# 狼眼
			if rank>=3:
				tier = 3
				clause = 241300
				if same and (hp(f)<.4 and x.basic and not killed and round_once()):
					if evidence: old_state = state_digest()
					ph(f,40.)
					fired()
		"touch":
			# 猎物交接
			if rank>=4:
				tier = 4
				clause = 241400
				if not same and (x.before>=f.hp_max*.8 and hp(f)<.8 and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"blood",1.)
					fired()
		"aim":
			# 猎物交接
			if rank>=4:
				tier = 4
				clause = 241401
				if same and (skill):
					if evidence: old_state = state_digest()
					aim_mark("blood")
					fired()


# 守林人
func _char_158_milu(key: String) -> void:
	match key:
		"deal":
			# 暗杀者
			if rank>=2:
				tier = 2
				clause = 242200
				if same and (not skill and x.basic and p.shooter(f)):
					if evidence: old_state = state_digest()
					alter(140.)
					fired()
		"tick":
			# 环境伪装
			if rank>=3:
				tier = 3
				clause = 242300
				if same and (foes().is_empty() and now-maxf(last_strike,last_hurt)>=2.):
					if evidence: old_state = state_digest()
					flag("hide")
					fired()
		"aura":
			# 环境伪装
			if rank>=3:
				tier = 3
				clause = 242301
				if same and (has("hide")):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
		"shot":
			# 环境伪装
			if rank>=3:
				tier = 3
				clause = 242302
				if same:
					if evidence: old_state = state_digest()
					use("hide")
					fired(true)
		"hurt":
			# 环境伪装
			if rank>=3:
				tier = 3
				clause = 242303
				if same:
					if evidence: old_state = state_digest()
					use("hide")
					fired(true)
		"focus":
			# 观察哨
			if rank>=4:
				tier = 4
				clause = 242400
				if same and (tag=="random" and skill):
					if evidence: old_state = state_digest()
					strafe_target()
					fired()


# 崖心
func _char_173_slchan(key: String) -> void:
	match key:
		"body":
			# 雪境猎手
			if rank>=2:
				tier = 2
				clause = 243200
				if same:
					if evidence: old_state = state_digest()
					flag("blocked",1.)
					fired(true)
			# 交叉索
			if rank>=4:
				tier = 4
				clause = 243401
				if not same and (eat(f,"caught")):
					if evidence: old_state = state_digest()
					f["meet_t"]=now+1.
					fired()
		"aura":
			# 雪境猎手
			if rank>=2:
				tier = 2
				clause = 243201
				if same and (not has("blocked") and now-m.since>=1. and not engaged()):
					if evidence: old_state = state_digest()
					aura(m,"atk",12.)
					aura(m,"def",12.)
					fired()
		"hit":
			# 锁链勾爪
			if rank>=3:
				tier = 3
				clause = 243300
				if same and (x.basic and use("hook")):
					if evidence: old_state = state_digest()
					ar(f,135)
					push(f,-.5)
					fired()
		"volley":
			# 锁链勾爪
			if rank>=3:
				tier = 3
				clause = 243301
				if same and (count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("hook")
					fired()
			# 交叉索
			if rank>=4:
				tier = 4
				clause = 243400
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					two_seize()
					fired()


# 初雪
func _char_174_slbell(key: String) -> void:
	match key:
		"deal":
			# 虚弱化
			if rank>=2:
				tier = 2
				clause = 244200
				if (view(f,skill) and hp(f)<.4):
					if evidence: old_state = state_digest()
					alter(120.)
					fired()
		"volley":
			# 传音回响
			if rank>=3:
				tier = 3
				clause = 244300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					echo_slow()
					fired()
		"shot":
			# 双响共鸣
			if rank>=4:
				tier = 4
				clause = 244400
				if same and (skill):
					if evidence: old_state = state_digest()
					set_x("extra",1)
					fired()


# 真理
func _char_195_glassb(key: String) -> void:
	match key:
		"aura":
			# 探知者
			if rank>=2:
				tier = 2
				clause = 245200
				if same and (now-last_hurt>=2.):
					if evidence: old_state = state_digest()
					aura(m,"haste",18.)
					fired()
		"incoming":
			# 探知者
			if rank>=2:
				tier = 2
				clause = 245201
				if same and (now-last_hurt>=2. and not arts):
					if evidence: old_state = state_digest()
					bonus(m.def*.2)
					fired()
		"volley":
			# 专心致志
			if rank>=3:
				tier = 3
				clause = 245300
				if same and (not skill and count_hits()>0 and cycle_target("read",2)):
					if evidence: old_state = state_digest()
					early(m,.4)
					fired()
			# 续篇
			if rank>=4:
				tier = 4
				clause = 245400
				if same and (skill and count_hits()>=3):
					if evidence: old_state = state_digest()
					longer(select(line_hits(),"exit"),"halt",.5)
					fired()


# 空
func _char_101_sora(key: String) -> void:
	match key:
		"finish":
			# 安可
			if rank>=2:
				tier = 2
				clause = 246200
				if same and (roll(50.)):
					if evidence: old_state = state_digest()
					refund(m.sp_cost*.5)
					fired()
		"incoming":
			# 睡眠之歌
			if rank>=3:
				tier = 3
				clause = 246300
				if same and (near(f,1.) and battle(f)):
					if evidence: old_state = state_digest()
					status(f,"sleep",1.)
					fired()
		"cast":
			# 对唱
			if rank>=4:
				tier = 4
				clause = 246400
				if same:
					if evidence: old_state = state_digest()
					theme_echo()
					fired()
		"tick":
			# 对唱
			if rank>=4:
				tier = 4
				clause = 246401
				if same and (skill):
					if evidence: old_state = state_digest()
					theme_echo()
					fired(true)


# 狮蝎
func _char_215_mantic(key: String) -> void:
	match key:
		"tick":
			# 隐匿的杀手·精英
			if rank>=2:
				tier = 2
				clause = 247200
				if same and (now-float(getv("swing",m.since))>=5.):
					if evidence: old_state = state_digest()
					flag("shade")
					fired()
		"aura":
			# 隐匿的杀手·精英
			if rank>=2:
				tier = 2
				clause = 247201
				if same and (has("shade")):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
		"shot":
			# 隐匿的杀手·精英
			if rank>=2:
				tier = 2
				clause = 247202
				if same and (has("shade")):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("shadow")
					use("shade")
					fired()
			# 隐匿的杀手·精英
			if rank>=2:
				tier = 2
				clause = 247203
				if same:
					if evidence: old_state = state_digest()
					keep("swing",now)
					fired(true)
			# 伏尾
			if rank>=4:
				tier = 4
				clause = 247400
				if same and (skill and x.get("shadow",false)):
					if evidence: old_state = state_digest()
					set_x("fixed_blast",origin)
					fired()
		"touch":
			# 蝎毒
			if rank>=3:
				tier = 3
				clause = 247300
				if same and (not skill):
					if evidence: old_state = state_digest()
					slow(f,35.,2.)
					fired()


# 食铁兽
func _char_241_panda(key: String) -> void:
	match key:
		"aura":
			# 功夫
			if rank>=2:
				tier = 2
				clause = 248200
				if same:
					if evidence: old_state = state_digest()
					aura(m,"dodge",40.)
					fired()
		"hit":
			# 铁意六合
			if rank>=3:
				tier = 3
				clause = 248300
				if same and (not skill and x.basic and main_target() and use("palm")):
					if evidence: old_state = state_digest()
					toward_gate(f,.5)
					fired()
		"volley":
			# 铁意六合
			if rank>=3:
				tier = 3
				clause = 248301
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					flag("palm")
					fired()
		"push":
			# 借力
			if rank>=4:
				tier = 4
				clause = 248400
				if same and (skill):
					if evidence: old_state = state_digest()
					palm_collide()
					fired()


# 暴行
func _char_230_savage(key: String) -> void:
	match key:
		"aura":
			# 山谷
			if rank>=2:
				tier = 2
				clause = 249200
				if same and (post_count(2.)>=2):
					if evidence: old_state = state_digest()
					aura(m,"def",10.)
					aura(m,"atk",10.)
					fired()
		"shot":
			# 强力击·β型
			if rank>=3:
				tier = 3
				clause = 249300
				if same and (use("hammer")):
					if evidence: old_state = state_digest()
					alter(180.)
					fired()
		"touch":
			# 强力击·β型
			if rank>=3:
				tier = 3
				clause = 249301
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("hammer")
					fired()
		"cast":
			# 山谷回声
			if rank>=4:
				tier = 4
				clause = 249400
				if same and (post_count(1.)>0):
					if evidence: old_state = state_digest()
					powder_line()
					fired()


# 夜魔
func _char_164_nightm(key: String) -> void:
	match key:
		"hit":
			# 表里人格
			if rank>=2:
				tier = 2
				clause = 250200
				if same and (not skill and f.get("pursuit",{}).get("expires",0.)>now):
					if evidence: old_state = state_digest()
					flag("mist")
					fired()
			# 灵魂汲取
			if rank>=3:
				tier = 3
				clause = 250300
				if same and (arts and x.basic and round_once() and every(3)):
					if evidence: old_state = state_digest()
					restore(ally("range heal","low"),raw*.5)
					fired()
		"incoming":
			# 表里人格
			if rank>=2:
				tier = 2
				clause = 250201
				if same and (use("mist") and roll(25.)):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"push":
			# 牵梦
			if rank>=4:
				tier = 4
				clause = 250400
				if not same:
					if evidence: old_state = state_digest()
					external_travel()
					fired()


# 格拉尼
func _char_220_grani(key: String) -> void:
	match key:
		"aura":
			# 骑警
			if rank>=2:
				tier = 2
				clause = 251200
				if same:
					if evidence: old_state = state_digest()
					share(party("team 先锋"),"dodge",20.)
					fired()
		"paddle":
			# 防御力强化·γ型
			if rank>=3:
				tier = 3
				clause = 251300
				if same:
					if evidence: old_state = state_digest()
					flag("back")
					fired()
		"incoming":
			# 防御力强化·γ型
			if rank>=3:
				tier = 3
				clause = 251301
				if same and (not arts and use("back")):
					if evidence: old_state = state_digest()
					lower(m.def*.6)
					fired()
		"volley":
			# 骑队掩护
			if rank>=4:
				tier = 4
				clause = 251400
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					cavalry_evade()
					fired()


# 诗怀雅
func _char_308_swire(key: String) -> void:
	match key:
		"aura":
			# 近距离作战指导
			if rank>=2:
				tier = 2
				clause = 252200
				if same:
					if evidence: old_state = state_digest()
					share(party("other melee",2. if has("coach") else 1.),"atk",10.)
					fired()
		"paddle":
			# 指挥调度
			if rank>=3:
				tier = 3
				clause = 252300
				if same and (battle()):
					if evidence: old_state = state_digest()
					flag("coach")
					fired()
		"touch":
			# 指挥调度
			if rank>=3:
				tier = 3
				clause = 252301
				if same:
					if evidence: old_state = state_digest()
					use("coach")
					fired(true)
			# 协同落剑
			if rank>=4:
				tier = 4
				clause = 252400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					coach_help()
					fired()


# 锡兰
func _char_348_ceylon(key: String) -> void:
	match key:
		"tick":
			# 湖畔漫步者
			if rank>=2:
				tier = 2
				clause = 253200
				if same:
					if evidence: old_state = state_digest()
					store_water()
					fired(true)
			# 随行水膜
			if rank>=4:
				tier = 4
				clause = 253401
				if same and (skill):
					if evidence: old_state = state_digest()
					follow_water()
					fired(true)
		"heal":
			# 湖畔漫步者
			if rank>=2:
				tier = 2
				clause = 253201
				if same and (direct and use("ready_water")):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},u,"range"),100.)
					fired()
			# 集中式水疗
			if rank>=3:
				tier = 3
				clause = 253301
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("aqua")
					fired()
			# 随行水膜
			if rank>=4:
				tier = 4
				clause = 253400
				if same and (skill):
					if evidence: old_state = state_digest()
					mark(u,"soaked")
					fired()
		"offer":
			# 集中式水疗
			if rank>=3:
				tier = 3
				clause = 253300
				if same and (at_tip(u) and use("aqua")):
					if evidence: old_state = state_digest()
					set_x("val",power()*1.7)
					fired()


# 格劳克斯
func _char_326_glacus(key: String) -> void:
	match key:
		"aim":
			# 反制装置
			if rank>=2:
				tier = 2
				clause = 254200
				if same and (not skill):
					if evidence: old_state = state_digest()
					focus(aim_for("flying"))
					fired()
		"deal":
			# 反制装置
			if rank>=2:
				tier = 2
				clause = 254201
				if same and (not skill and p.flying(f)):
					if evidence: old_state = state_digest()
					alter(150.)
					fired()
		"volley":
			# 双线装填
			if rank>=3:
				tier = 3
				clause = 254300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					ar(target("range","near",f),80.)
					fired()
		"hit":
			# 空域封锁
			if rank>=4:
				tier = 4
				clause = 254400
				if same and (skill and p.flying(f)):
					if evidence: old_state = state_digest()
					mark(f,"air")
					fired()
			# 空域封锁
			if rank>=4:
				tier = 4
				clause = 254401
				if not same and (marked(f,"air") and single("flash") and eat(f,"air")):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()


# 星极
func _char_274_astesi(key: String) -> void:
	match key:
		"tick":
			# 天体仪
			if rank>=2:
				tier = 2
				clause = 255200
				if same and (val("stars")<5 and period(5.)):
					if evidence: old_state = state_digest()
					inc("stars",5)
					fired()
		"aura":
			# 天体仪
			if rank>=2:
				tier = 2
				clause = 255201
				if same and (val("stars")>0):
					if evidence: old_state = state_digest()
					aura(m,"haste",val("stars")*5.)
					fired()
		"hit":
			# 星座守护
			if rank>=3:
				tier = 3
				clause = 255300
				if same and (cycle_target("twin",2)):
					if evidence: old_state = state_digest()
					flag("armor")
					fired()
		"incoming":
			# 星座守护
			if rank>=3:
				tier = 3
				clause = 255301
				if same and (not arts and use("armor")):
					if evidence: old_state = state_digest()
					lower(m.def*.6)
					fired()
		"shot":
			# 星轨
			if rank>=4:
				tier = 4
				clause = 255400
				if same and (skill and val("stars")>=3):
					if evidence: old_state = state_digest()
					second_star()
					fired()
