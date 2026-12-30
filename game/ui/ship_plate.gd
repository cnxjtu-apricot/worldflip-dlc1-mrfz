extends RefCounted
## The night desk uses light type on cloth and dark ink on paper.

const Print := preload("res://ui/desk_print.gd")
const Marks := preload("res://ui/interface_marks.gd")
const PAPER := Color("#e7d2ad")
const PEN := Color("#302620")
const RUST := Color("#a9481e")
const CLOTH := Color("#17423a")
const DESK := Color("#392f29")
const PENCIL := Color("#645039")
const RULE := Color("#67452559")
const DEEP := Color("#251e1a")
const PANEL := Color("#392f29")
const LIFT := Color("#524237")
const EDGE := Color("#78614b")
const INK := Color("#fff1d2")
const MUTED := Color("#d6c4a6")
const GOLD := Color("#f4b55d")
const CYAN := Color("#a1d9bd")
const DANGER := Color("#f5a378")
const SCENERY := preload("res://ui/terminal/observatory.webp")
static var gradients: Dictionary = {}
static var headline_font: SystemFont
static var body_font: SystemFont

static func body_face() -> SystemFont:
	if not body_font:
		body_font = SystemFont.new()
		body_font.font_names = ["Microsoft YaHei UI","Source Han Sans SC","Noto Sans CJK SC","PingFang SC","sans-serif"]
		body_font.font_weight = 500
	return body_font

static func display_face() -> Font:
	if not headline_font:
		headline_font = SystemFont.new()
		headline_font.font_names = body_face().font_names
		headline_font.font_weight = 700
	return headline_font

static func cover(canvas: CanvasItem, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	var tex := texture.get_size()
	var span := rect.size / maxf(rect.size.x/tex.x,rect.size.y/tex.y)
	canvas.draw_texture_rect_region(texture,rect,Rect2((tex-span)*0.5,span),tint)

static func wash(canvas: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	var key := top.to_html() + bottom.to_html()
	if not gradients.has(key):
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([top,bottom])
		var texture := GradientTexture2D.new()
		texture.gradient = ramp
		texture.width = 2
		texture.height = 128
		texture.fill_from = Vector2.ZERO
		texture.fill_to = Vector2.DOWN
		gradients[key] = texture
	canvas.draw_texture_rect(gradients[key],rect,false)

static func backdrop(canvas: CanvasItem, rect: Rect2) -> void:
	wash(canvas,rect,Color("#43392e"),DEEP)

static func style(fill: Color, stroke: Color) -> StyleBoxFlat:
	var flat := StyleBoxFlat.new()
	flat.bg_color = fill
	flat.border_color = stroke
	if is_zero_approx(fill.a):
		flat.draw_center = false
		flat.border_width_bottom = 3
	elif stroke.a > 0.0:
		flat.border_width_bottom = 1
	flat.content_margin_left = 9
	flat.content_margin_right = 9
	flat.content_margin_top = 0
	flat.content_margin_bottom = 0
	return flat

static func command(tint := Color.WHITE) -> StyleBoxFlat:
	var skin := style(GOLD*tint,Color.TRANSPARENT)
	skin.set_corner_radius_all(5)
	return skin

static func button(control: Button, primary := false) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	control.add_theme_font_override("font",display_face())
	for state: String in ["normal","hover","pressed","disabled"]:
		var bg := LIFT
		var tint := Color.WHITE
		match state:
			"hover":
				bg = Color("#685039")
				tint = Color(1.0,1.12,1.34)
			"pressed":
				bg = Color("#392d24")
				tint = Color("#dfcfb8")
			"disabled":
				bg = Color("#3a312b")
		var surface := command(tint) if primary and state != "disabled" else style(bg,Color.TRANSPARENT)
		surface.set_corner_radius_all(5)
		control.add_theme_stylebox_override(state,surface)
	control.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,DEEP if primary else CYAN))
	for name_ in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		control.add_theme_color_override(name_,DEEP if primary else INK)
	control.add_theme_color_override("font_disabled_color",Color("#c6b598"))

static func reveal(control: Control) -> void:
	# Fade on the existing hit rectangle so a fast tap still lands where the screen shows it.
	control.modulate.a = 0.75
	var tween := control.create_tween()
	tween.tween_property(control,"modulate:a",1.0,0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Use the complete printed impression as the button surface. Text remains live.
static func stamp(control: Button) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_override("font",display_face())
	for key in ["normal","hover","pressed","disabled"]:
		var skin := StyleBoxTexture.new()
		skin.texture = Print.art("stamp")
		skin.modulate_color = {
			"normal":Color.WHITE, "hover":Color(1.08,1.24,1.08),
			"pressed":Color("#bba684"), "disabled":Color("#88766a88")
		}[key]
		control.add_theme_stylebox_override(key,skin)
	control.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,CLOTH))
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		control.add_theme_color_override(key,INK)
	control.add_theme_color_override("font_disabled_color",PEN)

static func imprint(control: Button, ink := PEN, active := false) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_override("font",display_face())
	for key in ["normal","disabled","hover","pressed","focus"]:
		var line := RUST if active or key in ["hover","pressed"] else (CLOTH if key == "focus" else Color.TRANSPARENT)
		var skin := style(Color.TRANSPARENT,line)
		skin.content_margin_left = 1
		skin.content_margin_right = 1
		control.add_theme_stylebox_override(key,skin)
	control.add_theme_color_override("font_color",RUST if active else ink)
	control.add_theme_color_override("font_disabled_color",Color("#88745b"))
	for key in ["font_hover_color","font_pressed_color","font_focus_color"]:
		control.add_theme_color_override(key,INK if ink == INK else (RUST if ink != RUST else CLOTH))

static func return_key(control: Button) -> void:
	imprint(control)
	control.icon = Marks.art("back")
	control.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.add_theme_color_override("icon_normal_color",PEN)
	control.add_theme_constant_override("icon_max_width",38)
	control.add_theme_color_override("font_color",Color.TRANSPARENT)
	for state in ["hover","focus","pressed"]:
		control.add_theme_color_override("font_"+state+"_color",Color.TRANSPARENT)
		control.add_theme_color_override("icon_"+state+"_color",RUST)

static func rule(parent: Control, at: Vector2, width: float, ink := RULE, height := 1.5) -> void:
	var line := ColorRect.new()
	line.position = at
	line.size = Vector2(width,height)
	line.color = ink
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

static func document(parent: Control, id := "record", bounds := Rect2(6,-255,708,1521)) -> void:
	var surface := ColorRect.new()
	surface.color = DESK
	surface.position = Vector2(-32,-32)
	surface.size = Vector2(784,1344)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(surface)
	Print.place(parent,id,Rect2(bounds.position + Vector2(4,9),bounds.size),Color(0.05,0.03,0.01,0.58))
	Print.place(parent,id,bounds)

## Paper, type and touch targets settle as one object when entering a new page.
static func settle(page: Control) -> void:
	page.pivot_offset = Vector2(360,640)
	page.rotation_degrees = -0.65
	page.scale = Vector2.ONE*.981
	var motion := page.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(page,"rotation_degrees",0.0,.19)
	motion.tween_property(page,"scale",Vector2.ONE,.19)

static func photograph(parent: Control, art: Texture2D, rect: Rect2) -> void:
	var photo := Control.new()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.position = rect.position
	photo.size = rect.size
	photo.pivot_offset = rect.size*.5
	photo.rotation_degrees = -1.35
	parent.add_child(photo)
	photo.draw.connect(func():
		var bounds := Rect2(Vector2.ZERO,photo.size)
		photo.draw_rect(Rect2(Vector2(2,5),photo.size).grow(9),Color("#42250843"))
		photo.draw_rect(bounds.grow(9),Color("#fff4d7"))
		cover(photo,art,bounds)
	)
