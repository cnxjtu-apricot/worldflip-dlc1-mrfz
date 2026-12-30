extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		128: _char_206_gnosis(key)
		129: _char_322_lmlee(key)
		130: _char_2023_ling(key)
		131: _char_377_gdglow(key)
		132: _char_300_phenxi(key)
		133: _char_4039_horn(key)
		134: _char_4042_lumen(key)
		135: _char_4009_irene(key)
		136: _char_1023_ghost2(key)
		137: _char_4046_ebnhlz(key)
		138: _char_4048_doroth(key)
		139: _char_4055_bgsnow(key)
		140: _char_1026_gvial2(key)
		141: _char_4064_mlynar(key)
		142: _char_4072_ironmn(key)
		143: _char_427_vigil(key)


# 灵知
func _char_206_gnosis(key: String) -> void:
	match key:
		"shot":
			# 高速思考
			if rank>=2:
				tier = 2
				clause = 128200
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					alter(65)
					set_x("twice")
					fired()
		"hit":
			# 高速思考
			if rank>=2:
				tier = 2
				clause = 128201
				if same and (x.get("shot",{}).get("twice",false)):
					if evidence: old_state = state_digest()
					after(.09,"ar",f,65)
					after(.09,"pulse",f,0.,"frost")
					fired()
		"timer":
			# 高速思考
			if rank>=2:
				tier = 2
				clause = 128202
				if same and (tag=="frost"):
					if evidence: old_state = state_digest()
					spawn_chill(f)
					fired()
		"tick":
			# 零度爆发
			if rank>=3:
				tier = 3
				clause = 128300
				if same and (not skill and over(2.,m.charge>=1.)):
					if evidence: old_state = state_digest()
					flag("wait")
					fired()
			# 殊途同归
			if rank>=4:
				tier = 4
				clause = 128400
				if same and (now-m.since>=5.):
					if evidence: old_state = state_digest()
					freeze_rescue()
					fired()
		"volley":
			# 零度爆发
			if rank>=3:
				tier = 3
				clause = 128301
				if same and (skill and count_hits()>0 and use("wait")):
					if evidence: old_state = state_digest()
					chill_range(line_hits())
					fired()


# 老鲤
func _char_322_lmlee(key: String) -> void:
	match key:
		"dodge":
			# 小惩大诫
			if rank>=2:
				tier = 2
				clause = 129200
				if same and (arts and has_target(f) and delay(2.)):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"touch":
			# 驱凶辟邪
			if rank>=3:
				tier = 3
				clause = 129300
				if same and (condition(f,"elite") and not marked(f,"bonus")):
					if evidence: old_state = state_digest()
					interest(f,"bonus",2.,20.,1.)
					fired()
		"hit":
			# 驱凶辟邪
			if rank>=3:
				tier = 3
				clause = 129301
				if not same and (marked(f,"bonus")):
					if evidence: old_state = state_digest()
					hold("bonus"+key_of(f),4)
					fired()
		"timer":
			# 驱凶辟邪
			if rank>=3:
				tier = 3
				clause = 129302
				if same and (tag=="bonus"):
					if evidence: old_state = state_digest()
					moving_blast(f,tag,raw,1.)
					fired()
		"hurt":
			# 有备无患
			if rank>=4:
				tier = 4
				clause = 129400
				if same and (has_target(f)):
					if evidence: old_state = state_digest()
					put("attacker",nfoe())
					fired(true)
		"tick":
			# 有备无患
			if rank>=4:
				tier = 4
				clause = 129401
				if same:
					if evidence: old_state = state_digest()
					counter_control()
					fired()


# 令
func _char_2023_ling(key: String) -> void:
	match key:
		"pet":
			# 重进酒
			if rank>=2:
				tier = 2
				clause = 130200
				if same and (once(o)):
					if evidence: old_state = state_digest()
					ar(f,50)
					fired()
		"switch":
			# 笑鸣瑟
			if rank>=3:
				tier = 3
				clause = 130300
				if same and (tag=="merge"):
					if evidence: old_state = state_digest()
					dragon_merge()
					fired()
			# 随付笺咏醉屠苏
			if rank>=4:
				tier = 4
				clause = 130401
				if same and (tag=="merge"):
					if evidence: old_state = state_digest()
					dragon_gone(o)
					fired()
		"petDie":
			# 随付笺咏醉屠苏
			if rank>=4:
				tier = 4
				clause = 130400
				if same:
					if evidence: old_state = state_digest()
					dragon_gone(o)
					fired()
		"aura":
			# 随付笺咏醉屠苏
			if rank>=4:
				tier = 4
				clause = 130402
				if same and (val("dragon")>0):
					if evidence: old_state = state_digest()
					aura(m,"atk",val("dragon")*3)
					fired()


# 澄闪
func _char_377_gdglow(key: String) -> void:
	match key:
		"pulse":
			# 信标过载
			if rank>=2:
				tier = 2
				clause = 131200
				if same and (skill and tag=="unit" and every(4,str(casts)+"u"+str(x.index))):
					if evidence: old_state = state_digest()
					voltage()
					fired()
			# 离体追击
			if rank>=3:
				tier = 3
				clause = 131300
				if same and (not skill and tag=="unit" and use("revoke")):
					if evidence: old_state = state_digest()
					set_x("val",0.)
					fired()
			# 停顿扩散
			if rank>=4:
				tier = 4
				clause = 131400
				if same and (skill and tag=="unit" and use("arc")):
					if evidence: old_state = state_digest()
					inflict(around(f,1.1),"halt",.5)
					fired()
		"volley":
			# 离体追击
			if rank>=3:
				tier = 3
				clause = 131301
				if same and (not skill and count_hits()>0):
					if evidence: old_state = state_digest()
					unique(f,"follow")
					fired()
		"tick":
			# 离体追击
			if rank>=3:
				tier = 3
				clause = 131302
				if same and (not skill):
					if evidence: old_state = state_digest()
					closer()
					fired(true)
		"cast":
			# 离体追击
			if rank>=3:
				tier = 3
				clause = 131303
				if same:
					if evidence: old_state = state_digest()
					use("revoke")
					eat(prior("follow"),"follow")
					fired(true)


# 菲亚梅塔
func _char_300_phenxi(key: String) -> void:
	match key:
		"shot":
			# “你须直面”
			if rank>=2:
				tier = 2
				clause = 132200
				if same and (m.get("reach_next",false)):
					if evidence: old_state = state_digest()
					m["reach_next"]=false
					fired(true)
			# “你须愧悔”
			if rank>=3:
				tier = 3
				clause = 132300
				if same and (has_target(f) and range_to(f)>=2.):
					if evidence: old_state = state_digest()
					hotpath()
					fired()
		"hit":
			# “你须直面”
			if rank>=2:
				tier = 2
				clause = 132201
				if same and (not skill and at_tip(f) and delay(2.)):
					if evidence: old_state = state_digest()
					m["reach_next"]=true
					fired()
		"finish":
			# 宣告终局
			if rank>=4:
				tier = 4
				clause = 132400
				if same and (x.early):
					if evidence: old_state = state_digest()
					accelerate(m)
					fired()


# 号角
func _char_4039_horn(key: String) -> void:
	match key:
		"volley":
			# 照明榴弹
			if rank>=2:
				tier = 2
				clause = 133200
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					area_mark(at,1.,3.,"reveal",.13)
					fired()
		"tick":
			# 照明榴弹
			if rank>=2:
				tier = 2
				clause = 133201
				if same and (local.has("zones")):
					if evidence: old_state = state_digest()
					fields()
					fired(true)
		"blast":
			# 暴风号令
			if rank>=3:
				tier = 3
				clause = 133300
				if same and (skill):
					if evidence: old_state = state_digest()
					keep("shell",{"at":at})
					fired(true)
		"finish":
			# 暴风号令
			if rank>=3:
				tier = 3
				clause = 133301
				if same and (x.early and local.has("shell")):
					if evidence: old_state = state_digest()
					leftover()
					fired()
		"lethal":
			# 血战
			if rank>=4:
				tier = 4
				clause = 133400
				if same and (once()):
					if evidence: old_state = state_digest()
					half_life()
					fired()


# 流明
func _char_4042_lumen(key: String) -> void:
	match key:
		"heal":
			# 沐雨
			if rank>=2:
				tier = 2
				clause = 134200
				if same and (raw>0. and has_target(patient(1.,u,u)) and delay(3.)):
					if evidence: old_state = state_digest()
					dot(patient(1.,u,u),2,20,"heal")
					fired()
			# 沛霖
			if rank>=3:
				tier = 3
				clause = 134301
				if same and ((eat(u,"ill") or p.impaired(u)) and has_target(other_ill(u)) and delay(.1)):
					if evidence: old_state = state_digest()
					heal(other_ill(u),50)
					fired()
		"supply":
			# 沛霖
			if rank>=3:
				tier = 3
				clause = 134300
				if same and (p.impaired(u)):
					if evidence: old_state = state_digest()
					unique(u,"ill",.1)
					fired(true)
		"tick":
			# 应急处理
			if rank>=4:
				tier = 4
				clause = 134400
				if same:
					if evidence: old_state = state_digest()
					respond_condition()
					fired(true)


# 艾丽妮
func _char_4009_irene(key: String) -> void:
	match key:
		"touch":
			# 起风
			if rank>=2:
				tier = 2
				clause = 135200
				if same and (grounded() and every(3)):
					if evidence: old_state = state_digest()
					status(f,"lift",.5)
					after(.37,"ph",f,50)
					fired()
			# 裂潮
			if rank>=3:
				tier = 3
				clause = 135300
				if same and (not skill and grounded() and p.weight(f)<=3 and condition(f,"blocked") and delay(3.,f)):
					if evidence: old_state = state_digest()
					status(f,"lift",.6)
					fired()
			# 净化之剑
			if rank>=4:
				tier = 4
				clause = 135401
				if same and (p.status(f,"lift") and use("judgement")):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"tick":
			# 净化之剑
			if rank>=4:
				tier = 4
				clause = 135400
				if same:
					if evidence: old_state = state_digest()
					sea_survey()
					fired(true)
		"pulse":
			# 净化之剑
			if rank>=4:
				tier = 4
				clause = 135402
				if same and (tag=="initial" and p.status(f,"lift") and use("judgement")):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()
		"status":
			# 净化之剑
			if rank>=4:
				tier = 4
				clause = 135403
				if same and (p.status(f,"lift") and use("judgement")):
					if evidence: old_state = state_digest()
					ph(f,60)
					fired()


# 归溟幽灵鲨
func _char_1023_ghost2(key: String) -> void:
	match key:
		"switch":
			# 生存的技巧
			if rank>=2:
				tier = 2
				clause = 136200
				if same and (tag=="doll"):
					if evidence: old_state = state_digest()
					flag("doll")
					fired()
			# 阿戈尔的深邃
			if rank>=4:
				tier = 4
				clause = 136400
				if same and (tag=="doll"):
					if evidence: old_state = state_digest()
					boost(party("abyss"),"hp",15,3.)
					fired()
		"tick":
			# 生存的技巧
			if rank>=2:
				tier = 2
				clause = 136201
				if same and (m.doll_until<=now and use("doll")):
					if evidence: old_state = state_digest()
					exchange_hp()
					fired()
		"lethal":
			# 生存的渴望
			if rank>=3:
				tier = 3
				clause = 136300
				if same and (x.hostile and not m.used_puppet and once()):
					if evidence: old_state = state_digest()
					prevent()
					m["doll_due"]=now+1.
					fired()
			# 生存的渴望
			if rank>=3:
				tier = 3
				clause = 136301
				if same and (m.has("doll_due")):
					if evidence: old_state = state_digest()
					prevent()
					fired()


# 黑键
func _char_4046_ebnhlz(key: String) -> void:
	match key:
		"pulse":
			# 渐快急板
			if rank>=2:
				tier = 2
				clause = 137200
				if same and (tag=="bank" and x.index==0):
					if evidence: old_state = state_digest()
					set_x("val",power()*.6)
					after(.08,"ar",f,60)
					fired()
			# 倚音
			if rank>=4:
				tier = 4
				clause = 137400
				if same and (tag=="bank" and alone(f)):
					if evidence: old_state = state_digest()
					after(.03,"ar",f,15)
					fired()
		"tick":
			# 荒芜回响
			if rank>=3:
				tier = 3
				clause = 137300
				if same:
					if evidence: old_state = state_digest()
					after_image()
					fired(true)


# 多萝西
func _char_4048_doroth(key: String) -> void:
	match key:
		"blast":
			# 危险目标清除
			if rank>=2:
				tier = 2
				clause = 138200
				if same and (tag=="mine" and count_hits()==1):
					if evidence: old_state = state_digest()
					status(f,"reduceArmor",2.,15)
					fired()
			# 流沙区域生成
			if rank>=3:
				tier = 3
				clause = 138300
				if same and (tag=="mine" and count_hits()>0):
					if evidence: old_state = state_digest()
					inflict(line_hits(),"bind",1. if count_hits()==1 else .4)
					fired()
			# 梦想家
			if rank>=4:
				tier = 4
				clause = 138400
				if same and (tag=="mine"):
					if evidence: old_state = state_digest()
					inc("mines",5)
					fired()
		"aura":
			# 梦想家
			if rank>=4:
				tier = 4
				clause = 138401
				if same and (val("mines")>0):
					if evidence: old_state = state_digest()
					aura(m,"atk",val("mines")*2)
					fired()
		"shot":
			# 梦想家
			if rank>=4:
				tier = 4
				clause = 138402
				if same and (not skill and val("mines")==5):
					if evidence: old_state = state_digest()
					detonate_near()
					fired()


# 鸿雪
func _char_4055_bgsnow(key: String) -> void:
	match key:
		"shot":
			# 抑扬格
			if rank>=2:
				tier = 2
				clause = 139200
				if same and (use("heavy")):
					if evidence: old_state = state_digest()
					set_x("val",130.)
					fired()
		"volley":
			# 抑扬格
			if rank>=2:
				tier = 2
				clause = 139201
				if same and (not skill and count_hits()>0 and cycle_target("writer",3)):
					if evidence: old_state = state_digest()
					flag("heavy")
					fired()
		"spawn":
			# 点题
			if rank>=3:
				tier = 3
				clause = 139300
				if same and (tag=="pet" and once(o)):
					if evidence: old_state = state_digest()
					dual(ahead(2.,1.,o),"ph",35,3)
					fired()
		"pet":
			# 弱点速记
			if rank>=4:
				tier = 4
				clause = 139400
				if same:
					if evidence: old_state = state_digest()
					mark(f,"type",3.)
					fired()
			# 弱点速记
			if rank>=4:
				tier = 4
				clause = 139401
				if same and (near(o,1.)):
					if evidence: old_state = state_digest()
					mark(f,"ink",3.)
					fired()
		"deal":
			# 弱点速记
			if rank>=4:
				tier = 4
				clause = 139402
				if not same and (marked(f,"type") and physical()):
					if evidence: old_state = state_digest()
					set_x("pen",20. if eat(f,"ink") else 15.)
					fired()


# 百炼嘉维尔
func _char_1026_gvial2(key: String) -> void:
	match key:
		"shot":
			# 精准痛击
			if rank>=2:
				tier = 2
				clause = 140200
				if same:
					if evidence: old_state = state_digest()
					keep("swipe",0.)
					fired(true)
		"hit":
			# 精准痛击
			if rank>=2:
				tier = 2
				clause = 140201
				if same and (not skill and contact):
					if evidence: old_state = state_digest()
					keep("swipe",getv("swipe")+raw)
					fired(true)
		"volley":
			# 精准痛击
			if rank>=2:
				tier = 2
				clause = 140202
				if same and (not skill and contact and count_hits()>=2):
					if evidence: old_state = state_digest()
					carry_hit("swipe",15)
					fired()
		"touch":
			# 链锯强袭
			if rank>=3:
				tier = 3
				clause = 140300
				if same:
					if evidence: old_state = state_digest()
					drag_to(close_to(f,1.,"!blocked"),f)
					fired()
		"heal":
			# 医学背景
			if rank>=4:
				tier = 4
				clause = 140400
				if (is_same(u,m) and raw>0. and before(m)<.5):
					if evidence: old_state = state_digest()
					shield(m,minf(raw*.2,m.hp_max*.1),3.,"ph")
					fired()
		"cure":
			# 医学背景
			if rank>=4:
				tier = 4
				clause = 140401
				if (is_same(u,m) and raw>0. and before(m)<.5):
					if evidence: old_state = state_digest()
					shield(m,minf(raw*.2,m.hp_max*.1),3.,"ph")
					fired()


# 玛恩纳
func _char_4064_mlynar(key: String) -> void:
	match key:
		"hurt":
			# 未声张的怒火
			if rank>=2:
				tier = 2
				clause = 141200
				if same and (not skill and has_target(f) and single()):
					if evidence: old_state = state_digest()
					shield(m,m.hp_max*.05)
					fired()
			# 无动于衷
			if rank>=4:
				tier = 4
				clause = 141401
				if (matches(a,"horse") and has_target(f) and delay(1.,f)):
					if evidence: old_state = state_digest()
					pure_hit(f,15)
					fired()
		"cast":
			# 未声张的怒火
			if rank>=2:
				tier = 2
				clause = 141201
				if same:
					if evidence: old_state = state_digest()
					erase_barrier()
					fired()
		"kill":
			# 未宽解的悲哀
			if rank>=3:
				tier = 3
				clause = 141300
				if same and (skill):
					if evidence: old_state = state_digest()
					flag("glory")
					fired()
		"finish":
			# 未宽解的悲哀
			if rank>=3:
				tier = 3
				clause = 141301
				if same and (use("glory")):
					if evidence: old_state = state_digest()
					m["held_blade"]=10.
					fired()
		"aura":
			# 无动于衷
			if rank>=4:
				tier = 4
				clause = 141400
				if same:
					if evidence: old_state = state_digest()
					aura(m,"taunt",1)
					fired()


# 白铁
func _char_4072_ironmn(key: String) -> void:
	match key:
		"pulse":
			# 极致火力
			if rank>=2:
				tier = 2
				clause = 142200
				if same and (tag=="cannon"):
					if evidence: old_state = state_digest()
					mark(u,"cannon")
					fired()
			# 高效补给
			if rank>=3:
				tier = 3
				clause = 142300
				if same and (tag=="cannon" and delay(3.,u)):
					if evidence: old_state = state_digest()
					sp(u)
					fired()
		"hit":
			# 极致火力
			if rank>=2:
				tier = 2
				clause = 142201
				if (eat(a,"cannon")):
					if evidence: old_state = state_digest()
					ph(f,20)
					fired()
		"petDie":
			# 节约经费
			if rank>=4:
				tier = 4
				clause = 142400
				if same and (not x.expired and near(o,1.5) and roll(70.)):
					if evidence: old_state = state_digest()
					inc("supply",3)
					fired()
		"tick":
			# 节约经费
			if rank>=4:
				tier = 4
				clause = 142401
				if same and (val("supply")>0):
					if evidence: old_state = state_digest()
					spend_package()
					fired()


# 伺夜
func _char_427_vigil(key: String) -> void:
	match key:
		"tick":
			# 领袖的呼唤
			if rank>=2:
				tier = 2
				clause = 143200
				if same and (not skill and m.charge>=1. and single()):
					if evidence: old_state = state_digest()
					fill_pack()
					fired()
			# 领袖的呼唤
			if rank>=2:
				tier = 2
				clause = 143202
				if same and (m.charge>=1.):
					if evidence: old_state = state_digest()
					flag("full")
					fired(true)
		"cast":
			# 领袖的呼唤
			if rank>=2:
				tier = 2
				clause = 143201
				if same and (single("start") and not has("full")):
					if evidence: old_state = state_digest()
					fill_pack()
					fired()
		"finish":
			# 领袖的呼唤
			if rank>=2:
				tier = 2
				clause = 143203
				if same:
					if evidence: old_state = state_digest()
					use("full")
					fired(true)
		"exec":
			# 领袖的馈赠
			if rank>=3:
				tier = 3
				clause = 143300
				if same and (tag=="pet" and delay(3.)):
					if evidence: old_state = state_digest()
					pet_restore(o,15)
					sp(lack("team"))
					fired()
		"contactPet":
			# 狼群天性
			if rank>=4:
				tier = 4
				clause = 143400
				if same:
					if evidence: old_state = state_digest()
					mark(f,"pack",.25)
					fired(true)
		"hit":
			# 狼群天性
			if rank>=4:
				tier = 4
				clause = 143401
				if same and (marked(f,"pack") and x.basic and delay(2.,f)):
					if evidence: old_state = state_digest()
					mark(f,"rip",2.)
					fired()
		"deal":
			# 狼群天性
			if rank>=4:
				tier = 4
				clause = 143402
				if same and (marked(f,"rip")):
					if evidence: old_state = state_digest()
					set_x("pen",20.)
					fired()
