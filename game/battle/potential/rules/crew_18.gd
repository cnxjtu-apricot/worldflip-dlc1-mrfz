extends "res://battle/potential/reserve.gd"
## 由潜能行动.tsv 编译。请修改行动表后重建。

func run(key: String) -> void:
	match index:
		288: _char_436_whispr(key)
		289: _char_1001_amiya2(key)
		290: _char_451_robin(key)
		291: _char_214_kafka(key)
		292: _char_338_iris(key)
		293: _char_402_tuye(key)
		294: _char_1011_lava2(key)
		295: _char_455_nothin(key)
		296: _char_459_tachak(key)
		297: _char_457_blitz(key)
		298: _char_458_rfrost(key)
		299: _char_304_zebra(key)
		300: _char_363_toddi(key)
		301: _char_475_akafyu(key)
		302: _char_369_bena(key)
		303: _char_478_kirara(key)


# 絮雨
func _char_436_whispr(key: String) -> void:
	match key:
		"tick":
			# 生命塔台
			if rank>=2:
				tier = 2
				clause = 288200
				if same and (period(1.)):
					if evidence: old_state = state_digest()
					resistance_care()
					fired()
			# 移动塔台
			if rank>=4:
				tier = 4
				clause = 288401
				if same:
					if evidence: old_state = state_digest()
					carry_remedy()
					fired(true)
		"heal":
			# 定向诊断
			if rank>=3:
				tier = 3
				clause = 288300
				if same and (raw>0. and has("splash")):
					if evidence: old_state = state_digest()
					extra_remedy()
					fired()
			# 定向诊断
			if rank>=3:
				tier = 3
				clause = 288301
				if same and (raw>0. and every(3)):
					if evidence: old_state = state_digest()
					flag("splash")
					fired()
			# 移动塔台
			if rank>=4:
				tier = 4
				clause = 288400
				if same and (skill):
					if evidence: old_state = state_digest()
					mark(u,"left",3.)
					fired()


# 阿米娅(近卫)
func _char_1001_amiya2(key: String) -> void:
	match key:
		"cast":
			# 青色怒火
			if rank>=2:
				tier = 2
				clause = 289200
				if same:
					if evidence: old_state = state_digest()
					tag_each(party(),"flame")
					fired()
		"incoming":
			# 青色怒火
			if rank>=2:
				tier = 2
				clause = 289201
				if (skill and not arts and eat(a,"flame")):
					if evidence: old_state = state_digest()
					alter(80.)
					fired()
		"tick":
			# 影霄·奔夜
			if rank>=3:
				tier = 3
				clause = 289300
				if same:
					if evidence: old_state = state_digest()
					travel_counter(420.,"night",1)
					fired(true)
		"shot":
			# 影霄·奔夜
			if rank>=3:
				tier = 3
				clause = 289301
				if same and (contact and take("night")):
					if evidence: old_state = state_digest()
					alter(70.)
					set_x("run")
					fired()
		"touch":
			# 影霄·奔夜
			if rank>=3:
				tier = 3
				clause = 289302
				if same and (x.get("shot",{}).get("run",false)):
					if evidence: old_state = state_digest()
					ar(f,70.)
					boon("evade",40.,1.,1)
					fired()
		"kill":
			# 领队回响
			if rank>=4:
				tier = 4
				clause = 289400
				if same and (skill):
					if evidence: old_state = state_digest()
					extend(1.,3.)
					fired()


# 罗宾
func _char_451_robin(key: String) -> void:
	match key:
		"deploy":
			# “夹子”专家
			if rank>=2:
				tier = 2
				clause = 290200
				if same:
					if evidence: old_state = state_digest()
					spring_trap()
					fired()
			# 束缚“夹子”
			if rank>=3:
				tier = 3
				clause = 290300
				if same:
					if evidence: old_state = state_digest()
					m["bind_trap"]=true
					bind_trap()
					fired()
		"volley":
			# “夹子”专家
			if rank>=2:
				tier = 2
				clause = 290201
				if same and (not skill and count_hits()>0 and every(4)):
					if evidence: old_state = state_digest()
					spring_trap()
					fired()
		"device":
			# 束缚“夹子”
			if rank>=3:
				tier = 3
				clause = 290301
				if same and (tag=="mine" and o.get("config",{}).get("trap",false)):
					if evidence: old_state = state_digest()
					o.config["bind"]=1.
					o.config["dmg"]=150.
					fired()
		"push":
			# 交替设伏
			if rank>=4:
				tier = 4
				clause = 290400
				if same:
					if evidence: old_state = state_digest()
					knock_trap()
					fired()


# 卡夫卡
func _char_214_kafka(key: String) -> void:
	match key:
		"cast":
			# 注意力误导
			if rank>=2:
				tier = 2
				clause = 291200
				if same:
					if evidence: old_state = state_digest()
					m["no_meet"]=true
					flag("hide")
					fired()
		"aura":
			# 注意力误导
			if rank>=2:
				tier = 2
				clause = 291201
				if same and (skill and has("hide")):
					if evidence: old_state = state_digest()
					aura(m,"hidden",1.)
					fired()
		"hit":
			# 注意力误导
			if rank>=2:
				tier = 2
				clause = 291202
				if same:
					if evidence: old_state = state_digest()
					use("hide")
					fired(true)
		"finish":
			# 注意力误导
			if rank>=2:
				tier = 2
				clause = 291203
				if same:
					if evidence: old_state = state_digest()
					m.erase("no_meet")
					fired(true)
		"deploy":
			# 怪异魔方
			if rank>=3:
				tier = 3
				clause = 291300
				if same and (battle()):
					if evidence: old_state = state_digest()
					inflict(around(m,1.,"ground"),"sleep",1.)
					tag_each(around(m,1.,"ground"),"box")
					fired()
		"tick":
			# 怪异魔方
			if rank>=3:
				tier = 3
				clause = 291301
				if same:
					if evidence: old_state = state_digest()
					wake_cube()
					fired(true)
		"pulse":
			# 合拢剪口
			if rank>=4:
				tier = 4
				clause = 291400
				if same and (tag=="field"):
					if evidence: old_state = state_digest()
					dual_cut()
					fired()


# 爱丽丝
func _char_338_iris(key: String) -> void:
	match key:
		"pulse":
			# 封印的宝盒
			if rank>=2:
				tier = 2
				clause = 292200
				if same and (tag=="bank" and x.index==0 and m.bank>=2):
					if evidence: old_state = state_digest()
					mark(f,"stamp",1.)
					fired()
			# 封印的宝盒
			if rank>=2:
				tier = 2
				clause = 292201
				if same and (tag=="bank" and x.index in [1,2] and marked(f,"stamp")):
					if evidence: old_state = state_digest()
					ar(f,20.)
					fired()
		"shot":
			# 童话守卫者
			if rank>=3:
				tier = 3
				clause = 292300
				if same and (not skill and m.bank==0 and foes().size()==1):
					if evidence: old_state = state_digest()
					alter(55.)
					after(.15,"ar",f,55.)
					fired()
		"tick":
			# 醒梦收束
			if rank>=4:
				tier = 4
				clause = 292400
				if same and (not skill and not foes("range sleep").is_empty()):
					if evidence: old_state = state_digest()
					tag_each(foes("range sleep"),"awakening",.32)
					fired()
		"aim":
			# 醒梦收束
			if rank>=4:
				tier = 4
				clause = 292401
				if same and (m.bank>0):
					if evidence: old_state = state_digest()
					aim_mark("awakening",true)
					fired()


# 图耶
func _char_402_tuye(key: String) -> void:
	match key:
		"offer":
			# 蓄水
			if rank>=2:
				tier = 2
				clause = 293200
				if same:
					if evidence: old_state = state_digest()
					bottle_full()
					fired()
		"heal":
			# 蓄水
			if rank>=2:
				tier = 2
				clause = 293201
				if same and (raw>0.):
					if evidence: old_state = state_digest()
					keep("treated",now)
					fired(true)
			# 水流环
			if rank>=3:
				tier = 3
				clause = 293300
				if same and (use("bottle")):
					if evidence: old_state = state_digest()
					shield(u,power()*.6,3.)
					fired()
			# 应急水环
			if rank>=4:
				tier = 4
				clause = 293400
				if same and (skill and m.aid_left<=0 and single()):
					if evidence: old_state = state_digest()
					shield(u,power()*.8,2.)
					fired()


# 炎狱炎熔
func _char_1011_lava2(key: String) -> void:
	match key:
		"deploy":
			# 咒术阵线
			if rank>=2:
				tier = 2
				clause = 294200
				if same and (battle()):
					if evidence: old_state = state_digest()
					add_casters()
					fired()
			# 咒术阵线
			if rank>=2:
				tier = 2
				clause = 294201
				if not same and (role(a,"术师") and battle("new")):
					if evidence: old_state = state_digest()
					sp(a)
					fired()
		"volley":
			# 焰淬匕首
			if rank>=3:
				tier = 3
				clause = 294300
				if same and (not skill and count_hits()==1 and delay(2.)):
					if evidence: old_state = state_digest()
					dagger()
					fired()
		"leave":
			# 引火归队
			if rank>=4:
				tier = 4
				clause = 294400
				if not same and (skill and a._serial==m.get("twin_id",-1) and single()):
					if evidence: old_state = state_digest()
					pass_flame()
					fired()


# 乌有
func _char_455_nothin(key: String) -> void:
	match key:
		"tick":
			# 出其不意
			if rank>=2:
				tier = 2
				clause = 295200
				if same and (now-getv("attack",m.since)>=2. and not has("ambush")):
					if evidence: old_state = state_digest()
					flag("ambush")
					fired()
		"shot":
			# 出其不意
			if rank>=2:
				tier = 2
				clause = 295201
				if same:
					if evidence: old_state = state_digest()
					keep("attack",now)
					fired(true)
			# 出其不意
			if rank>=2:
				tier = 2
				clause = 295202
				if same and (contact and use("ambush")):
					if evidence: old_state = state_digest()
					alter(150.)
					set_x("ambush")
					fired()
		"touch":
			# 出其不意
			if rank>=2:
				tier = 2
				clause = 295203
				if same and (x.get("shot",{}).get("ambush",false)):
					if evidence: old_state = state_digest()
					stun(f,.7)
					fired()
		"hurt":
			# 知难而退
			if rank>=3:
				tier = 3
				clause = 295300
				if same and (hp()<.2 and battle()):
					if evidence: old_state = state_digest()
					respite()
					fired()
		"cast":
			# 知机
			if rank>=4:
				tier = 4
				clause = 295400
				if same and (hp()<.2 and m.live.has("dodge")):
					if evidence: old_state = state_digest()
					respite()
					fired()


# 战车
func _char_459_tachak(key: String) -> void:
	match key:
		"deploy":
			# 重火力
			if rank>=2:
				tier = 2
				clause = 296200
				if same:
					if evidence: old_state = state_digest()
					m["barrel"]=true
					fired()
			# 重火力
			if rank>=2:
				tier = 2
				clause = 296202
				if same and (war.erase("fallen")):
					if evidence: old_state = state_digest()
					m["hold_fire"]=now+1.
					fired()
		"death":
			# 重火力
			if rank>=2:
				tier = 2
				clause = 296201
				if same:
					if evidence: old_state = state_digest()
					war["fallen"]=true
					fired()
		"touch":
			# 重火力
			if rank>=2:
				tier = 2
				clause = 296203
				if same and (not skill):
					if evidence: old_state = state_digest()
					ph(through(f,1.,1.,"ground"),70.)
					fired()
			# 燃烧榴弹
			if rank>=3:
				tier = 3
				clause = 296300
				if same and (not skill and use("fire")):
					if evidence: old_state = state_digest()
					site_charge()
					fired()
			# 燃烧榴弹
			if rank>=3:
				tier = 3
				clause = 296301
				if same and (not skill and cycle_target("hotshot",2)):
					if evidence: old_state = state_digest()
					flag("fire")
					fired()
		"tick":
			# 燃烧榴弹
			if rank>=3:
				tier = 3
				clause = 296302
				if same:
					if evidence: old_state = state_digest()
					cook_ground()
					fired(true)
		"hit":
			# 区域压制
			if rank>=4:
				tier = 4
				clause = 296400
				if same and (skill):
					if evidence: old_state = state_digest()
					extra_bullet()
					fired()


# 闪击
func _char_457_blitz(key: String) -> void:
	match key:
		"aim":
			# 持盾射击
			if rank>=2:
				tier = 2
				clause = 297200
				if same:
					if evidence: old_state = state_digest()
					focus(aim_for("stun"))
					fired()
		"deal":
			# 持盾射击
			if rank>=2:
				tier = 2
				clause = 297201
				if same and (condition(f,"stun")):
					if evidence: old_state = state_digest()
					alter(140.)
					fired()
		"hurt":
			# 闪光护盾
			if rank>=3:
				tier = 3
				clause = 297300
				if same and (war.get("flashes",0)<4 and not has("stun") and every(2)):
					if evidence: old_state = state_digest()
					flag("stun")
					fired()
		"touch":
			# 闪光护盾
			if rank>=3:
				tier = 3
				clause = 297301
				if same and (use("stun")):
					if evidence: old_state = state_digest()
					stun_shield()
					war["flashes"]=war.get("flashes",0)+1
					fired()
		"cast":
			# 掩体推进
			if rank>=4:
				tier = 4
				clause = 297400
				if same and (rear_post()):
					if evidence: old_state = state_digest()
					flag("shield",m.duration)
					fired()
		"incoming":
			# 掩体推进
			if rank>=4:
				tier = 4
				clause = 297401
				if same and (skill and not arts and (at-origin).dot(face)>0. and use("shield")):
					if evidence: old_state = state_digest()
					dodge()
					fired()
		"finish":
			# 掩体推进
			if rank>=4:
				tier = 4
				clause = 297402
				if same:
					if evidence: old_state = state_digest()
					use("shield")
					fired(true)


# 霜华
func _char_458_rfrost(key: String) -> void:
	match key:
		"tick":
			# 迎宾踏垫
			if rank>=2:
				tier = 2
				clause = 298200
				if same:
					if evidence: old_state = state_digest()
					refill_mat()
					fired()
			# 伏击接棒
			if rank>=4:
				tier = 4
				clause = 298401
				if same:
					if evidence: old_state = state_digest()
					shoot_captive()
					fired(true)
		"blast":
			# 陷阱部署
			if rank>=3:
				tier = 3
				clause = 298300
				if same and (tag=="mine" and has_target(f)):
					if evidence: old_state = state_digest()
					ph(f,160.)
					stun(f,.7)
					fired()
			# 伏击接棒
			if rank>=4:
				tier = 4
				clause = 298400
				if same and (tag=="mine" and has_target(f) and not view(f)):
					if evidence: old_state = state_digest()
					mark(f,"mat",1.)
					fired()


# 暴雨
func _char_304_zebra(key: String) -> void:
	match key:
		"aura":
			# 条纹迷彩
			if rank>=2:
				tier = 2
				clause = 299200
				if same:
					if evidence: old_state = state_digest()
					aura(m,"dodge",20.)
					share(party("post",1.),"dodge",20.)
					fired()
		"hurt":
			# 应急迷彩
			if rank>=3:
				tier = 3
				clause = 299300
				if same and (delay(3.)):
					if evidence: old_state = state_digest()
					hide_hurt()
					fired()
		"tick":
			# 掩护交班
			if rank>=4:
				tier = 4
				clause = 299400
				if same and (skill):
					if evidence: old_state = state_digest()
					cloak_watch()
					fired()


# 熔泉
func _char_363_toddi(key: String) -> void:
	match key:
		"hit":
			# 火热直觉
			if rank>=2:
				tier = 2
				clause = 300200
				if same and (eat(f,"brand")):
					if evidence: old_state = state_digest()
					ph(f,40.)
					fired()
			# 火热直觉
			if rank>=2:
				tier = 2
				clause = 300201
				if same and (f.get("sarkaz",false) and once(f)):
					if evidence: old_state = state_digest()
					mark(f,"brand",2.)
					fired()
		"shot":
			# 信号矢
			if rank>=3:
				tier = 3
				clause = 300300
				if same and (has_target(f) and every(2)):
					if evidence: old_state = state_digest()
					signal_arrow()
					fired()
		"aim":
			# 信号矢
			if rank>=3:
				tier = 3
				clause = 300301
				if not same:
					if evidence: old_state = state_digest()
					aim_mark("beacon")
					fired()
		"kill":
			# 信号引爆
			if rank>=4:
				tier = 4
				clause = 300400
				if (marked(f,"beacon")):
					if evidence: old_state = state_digest()
					last_bolt()
					fired()


# 赤冬
func _char_475_akafyu(key: String) -> void:
	match key:
		"aura":
			# 信影流·羽飞
			if rank>=2:
				tier = 2
				clause = 301200
				if same and (hp()<.5):
					if evidence: old_state = state_digest()
					aura(m,"haste",25.)
					fired()
		"shot":
			# 信影流·雷刀之势
			if rank>=3:
				tier = 3
				clause = 301300
				if same and (contact and hp()<.5 and every(3)):
					if evidence: old_state = state_digest()
					cut_free()
					fired()
		"block":
			# 十字返斩
			if rank>=4:
				tier = 4
				clause = 301400
				if same and (tag=="barrier" and x.broke):
					if evidence: old_state = state_digest()
					flag("second")
					fired()
		"touch":
			# 十字返斩
			if rank>=4:
				tier = 4
				clause = 301401
				if same and (use("second")):
					if evidence: old_state = state_digest()
					ph(f,50.)
					fired()


# 贝娜
func _char_369_bena(key: String) -> void:
	match key:
		"switch":
			# 贝娜的量角器
			if rank>=2:
				tier = 2
				clause = 302200
				if same and (tag=="doll"):
					if evidence: old_state = state_digest()
					other_copy()
					fired()
			# 替身修剪
			if rank>=4:
				tier = 4
				clause = 302402
				if same and (tag=="doll" and x.skill and use("paid")):
					if evidence: old_state = state_digest()
					stitch_scissors()
					fired()
		"incoming":
			# 贝娜的量角器
			if rank>=2:
				tier = 2
				clause = 302201
				if same and (m.doll_until>now and use("fabric")):
					if evidence: old_state = state_digest()
					alter(60.)
					fired()
		"hit":
			# 贝娜的量角器
			if rank>=2:
				tier = 2
				clause = 302202
				if same and (m.doll_until>now and arts and x.basic):
					if evidence: old_state = state_digest()
					flag("fabric",m.doll_until-now)
					fired()
		"shot":
			# 奋力修剪
			if rank>=3:
				tier = 3
				clause = 302300
				if same and (contact and m.doll_until<=now and hp()>.5 and every(3)):
					if evidence: old_state = state_digest()
					double_cut()
					fired()
		"deal":
			# 奋力修剪
			if rank>=3:
				tier = 3
				clause = 302301
				if same and (x.get("shot",{}).get("tailor",false)):
					if evidence: old_state = state_digest()
					set_x("pen",25.)
					fired()
		"cast":
			# 替身修剪
			if rank>=4:
				tier = 4
				clause = 302400
				if same:
					if evidence: old_state = state_digest()
					use("paid")
					fired(true)
		"resource":
			# 替身修剪
			if rank>=4:
				tier = 4
				clause = 302401
				if same and (tag=="sacrifice" and raw>0.):
					if evidence: old_state = state_digest()
					flag("paid")
					fired()
		"touch":
			# 替身修剪
			if rank>=4:
				tier = 4
				clause = 302403
				if same and (m.doll_until>now and use("piece")):
					if evidence: old_state = state_digest()
					ar(f,100.)
					fired()


# 绮良
func _char_478_kirara(key: String) -> void:
	match key:
		"deploy":
			# 离群独守
			if rank>=2:
				tier = 2
				clause = 303200
				if same:
					if evidence: old_state = state_digest()
					m["regen_replaced"]=true
					fired()
		"tick":
			# 离群独守
			if rank>=2:
				tier = 2
				clause = 303201
				if same and (period(1.)):
					if evidence: old_state = state_digest()
					self_life((3. if party("other",1.).is_empty() else 1.)*(2. if skill else 1.))
					fired()
		"touch":
			# 锚击
			if rank>=3:
				tier = 3
				clause = 303300
				if (linked(a) and every(3)):
					if evidence: old_state = state_digest()
					flag("echo")
					fired()
		"shot":
			# 锚击
			if rank>=3:
				tier = 3
				clause = 303301
				if same and (not skill and use("echo")):
					if evidence: old_state = state_digest()
					set_x("echo")
					fired()
		"hit":
			# 锚击
			if rank>=3:
				tier = 3
				clause = 303302
				if same and (x.get("shot",{}).get("echo",false) and round_once(f)):
					if evidence: old_state = state_digest()
					ar(f,60.)
					fired()
		"cast":
			# 独守锚点
			if rank>=4:
				tier = 4
				clause = 303400
				if same and (party("other",1.).is_empty()):
					if evidence: old_state = state_digest()
					after(1.,"pulse",m,75.,"echo")
					fired()
		"timer":
			# 独守锚点
			if rank>=4:
				tier = 4
				clause = 303401
				if same and (tag=="echo"):
					if evidence: old_state = state_digest()
					zone(site_point(),1.5,75.,"ar","ground")
					fired()
