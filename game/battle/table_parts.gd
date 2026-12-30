extends RefCounted
## Art shared between the diagram, mounted fixtures and cabinet. All crops
## refer to the original sheets. No per-frame image reads or region scans.
const SWITCHES := preload("res://battle/art/fields/switchgear.png")
const RACK := preload("res://battle/art/fields/rack.png")
const WHEEL := preload("res://battle/art/fields/flywheel.png")
const IRIS := preload("res://battle/art/fields/iris.png")
const POSTS := [preload("res://battle/art/fields/crown_a.png"),preload("res://battle/art/fields/crown_c.png")]
enum { SPRING, RELAY, CIRCLE, ICE, FIRE, SQUARE, GATE, SHIELD, CAP }
const PARTS := [
	Rect2(30,0,378,403), Rect2(447,0,379,403), Rect2(864,0,396,395),
	Rect2(32,414,389,350), Rect2(447,414,394,350), Rect2(868,401,389,363),
	Rect2(11,779,435,428), Rect2(451,764,390,446), Rect2(881,790,388,420)]
const BARS := [
	Rect2(20,49,730,163),Rect2(792,82,720,120),
	Rect2(13,301,744,182),Rect2(785,306,735,169),
	Rect2(13,597,743,128),Rect2(795,524,713,249),
	Rect2(14,826,740,163),Rect2(785,826,736,163)]
const METER := [Rect2(32,9,686,692),Rect2(797,5,680,700),Rect2(1671,31,305,301),Rect2(1671,385,305,302)]
const X := [13,221,437,639,845,1046,1253,1475]
const Y := [[5,221,438,648,854,1056],[10,219,431,640,843,1050]]
static var atlas := {}

static func _cut(key: int, sheet: Texture2D, area: Rect2) -> AtlasTexture:
	if not atlas.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		tile.region = area
		tile.filter_clip = true
		atlas[key] = tile
	return atlas[key]

static func fixture(id: int) -> AtlasTexture:
	return _cut(id,SWITCHES,PARTS[id])

static func bar(id: int) -> AtlasTexture:
	return _cut(10+id,RACK,BARS[id])

static func meter(id: int) -> AtlasTexture:
	return _cut(20+id,WHEEL,METER[id])

static func shutter(id: int) -> AtlasTexture:
	return _cut(24+id,IRIS,Rect2(27+627*(id%2),25+627*(id/2),561,561))

static func post(site: int, column: int) -> AtlasTexture:
	var sheet := site/5
	var row := site%5
	var bounds := Rect2(X[column],Y[sheet][row],X[column+1]-X[column],Y[sheet][row+1]-Y[sheet][row])
	return _cut(30+site*7+column,POSTS[sheet],bounds)
