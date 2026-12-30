extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		432: _char_009_12fce(key)
		433: _char_376_therex(key)
		434: _char_4000_jnight(key)
		435: _char_4077_palico(key)
		436: _char_4091_ulika(key)
		437: _char_4093_frston(key)
		438: _char_4136_phonor(key)
		439: _char_4188_confes(key)
		440: _char_4227_gallus(key)
		441: _char_4215_buddy(key)
		442: _char_4220_kormr(key)
		443: _char_504_rguard(key)
		444: _char_507_rsnipe(key)
		445: _char_506_rmedic(key)
		446: _char_505_rcast(key)
		447: _char_514_rdfend(key)


# 12F
func _char_009_12fce(key: String) -> void:
	match key:
		"dodge":
			# 避让反击
			if rank>=2:
				tier = 2
				clause = 432200
				if same and (not arts):
					if evidence: old_state = state_digest()
					shot_after_dodge()
					fired()
			# 第二落点
			if rank>=3:
				tier = 3
				clause = 432300
				if (not arts):
					if evidence: old_state = state_digest()
					aftershock()
					fired()
			# 护送咏唱
			if rank>=4:
				tier = 4
				clause = 432400
				if not same and (skill and not arts):
					if evidence: old_state = state_digest()
					shot_after_dodge()
					aftershock()
					fired()


# THRM-EX
func _char_376_therex(key: String) -> void:
	match key:
		"hit":
			# 破片易伤
			if rank>=2:
				tier = 2
				clause = 433200
				if same and (m.get("fusing",false)):
					if evidence: old_state = state_digest()
					robot_wound()
					fired()
		"block":
			# 余压储存
			if rank>=3:
				tier = 3
				clause = 433300
				if same and (x.broke and skill and m.bomb_at>now and single()):
					if evidence: old_state = state_digest()
					m["detonate_now"]=true
					fired()
		"touch":
			# 标定引爆
			if rank>=4:
				tier = 4
				clause = 433400
				if not same and (f.get("safety_owner",-1)==serial):
					if evidence: old_state = state_digest()
					residual_heat()
					fired()


# 正义骑士号
func _char_4000_jnight(key: String) -> void:
	match key:
		"aura":
			# 空域警告
			if rank>=2:
				tier = 2
				clause = 434200
				if same and (now<m.get("escort_end",m.since+5.) and (arrivals==1 or has("reopen"))):
					if evidence: old_state = state_digest()
					share(foes("range flying"),"weak",15.)
					fired()
		"cast":
			# 护航烟幕
			if rank>=3:
				tier = 3
				clause = 434300
				if same:
					if evidence: old_state = state_digest()
					smoke_cover()
					fired()
		"incoming":
			# 护航烟幕
			if rank>=3:
				tier = 3
				clause = 434301
				if not same and (eat(a,"fog") and roll(50.)):
					if evidence: old_state = state_digest()
					set_x("dodge")
					set_x("val",0.)
					fired()
		"dodge":
			# 助威接续
			if rank>=4:
				tier = 4
				clause = 434400
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					m["escort_end"]=now+5.
					flag("reopen",5.)
					fired()


# 泰拉大陆调查团
func _char_4077_palico(key: String) -> void:
	match key:
		"pulse":
			# 催眠签
			if rank>=2:
				tier = 2
				clause = 435200
				if same and (tag=="draw"):
					if evidence: old_state = state_digest()
					set_x("n",3)
					fired()
			# 催眠签
			if rank>=2:
				tier = 2
				clause = 435201
				if same and (tag=="prize" and x.n==2):
					if evidence: old_state = state_digest()
					status(f,"sleep",1.)
					fired()
			# 眩晕签
			if rank>=3:
				tier = 3
				clause = 435300
				if same and (tag=="draw"):
					if evidence: old_state = state_digest()
					set_x("n",4)
					fired()
			# 眩晕签
			if rank>=3:
				tier = 3
				clause = 435301
				if same and (tag=="prize" and x.n==3):
					if evidence: old_state = state_digest()
					stun_prize()
					fired()
			# 压住爆点
			if rank>=4:
				tier = 4
				clause = 435400
				if same and (tag=="field"):
					if evidence: old_state = state_digest()
					firework()
					fired()


# U-Official
func _char_4091_ulika(key: String) -> void:
	match key:
		"aura":
			# 避开镜头
			if rank>=2:
				tier = 2
				clause = 436200
				if same and (arrivals==1 and now<m.get("feedback_at",m.since+2.) and now<m.since+2.):
					if evidence: old_state = state_digest()
					aura(m,"tie",1.)
					fired()
		"pulse":
			# 画外救援
			if rank>=3:
				tier = 3
				clause = 436300
				if same and (tag=="feedback" and battle(u)):
					if evidence: old_state = state_digest()
					heal(u,50.)
					fired()
		"finish":
			# 谢幕
			if rank>=4:
				tier = 4
				clause = 436400
				if same and (not x.early):
					if evidence: old_state = state_digest()
					heal(patient(2.,m,m),100.)
					fired()


# Friston-3
func _char_4093_frston(key: String) -> void:
	match key:
		"pulse":
			# 装甲外接
			if rank>=2:
				tier = 2
				clause = 437200
				if same and (tag=="carapace" and skill):
					if evidence: old_state = state_digest()
					restore(ally("other","near",1.),raw*.5)
					fired()
		"tick":
			# 防护交接
			if rank>=3:
				tier = 3
				clause = 437300
				if same and (arrivals==1):
					if evidence: old_state = state_digest()
					save_guard()
					fired()
		"block":
			# 应急闭合
			if rank>=4:
				tier = 4
				clause = 437400
				if same and (tag=="lasting" and x.complete and single()):
					if evidence: old_state = state_digest()
					trickle()
					fired()


# PhonoR-0
func _char_4136_phonor(key: String) -> void:
	match key:
		"aura":
			# 抗性共鸣
			if rank>=2:
				tier = 2
				clause = 438200
				if same and (skill or now-m.since<=6.):
					if evidence: old_state = state_digest()
					amplify_chant()
					fired()
		"burst":
			# 元素共鸣
			if rank>=3:
				tier = 3
				clause = 438300
				if (tag=="necro" and x.has("result") and (skill or now-m.since<=6.) and view(f,skill)):
					if evidence: old_state = state_digest()
					set_x("result",x.result*1.15)
					fired()
		"tick":
			# 接唱
			if rank>=4:
				tier = 4
				clause = 438400
				if same and (skill):
					if evidence: old_state = state_digest()
					new_choir()
					fired()


# CONFESS-47
func _char_4188_confes(key: String) -> void:
	match key:
		"touch":
			# 告解席
			if rank>=2:
				tier = 2
				clause = 439200
				if same and (once()):
					if evidence: old_state = state_digest()
					confess(f,2.)
					fired()
			# 暂缓追击
			if rank>=3:
				tier = 3
				clause = 439300
				if same and (marked(f,"bench")):
					if evidence: old_state = state_digest()
					retarget_sleepers()
					fired()
			# 轮值接班
			if rank>=4:
				tier = 4
				clause = 439401
				if not same and (linked(a) and eat(a,"benchmate")):
					if evidence: old_state = state_digest()
					pass_confession()
					fired()
		"aim":
			# 暂缓追击
			if rank>=3:
				tier = 3
				clause = 439301
				if not same and (linked(a) and has("turn:"+key_of(a)) and not role(a,"近战")):
					if evidence: old_state = state_digest()
					focus(aim_for("!sleep","exit"))
					fired()
		"cast":
			# 轮值接班
			if rank>=4:
				tier = 4
				clause = 439400
				if same:
					if evidence: old_state = state_digest()
					unique(ally("other team melee"),"benchmate")
					fired()


# GALLUS²
func _char_4227_gallus(key: String) -> void:
	match key:
		"hit":
			# 喷涂
			if rank>=2:
				tier = 2
				clause = 440200
				if same and (x.basic and now-m.since<=6.):
					if evidence: old_state = state_digest()
					mark(f,"spray",3.)
					status(f,"reduceRes",3.,15.)
					fired()
		"aim":
			# 饱和切换
			if rank>=3:
				tier = 3
				clause = 440300
				if same:
					if evidence: old_state = state_digest()
					paint_low()
					fired()
			# 显影
			if rank>=4:
				tier = 4
				clause = 440401
				if not same and (role(a,"术师") and linked(a)):
					if evidence: old_state = state_digest()
					focus(prior("seal"),2.)
					fired()
		"shot":
			# 显影
			if rank>=4:
				tier = 4
				clause = 440400
				if same and (x.boosted):
					if evidence: old_state = state_digest()
					unique(f,"seal",1.)
					fired()


# 罗德岛隐秘队
func _char_4215_buddy(key: String) -> void:
	match key:
		"blast":
			# 震荡引信
			if rank>=2:
				tier = 2
				clause = 441200
				if same and (tag=="remote"):
					if evidence: old_state = state_digest()
					status(f,"stun",1.)
					fired()
			# 配合回费
			if rank>=3:
				tier = 3
				clause = 441300
				if same and (tag=="remote"):
					if evidence: old_state = state_digest()
					sp(u)
					fired()
		"switch":
			# 阵地续装
			if rank>=4:
				tier = 4
				clause = 441400
				if same and (tag=="friend"):
					if evidence: old_state = state_digest()
					m["posted"]=false
					fired()


# 虎狼丸
func _char_4220_kormr(key: String) -> void:
	match key:
		"shot":
			# 破绽追踪
			if rank>=2:
				tier = 2
				clause = 442200
				if same and (m.get("entry_slash",false)):
					if evidence: old_state = state_digest()
					set_x("dog")
					fired()
		"deal":
			# 破绽追踪
			if rank>=2:
				tier = 2
				clause = 442201
				if same and (x.shot.get("dog",false)):
					if evidence: old_state = state_digest()
					set_x("accurate")
					fired()
		"hit":
			# 恐惧收势
			if rank>=3:
				tier = 3
				clause = 442300
				if same and (x.shot.get("dog",false) and x.shot.get("pulse_no",-1)==2):
					if evidence: old_state = state_digest()
					last_slash()
					fired()
		"focus":
			# 合击瞄点
			if rank>=4:
				tier = 4
				clause = 442400
				if same and (tag=="random"):
					if evidence: old_state = state_digest()
					chase_slash()
					fired()


# 预备干员-近战
func _char_504_rguard(key: String) -> void:
	match key:
		"pulse":
			# 接防
			if rank>=2:
				tier = 2
				clause = 443200
				if same and (tag=="rookie" and x.n==2):
					if evidence: old_state = state_digest()
					rookie_lock()
					fired()
			# 借势
			if rank>=3:
				tier = 3
				clause = 443300
				if same and (tag=="rookie"):
					if evidence: old_state = state_digest()
					mark(f,"stopped")
					fired()
		"paddle":
			# 借势
			if rank>=3:
				tier = 3
				clause = 443301
				if same:
					if evidence: old_state = state_digest()
					use("secured")
					use("stopped:"+key_of(prior("stopped")))
					fired(true)
		"touch":
			# 借势
			if rank>=3:
				tier = 3
				clause = 443302
				if same and (marked(f,"stopped") and not has("secured")):
					if evidence: old_state = state_digest()
					flag("secured")
					trickle()
					fired()
		"cast":
			# 队尾传令
			if rank>=4:
				tier = 4
				clause = 443400
				if same:
					if evidence: old_state = state_digest()
					prepared_team()
					fired()
			# 队尾传令
			if rank>=4:
				tier = 4
				clause = 443401
				if not same and (linked(a) and has("full_reserve")):
					if evidence: old_state = state_digest()
					spend_reserve()
					fired()
		"tick":
			# 队尾传令
			if rank>=4:
				tier = 4
				clause = 443402
				if same:
					if evidence: old_state = state_digest()
					give_pending()
					fired(true)


# 预备干员-狙击
func _char_507_rsnipe(key: String) -> void:
	match key:
		"hit":
			# 空中点名
			if rank>=2:
				tier = 2
				clause = 444200
				if same and (x.basic and p.flying(f)):
					if evidence: old_state = state_digest()
					mark(f,"winged",1.)
					fired()
		"aim":
			# 空中点名
			if rank>=2:
				tier = 2
				clause = 444201
				if not same and (role(a,"速射手")):
					if evidence: old_state = state_digest()
					focus(aim_for("@winged flying"))
					fired()
		"kill":
			# 箭在弦上
			if rank>=3:
				tier = 3
				clause = 444300
				if same and (x.boosted and p.flying(f) and x.shot.get("pulse_no",0)==0):
					if evidence: old_state = state_digest()
					x.shot["retarget"]=true
					x.shot["air_only"]=true
					fired()
			# 地面补位
			if rank>=4:
				tier = 4
				clause = 444400
				if not same and (role(a,"速射手") and eat(f,"winged")):
					if evidence: old_state = state_digest()
					flag("split")
					fired()
		"shot":
			# 地面补位
			if rank>=4:
				tier = 4
				clause = 444401
				if same and (x.boosted and use("split")):
					if evidence: old_state = state_digest()
					split_bow()
					fired()


# 预备干员-后勤
func _char_506_rmedic(key: String) -> void:
	match key:
		"heal":
			# 换班照护
			if rank>=2:
				tier = 2
				clause = 445200
				if same and (raw>0.):
					if evidence: old_state = state_digest()
					perfect_care()
					fired()
			# 缓释药剂
			if rank>=4:
				tier = 4
				clause = 445400
				if same and (skill and x.spill>0.):
					if evidence: old_state = state_digest()
					spare_health()
					fired()
		"hurt":
			# 贴身急救
			if rank>=3:
				tier = 3
				clause = 445300
				if not same and (skill and linked(a) and near(a,1.) and x.before>=a.hp_max*.5 and hp(a)<.5 and single()):
					if evidence: old_state = state_digest()
					heal(a,50.)
					fired()
			# 缓释药剂
			if rank>=4:
				tier = 4
				clause = 445401
				if (eat(a,"spare")):
					if evidence: old_state = state_digest()
					restore(a,getv("spare:"+key_of(a)))
					fired()


# 预备干员-术师
func _char_505_rcast(key: String) -> void:
	match key:
		"aim":
			# 辨甲
			if rank>=2:
				tier = 2
				clause = 446200
				if same and (((m.charge>=1. or skill) and aim_for("","def").get("armor",0.)>0.)):
					if evidence: old_state = state_digest()
					focus(aim_for("","def"))
					fired()
			# 待发法弹
			if rank>=4:
				tier = 4
				clause = 446401
				if same and (m.charge>=1. or skill):
					if evidence: old_state = state_digest()
					record_entrance()
					focus(prior("found"),2.)
					fired()
		"hit":
			# 引导弹道
			if rank>=3:
				tier = 3
				clause = 446300
				if same and (x.boosted and f.get("armor",0.)>0.):
					if evidence: old_state = state_digest()
					mark(f,"breach",1.)
					fired()
		"touch":
			# 引导弹道
			if rank>=3:
				tier = 3
				clause = 446301
				if (linked(a) and eat(f,"breach")):
					if evidence: old_state = state_digest()
					ar(f,40.)
					fired()
		"tick":
			# 待发法弹
			if rank>=4:
				tier = 4
				clause = 446400
				if same:
					if evidence: old_state = state_digest()
					record_entrance()
					fired(true)
		"shot":
			# 待发法弹
			if rank>=4:
				tier = 4
				clause = 446402
				if same and (x.boosted):
					if evidence: old_state = state_digest()
					eat(f,"found")
					fired(true)


# 预备干员-重装
func _char_514_rdfend(key: String) -> void:
	match key:
		"pulse":
			# 拦援
			if rank>=2:
				tier = 2
				clause = 447200
				if same and (tag=="rookie"):
					if evidence: old_state = state_digest()
					first_line()
					fired()
			# 回板重整
			if rank>=4:
				tier = 4
				clause = 447400
				if same and (tag=="rookie" and x.n==3):
					if evidence: old_state = state_digest()
					flag("formation")
					fired()
		"focus":
			# 拦援
			if rank>=2:
				tier = 2
				clause = 447201
				if not same and (tag=="locked" and linked(a)):
					if evidence: old_state = state_digest()
					rookie_intercept(false)
					fired()
		"targeted":
			# 盾反
			if rank>=3:
				tier = 3
				clause = 447300
				if same and (skill and not arts and parried()):
					if evidence: old_state = state_digest()
					parry_echo()
					fired()
		"paddle":
			# 回板重整
			if rank>=4:
				tier = 4
				clause = 447401
				if same and (use("formation")):
					if evidence: old_state = state_digest()
					shield(ally("team","low"),m.def*.5,2.)
					fired()
