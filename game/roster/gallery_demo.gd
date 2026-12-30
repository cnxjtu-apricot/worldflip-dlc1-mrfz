extends Control
## Read-only sampling of the same combat cels, hand effects and impact atlas
## used on the board. No team, battle state, audio or random stream is created.

const Pose := preload("res://battle/skill_pose.gd")
const Ink := preload("res://battle/field_sprites.gd")
const Support := preload("res://battle/skill_support.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Target := preload("res://battle/art/host/slango.png")
const STAGE := preload("res://assets/interface/directory/stage.png")
const CENTER := Vector2(304,111)
const FOE := Vector2(464,134)
const LEAD := Vector2(118,114)
const CONTACT := .175
const FOUNDER_SCENES := ["silver_slash","arc_burst","double_shot","command","swift_arts","power_strike","water_push","heal_boost"]
var clock := 0.0
var duration := 1.9
var release := .0
var actor: Dictionary
var scene := ""
var drawer_open := false
var zoom := 1.
var skill_show := {"elapsed":0.,"DURATION":.3}


func setup(op: Dictionary) -> void:
	actor = {"id":op.id, "founder":op.get("founder",false), "aim":Vector2.RIGHT, "pose_lead":0.}
	scene = op.skill_kind
	release = Pose.clips(actor.id).get("release",230)*.001
	name = "SkillPreview"
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	accessibility_name = op.skill+"动作演示"
	if scene=="silver_slash": duration = 2.37
	queue_redraw()


func replay() -> void:
	clock = 0.
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	clock = fmod(clock+delta,duration)
	queue_redraw()


func _draw() -> void:
	if actor.is_empty(): return
	draw_texture_rect(STAGE,Rect2(Vector2.ZERO,size),false)
	var silver := scene=="silver_slash"
	var clustered := scene in ["arc_burst","water_push"]
	var pose_only := scene not in FOUNDER_SCENES or scene in ["command","heal_boost","swift_arts"]
	var loc := CENTER if pose_only else LEAD
	var start := .17+release
	var age := clock-start
	var span := 110. if pose_only else 95.
	draw_texture_rect(Ink.HALO,Rect2(loc.x-95.,136.,190.,35.),false,Color(.33,.72,.97,.22))
	actor.casting = clock>=.17 and clock<start
	actor.pose_start = start
	actor.active_until = start+.74
	skill_show.elapsed = maxf(0.,clock-.17)
	skill_show.DURATION = release
	if silver:
		# Two strokes from the 8 s effect, sampled at the actual 650 ms interval.
		var second := age>=.65
		actor.swing_start = start+(.65 if second else 0.) if age>=0. else -1.
		actor.swing_skill = true
		actor.swing_facing = Vector2.RIGHT
		if second: age-=.65
	var pose := Pose.frame(self,actor,loc,span,Pose.sheet(actor.id))
	if pose.is_empty(): pose = Pose.idle(self,actor,loc,span,Vector2.RIGHT)
	if not pose.is_empty():
		draw_texture_rect_region(pose.tex,pose.rect,pose.source)
		Pose.draw_effect(self,pose)
	if not pose_only:
		var count := 6 if silver else (3 if clustered else 1)
		for i in count:
			var at := FOE
			if silver: at = Vector2(340+(i%3)*76,74+(i/3)*59)
			elif clustered: at = Vector2(316+i*79,134)
			var strike := CONTACT+i*.014 if silver else (.34 if scene=="double_shot" else .19)
			if scene=="double_shot" and age>strike+.1: strike+=.1
			_target(i,at,age-strike)
	if age>=0. and age<.76: _effect(age,loc)
	Plate.wash(self,Rect2(23,size.y-16,size.x-46,5),Color("#58767c"),Color("#47616b"))
	Plate.wash(self,Rect2(23,size.y-16,(size.x-46)*clock/duration,5),Plate.GOLD,Plate.GOLD)


func _target(i: int, point: Vector2, t: float) -> void:
	var step := clampf(t/.37,0.,1.)
	var recoil := maxf(0.,sin(step*PI))
	var advance := 84.*sin(clampf(t/.78,0.,1.)*PI) if scene=="water_push" else 18.*recoil
	var at := point+Vector2(advance,-19.*recoil)
	var cell := Rect2(Vector2(posmod(floori(clock*7.)+i,8)*112,0),Vector2(112,112))
	var shade := Color(1.,1.,1.) if t<0 or t>.13 else Color(2.4,1.85,1.6)
	draw_texture_rect_region(Target,Rect2(at-Vector2(59,58),Vector2(118,118)),cell,shade)
	if t>=0 and t<.21:
		var hit := mini(3,floori(t*20.))
		draw_texture_rect_region(Ink.HITS,Rect2(at-Vector2(43,43),Vector2(86,86)),Ink.CELLS[hit],Color(1,1,1,1.-step))


func _effect(t: float, loc: Vector2) -> void:
	var e := {"kind":scene,"a":loc,"b":FOE,"start":clock-t,"size":79.}
	match scene:
		"silver_slash":
			if t<.093 or t>.50: return
			var progress := (t-.093)/.407
			for i in 3:
				var travel := progress*1.6-i*.19
				if travel<0. or travel>=1.: continue
				var mid := loc + Vector2(65.+travel*311.,-13.)
				var extent := Vector2(180,190)*(1.+.13*travel)
				draw_texture_rect_region(Ink.HITS,Rect2(mid-extent*.5,extent),Ink.CELLS[4+mini(3,int(travel*4.))],Color(.67,.87,1.,1.-smoothstep(.66,1.,travel)))
		"double_shot":
			e.kind = "shots"
			for i in 2:
				var progress := (t-.1*i)/.34
				if progress>=0 and progress<1.: Ink.attack(self,e,progress,Plate.GOLD)
		"arc_burst","water_push":
			e.kind = "electric" if scene=="arc_burst" else "spray"
			e.b = Vector2(551,102)
			if t<.52: Ink.attack(self,e,t/.52,Color.WHITE)
		"command","heal_boost","swift_arts","power_strike":
			Support.draw(self,e,t/.76,Transform2D.IDENTITY)
