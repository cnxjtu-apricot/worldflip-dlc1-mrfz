extends RefCounted
const SPRING := 8
const RELAY := 9
const ICE := 10
const FIRE := 11
const GATE := 12
const SHIELD := 13
const WORLDS := ["tree_forest","sand_sand03","sea_ship","beast_dog_fort","mecha_old_town",
	"japan_shrine","snow_plain","hell_valley","cyber_punk_highway","shibuya_street"]

const NAMES := ["forest","desert","ocean","fort","factory","shrine","snow","valley","highway","city"]
const ROOT := "res://battle/art/fields/"
const COURTS := ROOT+"courts/"

const SURVEY := ROOT+"survey/"
const POSTS := [
	Rect2(24,69,339,275),Rect2(383,73,333,271),Rect2(732,71,335,273),Rect2(1085,54,344,290),
	Rect2(25,395,341,284),Rect2(380,393,343,286),Rect2(732,393,340,286),Rect2(1086,399,341,280),
	Rect2(22,744,346,272),Rect2(381,742,342,274)]
const BEACONS := [
	Rect2(76,28,286,320),Rect2(401,20,313,328),Rect2(738,20,316,328),Rect2(1069,20,310,328),
	Rect2(65,350,296,329),Rect2(400,350,308,329),Rect2(737,350,308,329),Rect2(1077,350,302,329),
	Rect2(64,685,303,330),Rect2(397,685,305,330)]

static func landmark(site: int, objective:=false) -> AtlasTexture:
	var plate := "beacons" if objective else "posts"
	var region: Rect2 = BEACONS[site] if objective else POSTS[site]
	return _crop((720 if objective else 700)+site,load(SURVEY+plate+".png"),region)

static func land_path(site: int, edition:=0) -> String:
	return SURVEY+NAMES[site]+("12" if edition<2 else "345")+".png"

static func ground(level: Dictionary) -> Texture2D:
	return load(level.backdrop)

# One surveyed board has a continuous service verge and an inset gate.
# The other editions have different openings, return bays and switches.
static func service_court(level: Dictionary) -> bool:
	return not level.has("solids") and level.world == "cyber_punk_highway" and level.edition == 0

## Painted as whole pieces. Columns are the vacant post, four switches,
## enemy opening and defended relay. The sheets only load on first use.
const INSETS := [
	[Rect2(50,51,208,200),Rect2(295,47,201,206),Rect2(527,47,202,206),Rect2(759,47,204,206),Rect2(994,48,209,204),Rect2(33,90,285,187),Rect2(336,83,208,200)],
	[Rect2(48,289,212,204),Rect2(294,286,201,209),Rect2(525,286,206,209),Rect2(758,286,205,209),Rect2(994,286,210,209),Rect2(33,367,290,174),Rect2(339,348,203,202)],
	[Rect2(48,526,212,209),Rect2(290,526,209,209),Rect2(525,526,209,209),Rect2(756,526,209,209),Rect2(993,526,212,209),Rect2(34,619,287,186),Rect2(334,610,212,207)],
	[Rect2(48,768,212,206),Rect2(291,766,207,208),Rect2(525,767,209,207),Rect2(757,767,209,207),Rect2(992,767,213,207),Rect2(30,884,295,189),Rect2(340,877,204,201)],
	[Rect2(46,1008,215,208),Rect2(290,1005,209,212),Rect2(524,1005,209,212),Rect2(756,1005,211,212),Rect2(993,1005,212,212),Rect2(33,1144,289,197),Rect2(333,1139,216,211)],
	[Rect2(55,62,196,185),Rect2(297,60,192,189),Rect2(532,60,192,189),Rect2(767,60,192,188),Rect2(1002,60,194,189),Rect2(573,101,288,176),Rect2(881,88,201,196)],
	[Rect2(55,296,196,187),Rect2(297,288,192,198),Rect2(532,288,192,198),Rect2(767,288,192,198),Rect2(1003,288,193,198),Rect2(567,354,298,186),Rect2(880,345,205,205)],
	[Rect2(55,535,196,183),Rect2(297,529,192,193),Rect2(532,529,192,193),Rect2(767,530,193,192),Rect2(1001,530,195,192),Rect2(568,625,299,180),Rect2(880,611,207,204)],
	[Rect2(55,768,196,185),Rect2(297,767,191,188),Rect2(532,767,191,188),Rect2(767,767,192,188),Rect2(1002,767,193,188),Rect2(569,898,300,172),Rect2(886,879,200,200)],
	[Rect2(55,1005,196,184),Rect2(297,1002,191,190),Rect2(531,1002,192,190),Rect2(767,1002,192,190),Rect2(1002,1002,193,190),Rect2(570,1157,295,182),Rect2(883,1144,201,201)],
]

static func inset(site: int, kind: int) -> AtlasTexture:
	var key := 400+site*7+kind
	if cache.has(key): return cache[key]
	var sheet := "stations" if kind>=5 else ("panels_a" if site<5 else "panels_b")
	return _crop(key,load(COURTS+sheet+".png"),INSETS[site][kind])

static func hardware(level: Dictionary, index: int) -> AtlasTexture:
	if not service_court(level):
		if index<7: return obstacle(level.site,index)
		if index>=SPRING and index<=SHIELD: return inset(level.site,index-SPRING+1)
		return fixture(level.world,index)
	var key := 300+index
	if cache.has(key): return cache[key]
	var kit: Texture2D = load(ROOT+"highway_insets.png")
	return _crop(key,kit,SERVICE_CUTS[index])

const SERVICE_CUTS := [
	Rect2(33,94,270,195),Rect2(350,67,244,226),Rect2(642,94,282,189),Rect2(963,87,266,202),
	Rect2(30,402,275,167),Rect2(336,374,270,207),Rect2(649,400,271,180),Rect2(963,383,266,199),
	Rect2(38,671,237,222),Rect2(351,671,240,222),Rect2(665,671,238,222),Rect2(977,671,241,222),
	Rect2(28,984,277,218),Rect2(351,984,229,218)]

const OBSTACLES := [
	[Rect2(4,41,242,163),Rect2(251,40,185,159),Rect2(443,41,221,160),Rect2(671,29,180,173),Rect2(858,41,211,152),Rect2(1071,51,201,140),Rect2(1279,31,201,173)],
	[Rect2(7,252,212,162),Rect2(226,246,197,168),Rect2(435,264,209,148),Rect2(644,261,196,150),Rect2(852,247,206,169),Rect2(1061,264,203,147),Rect2(1270,257,206,154)],
	[Rect2(25,458,155,171),Rect2(206,482,215,141),Rect2(429,480,207,143),Rect2(648,451,183,178),Rect2(842,466,212,163),Rect2(1058,494,201,128),Rect2(1265,469,214,151)],
	[Rect2(10,680,204,144),Rect2(237,665,179,168),Rect2(430,673,188,152),Rect2(639,699,197,127),Rect2(849,678,200,149),Rect2(1058,683,206,142),Rect2(1287,673,181,157)],
	[Rect2(9,883,208,143),Rect2(221,868,199,162),Rect2(426,876,211,149),Rect2(645,880,197,149),Rect2(853,874,189,155),Rect2(1050,880,213,145),Rect2(1270,881,206,143)],
	[Rect2(17,45,185,152),Rect2(228,71,202,119),Rect2(452,45,184,152),Rect2(663,40,161,169),Rect2(856,60,207,136),Rect2(1083,46,186,156),Rect2(1286,52,184,144)],
	[Rect2(10,247,197,169),Rect2(226,255,192,157),Rect2(447,247,165,170),Rect2(635,263,214,149),Rect2(860,247,196,161),Rect2(1072,269,203,138),Rect2(1286,247,192,165)],
	[Rect2(9,454,196,162),Rect2(221,454,200,157),Rect2(434,462,196,148),Rect2(639,467,207,139),Rect2(860,458,196,152),Rect2(1071,462,188,148),Rect2(1274,454,208,157)],
	[Rect2(8,670,202,131),Rect2(229,664,188,141),Rect2(432,672,199,133),Rect2(650,658,185,147),Rect2(852,663,202,139),Rect2(1071,663,190,140),Rect2(1283,663,194,141)],
	[Rect2(7,878,213,134),Rect2(235,849,183,172),Rect2(433,849,198,169),Rect2(642,877,202,136),Rect2(854,880,196,132),Rect2(1060,874,201,139),Rect2(1269,871,208,142)],
]

static func obstacle(site: int, index: int) -> AtlasTexture:
	var key := 500+site*7+index
	if cache.has(key): return cache[key]
	var atlas := COURTS+("blocks_a.png" if site<5 else "blocks_b.png")
	return _crop(key,load(atlas),OBSTACLES[site][index])

static func post(world: String, index:=0) -> AtlasTexture:
	return obstacle(WORLDS.find(world),index)

# Crop the painted rows independently to keep neighbours out of the downsample.
static func fixture(world: String, index: int) -> AtlasTexture:
	var site := WORLDS.find(world)
	var key := 100+16*site+index
	if cache.has(key): return cache[key]
	var kit: Texture2D = load(ROOT+"kit_"+NAMES[site]+".png")
	var row := index/4
	var y := [0,310,624,933,1254]
	if site in [0,1]: y = [0,303,607,917,1254]
	if site == 2: y = [0,326,619,931,1254]
	var x := [0,313,627,940,1254]
	if site == 3 and index==12: x[1] = 327
	var col := index%4
	var box := Rect2(x[col],y[row],x[col+1]-x[col],y[row+1]-y[row])
	return _crop(key,kit,box.grow(-3.))

const RAILS := preload("res://battle/art/fields/fences.png")
const DECKS := preload("res://battle/art/fields/crossings.png")
const HAZARDS := preload("res://battle/art/fields/habitats.png")
const RAIL_CELLS := [
	Rect2(27,118,585,156),Rect2(639,134,590,137),Rect2(26,345,585,140),Rect2(641,345,587,140),
	Rect2(26,558,584,140),Rect2(641,556,585,147),Rect2(20,748,590,167),Rect2(640,765,590,147),
	Rect2(26,998,580,141),Rect2(637,951,595,194)]
const BRIDGE_CELLS := [
	Rect2(30,78,564,187),Rect2(663,81,556,181),Rect2(29,319,569,184),Rect2(656,320,570,184),
	Rect2(34,560,554,195),Rect2(653,560,573,190),Rect2(29,792,564,208),Rect2(650,797,580,197),
	Rect2(29,1039,567,192),Rect2(655,1041,570,187)]
const HAZARD_CELLS := [
	Rect2(4,94,359,201),Rect2(374,54,342,272),Rect2(718,73,402,229),Rect2(1124,41,296,285),
	Rect2(7,432,353,199),Rect2(360,346,354,330),Rect2(716,365,391,307),Rect2(1129,334,301,357),
	Rect2(7,780,359,191),Rect2(395,686,294,362),Rect2(701,704,395,325),Rect2(1102,739,315,273)]
static var cache := {}

static func _crop(key: int, source: Texture2D, region: Rect2) -> AtlasTexture:
	if not cache.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = source
		tile.region = region
		tile.filter_clip = true
		cache[key] = tile
	return cache[key]

static func rail(world: String) -> AtlasTexture:
	var i := WORLDS.find(world)
	return _crop(i,RAILS,RAIL_CELLS[i])

static func bridge(world: String) -> AtlasTexture:
	var i := WORLDS.find(world)
	return _crop(10+i,DECKS,BRIDGE_CELLS[i])

static func hazard(index: int) -> AtlasTexture:
	return _crop(20+index,HAZARDS,HAZARD_CELLS[index])
