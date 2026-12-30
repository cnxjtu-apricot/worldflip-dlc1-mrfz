extends RefCounted
## The host's multipart model keeps its original pivot across action changes.
## Atlases come from checks/boss_extract.gd and need no editor import.
const Clip := preload("res://assets/promotion/native_effect_clip.gd")
const Impact := preload("res://battle/impact_response.gd")
const EnemyOffense := preload("res://battle/enemy_offense.gd")
const ROOT := "res://battle/boss_assets/"

var model: RefCounted
var sight: RefCounted
var broken: RefCounted
var center: Vector2
var scale_by: float
var masks := {}


func clip(key: String, outline := false) -> RefCounted:
	var pack: Resource = load(ROOT+key+".res")
	var pages: Array[ImageTexture] = []
	var edges: Array[ImageTexture] = []
	for bytes in pack.get_meta("pages"):
		var image := Image.new()
		var status := image.load_png_from_buffer(bytes)
		assert(status==OK)
		pages.append(ImageTexture.create_from_image(image))
		if outline:
			# A shared alpha page for the entire actor, without reading
			# individual transformed parts back from the GPU mid-battle.
			var white := Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
			white.fill(Color.WHITE)
			var mask := Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
			mask.blit_rect_mask(white,image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i.ZERO)
			edges.append(ImageTexture.create_from_image(mask))
	var sprites: Dictionary = pack.get_meta("sprites").duplicate(true)
	for piece: Dictionary in sprites.values():
		var tile := AtlasTexture.new()
		tile.atlas = pages[piece.page]
		tile.region = piece.rect
		tile.filter_clip = true
		piece.texture = tile
		if outline:
			var edge := AtlasTexture.new()
			edge.atlas = edges[piece.page]
			edge.region = piece.rect
			edge.filter_clip = true
			masks[tile] = edge
	return Clip.from_data(pack.get_meta("graph"),sprites,pack.get_meta("timeline"))


func prepare(profile: Dictionary, span: float) -> void:
	model = clip(profile.asset,true)
	sight = clip("boss_weak_point_sight")
	broken = clip("boss_weak_point_broken")
	var neutral: Dictionary = model.sequence("neutral")
	var bounds: Rect2 = model.bounds(float(neutral.get("begin",1.0))-1.0)
	center = bounds.get_center()
	scale_by = span/maxf(1.0,maxf(bounds.size.x,bounds.size.y))


func frame(body: Dictionary, now: float) -> float:
	var sequence: Dictionary = model.sequence(body.sequence)
	if sequence.is_empty(): sequence = model.sequence("neutral")
	var first := float(sequence.get("begin",1.0))-1.0
	var length := float(sequence.get("end",first+1.0))-first
	var age := maxf(0.0,now-body.pose_at)
	if body.pose_duration > 0.0:
		return first+minf(length-1.0,floorf(length*age/body.pose_duration))
	return first+fmod(floorf(age*60.0),length)


func draw(board, body: Dictionary) -> void:
	if model == null: return
	var now: float = board.clock
	var field := Transform2D(0,(board.DrawerScale if board.drawer_open else Vector2.ONE)*board.zoom,0,Vector2.ZERO)
	if body.phase == "windup" and body.attack > 0.0 and body.locked.has("points"):
		var emitter := body.duplicate()
		emitter.at = body.locked.get("origin",body.at)
		EnemyOffense.windup(board,emitter,clampf(1.0-(body.locked.at-now)/body.windup,0.0,1.0))
	var at: Vector2 = body.at + Impact.recoil(body,now,board.zoom)
	var lift:float=body.get("hop_height",0.)
	if lift>0.:
		var shade:Vector2=Vector2(2.2,.75)*body.radius
		board.draw_texture_rect(preload("res://assets/beacon/native/starting_effect_e.png"),Rect2(at-shade*.5,shade),false,Color("#180d2047"))
		at.y-=lift
	var size := Vector2(1.0/board.DrawerScale.x if board.drawer_open else 1.0,1.0)*scale_by
	var mount := field * Transform2D(0,size,0,at-center*size)
	var flash := clampf((now-body.get("impact_time",-1.0))/.115,0.0,1.0)
	var tint := Color.WHITE
	if body.guard_until > now: tint = Color(0.64,1.05,1.42)
	elif body.down_until > now: tint = Color(1.22,.87,.74)
	tint *= 1.0+0.88*(1.0-flash)
	tint.a = 1.0-smoothstep(.06,Impact.FADE_TIME,now-body.pose_at) if body.hp<=0.0 else 1.0
	var poses: Array = model.render_poses(frame(body,now))
	if body.phase in ["idle","recovery"]:
		var outline := Color("#ffb66bcd") if body.down_until<=now else Color("#79eeffdf")
		for pose in poses:
			if pose.alpha < .75: continue
			var piece: Transform2D = mount*pose.transform
			for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				board.draw_set_transform_matrix(piece.translated(side*1.5))
				board.draw_texture(masks[pose.texture],Vector2.ZERO,outline)
	for pose in poses:
		board.draw_set_transform_matrix(mount*pose.transform)
		board.draw_texture(pose.texture,Vector2.ZERO,Color(tint,tint.a*pose.alpha))
		if flash<1.0 and body.hp>0:
			board.draw_texture(masks[pose.texture],Vector2.ZERO,Color(1,.9,.75,pose.alpha*.65*(1.-flash)))
	board.draw_set_transform_matrix(field)
	for mark: Dictionary in body.marks:
		var position: Vector2 = body.at+mark.offset
		var scale_: float = 40.0/93.09332/board.zoom
		if mark.broken_at >= 0.0:
			var age: float = (now-mark.broken_at)*60.0
			if age < broken.duration_frames: board.field_fx.paint(board,field,broken,age,position,scale_)
		elif body.phase == "windup":
			board.field_fx.paint(board,field,sight,13.0,position,scale_*(1.0+.07*sin(now*9.0)))
