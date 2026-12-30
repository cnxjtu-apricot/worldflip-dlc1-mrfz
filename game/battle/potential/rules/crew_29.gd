extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		464: _char_611_acnipe(key)
		465: _char_612_accast(key)
		466: _char_613_acmedc(key)
		467: _char_614_acsupo(key)
		468: _char_615_acspec(key)
		469: _char_616_pithst(key)
		470: _char_617_sharp2(key)
		471: _char_512_aprot(key)
		472: _char_618_acrbot(key)


# Stormeye(卫戍协议)
func _char_611_acnipe(key: String) -> void:
	match key:
		"movement":
			# 风雨欲来
			if rank>=2:
				tier = 2
				clause = 464200
				if same:
					if evidence: old_state = state_digest()
					sniper_wait()
					fired()
		"hit":
			# 风雨欲来
			if rank>=2:
				tier = 2
				clause = 464201
				if same and (x.basic):
					if evidence: old_state = state_digest()
					use("quiet")
					fired(true)
			# 合一
			if rank>=4:
				tier = 4
				clause = 464401
				if not same and (role(a,"狙击") and eat(f,"near_exit")):
					if evidence: old_state = state_digest()
					fellow_arrow()
					fired()
		"deal":
			# 破空
			if rank>=3:
				tier = 3
				clause = 464300
				if same and (skill and x.basic and p.flying(f) and x.shot.get("pulse_no",0)==0 and round_once(f)):
					if evidence: old_state = state_digest()
					set_x("pen",30.)
					fired()
		"volley":
			# 合一
			if rank>=4:
				tier = 4
				clause = 464400
				if same and (skill):
					if evidence: old_state = state_digest()
					third_assignment()
					fired()


# Pith(卫戍协议)
func _char_612_accast(key: String) -> void:
	match key:
		"deal":
			# 授法
			if rank>=2:
				tier = 2
				clause = 465200
				if not same and (role(a,"术师") and x.basic and near(a,1.) and delay(2.,a)):
					if evidence: old_state = state_digest()
					set_x("res_pen",10.)
					fired()
		"shot":
			# 书我所书
			if rank>=3:
				tier = 3
				clause = 465300
				if same:
					if evidence: old_state = state_digest()
					use("impact")
					fired(true)
			# 群体咏唱
			if rank>=4:
				tier = 4
				clause = 465401
				if (eat(a,"tempo")):
					if evidence: old_state = state_digest()
					skill_recipient(a,.8)
					fired()
		"blast":
			# 书我所书
			if rank>=3:
				tier = 3
				clause = 465301
				if same and (skill):
					if evidence: old_state = state_digest()
					overlap()
					fired()
		"pulse":
			# 群体咏唱
			if rank>=4:
				tier = 4
				clause = 465400
				if same and (tag=="opening" and x.n>=3):
					if evidence: old_state = state_digest()
					chant_team()
					fired()


# Touch(卫戍协议)
func _char_613_acmedc(key: String) -> void:
	match key:
		"death":
			# 超脱
			if rank>=2:
				tier = 2
				clause = 466200
				if not same and (view(a,skill)):
					if evidence: old_state = state_digest()
					sp(m,2.)
					fired()
			# 医师协作
			if rank>=4:
				tier = 4
				clause = 466400
				if not same and (view(a,skill)):
					if evidence: old_state = state_digest()
					sp(ally("other 医疗 range charge","sp"))
					fired()
		"pulse":
			# 慨赠
			if rank>=3:
				tier = 3
				clause = 466300
				if same and (tag=="urgent" and single()):
					if evidence: old_state = state_digest()
					heal(u,50.)
					fired()


# Raidian(卫戍协议)
func _char_614_acsupo(key: String) -> void:
	match key:
		"focus":
			# 诱引
			if rank>=2:
				tier = 2
				clause = 467200
				if (tag=="locked"):
					if evidence: old_state = state_digest()
					missed_cast()
					fired()
		"shot":
			# 双声
			if rank>=3:
				tier = 3
				clause = 467300
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					set_x("add_one")
					fired()
		"status":
			# 三形
			if rank>=4:
				tier = 4
				clause = 467400
				if same and (skill and condition(f,"halt")):
					if evidence: old_state = state_digest()
					sync_chain()
					fired()


# Misery(卫戍协议)
func _char_615_acspec(key: String) -> void:
	match key:
		"aim":
			# 四维分离
			if rank>=2:
				tier = 2
				clause = 468200
				if same and (skill):
					if evidence: old_state = state_digest()
					pull_first()
					fired()
		"push":
			# 四维分离
			if rank>=2:
				tier = 2
				clause = 468201
				if same and (x.pull):
					if evidence: old_state = state_digest()
					lonely_pull()
					fired()
			# 物理服从
			if rank>=3:
				tier = 3
				clause = 468300
				if same and (raw>.001 and x.pull and single()):
					if evidence: old_state = state_digest()
					boon("dodge",60.,3.,1)
					fired()
		"next":
			# 第二切面
			if rank>=4:
				tier = 4
				clause = 468400
				if same and (tag=="double" and condition(f,"halt") and eat(f,"side")):
					if evidence: old_state = state_digest()
					halt(f,.3)
					fired()


# 盟约·辅助干员
func _char_616_pithst(key: String) -> void:
	match key:
		"hit":
			# 灼燃选项
			if rank>=2:
				tier = 2
				clause = 469200
				if same and (x.basic and condition(f,"nerve_burst")):
					if evidence: old_state = state_digest()
					sear_route()
					fired()
			# 凋亡选项
			if rank>=3:
				tier = 3
				clause = 469300
				if same and (x.basic and not x.get("chose_ember",false) and condition(f,"nerve_burst") and marked(f,"combust")):
					if evidence: old_state = state_digest()
					explosive_marks(f,"eclipse")
					fired()
			# 调和齐射
			if rank>=4:
				tier = 4
				clause = 469401
				if not same and (linked(a) and marked(f,"route") and use("route_next")):
					if evidence: old_state = state_digest()
					iterate_marker()
					fired()
		"volley":
			# 调和齐射
			if rank>=4:
				tier = 4
				clause = 469400
				if same and (skill and count_hits()==2):
					if evidence: old_state = state_digest()
					relay_markers()
					fired()


# 领主·Sharp
func _char_617_sharp2(key: String) -> void:
	match key:
		"volley":
			# 陷阵
			if rank>=2:
				tier = 2
				clause = 470200
				if same and (skill and count_hits()>=2):
					if evidence: old_state = state_digest()
					flag("cut")
					fired()
			# 双线支援
			if rank>=4:
				tier = 4
				clause = 470400
				if same and (skill and count_hits()==2):
					if evidence: old_state = state_digest()
					sword_marks()
					fired()
		"touch":
			# 陷阵
			if rank>=2:
				tier = 2
				clause = 470201
				if same and (not skill and use("cut")):
					if evidence: old_state = state_digest()
					ph(f,40.)
					fired()
			# 双线支援
			if rank>=4:
				tier = 4
				clause = 470401
				if not same and (linked(a) and eat(f,"linked")):
					if evidence: old_state = state_digest()
					sword_link()
					fired()
		"dodge":
			# 无声反击
			if rank>=3:
				tier = 3
				clause = 470300
				if same and (arts and skill and near(f,2.) and single()):
					if evidence: old_state = state_digest()
					ph(f,60.)
					fired()


# 暮落(集成战略)
func _char_512_aprot(key: String) -> void:
	match key:
		"volley":
			# 旧地重游
			if rank>=2:
				tier = 2
				clause = 471200
				if same and (skill and b.encounter.get("archive",false) and single("first") and count_hits()>=2):
					if evidence: old_state = state_digest()
					self_life(5.)
					fired()
			# 铁卫列阵
			if rank>=3:
				tier = 3
				clause = 471300
				if same and (skill):
					if evidence: old_state = state_digest()
					shelter_allies()
					fired()
		"targeted":
			# 退场记忆
			if rank>=4:
				tier = 4
				clause = 471400
				if same and (skill and not arts and parried()):
					if evidence: old_state = state_digest()
					per_cast["success"]=true
					fired()
		"finish":
			# 退场记忆
			if rank>=4:
				tier = 4
				clause = 471401
				if same and (per_cast.get("success",false)):
					if evidence: old_state = state_digest()
					transfer_slam()
					fired()
		"deal":
			# 退场记忆
			if rank>=4:
				tier = 4
				clause = 471402
				if not same and (contact and eat(a,"slam")):
					if evidence: old_state = state_digest()
					set_x("arts")
					fired()


# “暴躁铁皮”
func _char_618_acrbot(key: String) -> void:
	match key:
		"death":
			# 荒蛮之心
			if rank>=2:
				tier = 2
				clause = 472200
				if same:
					if evidence: old_state = state_digest()
					echo_blast(false)
					fired()
			# 泄压
			if rank>=4:
				tier = 4
				clause = 472400
				if same and (skill):
					if evidence: old_state = state_digest()
					echo_blast(true)
					fired()
		"touch":
			# 迎头正面
			if rank>=3:
				tier = 3
				clause = 472300
				if same:
					if evidence: old_state = state_digest()
					mark_blocker()
					fired()
		"targeted":
			# 迎头正面
			if rank>=3:
				tier = 3
				clause = 472301
				if (not arts and eat(f,"bulwark")):
					if evidence: old_state = state_digest()
					alter(85.)
					fired()
