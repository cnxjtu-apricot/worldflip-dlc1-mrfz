extends Node2D
## A patrol sprite's origin is the point on the road between its feet.
## Only tick() advances the animation. The patrol owns movement and combat.
const Pose := preload("res://battle/skill_pose.gd")
const Maps := preload("res://battle/maps.gd")
const Impact := preload("res://battle/impact_response.gd")
const SHADOW := preload("res://assets/beacon/native/starting_effect_e.png")
const ROLES := ["crawler","runner","thrower","heavy"]
const FALL_TIME := .42
const FOE_CELL := Vector2i(112,112)
const FOE_BOB := ["spirit","lich_wind_single","guardian_totem_single","clione",
	"arch_evil_single","bug1","bug2","administrator_light_single","low_level_ghost",
	"ghost_girl","arch_evil_tripple_single_a","enemy_snowbat","enemy_snowwisp",
	"guardian_totem_another","runaway_drone_a","runaway_drone_b","abyss_beast1",
	"abyss_beast2","eye_dragon_boss"]
# The original board uses front-view actors. Mirror right-facing sprites only.
const MIRROR := ["spirit","wolf_soldier","dog_soldier","genin","ghost_girl",
	"enemy_snowbat","enemy_devil_soldier","white_tiger_ghost_thunder_single"]
static var _measurements := {}

var _sheet: Texture2D
var _poses: Dictionary
var _size: float
var _facing := 1.
var _boss := false
var _flies := false
var _mirror := false
var _moving := false
var _stationary := false
var _cycle := 0.
var _elapsed := 0.
var _duration := 0.
var _release := 0.
var _skill := false
var _hurt := 0.
var _fallen := -1.
var _bounds: Rect2
var _pivot: Vector2
var _pitch: float
var _cell := Vector2.ZERO
var _index := 0
var _step := Vector2.ZERO
var _lean := 0.
var _lane := 0.
# Impact._scatter uses the drawing surface's zoom for screen-space kick.
const zoom := 1.


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _setup(id: String, height_px: float) -> void:
	_size = maxf(height_px,1.)
	_moving = false
	_elapsed = 0.
	_duration = 0.
	_hurt = 0.
	_fallen = -1.
	# Desynchronise walk cycles without consuming the combat RNG.
	_cycle = posmod(hash(id)+get_instance_id(),1073)*.001
	show()
	tick(0.,false)


func operator(card: Dictionary, height_px: float) -> void:
	_stationary = false
	_facing = 1.
	_boss = false
	_flies = false
	_mirror = false
	_poses = Pose.clips(card.id)
	_sheet = Pose.sheet(card.id)
	_cell = Pose.CELL
	var center := Vector2(_poses.center[0],_poses.center[1])
	_pivot = center + Vector2.DOWN*float(_poses.height)*.5
	_pitch = height_px/float(_poses.height)
	_bounds = Rect2(center-Vector2.ONE*float(_poses.height)*.5,Vector2.ONE*float(_poses.height))
	_setup(card.id,height_px)


func monster(kind: int, boss: bool, height_px: float, stationary:=false) -> void:
	_stationary=stationary
	# Each world contributes four regular foes, followed by its own boss.
	var site := posmod(kind if boss else floori(float(kind)/ROLES.size()),Maps.WORLDS.size())
	var role: String = "boss" if boss else ROLES[posmod(kind,ROLES.size())]
	var id: String = Maps.worlds[Maps.WORLDS[site]].enemies[role].id
	_facing = -1.
	_boss = boss
	_flies = id in FOE_BOB
	_mirror = id in MIRROR
	_sheet = load(Maps.ROOT+id+".png")
	_cell = Vector2(FOE_CELL)
	if not _measurements.has(id):
		_measurements[id] = _measure(_sheet)
	_poses = _measurements[id]
	_bounds = _poses.bounds
	_pivot = Vector2(_bounds.get_center().x,_bounds.end.y)
	_pitch = height_px/maxf(_bounds.size.y,_bounds.size.x/1.55)
	_setup(id,height_px)


static func _measure(sheet: Texture2D) -> Dictionary:
	# Sample once per species. Some board attack rows include the projectile
	# alone or a body that has already moved out of frame. Those cels would
	# cut off the actor in a side view. Use a neutral lunge in their place.
	var pixels := sheet.get_image()
	if pixels.is_compressed(): pixels.decompress()
	var walk := Rect2i()
	var frames: Array[Rect2i] = []
	for i in 24:
		var area := pixels.get_region(Rect2i(Vector2i(i%8,i/8)*FOE_CELL,FOE_CELL)).get_used_rect()
		frames.append(area)
		if i<8 and area.has_area(): walk = walk.merge(area) if walk.has_area() else area
	var rows := [[],[]]
	for i in range(8,24):
		var box := frames[i]
		if box.position.x<1 or box.position.y<1 or box.end.x>=112 or box.end.y>=112: continue
		if box.size.x<walk.size.x*.48 or box.size.y<walk.size.y*.48: continue
		if box.size.y>walk.size.y*1.46: continue
		if box.get_center().distance_to(walk.get_center())>24.: continue
		rows[i/8-1].append(i)
	return {"bounds":Rect2(walk),"frames":frames,"ready":rows[0],"active":rows[1]}


## Return the delay until the weapon connects or the projectile is fired.
func attack(skill := false) -> float:
	if _fallen>=0.: return 0.
	_elapsed = 0.
	_skill = skill
	if _facing>0.:
		var clip: Dictionary = _poses.skill if _skill else _poses.attack
		_release = float(_poses.release if _skill else clip.ms[0]+clip.ms[1])*.001
		_duration = float(clip.length)*.001
	else:
		_release = .30 if _boss else .20
		_duration = _release+.32
	tick(0.,_moving)
	return _release


func hit() -> void:
	if _fallen>=0.: return
	_hurt = .18
	queue_redraw()


func fall() -> void:
	if _fallen>=0.: return
	_fallen = 0.
	queue_redraw()


func tick(delta: float, moving: bool) -> void:
	if _fallen>=0.:
		_fallen += delta
		if _fallen>=FALL_TIME: hide()
		else: queue_redraw()
		return
	_moving = moving
	_elapsed += delta
	_cycle = fmod(_cycle+delta,120.)
	_hurt = maxf(0.,_hurt-delta)
	_step = Vector2.ZERO
	_lean = 0.
	_lane = 0.
	var swing := _elapsed<_duration
	if _facing>0.:
		if swing:
			var clip: Dictionary = _poses.skill if _skill else _poses.attack
			_index = Pose.idle_index(clip,minf(_elapsed,_duration-.0001))
		else:
			_index = Pose.idle_index(_poses.walk if moving else _poses.idle,_cycle)
			_lean = .055 if moving else 0.
	else:
		_index = 0 if _stationary else floori(_cycle*(9. if moving else 6.))%8
		if swing:
			var wind := _elapsed<_release
			var row: Array = _poses.ready if wind else _poses.active
			var phase := _elapsed/_release if wind else (_elapsed-_release)/.32
			if not row.is_empty():
				_index = row[mini(floori(phase*row.size()),row.size()-1)]
				# Match the anchored walking silhouette even in a lunging pose.
				var box := Rect2(_poses.frames[_index])
				_step = (_bounds.get_center()-box.get_center())*_pitch
				if not _flies:
					_step.y = minf(_step.y,(_bounds.end.y-box.end.y)*_pitch)
				if _mirror: _step.x = -_step.x
		if _flies:
			_step.y -= _size*(.11+.045*sin(_cycle*6.))
		elif moving and not swing:
			_step.y -= _size*.07*absf(sin(_cycle*14.))
			_lean = -.06
	if swing:
		var prepare := smoothstep(0.,_release*.70,_elapsed)
		var extend := smoothstep(_release*.70,_release+.04,_elapsed)
		var settle := smoothstep(_release+.04,_duration,_elapsed)
		_lane = _facing*((extend-prepare)*.07+(extend-settle)*.15)
		_lean = _lane*.55
	var recoil := sin(_hurt/.18*PI)
	_lane -= _facing*recoil*(.05 if _boss else .14)
	_lean -= _facing*recoil*.13
	_step += Vector2(_lane,-recoil*.045)*_size
	queue_redraw()


func _draw() -> void:
	if not _sheet: return
	var fade := maxf(0.,_fallen/FALL_TIME)
	var shade := Vector2(_size*1.13,_size*.22)
	var offset := Vector2(_lane*_size,0.)
	draw_texture_rect(SHADOW,Rect2(offset-shade*.5,shade),false,Color(.025,.025,.05,.52*(1.-fade)))
	var rise := Vector2(-_facing*.65*fade,-sin(PI*fade)*.33)*_size
	draw_set_transform((_step+rise).round(),_lean-_facing*fade*.98,Vector2(-1. if _mirror else 1.,1.))
	var rect := Rect2((-_pivot*_pitch).round(),(_cell*_pitch).round())
	var source := Rect2(Vector2(_index%8,_index/8)*_cell,_cell)
	if fade>.18:
		Impact._scatter(self,_sheet,rect,source,_bounds,(fade-.18)/.82)
		return
	var flash := 1. if _fallen>=0 else smoothstep(.08,.15,_hurt)
	draw_texture_rect_region(_sheet,rect,source,Color(1.+flash*2.5,1.+flash*1.1,1.+flash*.55))

