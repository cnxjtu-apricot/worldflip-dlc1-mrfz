extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		400: _char_4184_dolris(key)
		401: _char_4207_branch(key)
		402: _char_394_hadiya(key)
		403: _char_4211_snhunt(key)
		404: _char_4213_skybx(key)
		405: _char_4214_cairn(key)
		406: _char_4166_varkis(key)
		407: _char_1022_flwr2(key)
		408: _char_4221_ju(key)
		409: _char_4222_taraxa(key)
		410: _char_4031_liesel(key)
		411: _char_4223_botany(key)
		412: _char_4224_turdus(key)
		413: _char_4225_tanya(key)
		414: _char_1049_catap2(key)
		415: _char_4234_pedro(key)


# 三角初华
func _char_4184_dolris(key: String) -> void:
	match key:
		"tick":
			# 谎言的假面
			if rank>=2:
				tier = 2
				clause = 400200
				if same and (not skill and period(4.)):
					if evidence: old_state = state_digest()
					heal(patient(999.,{},{},"range"),30.)
					fired()
		"supply":
			# 谎言的假面
			if rank>=2:
				tier = 2
				clause = 400201
				if same and (skill and x.has("list")):
					if evidence: old_state = state_digest()
					save_song()
					fired()
		"hurt":
			# 我思念的
			if rank>=3:
				tier = 3
				clause = 400300
				if not same and (hp(a)>0. and view(a,skill) and delay(2.,a)):
					if evidence: old_state = state_digest()
					heal(a,25.)
					fired()
		"heal":
			# 乐队和声
			if rank>=4:
				tier = 4
				clause = 400400
				if same and (skill and matches(u,"mujica") and single() and battle(u)):
					if evidence: old_state = state_digest()
					fever()
					fired()


# 折桠
func _char_4207_branch(key: String) -> void:
	match key:
		"finish":
			# 简易包扎
			if rank>=2:
				tier = 2
				clause = 401200
				if same and (not x.early and hp()>0.):
					if evidence: old_state = state_digest()
					strength_first()
					fired()
		"aura":
			# 绝境抵抗
			if rank>=3:
				tier = 3
				clause = 401300
				if same and (skill):
					if evidence: old_state = state_digest()
					aura(m,"resilience",1.)
					fired()
		"resource":
			# 脱困包扎
			if rank>=4:
				tier = 4
				clause = 401400
				if same and (skill and tag=="resist" and single()):
					if evidence: old_state = state_digest()
					early_recovery()
					fired()
		"tick":
			# 脱困包扎
			if rank>=4:
				tier = 4
				clause = 401401
				if same and (skill and has("split") and now>=getv("restore_at")):
					if evidence: old_state = state_digest()
					pay_recovery()
					fired()


# 哈蒂娅
func _char_394_hadiya(key: String) -> void:
	match key:
		"cast":
			# 荒野的后裔
			if rank>=2:
				tier = 2
				clause = 402200
				if same:
					if evidence: old_state = state_digest()
					inflict(around(m,1.,"!elite !boss"),"stun",.5)
					fired()
			# 沙地战术改良
			if rank>=3:
				tier = 3
				clause = 402300
				if same and (casts==1 and m.eq>=3 and m.erase("fortify")):
					if evidence: old_state = state_digest()
					spring_shield()
					fired()
		"cost":
			# 荒野的后裔
			if rank>=2:
				tier = 2
				clause = 402201
				if same and (tag=="equip"):
					if evidence: old_state = state_digest()
					inflict(around(m,1.,"!elite !boss"),"stun",.5)
					fired()
		"volley":
			# 拆装
			if rank>=4:
				tier = 4
				clause = 402400
				if same and (skill and m.extended and count_hits()>=3 and single()):
					if evidence: old_state = state_digest()
					m.eq=mini(5,m.eq+1)
					fired()


# 雪猎
func _char_4211_snhunt(key: String) -> void:
	match key:
		"shot":
			# 裂云一击
			if rank>=2:
				tier = 2
				clause = 403200
				if same and (skill and single()):
					if evidence: old_state = state_digest()
					wolf_mark()
					fired()
			# 强力击·β型
			if rank>=3:
				tier = 3
				clause = 403300
				if same and (not skill and every(4)):
					if evidence: old_state = state_digest()
					set_x("use_hit",150.)
					fired()
		"kill":
			# 猎兽合围
			if rank>=4:
				tier = 4
				clause = 403400
				if same and (x.get("shot",{}).get("wolf",false) and x.shot.get("pulse_no",0)==0):
					if evidence: old_state = state_digest()
					wolf_flank()
					fired()


# 天空盒
func _char_4213_skybx(key: String) -> void:
	match key:
		"hit":
			# 开门！管理局
			if rank>=2:
				tier = 2
				clause = 404200
				if same and (battle(f)):
					if evidence: old_state = state_digest()
					status(f,"silence",3.)
					mark(f,"muted",3.)
					fired()
		"shot":
			# 源石火药驾临
			if rank>=3:
				tier = 3
				clause = 404300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					set_x("bomb",1.2)
					set_x("use_hit",125.)
					fired()
		"finish":
			# 压制收尾
			if rank>=4:
				tier = 4
				clause = 404400
				if same and (x.early):
					if evidence: old_state = state_digest()
					big_bomb()
					fired()


# 响石
func _char_4214_cairn(key: String) -> void:
	match key:
		"touch":
			# 过饱和讲解
			if rank>=2:
				tier = 2
				clause = 405200
				if same:
					if evidence: old_state = state_digest()
					tick_stone()
					fired()
		"tick":
			# 过饱和讲解
			if rank>=2:
				tier = 2
				clause = 405201
				if same:
					if evidence: old_state = state_digest()
					pulse_stone()
					fired(true)
		"block":
			# 覆盖式休整
			if rank>=3:
				tier = 3
				clause = 405300
				if same and (skill and x.broke and single()):
					if evidence: old_state = state_digest()
					flag("bell",m.active_until-now)
					fired()
			# 屏障回声
			if rank>=4:
				tier = 4
				clause = 405400
				if same and (skill and x.broke and has_target(f) and single("ring")):
					if evidence: old_state = state_digest()
					nerve_bell()
					fired()
		"aura":
			# 覆盖式休整
			if rank>=3:
				tier = 3
				clause = 405301
				if same and (skill and has("bell")):
					if evidence: old_state = state_digest()
					aura(m,"hp",10.)
					fired()


# 摆渡人
func _char_4166_varkis(key: String) -> void:
	match key:
		"paddle":
			# 永志不忘
			if rank>=2:
				tier = 2
				clause = 406200
				if evidence: old_state = state_digest()
				use("ride:"+key_of(a))
				fired(true)
		"hit":
			# 永志不忘
			if rank>=2:
				tier = 2
				clause = 406201
				if (contact and (same or matches(a,"minos")) and hp(f)<=hp(a)):
					if evidence: old_state = state_digest()
					minos_swing()
					fired()
			# 奔流
			if rank>=3:
				tier = 3
				clause = 406301
				if same and (x.shot.get("triple",false)):
					if evidence: old_state = state_digest()
					x.shot["landed"]=int(x.shot.get("landed",0))+1
					fired()
		"shot":
			# 奔流
			if rank>=3:
				tier = 3
				clause = 406300
				if same and (contact and every(3)):
					if evidence: old_state = state_digest()
					set_x("triple")
					set_x("use_hit",45.)
					set_x("solo_triple")
					set_x("original_shield",m.shield)
					fired()
		"volley":
			# 渡河护盾
			if rank>=4:
				tier = 4
				clause = 406400
				if same and (x.get("triple",false) and x.get("hometown",false)):
					if evidence: old_state = state_digest()
					minos_gift()
					fired()


# 撷英调香师
func _char_1022_flwr2(key: String) -> void:
	match key:
		"aura":
			# 百里香
			if rank>=2:
				tier = 2
				clause = 407200
				if same:
					if evidence: old_state = state_digest()
					scent()
					fired()
		"heal":
			# “山中的喜悦”
			if rank>=3:
				tier = 3
				clause = 407300
				if same and (before()<.5 and single(u)):
					if evidence: old_state = state_digest()
					buff(u,"def",15.,3.)
					fired()
		"tick":
			# 余烬留香
			if rank>=4:
				tier = 4
				clause = 407400
				if same:
					if evidence: old_state = state_digest()
					scent_heal()
					fired(true)


# 矩
func _char_4221_ju(key: String) -> void:
	match key:
		"exec":
			# 墨守
			if rank>=2:
				tier = 2
				clause = 408200
				if same and (tag=="mercy"):
					if evidence: old_state = state_digest()
					mercy()
					fired()
		"shot":
			# 良弓难张
			if rank>=3:
				tier = 3
				clause = 408300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					match_halves()
					fired()
		"kill":
			# 收尾接力
			if rank>=4:
				tier = 4
				clause = 408400
				if not same and (f.get("mercy_id",-1)==serial):
					if evidence: old_state = state_digest()
					finish_mark()
					fired()
		"focus":
			# 收尾接力
			if rank>=4:
				tier = 4
				clause = 408401
				if same and (tag=="ambush" and has_target(prior("marked")) and view(prior("marked"),true)):
					if evidence: old_state = state_digest()
					set_x("target",prior("marked"))
					eat(prior("marked"),"marked")
					fired()


# 风絮
func _char_4222_taraxa(key: String) -> void:
	match key:
		"aura":
			# 定风絮
			if rank>=2:
				tier = 2
				clause = 409200
				if same:
					if evidence: old_state = state_digest()
					wind_guard()
					fired()
		"pulse":
			# 何处着
			if rank>=3:
				tier = 3
				clause = 409300
				if same and (skill and tag=="care" and single()):
					if evidence: old_state = state_digest()
					heal(ally("range heal","random"),50.)
					fired()
		"supply":
			# 扶风引路
			if rank>=4:
				tier = 4
				clause = 409400
				if same and (tag=="wings" and not ward("rider").is_empty()):
					if evidence: old_state = state_digest()
					favor(ward("rider"))
					eat(ward("rider"),"rider")
					fired()


# 复奏
func _char_4031_liesel(key: String) -> void:
	match key:
		"pulse":
			# 执棒素养
			if rank>=2:
				tier = 2
				clause = 410200
				if same and (tag=="chorus" and count_hits()>=3 and round_once()):
					if evidence: old_state = state_digest()
					alter(120.)
					fired()
		"shot":
			# 合奏起拍
			if rank>=3:
				tier = 3
				clause = 410300
				if same and (not skill and every(3)):
					if evidence: old_state = state_digest()
					set_x("bomb",1.4)
					set_x("peak")
					fired()
		"deal":
			# 合奏起拍
			if rank>=3:
				tier = 3
				clause = 410301
				if same and (main_target() and x.shot.get("peak",false)):
					if evidence: old_state = state_digest()
					alter(140.)
					fired()
		"exec":
			# 延音
			if rank>=4:
				tier = 4
				clause = 410400
				if same and (tag=="dot"):
					if evidence: old_state = state_digest()
					transfer_notes()
					fired()


# 伯塔尼
func _char_4223_botany(key: String) -> void:
	match key:
		"burst":
			# 背弃沉默
			if rank>=2:
				tier = 2
				clause = 411200
				if (tag=="corrosion" and view(f,skill)):
					if evidence: old_state = state_digest()
					inc("sounds",3)
					fired()
		"volley":
			# 背弃沉默
			if rank>=2:
				tier = 2
				clause = 411201
				if same and (count_hits()>0 and val("sounds")>0):
					if evidence: old_state = state_digest()
					rust_echo()
					fired()
		"hit":
			# 谐波破坏
			if rank>=3:
				tier = 3
				clause = 411300
				if same and (not skill and x.basic and f.get("elements",{}).get("corrosion",0.)<=0. and not condition(f,"corrosion_burst") and not marked(f,"tarnish")):
					if evidence: old_state = state_digest()
					mark(f,"tarnish")
					ar(f,40.)
					element(f,"corrosion",25.)
					fired()
		"tick":
			# 谐波破坏
			if rank>=3:
				tier = 3
				clause = 411301
				if same:
					if evidence: old_state = state_digest()
					rust_round()
					fired(true)
		"cast":
			# 回声分轨
			if rank>=4:
				tier = 4
				clause = 411400
				if same:
					if evidence: old_state = state_digest()
					flag("relay_rust",m.duration)
					fired()


# 乌啾
func _char_4224_turdus(key: String) -> void:
	match key:
		"supply":
			# 久病良医
			if rank>=2:
				tier = 2
				clause = 412200
				if same and (tag=="jump" and is_same(x.list[0],m)):
					if evidence: old_state = state_digest()
					next_song()
					fired()
			# 火钳秘咒
			if rank>=3:
				tier = 3
				clause = 412300
				if same and (tag=="" and x.has("list") and not skill and every(3)):
					if evidence: old_state = state_digest()
					m["chain_up"]=true
					fired()
			# 藏身接力
			if rank>=4:
				tier = 4
				clause = 412401
				if same and (tag=="jump"):
					if evidence: old_state = state_digest()
					mark_jump()
					fired()
		"hurt":
			# 藏身接力
			if rank>=4:
				tier = 4
				clause = 412400
				if not same and (condition(a,"hidden") and condition(a,"veil_heal") and once(str(a._serial)+":"+str(a.veil_heal_t))):
					if evidence: old_state = state_digest()
					mark(a,"camouflage",6.)
					fired()


# 裂响
func _char_4225_tanya(key: String) -> void:
	match key:
		"resource":
			# 劣质溶剂耐受
			if rank>=2:
				tier = 2
				clause = 413200
				if same and (tag=="ailment" and x.get("element","")=="corrosion"):
					if evidence: old_state = state_digest()
					arm_shield()
					fired()
		"tick":
			# 涤净
			if rank>=3:
				tier = 3
				clause = 413300
				if same and (skill and m.plates>0 and cast_interval(2.)):
					if evidence: old_state = state_digest()
					replenish(m,power()*.25)
					fired()
		"block":
			# 破甲决口
			if rank>=4:
				tier = 4
				clause = 413400
				if same and (tag=="plate" and x.broke and single()):
					if evidence: old_state = state_digest()
					corrode_circle()
					fired()


# 雷狼龙S空爆
func _char_1049_catap2(key: String) -> void:
	match key:
		"hit":
			# 斧模式变形
			if rank>=2:
				tier = 2
				clause = 414200
				if same and (skill and m.stock_used==5 and single()):
					if evidence: old_state = state_digest()
					halt(f,.5)
					fired()
			# 高压回填斩
			if rank>=3:
				tier = 3
				clause = 414301
				if same and (x.shot.get("blade",false)):
					if evidence: old_state = state_digest()
					ar(f,10.)
					fired()
		"shot":
			# 高压回填斩
			if rank>=3:
				tier = 3
				clause = 414300
				if same and (contact and not skill and every(5)):
					if evidence: old_state = state_digest()
					set_x("flurry",5)
					set_x("flurry_hit",20.)
					set_x("blade")
					fired()
		"volley":
			# 收刀回填
			if rank>=4:
				tier = 4
				clause = 414400
				if same and (skill and m.extended and count_hits()>=2 and single()):
					if evidence: old_state = state_digest()
					m.eq=mini(5,m.eq+1)
					fired()


# 佩德洛
func _char_4234_pedro(key: String) -> void:
	match key:
		"supply":
			# 掩护战术
			if rank>=2:
				tier = 2
				clause = 415200
				if same and (tag=="rescue_list"):
					if evidence: old_state = state_digest()
					shelter_aim()
					fired()
			# 后卫开路
			if rank>=4:
				tier = 4
				clause = 415400
				if same and (tag=="rescue" and view(f)):
					if evidence: old_state = state_digest()
					mark(f,"fuse")
					fired()
		"volley":
			# 标记射击
			if rank>=3:
				tier = 3
				clause = 415300
				if same and (not skill and count_hits()>0 and every(3)):
					if evidence: old_state = state_digest()
					attach_fuses()
					fired()
		"hit":
			# 标记射击
			if rank>=3:
				tier = 3
				clause = 415301
				if not same and (arts and eat(f,"fuse")):
					if evidence: old_state = state_digest()
					ar(f,60.)
					fired()
