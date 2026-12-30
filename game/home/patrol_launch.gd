extends Control
## The 3D desk is already rendered at the instant the corner pass is lifted.
## Keep that texture on the GPU until the printed fold clears the viewport.
const Objects := preload("res://home/desk_objects.gd")
const Print := preload("res://ui/printed_screen.gd")
const Plate := preload("res://ui/ship_plate.gd")
const Ink := preload("res://battle/field_sprites.gd")
const SEAL := preload("res://assets/beacon/native/audio/se_amulet_hit1.mp3")
const WIND := preload("res://assets/beacon/native/audio/se_fade.mp3")
const DURATION := 1.30
const VIEW := Vector2(720,1280)
const FOLD := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D paper : source_color, filter_linear, repeat_disable;
uniform float elapsed = 0.0;

void fragment(){
	// A shallow arc across the diagonal follows the lifted base ticket.
	vec2 px = UV*vec2(720.0,1280.0);
	float push = smoothstep(.0,.39,elapsed);
	float open = smoothstep(.055,.685,elapsed);
	float s = dot(px,vec2(.755,.655));
	float along = dot(px,vec2(.655,-.755));
	float depth = s - mix(-39.0,1660.0,open) + 0.000085*along*along;
	float width = 19.0+122.0*sin(3.14159265*open);
	vec4 result = vec4(0.);
	if(depth > width){
		vec2 anchor = vec2(.087,.076);
		vec2 uv = mix(UV,anchor+(UV-anchor)*.53,push);
		vec3 wood = texture(TEXTURE,uv).rgb;
		float cast = 1.0-smoothstep(width,width+53.0,depth);
		result = vec4(wood*(1.0-.50*cast),1.);
	} else if(depth > 0.0){
		// The reverse of the curl is the printed route from the desk map.
		float q = depth/width;
		float paper_x = clamp(.52 + .0006*along + .25*open,.025,.975);
		float paper_y = acos(1.0-2.0*q)/3.14159265;
		vec2 stock = vec2(88.0+578.0*paper_x,1321.0+130.0*paper_y);
		vec3 ink = texture(paper,stock/vec2(941.0,1672.0)).rgb;
		float light = .68+.39*sin(3.14159265*(.14+q));
		result = vec4(ink*light,1.);
	} else {
		float contact = smoothstep(-69.0,0.0,depth);
		result = vec4(.07,.046,.032,.5*contact);
	}
	COLOR = result;
}
"""

static var _fold: Shader
var _patrol: Control
var _desk := TextureRect.new()
var _ink := ShaderMaterial.new()
var _ribbon := Control.new()
var _elapsed := 0.
var _party: Array[Vector2] = []
var _foes: Array[Vector2] = []
var _audio := AudioStreamPlayer.new()
var _complete := false

func setup(station: Control, patrol: Control) -> void:
	_patrol = patrol
	patrol.launching = true
	size = VIEW
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	z_index = 260
	station.process_mode = Node.PROCESS_MODE_DISABLED
	station.hide()
	station.reparent(self,false)
	# The old camera is frozen and moves with us if the player exits early.
	if not _fold:
		_fold = Shader.new()
		_fold.code = FOLD
	_ink.shader = _fold
	_ink.set_shader_parameter("paper",Objects.PRINT)
	_desk.name = "DeskFold"
	_desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_desk.texture = station.cabin.get_texture()
	_desk.texture_filter = TEXTURE_FILTER_LINEAR
	_desk.material = _ink
	_desk.size = size
	for member in patrol.friends: _party.append(member.body.position)
	for foe in patrol.foes: _foes.append(foe.body.position)
	_ribbon.size = Vector2(492,108)
	_ribbon.pivot_offset = _ribbon.size*.5
	add_child(_ribbon)
	Print.stamp(_ribbon,"ridge",Rect2(4,6,492,108),Color(.04,.06,.06,.53))
	Print.stamp(_ribbon,"ridge",Rect2(0,0,492,108))
	var title := Label.new()
	title.text = patrol.MAPS[patrol.sector%patrol.MAPS.size()][1]
	title.add_theme_font_override("font",Plate.display_face())
	title.add_theme_font_size_override("font_size",58)
	title.add_theme_color_override("font_color",Color("#fff1ce"))
	title.position = Vector2(161,0)
	title.size = Vector2(293,102)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ribbon.add_child(title)
	add_child(_desk)
	_audio.bus = &"Effects"
	add_child(_audio)
	seek(0.)
	_cue(WIND,-20.)


func _cue(sound: AudioStream, gain: float) -> void:
	if _patrol.app.profile.get("muted",false) or DisplayServer.get_name()=="headless": return
	_audio.stream = sound
	_audio.volume_db = gain
	_audio.play()


func _process(delta: float) -> void:
	if _patrol._paused or _patrol._closed or not is_visible_in_tree(): return
	seek(_elapsed+delta)


## Absolute time lets a low-refresh screen skip frames without delaying combat.
func seek(seconds: float) -> void:
	if _complete: return
	var t := clampf(seconds,0.,DURATION)
	var dt := maxf(0.,t-_elapsed)
	if _elapsed<.755 and t>=.755: _cue(SEAL,-22.)
	_elapsed = t
	_desk.visible = t<.69
	_ink.set_shader_parameter("elapsed",t)
	var view: Control = _patrol.display
	var turn := 1.-smoothstep(.17,1.11,t)
	view.sky.scale = Vector2.ONE*(1.+turn*.18)
	view.sky.position = Vector2(-24.,-124.)*turn
	var enter := 1.-pow(1.-smoothstep(.21,.61,t),2.)
	var settle := smoothstep(.89,1.115,t)
	# The location name lands exactly where the HUD takes it over.
	_ribbon.position = Vector2(-522.+636.*enter,156.+90.*enter).lerp(Vector2(-170,1),settle)
	_ribbon.rotation = -.068*(1.-settle)
	_ribbon.scale = Vector2.ONE*lerpf(1.,44./58.,settle)
	_ribbon.modulate.a = 1.-smoothstep(1.11,1.21,t)
	view.modulate.a = smoothstep(1.11,1.25,t)
	# The real five bodies enter at different speeds. Leave every fighter at
	# exactly its initial combat coordinate, including the first enemy wave.
	for i in _party.size():
		var body: Node2D = _patrol.friends[i].body
		var age := (t-.327-i*.061)/.435
		var flight := clampf(age,0.,1.)
		var bounce := maxf(0.,1.-absf(age-1.10)*10.)
		var leap := sin(flight*PI)
		var x := lerpf(-100.,_party[i].x,1.-pow(1.-flight,1.45))
		body.position = Vector2(x,_party[i].y-(39.+10.*(i%3))*leap)
		body.scale = Vector2(1.+.09*bounce,1.-.14*bounce)
		body.rotation = .11*leap
		body.z_index = clampi(roundi(_party[i].y-650),1,195)
		body.tick(dt,age<1.)
	for i in _foes.size():
		var foe: Node2D = _patrol.foes[i].body
		foe.position = _foes[i]+Vector2.RIGHT*257.*(1.-smoothstep(.47,1.20,t))
		foe.z_index = clampi(roundi(_foes[i].y-650),1,195)
		foe.tick(dt,true)
	queue_redraw()
	if t>=DURATION:
		_complete = true
		_patrol.launching = false
		queue_free()


func _draw() -> void:
	# Brief dust puffs under the boots use the battle impact sheet.
	for i in _party.size():
		var t := (_elapsed-.762-i*.061)/.206
		if t<0. or t>=1.: continue
		var span := Vector2(102.,43.)*(.76+t*.69)
		var pos := _party[i]+Vector2(-12.-t*21.,-8.)
		draw_texture_rect_region(Ink.HITS,Rect2(pos-span*.5,span),Ink.CELLS[mini(3,int(t*4.))],Color(1.,.92,.72,.86*(1.-t)))

