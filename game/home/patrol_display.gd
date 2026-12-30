extends Control
## All labels reflect live counters. The battle and the party register share
## the same fighters and the same charge used to release their skills.
const Progress:=preload("res://home/patrol_progress.gd")
const Tint:=preload("res://ui/ink_tint.gdshader")
const Badge:=preload("res://roster/gallery_badge.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Marks := preload("res://ui/interface_marks.gd")
const Print := preload("res://ui/printed_screen.gd")
const Portrait := preload("res://roster/idle_portrait.gd")
const Stone := preload("res://ui/star_stone.gd").ART
const Effects := preload("res://home/patrol_effects.gd")
const LAND := preload("res://home/patrol_view.gdshader")
const CUTS := {"green":Vector2(498,620),"amber":Vector2(514,664),"frost":Vector2(486,678)}
const WHITE := Color("#fff3d8")
const HONEY := Color("#ffde7e")
const AQUA := Color("#95e7c4")
const SHADOW := Color("#081624")
var host: Control
var sky:=TextureRect.new()
var layer:=ShaderMaterial.new()
const Ribbon := preload("res://battle/native/cast_banner/prism_ribbon.png")
var _skill_plate:=Print.crop(Ribbon,Rect2(Vector2.ZERO,Ribbon.get_size()*Vector2(1.,.635)))
var _tags: Array[Control]=[]
var _title: Label
var _phase: Label
var _cash: Label
var _total: Label
var _timer: Label
var _kills: Label
var _chain: Label
var _recent: Label
var _bar: Label
var _active_id: String
var _arrive:=0.
var _flash := 0.
var _notice := 0.
var _victory := 0.
var _face: TextureRect
var _offset := .0
var _pips: Array[TextureRect]=[]
var _stone: TextureRect
var _drops: Label
var _calls: Label
var _roster: Button
var _team_mode: TextureRect
var _ink:=ShaderMaterial.new()
var _rate: Label
var _passed: Label
var _upcoming: Label
var _step_icon: TextureRect
var _advancing:=false
var _prior_rate:=0
var _first_clear:=false
var _trained_gain:=0
var _trained_at:=-10.
var _mode: Button
var _volley: Button
var _countdown: Label
var _levels: Array[Label]=[]
var _drills: Array[Button]=[]

func title(text: String,box: Rect2,sz: int,tone:=WHITE,align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var t:=Label.new()
	t.mouse_filter=MOUSE_FILTER_IGNORE
	t.text=text
	t.position=box.position
	t.size=box.size
	t.add_theme_font_override("font",Plate.display_face())
	t.add_theme_font_size_override("font_size",sz)
	t.add_theme_color_override("font_color",tone)
	t.add_theme_color_override("font_outline_color",Color("#10141fc2"))
	t.add_theme_constant_override("outline_size",5)
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.horizontal_alignment=align
	t.clip_text=true
	add_child(t)
	return t

func _image(tex: Texture2D,box: Rect2) -> TextureRect:
	var pic:=TextureRect.new()
	pic.mouse_filter=MOUSE_FILTER_IGNORE
	pic.texture=tex
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position=box.position
	pic.size=box.size
	add_child(pic)
	return pic

func _key(id: String, box: Rect2, fn: Callable, paper: String, px: int) -> Button:
	var key:=Button.new()
	key.name=id
	key.position=box.position
	key.size=box.size
	key.focus_mode=Control.FOCUS_NONE
	key.clip_text=true
	key.pressed.connect(fn)
	key.add_theme_font_size_override("font_size",px)
	Badge.tab(key,paper)
	key.add_theme_color_override("font_disabled_color",Color("#e1dbca"))
	add_child(key)
	return key

func _stamp(art: Texture2D, area: Rect2, tone: Color, description: String) -> TextureRect:
	var stamp:=_image(art,area)
	stamp.material=_ink
	stamp.self_modulate=tone
	stamp.accessibility_name=description
	return stamp

func setup(patrol: Control) -> void:
	_ink.shader=Tint
	_prior_rate=Progress.rate(patrol.app.profile)
	host=patrol
	sky.name="Passage"
	sky.mouse_filter=MOUSE_FILTER_IGNORE
	sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode=TextureRect.STRETCH_SCALE
	sky.size=Vector2(720,1280)
	sky.texture_filter=TEXTURE_FILTER_LINEAR
	layer.shader=LAND
	sky.material=layer
	host.add_child(sky)
	host.move_child(sky,0)
	name="PatrolHUD"
	mouse_filter=MOUSE_FILTER_IGNORE
	size=sky.size
	z_index=220
	host.add_child(self)
	_title=title("",Rect2(34,20,370,67),44)
	_phase=title("",Rect2(36,86,311,47),25,WHITE)
	for i in 5:
		var box:=Rect2(166+35*i,94,29,29)
		_pips.append(_image(Marks.art("boss"),box.grow(5.)) if i==4 else Print.stamp(self,"stop",box))
	_stone=_image(Stone,Rect2(468,34,54,54))
	_stone.pivot_offset=Vector2(27,27)
	_stone.name="BalanceStone"
	_cash=title("",Rect2(525,26,176,64),39)
	_cash.name="Balance"
	_total=title("",Rect2(407,88,271,45),27,AQUA,HORIZONTAL_ALIGNMENT_RIGHT)
	_chain=title("",Rect2(390,178,292,62),38,HONEY,HORIZONTAL_ALIGNMENT_RIGHT)
	_bar=title("首领",Rect2(36,174,109,48),31,HONEY)
	_countdown=title("",Rect2(585,169,104,58),31,HONEY,HORIZONTAL_ALIGNMENT_CENTER)
	_recent=title("",Rect2(54,313,544,74),32,WHITE)
	_face=_image(null,Rect2(12,254,220,175))
	_face.texture_filter=TEXTURE_FILTER_NEAREST
	_rate=title("",Rect2(236,401,248,60),37,AQUA,HORIZONTAL_ALIGNMENT_RIGHT)
	_rate.name="NewRate"
	var moon:=Badge.icon(_rate,Badge.art("overnight"),Rect2(0,3,53,53),WHITE)
	moon.material=_ink
	Badge.icon(_rate,Stone,Rect2(62,7,46,46))
	_rate.visible=false
	_passed=title("",Rect2(165,310,146,84),51,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	_upcoming=title("",Rect2(409,310,146,84),51,HONEY)
	_step_icon=_stamp(Badge.art("next"),Rect2(340,327,40,49),WHITE,"前往下一站")
	_stamp(Badge.art("time"),Rect2(47,1120,38,38),WHITE,"巡剿时间")
	_timer=title("",Rect2(103,1111,171,58),29)
	_stamp(Marks.art("boss"),Rect2(278,1118,44,44),HONEY,"击破")
	_kills=title("",Rect2(337,1111,116,58),29,HONEY)
	_roster=_key("PatrolCrew",Rect2(32,857,264,77),host.open_crew,"ivory",28)
	for style in ["normal","hover","pressed","disabled"]:
		_roster.get_theme_stylebox(style).content_margin_left=15.
		_roster.get_theme_stylebox(style).content_margin_right=65.
	_roster.add_theme_constant_override("icon_max_width",40)
	_roster.add_theme_constant_override("h_separation",11)
	_roster.icon=Badge.art("swords")
	_team_mode=Badge.icon(_roster,Badge.art("fixed"),Rect2(203,17,44,44))
	_team_mode.name="CrewMode"
	_mode=_key("Hold",Rect2(301,857,166,77),host.toggle_hold,"pine",26)
	_volley=_key("Salvo",Rect2(470,857,213,77),host.order_attack,"sienna",25)
	Badge.record(self,Rect2(33,1178,63,55))
	_drops=title("",Rect2(103,1178,161,56),28,AQUA)
	_stamp(Badge.art("targets"),Rect2(277,1183,46,43),AQUA,"支援次数")
	_calls=title("",Rect2(337,1178,116,56),28,AQUA)
	var recall:=Button.new()
	recall.name="Recall"
	recall.text="召回"
	recall.accessibility_name="召回干员，返回工作台"
	Plate.stamp(recall)
	recall.add_theme_font_size_override("font_size",38)
	recall.pressed.connect(host.recall)
	recall.position=Vector2(455,1126)
	recall.size=Vector2(231,107)
	add_child(recall)
	host.app.failure.add_theme_color_override("font_color",WHITE)
	host.app.failure.z_index=230
	sample(0.)

func team(members: Array) -> void:
	for group in _tags: group.queue_free()
	_tags.clear()
	for level in _levels: level.queue_free()
	_levels.clear()
	for key in _drills:
		key.hide()
		remove_child(key)
		key.queue_free()
	_drills.clear()
	for i in members.size():
		var actor: Dictionary=members[i].op
		var face:=Portrait.new()
		face.setup(actor)
		face.size=Vector2(94,94)
		face.position=Vector2(46+133*i,948)
		face.accessibility_name=actor.name
		add_child(face)
		_tags.append(face)
		var level:=title(str(members[i].level),Rect2(44+133*i,1006,55,44),23,WHITE)
		_levels.append(level)
		var key:=Button.new()
		key.name="Drill_"+str(i)
		key.accessibility_name="培养 "+actor.name
		key.flat=true
		key.focus_mode=Control.FOCUS_NONE
		key.size=Vector2(122,142)
		for state in ["normal","pressed","hover","focus"]: key.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		key.pressed.connect(host.open_crew.bind(i))
		key.position=Vector2(33+133*i,943)
		add_child(key)
		_drills.append(key)

func stage(sector: int, wave: int) -> void:
	var map: Array=host.MAPS[sector%host.MAPS.size()]
	if wave==1:
		_title.text=map[1]
		var name_: String=map[0]
		sky.texture=load("res://assets/patrol/%s.png"%name_)
		layer.set_shader_parameter("cuts",CUTS[name_]/1024.)
		_offset=host.travel
		_arrive=.48 if host.clock>0 and not host.hold else 0.
	for i in 5:
		var done:=i<wave-1
		var active:=i==wave-1
		var shade:=WHITE if active else (AQUA if done else Color("#c0ccd6"))
		if i==4: _pips[i].self_modulate=Color(4.,2.,1.) if active else Color(3.,3.,3.,.85)
		else:
			_pips[i].texture=Print.crop(preload("res://assets/interface/edition/stamps.png"),Print.INDEX["checked" if done else "stop"])
			_pips[i].self_modulate=Color(shade,1. if active or done else .53)
	sample(0.)

func skill(card: Dictionary, reinforcing:=false) -> void:
	if _victory>0: return
	_active_id=card.id
	_face.texture=load(card.cutin)
	var skill_text: String="支援　"+str(card.name) if reinforcing else card.skill
	var font_size:=31
	while font_size>18 and Plate.display_face().get_string_size(skill_text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>405: font_size-=1
	_recent.add_theme_font_size_override("font_size",font_size)
	_recent.text=skill_text
	_notice=1.0

func victory(expired:=false) -> void:
	_victory=1.76
	_notice=0.
	var hourly:=Progress.rate(host.app.profile)
	_first_clear=not expired and hourly>_prior_rate
	if _first_clear:
		_prior_rate=hourly
		_rate.text="%d/h"%hourly
		_rate.accessibility_name="离线收益提升至每小时 %d 星导石"%hourly
	_advancing=not expired and not host.hold and host.sector+1<Progress.LIMIT
	_passed.text=str(host.sector+1)
	_upcoming.text=str(mini(Progress.LIMIT,host.sector+2))
	_recent.text="退回驻守" if expired else ("全关通过" if host.sector+1>=Progress.LIMIT else "留守本站")
	_recent.add_theme_font_size_override("font_size",46)

func credit(_amount: int) -> void:
	_flash=1.42

func trained(gain: int) -> void:
	if gain==0: return
	_trained_gain=gain
	_trained_at=host.clock

func sample(dt: float) -> void:
	var distance: float=host.travel-_offset
	layer.set_shader_parameter("road",fposmod(distance/1920.,2.))
	layer.set_shader_parameter("horizon",fposmod(.089+distance/8620.+host.clock*.001,2.))
	_flash=maxf(.0,_flash-dt)
	_notice=maxf(.0,_notice-dt)
	_victory=maxf(.0,_victory-dt)
	var shine:=maxf(0.,1.-absf(_flash-.4)*5.)
	_stone.scale=Vector2.ONE*(1.+shine*.40)
	_cash.self_modulate=Color.WHITE.lerp(HONEY,shine)
	var balance:=str(int(host.app.profile.gacha_credits))
	if _cash.text!=balance:
		_cash.text=balance
		_cash.add_theme_font_size_override("font_size",mini(39,270/maxi(1,balance.length())))
	_total.text="+%d"%host.earned
	_rate.visible=_first_clear and _victory>0.
	if _rate.visible:
		_rate.modulate.a=smoothstep(.0,.30,_victory)
		_rate.position.y=396.+23.*smoothstep(1.34,1.76,_victory)
	var seconds:=int(host.clock)
	_timer.text="%02d:%02d:%02d"%[seconds/3600,(seconds/60)%60,seconds%60]
	_kills.text=str(host.kills)
	_drops.text="+%d"%host.records
	_drops.accessibility_name="作战记录 "+_drops.text
	var since: float=host.clock-_trained_at
	var mode: String="轮换" if host.auto_lineup else "固定"
	var power: String=str(host.rating)
	if since<2.2:
		power+=" %+d"%_trained_gain
		_roster.self_modulate=Color.WHITE.lerp(HONEY,1.-smoothstep(.0,1.65,since))
	if _roster.text!=power or _team_mode.accessibility_name!=mode:
		_team_mode.texture=Badge.art("rotate" if host.auto_lineup else "fixed")
		_team_mode.accessibility_name=mode
		_roster.text=power
		_roster.accessibility_name="巡剿编队，%s，战力 %d"%[mode,host.rating]
		_roster.add_theme_font_size_override("font_size",mini(29,220/maxi(power.length(),1)))
		if since>=2.2: _roster.self_modulate=Color.WHITE
	var action: String=("挑战首领" if host.can_challenge() else "继续推进") if host.hold else "驻守本站"
	if _mode.text!=action:
		_mode.text=action
		Badge.tab(_mode,"ivory" if host.hold else "pine")
		_mode.accessibility_name=action
	_mode.disabled=host._expired
	var stationary: bool=host.hold and host.wave!=5
	var imminent: bool=host.challenge_next and not host.hold
	var label: String="%d/%d"%[host.sector+1,Progress.LIMIT]
	if stationary: label+="   驻守"
	elif imminent: label+="   下波首领"
	elif host.wave==5 and host.hold and not host._expired: label+="   战后驻守"
	_phase.text=label
	_phase.self_modulate=Color("#93ffd6") if stationary else Color.WHITE
	# A circuit always has four regular packs. Only the advance route has
	# a fifth, boss-shaped pip. A queued challenge replaces the pack strip.
	var base:=166.+maxi(0,str(host.sector+1).length()-2)*15.
	for i in _pips.size():
		if stationary:
			_pips[i].visible=i<4
			_pips[i].position.x=base+95.+35.*i
		elif imminent or host.hold:
			_pips[i].visible=imminent and i==4
			_pips[i].position.x=base+129.
		else:
			_pips[i].visible=true
			_pips[i].position.x=base+35.*i-(5. if i==4 else 0.)
	_volley.text="齐射" if host.volley>=1. else "齐射  %d%%"%floori(host.volley*100.)
	_volley.disabled=not host.command_ready()
	_calls.text=str(host.support_calls)
	_chain.text="%d 连破"%host.streak if host.streak_time>.0 and host.streak>=3 and host.wave!=5 else ""
	if host.clock<host._chase_time: _chain.text="追击   %d 连破"%host.streak
	_bar.visible=host.wave==5 and host.boss!=null and host.boss.life>0
	_countdown.visible=_bar.visible
	_countdown.text="%d 秒"%ceili(host.boss_time)
	_countdown.self_modulate=Color("#ff9f85") if host.boss_time<4. else Color.WHITE
	var crossing:=_advancing and _victory>0.
	_passed.visible=crossing
	_upcoming.visible=crossing
	_step_icon.visible=crossing
	if crossing:
		var fade:=smoothstep(.0,.30,_victory)
		for node in [_passed,_upcoming,_step_icon]: node.modulate.a=fade
		_step_icon.position.x=340.-20.*smoothstep(1.18,1.76,_victory)
	_recent.visible=_notice>0. or (_victory>0. and not crossing)
	_face.visible=_notice>0.
	_recent.modulate.a=smoothstep(.0,.24,maxf(_notice,_victory))
	_face.modulate.a=_recent.modulate.a
	_face.position.x=17.-76.*smoothstep(.83,1.,_notice)
	_recent.position.x=88. if _victory>0 else _face.position.x+234.
	_recent.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if _victory>0 else HORIZONTAL_ALIGNMENT_LEFT
	for i in _tags.size():
		var f=host.friends[i]
		_tags[i].modulate=Color.WHITE if f.life>0 else Color(.45,.5,.55,.66)
		var focus:float=sin(_notice*PI) if f.op.id==_active_id else 0.
		_tags[i].position.y=948.-8.*smoothstep(.90,1.,f.gauge)-13.*focus
	_arrive=maxf(0.,_arrive-dt)
	var shadow:=smoothstep(.0,.48,_arrive)
	if host.wave==5 and host._wait>0.: shadow=1.-smoothstep(.0,.62,host._wait)
	sky.self_modulate=Color.WHITE.lerp(Color("#070f19"),shadow)
	host.world.modulate.a=1.-shadow
	queue_redraw()

func _meter(rect: Rect2, amount: float, color: Color) -> void:
	draw_rect(rect.grow(3.),Color("#061214eb"))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(amount,0.,1.),rect.size.y)),color)

func _draw() -> void:
	if not host: return
	if _bar.visible:
		Plate.wash(self,Rect2(0,121,720,163),Color("#08183500"),Color("#08183522"))
		_meter(Rect2(128,194,452,13),float(host.boss.life)/host.boss.cap,Color("#f76e45"))
	if _notice>0.:
		var opacity:=smoothstep(.0,.25,_notice)
		var stripe:=Rect2(_face.position.x-105.,305,775,93)
		draw_texture_rect(_skill_plate,stripe,false,Color(.33,.48,.54,opacity*.94))
	for f in host.foes:
		if f.boss or f.life<=0 or f.life==f.cap: continue
		_meter(Rect2(f.body.position.x-29,f.body.position.y-f.height-11,58,5),float(f.life)/f.cap,Color("#f76e45"))
	for i in _tags.size():
		var f=host.friends[i]
		var x:=44.+133*i
		_meter(Rect2(x,1052,98,8),float(f.life)/f.cap,AQUA)
		_meter(Rect2(x,1067,98,6),float(f.gauge),HONEY)

