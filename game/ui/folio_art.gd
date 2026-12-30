extends RefCounted
## First-round desktop prints. Optical bounds exclude the neighbouring cells.
const PRINTS := {
	"map":Rect2(54,95,242,205), "folder":Rect2(354,94,244,198),
	"letter":Rect2(663,112,233,175), "radio":Rect2(965,56,240,268),
	"gear":Rect2(52,382,245,241), "town":Rect2(345,378,236,242),
	"chest":Rect2(648,400,258,215), "layers":Rect2(965,386,230,227),
	"heart":Rect2(47,698,247,211), "sword":Rect2(356,680,230,232),
	"coin":Rect2(658,680,237,240), "flag":Rect2(976,667,228,249),
	"wrench":Rect2(56,974,230,234), "pin":Rect2(370,966,197,249),
	"note":Rect2(656,981,215,225), "speaker":Rect2(951,996,261,204)
}
static var cache := {}

static func icon(id: String) -> Texture2D:
	return _part("folio",id,PRINTS[id])

static func _part(sheet: String, id: String, region: Rect2) -> Texture2D:
	if not cache.has(id):
		var part := AtlasTexture.new()
		part.atlas = load("res://assets/interface/" + sheet + ".png")
		part.region = region
		part.filter_clip = true
		cache[id] = part
	return cache[id]
