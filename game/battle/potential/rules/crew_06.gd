extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		96: _char_225_haak(key)
		97: _char_2014_nian(key)
		98: _char_2013_cerber(key)
		99: _char_222_bpipe(key)
		100: _char_250_phatom(key)
		101: _char_400_weedy(key)
		102: _char_113_cqbw(key)
		103: _char_197_poca(key)
		104: _char_358_lisa(key)
		105: _char_293_thorns(key)
		106: _char_416_zumama(key)
		107: _char_350_surtr(key)
		108: _char_423_blemsh(key)
		109: _char_311_mudrok(key)
		110: _char_391_rosmon(key)
		111: _char_264_f12yin(key)


# 阿
func _char_225_haak(key: String) -> void:
	match key:
		"volley":
			# 快速射击
			if rank>=2:
				tier = 2
				clause = 96200
				if same and (count_hits()>0 and cycle_target("mix",3)):
					if evidence: old_state = state_digest()
					flag("mix")
					fired()
		"deal":
			# 快速射击
			if rank>=2:
				tier = 2
				clause = 96201
				if same and (use("mix")):
					if evidence: old_state = state_digest()
					bonus_drug()
					fired()
		"supply":
			# 爆发剂·γ型
			if rank>=3:
				tier = 3
				clause = 96300
				if same and (tag=="dose"):
					if evidence: old_state = state_digest()
					set_x("val",power()*.5)
					fired()
		"heal":
			# 药剂扩散
			if rank>=4:
				tier = 4
				clause = 96400
				if not same and (owner_is(u) and raw>0. and delay(2.)):
					if evidence: old_state = state_digest()
					restore(patient(1.,m,m),raw*.2)
					fired()


# 年
func _char_2014_nian(key: String) -> void:
	match key:
		"deal":
			# 锡灼
			if rank>=2:
				tier = 2
				clause = 97200
				if same and (contact and use("burn")):
					if evidence: old_state = state_digest()
					set_x("arts",true)
					shield(partner("重装"),power()*.2,2.)
					fired()
		"touch":
			# 锡灼
			if rank>=2:
				tier = 2
				clause = 97201
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("burn")
					fired()
		"block":
			# 铜印
			if rank>=3:
				tier = 3
				clause = 97300
				if same and (x.broke and has_target(f)):
					if evidence: old_state = state_digest()
					ar(f,60)
					status(f,"silence",1.)
					fired()
		"deploy":
			# 干明可鉴
			if rank>=4:
				tier = 4
				clause = 97400
				if same:
					if evidence: old_state = state_digest()
					guard(m,99999.,"any",100,3)
					fired()


# 刻俄柏
func _char_2013_cerber(key: String) -> void:
	match key:
		"aim":
			# “很冰的斧”
			if rank>=2:
				tier = 2
				clause = 98200
				if same and (shot_count%3==2 and has_target(aim_for("ground !blocked"))):
					if evidence: old_state = state_digest()
					focus(aim_for("ground !blocked"))
					fired()
		"hit":
			# “很冰的斧”
			if rank>=2:
				tier = 2
				clause = 98201
				if same and (shot_count%3==0 and main_target() and grounded() and not p.blocked(f)):
					if evidence: old_state = state_digest()
					status(f,"bind",1.)
					fired()
			# 独行长路
			if rank>=4:
				tier = 4
				clause = 98401
				if same and (use("blade")):
					if evidence: old_state = state_digest()
					ar(f,40)
					fired()
		"deal":
			# “很重的枪”
			if rank>=3:
				tier = 3
				clause = 98300
				if same and (condition(f,"bind") and delay(3.,f)):
					if evidence: old_state = state_digest()
					set_x("arts",false)
					status(f,"silence",1.)
					fired()
		"tick":
			# 独行长路
			if rank>=4:
				tier = 4
				clause = 98400
				if same and (not has("blade") and over(1.,not foes().is_empty() and party("other",1.).is_empty())):
					if evidence: old_state = state_digest()
					flag("blade")
					fired()


# 风笛
func _char_222_bpipe(key: String) -> void:
	match key:
		"paddle":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 99200
				if same:
					if evidence: old_state = state_digest()
					flag("lead")
					fired()
		"touch":
			# 迅捷打击·γ型
			if rank>=2:
				tier = 2
				clause = 99201
				if same and (use("lead")):
					if evidence: old_state = state_digest()
					rebound()
					fired()
			# 高效冲击
			if rank>=3:
				tier = 3
				clause = 99300
				if same and (every(3)):
					if evidence: old_state = state_digest()
					ph(f,70)
					fired()
		"reserve":
			# 军事传统
			if rank>=4:
				tier = 4
				clause = 99400
				if not same and (role(a,"先锋") and battle(a)):
					if evidence: old_state = state_digest()
					reserve_order()
					fired()


# 傀影
func _char_250_phatom(key: String) -> void:
	match key:
		"deploy":
			# 暗夜魅影
			if rank>=2:
				tier = 2
				clause = 100200
				if same:
					if evidence: old_state = state_digest()
					armor(m,20,3.,"ph")
					fired()
			# 血色乐章
			if rank>=3:
				tier = 3
				clause = 100300
				if same:
					if evidence: old_state = state_digest()
					put("notes",3)
					fired(true)
			# 虚影精通
			if rank>=4:
				tier = 4
				clause = 100400
				if same and (arrivals>=2):
					if evidence: old_state = state_digest()
					flag("short")
					fired()
		"touch":
			# 血色乐章
			if rank>=3:
				tier = 3
				clause = 100301
				if same and (not skill and take("notes")):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
		"pet":
			# 血色乐章
			if rank>=3:
				tier = 3
				clause = 100302
				if same and (inc("mirror",4)<=3):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
		"petDie":
			# 虚影精通
			if rank>=4:
				tier = 4
				clause = 100401
				if same and (o.get("temporary",false)==false and use("short")):
					if evidence: old_state = state_digest()
					after(2.,"pulse",m,1.,"revive")
					fired()
		"timer":
			# 虚影精通
			if rank>=4:
				tier = 4
				clause = 100402
				if same and (tag=="revive"):
					if evidence: old_state = state_digest()
					shadow()
					fired()


# 温蒂
func _char_400_weedy(key: String) -> void:
	match key:
		"volley":
			# 炮管敲击
			if rank>=2:
				tier = 2
				clause = 101200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					push(f,.5)
					stun(f,.3)
					fired()
		"hit":
			# 水炮模式
			if rank>=3:
				tier = 3
				clause = 101300
				if same:
					if evidence: old_state = state_digest()
					mark(f,"self",.3)
					fired(true)
		"pet":
			# 水炮模式
			if rank>=3:
				tier = 3
				clause = 101301
				if same and (marked(f,"self")):
					if evidence: old_state = state_digest()
					ph(through(f),80)
					fired()
			# 蓄水炮强化
			if rank>=4:
				tier = 4
				clause = 101400
				if same and (near(o,1.) and every(3,o)):
					if evidence: old_state = state_digest()
					trickle()
					push(f,.3)
					fired()


# W
func _char_113_cqbw(key: String) -> void:
	match key:
		"blast":
			# 红桃K
			if rank>=2:
				tier = 2
				clause = 102200
				if same and (choose_pair(line_hits(),"stun").size()>=2):
					if evidence: old_state = state_digest()
					ph(select(choose_pair(line_hits(),"stun"),"exit"),40)
					fired()
		"tick":
			# 惊吓盒子
			if rank>=3:
				tier = 3
				clause = 102300
				if same and (over(2.,can_act() and now-last_strike>=dt and pets("mine").is_empty())):
					if evidence: old_state = state_digest()
					plant_near()
					fired()
		"deal":
			# 落井下石
			if rank>=4:
				tier = 4
				clause = 102400
				if (physical() and view(f) and condition(f,"stun")):
					if evidence: old_state = state_digest()
					alter(115)
					fired()


# 早露
func _char_197_poca(key: String) -> void:
	match key:
		"deal":
			# 攻击力强化·γ型
			if rank>=2:
				tier = 2
				clause = 103200
				if same and (main_target() and p.weight(f)>=3 and round_once() and cycle_target("heavy",3)):
					if evidence: old_state = state_digest()
					set_x("pen",10)
					fired()
		"shot":
			# 分裂射击
			if rank>=3:
				tier = 3
				clause = 103300
				if same and (not skill and heavy_list().size()>=2):
					if evidence: old_state = state_digest()
					spare_arrow()
					fired()
		"status":
			# 学生楷模
			if rank>=4:
				tier = 4
				clause = 103400
				if same and (skill and condition(f,"bind")):
					if evidence: old_state = state_digest()
					mark(f,"harpoon",time_left(f,"bind"))
					fired(true)
		"hit":
			# 学生楷模
			if rank>=4:
				tier = 4
				clause = 103401
				if not same and (matches(a,"school") and marked(f,"harpoon") and delay(1.,f)):
					if evidence: old_state = state_digest()
					ph(f,30)
					fired()


# 铃兰
func _char_358_lisa(key: String) -> void:
	match key:
		"status":
			# 全力以赴
			if rank>=2:
				tier = 2
				clause = 104200
				if same and (not skill and condition(f,"halt") and once(f)):
					if evidence: old_state = state_digest()
					accelerate(m)
					fired()
		"volley":
			# 儿时的舞乐
			if rank>=3:
				tier = 3
				clause = 104300
				if same and (not skill and condition(f,"halt")):
					if evidence: old_state = state_digest()
					ar(close_to(f),50)
					fired()
		"deal":
			# 画地为牢
			if rank>=4:
				tier = 4
				clause = 104400
				if (condition(f,"halt") and view(f,skill)):
					if evidence: old_state = state_digest()
					alter(120)
					fired()


# 棘刺
func _char_293_thorns(key: String) -> void:
	match key:
		"touch":
			# 攻击力强化·γ型
			if rank>=2:
				tier = 2
				clause = 105200
				if same and (condition(f,"elite") and own_dot(f) and use("reserve")):
					if evidence: old_state = state_digest()
					pulse_dot(f)
					fired()
			# 攻击力强化·γ型
			if rank>=2:
				tier = 2
				clause = 105201
				if same and (every(3)):
					if evidence: old_state = state_digest()
					flag("reserve")
					fired()
		"hurt":
			# 护身尖刺
			if rank>=3:
				tier = 3
				clause = 105300
				if same and (delay(1.)):
					if evidence: old_state = state_digest()
					slice_front(2.,1.,40,3)
					fired()
		"tick":
			# 故土潮声
			if rank>=4:
				tier = 4
				clause = 105400
				if same and (now-last_strike>=2. and injured(m) and delay(1.)):
					if evidence: old_state = state_digest()
					self_life(3.5)
					fired()


# 森蚺
func _char_416_zumama(key: String) -> void:
	match key:
		"hurt":
			# 轻型挂斧
			if rank>=2:
				tier = 2
				clause = 106200
				if same and (has_target(f) and cycle_target("steady",2)):
					if evidence: old_state = state_digest()
					unique(f,"rival")
					fired()
		"touch":
			# 轻型挂斧
			if rank>=2:
				tier = 2
				clause = 106201
				if same and (eat(f,"rival")):
					if evidence: old_state = state_digest()
					unique(f,"counter",3.)
					fired()
			# 震慑劈砍
			if rank>=3:
				tier = 3
				clause = 106300
				if same and (p.weight(f)>=3 and delay(3.,f)):
					if evidence: old_state = state_digest()
					stun(f,.5)
					fired()
			# 愈战愈勇
			if rank>=4:
				tier = 4
				clause = 106400
				if same:
					if evidence: old_state = state_digest()
					flag("duel",1.)
					fired(true)
		"incoming":
			# 轻型挂斧
			if rank>=2:
				tier = 2
				clause = 106202
				if same and (not arts and eat(f,"counter")):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"tick":
			# 愈战愈勇
			if rank>=4:
				tier = 4
				clause = 106401
				if same and (has("duel") and p.engaged(m)>0):
					if evidence: old_state = state_digest()
					duel_charge()
					fired()


# 史尔特尔
func _char_350_surtr(key: String) -> void:
	match key:
		"touch":
			# 烈焰魔剑
			if rank>=2:
				tier = 2
				clause = 107200
				if same and (not skill and every(3) and killed):
					if evidence: old_state = state_digest()
					trickle(2)
					fired()
		"volley":
			# 熔核巨影
			if rank>=3:
				tier = 3
				clause = 107300
				if same and (x.contact and count_hits()==1):
					if evidence: old_state = state_digest()
					ar(through(f),60)
					fired()
		"lethal":
			# 余烬
			if rank>=4:
				tier = 4
				clause = 107400
				if same and (once()):
					if evidence: old_state = state_digest()
					low_rest(2.)
					fired()
			# 余烬
			if rank>=4:
				tier = 4
				clause = 107401
				if same and (has("dying")):
					if evidence: old_state = state_digest()
					prevent()
					fired()


# 瑕光
func _char_423_blemsh(key: String) -> void:
	match key:
		"touch":
			# 光芒涌动
			if rank>=2:
				tier = 2
				clause = 108200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					heal(patient(1.,f),80)
					fired()
		"heal":
			# 慑敌辉光
			if rank>=3:
				tier = 3
				clause = 108300
				if same and (not owner_is(u) and before()<.5 and delay(4.)):
					if evidence: old_state = state_digest()
					status(select(around(u,1.,"ground")),"sleep",1.)
					fired()
		"deploy":
			# 仁慈
			if rank>=4:
				tier = 4
				clause = 108400
				if same:
					if evidence: old_state = state_digest()
					m["dream_contact"]=true
					fired()
		"aim":
			# 仁慈
			if rank>=4:
				tier = 4
				clause = 108401
				if same and (has_target(aim_for("sleep"))):
					if evidence: old_state = state_digest()
					focus(aim_for("sleep"))
					fired()
		"deal":
			# 仁慈
			if rank>=4:
				tier = 4
				clause = 108402
				if same and (contact and condition(f,"sleep")):
					if evidence: old_state = state_digest()
					alter(140)
					set_x("arts",false)
					fired()


# 泥岩
func _char_311_mudrok(key: String) -> void:
	match key:
		"block":
			# 防御力强化·γ型
			if rank>=2:
				tier = 2
				clause = 109200
				if same and (not arts):
					if evidence: old_state = state_digest()
					flag("stone",2.)
					fired()
			# 秽壤的血脉
			if rank>=3:
				tier = 3
				clause = 109300
				if same and (m.get("barriers",0)==0 and x.broke and delay(5.)):
					if evidence: old_state = state_digest()
					inflict(around(m,1.),"snare",1.,40)
					shared_heavy()
					fired()
			# 手足相惜
			if rank>=4:
				tier = 4
				clause = 109400
				if same and (f.get("sarkaz",false)):
					if evidence: old_state = state_digest()
					unique(f,"sarkaz",3.)
					fired()
		"incoming":
			# 防御力强化·γ型
			if rank>=2:
				tier = 2
				clause = 109201
				if same and (not arts and use("stone")):
					if evidence: old_state = state_digest()
					self_life(2)
					fired()
			# 手足相惜
			if rank>=4:
				tier = 4
				clause = 109401
				if same and (eat(f,"sarkaz")):
					if evidence: old_state = state_digest()
					lower(m.hp_max*.1)
					fired()


# 迷迭香
func _char_391_rosmon(key: String) -> void:
	match key:
		"return":
			# 思维膨大
			if rank>=2:
				tier = 2
				clause = 110200
				if same and (tag=="back" and not skill and has_target(f) and every(3)):
					if evidence: old_state = state_digest()
					ar(f,60)
					fired()
		"hit":
			# 末梢阻断
			if rank>=3:
				tier = 3
				clause = 110300
				if same and (not skill and x.basic and round_once()):
					if evidence: old_state = state_digest()
					patch(f,.75,1,25,"ph",.3)
					fired()
			# 感知稳定
			if rank>=4:
				tier = 4
				clause = 110401
				if not same and (marked(a,"partner") and intercepted(f) and delay(2.)):
					if evidence: old_state = state_digest()
					ph(f,40)
					fired()
		"deploy":
			# 感知稳定
			if rank>=4:
				tier = 4
				clause = 110400
				if same and (has_target(ally("术师"))):
					if evidence: old_state = state_digest()
					unique(ally("术师","random"),"partner")
					fired()


# 山
func _char_264_f12yin(key: String) -> void:
	match key:
		"touch":
			# 左勾扫拳
			if rank>=2:
				tier = 2
				clause = 111200
				if same and (every(3)):
					if evidence: old_state = state_digest()
					ph(close_to(f,.8,"ground"),70)
					fired()
			# 震地碎岩击
			if rank>=3:
				tier = 3
				clause = 111300
				if same and (has_target(close_to(f,.8,"ground")) and delay(2.)):
					if evidence: old_state = state_digest()
					push_twin()
					fired()
			# 强壮肉体
			if rank>=4:
				tier = 4
				clause = 111401
				if same and (use("fist")):
					if evidence: old_state = state_digest()
					status(f,"weaken",1.,20.)
					fired()
		"dodge":
			# 强壮肉体
			if rank>=4:
				tier = 4
				clause = 111400
				if same and (not arts and delay(3.)):
					if evidence: old_state = state_digest()
					early(m,99.)
					flag("fist")
					fired()
