extends RefCounted
## A single illustration supplies the printed surface, cutouts and controls.
## Use the same coordinates for painting and for pointer / touch ownership.
const Paper := preload("res://ui/ship_plate.gd")
const Size := Vector2(720,1280)

static func draw(host: Control, name_: String) -> TextureRect:
	var surface := TextureRect.new()
	surface.name="PrintedPage"
	surface.texture=load("res://assets/interface/edition/%s.png"%name_)
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode=TextureRect.STRETCH_SCALE
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.place(surface,Rect2(Vector2.ZERO,Size))
	return surface

static func crop(source: Texture2D, rect: Rect2) -> AtlasTexture:
	var art := AtlasTexture.new()
	art.atlas=source
	art.region=rect
	art.filter_clip=true
	return art

const INDEX := {
	"camp":Rect2(48,63,688,146),"ridge":Rect2(808,63,691,146),
	"tab":Rect2(54,309,661,175),"plain":Rect2(804,308,681,135),
	"pin":Rect2(293,519,180,228),"trail":Rect2(831,620,172,23),
	"stop":Rect2(263,776,236,235),"checked":Rect2(1021,770,242,241)
}
static func stamp(parent: Control, id: String, bounds: Rect2, tint:=Color.WHITE) -> TextureRect:
	var art:=TextureRect.new()
	art.texture=crop(load("res://assets/interface/edition/stamps.png"),INDEX[id])
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_SCALE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.modulate=tint
	art.position=bounds.position
	art.size=bounds.size
	parent.add_child(art)
	return art

static func title(host: Control, text: String, callback: Callable, center_y := 134, left := 129) -> void:
	host.page_back=callback
	var key: Button=host.action("返回",Rect2(45,center_y-42,81,84),callback)
	key.name="Back"
	key.accessibility_name="返回"
	for state in ["normal","hover","pressed","focus"]:
		key.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color.TRANSPARENT)
	host.caption(text,Rect2(left,center_y-46,504,92),50,Paper.DEEP)

static func label(host: Control, value: String, rect: Rect2, size: int, color: Color, middle:=true, parent: Control=null) -> Label:
	var face := Paper.display_face()
	while size>16 and face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>rect.size.x-2:
		size-=1
	var line: Label = host.caption(value,rect,size,color,middle,parent)
	line.add_theme_font_override("font",face)
	line.clip_text=true
	return line

static func command(host: Control, id: String, text: String, area: Rect2, fn: Callable, size: int, color: Color, pad:=0) -> Button:
	var key: Button=host.action(text,area,fn)
	if id!="": key.name=id
	key.accessibility_name=text
	key.add_theme_font_size_override("font_size",size)
	key.add_theme_font_override("font",Paper.display_face())
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style := StyleBoxEmpty.new()
		style.content_margin_left=pad
		style.content_margin_top=4 if state=="pressed" else 0
		key.add_theme_stylebox_override(state,style)
		var tone := color
		if state=="hover" or state=="pressed": tone=Paper.GOLD if color==Paper.INK else Paper.RUST
		if state=="disabled": tone=Paper.PENCIL
		key.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",tone)
	return key

## Dynamic details never overflow their printed text block on a narrow font fallback.
static func prose(host: Control, text: String, rect: Rect2, pixels: int, ink: Color, parent: Control=null) -> Label:
	var body: Label=host.wrapped(text,rect,pixels,ink,parent)
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var font := Paper.body_face()
	while pixels>17 and font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,pixels,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE).y+12>rect.size.y:
		pixels-=1
	body.add_theme_font_size_override("font_size",pixels)
	body.clip_text=true
	return body
