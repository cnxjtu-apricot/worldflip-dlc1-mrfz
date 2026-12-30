extends RefCounted
## Pre-cut ImageGen stock and impressions shared by the directory and receipts.
## Stock is intentionally blank. Occupant, rarity and ownership stay live.

const Plate := preload("res://ui/ship_plate.gd")
const Portrait := preload("res://roster/idle_portrait.gd")
const STOCK := preload("res://assets/interface/directory/passes.png")
const TABS := preload("res://assets/interface/directory/tabs.png")
const LABELS := {
	"pine":Rect2(32,70,1114,281), "sienna":Rect2(32,378,1114,281),
	"ivory":Rect2(32,685,1114,281), "cloth":Rect2(32,993,1114,284)
}
const STAMPS := preload("res://assets/interface/directory/mode_stamps.png")
const FIELD := preload("res://assets/interface/directory/patrol_ink.png")
# The former monochrome cassette (slot 1) is retired. Inventory art stays in color.
const FIELD_KEYS := {"summit":0,"swap":2,"level":3,"overnight":4,"restore":5}
const RECORD := preload("res://assets/interface/directory/combat_record.png")
const STARRED := preload("res://assets/interface/directory/favorite_on.png")
const UNSTARRED := preload("res://assets/interface/directory/favorite_off.png")
const SEALS := ["locked","acquired","trial","rotate","fixed","guard"]
const SHEET := preload("res://assets/interface/directory/impressions.png")
const PIECES := {
	"green":Rect2(55,39,1055,599), "red":Rect2(55,694,1055,600),
}
const IDS := ["近卫","重装","先锋","狙击","辅助","术师","医疗","特种",
	"1","2","3","4","5","6","hp","atk","def","res","hope","deploy","time",
	"ground","swords","previous","next","charge","trigger","passive","replay","penalty",
	"duration","targets","damage",""]
const BOUNDS := [
	Vector2(57,57),Vector2(46,60),Vector2(53,61),Vector2(61,63),Vector2(45,66),Vector2(55,64),
	Vector2(51,53),Vector2(57,63),Vector2(27,26),Vector2(56,27),Vector2(85,27),Vector2(109,27),
	Vector2(133,27),Vector2(153,27),Vector2(113,96),Vector2(104,104),Vector2(102,112),Vector2(113,116),
	Vector2(72,87),Vector2(90,63),Vector2(64,76),Vector2(73,65),Vector2(84,83),Vector2(66,77),
	Vector2(62,75),Vector2(75,75),Vector2(108,99),Vector2(146,127),Vector2(47,47),Vector2(61,68),
	Vector2(56,69),Vector2(75,55),Vector2(70,68),Vector2(82,47)]
static var _cuts := {}


static func art(key: String) -> Texture2D:
	if not _cuts.has(key):
		var image := AtlasTexture.new()
		if key in SEALS or key in FIELD_KEYS:
			var i: int = SEALS.find(key) if key in SEALS else FIELD_KEYS[key]
			image.atlas = STAMPS if key in SEALS else FIELD
			image.region = Rect2(i%3*512,floori(i/3.)*512,512,512)
		elif LABELS.has(key):
			image.atlas = TABS
			image.region = LABELS[key]
		elif PIECES.has(key):
			image.atlas = STOCK
			image.region = PIECES[key]
		else:
			var i := IDS.find(key)
			assert(i>=0, "Unknown dossier print "+key)
			image.atlas = SHEET
			image.region = Rect2(Vector2((i%6)*164, floori(i/6.)*156),BOUNDS[i])
		image.filter_clip = true
		_cuts[key] = image
	return _cuts[key]


static func job(profession: String) -> Texture2D:
	return art(profession if profession in IDS else "")


static func stars(rank: int) -> Texture2D:
	return art(str(clampi(rank,1,6)))


static func icon(parent: Control, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> TextureRect:
	var item := TextureRect.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.position = rect.position
	item.size = rect.size
	item.texture = texture
	item.self_modulate = tint
	parent.add_child(item)
	return item


static func record(parent: Control, bounds: Rect2, cost := false) -> TextureRect:
	var graphic := icon(parent,RECORD,bounds)
	graphic.name = "RecordCost" if cost else "RecordIcon"
	graphic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	graphic.accessibility_name = "消耗作战记录" if cost else "作战记录"
	return graphic


static func bookmark(parent: Control, marked: bool, bounds: Rect2) -> TextureRect:
	var graphic := icon(parent,STARRED if marked else UNSTARRED,bounds)
	graphic.name = "FavoriteRibbon"
	graphic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return graphic


static func bookmark_button(button: Button, marked: bool, bounds: Rect2) -> void:
	for state in ["normal","pressed","hover","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var flag := bookmark(button,marked,bounds)
	button.button_down.connect(func(): flag.position.y=bounds.position.y+4)
	button.button_up.connect(func(): flag.position.y=bounds.position.y)
	button.focus_entered.connect(_point.bind(button,true))
	button.focus_exited.connect(_point.bind(button,false))
	button.mouse_entered.connect(_point.bind(button,true))
	button.mouse_exited.connect(_point.bind(button,false))


static func tab(button: Button, stock: String) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",Plate.display_face())
	var ink := Plate.PEN if stock=="ivory" else Plate.INK
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(key,ink)
	for state in ["normal","hover","pressed","disabled"]:
		var skin := StyleBoxTexture.new()
		skin.texture = art(stock)
		skin.modulate_color = {"normal":Color.WHITE,"hover":Color(1.16,1.18,1.12),
			"pressed":Color(.88,.8,.74),"disabled":Color(1.,1.,1.,.52)}[state]
		button.add_theme_stylebox_override(state,skin)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())


static func paper(parent: Control, key: String, bounds: Rect2) -> void:
	var shade := icon(parent,art(key),Rect2(bounds.position+Vector2(5,8),bounds.size),Color(0.04,0.02,0,0.43))
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	icon(parent,art(key),bounds).stretch_mode = TextureRect.STRETCH_SCALE


static func apply(entry: Button, op: Dictionary, bounds: Vector2, alt := false, marked := false) -> void:
	entry.accessibility_name = "%s，%s，%d 星" % [op.name,op["class"],int(op.rarity)]
	entry.custom_minimum_size = bounds
	entry.size = bounds
	entry.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","pressed","hover","disabled","focus"]:
		entry.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	entry.mouse_entered.connect(_point.bind(entry,true))
	entry.mouse_exited.connect(_point.bind(entry,false))
	entry.focus_entered.connect(_point.bind(entry,true))
	entry.focus_exited.connect(_point.bind(entry,false))
	paper(entry,"red" if alt else "green",Rect2(Vector2.ZERO,bounds))
	var portrait := Portrait.new()
	portrait.name = "CardIllustration"
	portrait.setup(op)
	portrait.size = (bounds*Vector2(.429,.65)).round()
	portrait.position = (bounds*Vector2(.028,.184)).round()
	entry.add_child(portrait)
	var label := Label.new()
	label.name = "OperatorName"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = str(op.get("short_name",op.name))
	label.position = (bounds*Vector2(.512,.276)).round()
	label.size = (bounds*Vector2(.449,.226)).round()
	label.clip_text = true
	var face := Plate.display_face()
	var px := roundi(bounds.y*.19)
	var width := face.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var fitted := floori(px*label.size.x/maxf(width,1.))
	label.add_theme_font_override("font",face)
	label.add_theme_font_size_override("font_size",mini(px,fitted))
	label.add_theme_color_override("font_color",Plate.PEN)
	entry.add_child(label)
	icon(entry,job(str(op["class"])),Rect2(bounds*Vector2(.515,.514),bounds*Vector2(.106,.166)),Plate.PEN).name = "Profession"
	var ribbon := stars(int(op.rarity))
	var width_px := minf(bounds.x*.432,bounds.y*.119*ribbon.get_width()/ribbon.get_height())
	icon(entry,ribbon,Rect2(bounds.x*.51,bounds.y*.701,width_px,bounds.y*.125)).name = "Rarity"
	if marked:
		# Hang from the top edge, between the clip and the bevel, clear of the portrait.
		var height := floorf(bounds.y*.276)
		var tab_width := roundf(height*.8)
		bookmark(entry,true,Rect2(roundf(bounds.x*.84-tab_width*.5),0,tab_width,height))
		entry.accessibility_name += "，已关注"


static func _point(entry: Button, active: bool) -> void:
	if not entry.disabled:
		entry.modulate = Color(1.08,1.06,.98) if active else Color.WHITE
