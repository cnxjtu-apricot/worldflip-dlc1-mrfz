extends RefCounted

const ROOT := "res://ui/marks/"
# Optical bounds of the individual transparent marks, excluding atlas gutters.
const ATLAS := preload("res://ui/marks/field_guide.png")
const REGIONS := {
	"normal": Rect2(43,59,250,242), "urgent": Rect2(348,46,262,253),
	"rest": Rect2(644,64,271,236), "shop": Rect2(954,45,275,256),
	"event": Rect2(36,375,253,226), "end": Rect2(369,353,236,268),
	"boss": Rect2(644,345,269,271), "depth": Rect2(982,349,221,277),
	"integrity": Rect2(46,660,237,276), "ingots": Rect2(332,712,278,176),
	"hope": Rect2(643,659,270,270), "operators": Rect2(947,692,290,208),
	"back": Rect2(34,990,252,210), "drawer": Rect2(374,981,205,230),
	"pause": Rect2(682,983,196,233), "resume": Rect2(1001,976,208,244),
}
static var textures: Dictionary = {}

static func art(id: String) -> Texture2D:
	if not textures.has(id):
		if REGIONS.has(id):
			var symbol := AtlasTexture.new()
			symbol.atlas = ATLAS
			symbol.region = REGIONS[id]
			symbol.filter_clip = true
			textures[id] = symbol
		else:
			textures[id] = load(ROOT + id + ".png")
	return textures[id]

static func paint(canvas: CanvasItem, id: String, rect: Rect2, tint := Color.WHITE, mirrored := false) -> void:
	var icon := art(id)
	if icon == null:
		return
	var factor := minf(rect.size.x / icon.get_width(), rect.size.y / icon.get_height())
	var extent := icon.get_size() * factor
	var dest := Rect2(rect.get_center() - extent * 0.5, extent)
	if mirrored:
		dest.size.x *= -1.0
	canvas.draw_texture_rect(icon, dest, false, tint)
