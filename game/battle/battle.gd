extends Control

signal finished(result: Dictionary)
signal back_requested
signal cued(id: String, pan: float, trim: float, pitch: float)

const RelicEffects = preload("res://battle/relic_effects.gd")
const Maps = preload("res://battle/maps.gd")
const LiveField := preload("res://battle/live_field.gd")
const GroundSolids := preload("res://battle/ground_solids.gd")
const FieldActions := preload("res://battle/field_actions.gd")
const GroundRoutes := preload("res://battle/ground_routes.gd")
const SkyRail := Maps.SkyRail
const Highland := preload("res://battle/highland.gd")
const TableMeter := preload("res://battle/table_meter.gd")
const Blades := preload("res://battle/host_paddles.gd")
const NativeField := preload("res://battle/host_field_effects.gd")
const EnemyOffense := preload("res://battle/enemy_offense.gd")
const BossBattle := preload("res://battle/boss_battle.gd")
const Impact := preload("res://battle/impact_response.gd")
const PF := preload("res://battle/native/power_flip_data.gd")
const Fever := preload("res://battle/native/fever_state.gd")
const Hardware = preload("res://battle/field_hardware.gd")
const Links := preload("res://battle/field_links.gd")
const SkillDirector := preload("res://battle/skill_director.gd")
const SkillBurst := preload("res://battle/skill_burst.gd")
const SkillSupport := preload("res://battle/skill_support.gd")
const Operators = preload("res://battle/trial_operators.gd")
const Ink = Color("#e2ebe5")
const Sub = Color("#91a9ad")
const Teal = Color("#72dfc3")
const Gold = Color("#e7b960")
const Red = Color("#e77969")
const Dark = Color("#142127")
const Rails = Color("#38565d")
const TeamColors = [Color("#78e2d0"), Color("#f0c364"), Color("#acb9f4"), Color("#ffaaa1")]
const Step = 1.0 / 120.0
const Field = Rect2(39, 152, 642, 943)
const LaunchOffset = Vector2(5,-97)
const GroundDash := preload("res://battle/ground_dash.gd")
const Sortie := preload("res://battle/sortie.gd")
const Radius = 19.0
const RejoinSeconds = 20.0
const FallDamage = 10.0
const RailRadius = 6.0
# Angles here rotate the native outline, which already contains its resting incline.
const RestAngle = 0.0
const HostScale := Blades.WORLD_SCALE
const PassSpeed = 200.0
const SniperReach = 148.0
const CasterReach = 170.0
const PassRelease = 24.0
const MaxTeams = Operators.MAX_TEAMS
const TeamCapacity = Operators.TEAM_CAPACITY
const ReservePageSize := 6
const PostSwipe := 32.
const InitialDP := 10.
const MaxDP := 99.
const NaturalDP := 1.5
const DrawerX = 475.0
# Existing effect renderers also consume this scale. The drawer now
# overlays the field and never changes its aspect ratio or hit points.
const DrawerScale := Vector2.ONE
const HPGreen = Color("#9ace72")
const SPBlue = Color("#54c7e4")
const SPFull = Color("#ffcf65")
const BattleArt = "res://battle/art/"
const TouchMap := preload("res://battle/touch_map.gd")
const MousePointer = -2
const NoPointer = -99
const SwipeDistance = 52.0
const TapDistance = 18.0
const TapSeconds = 0.28

var encounter: Dictionary = {}
var roster: Array[Dictionary] = []
var deployed := {}
var relics: Array = []
var loadout := RelicEffects.new([],[],0)
var level: Dictionary

var world_bounds: Rect2
var rim := PackedVector2Array()
const Surface := preload("res://battle/field_surface.gd")
var ground: TextureRect
var paddle_angles := [RestAngle, RestAngle]
var rising := [false,false]
var swing_id := [0,0]
var blade_polygons := [PackedVector2Array(),PackedVector2Array()]
var field_fx := NativeField.new()
var enemy_offense := EnemyOffense.new()
var impact := Impact.new()
var skill_show := SkillDirector.new()
var program := Operators.Program.new()
var potential := preload("res://battle/potential/ledger.gd").new()
var fever := Fever.new()
var return_wings := preload("res://battle/return_wings.gd").new()
var panel_hits := 0
var pf_launches := 0
var sword_casts: Array[Dictionary] = []
var paddle_audio: AudioStreamPlayer
var bumper_audio: AudioStreamPlayer
var next_chime := 0.0
var zoom := 1.0
var launch_speed_scale := 1.0
var waves: Array[Dictionary] = []
var foes: Array[Dictionary] = []
var teams: Array[Dictionary] = []
var pending: Array[Dictionary] = []
var recovering: Array[Dictionary] = []
var dp := InitialDP
var post_pick := -1
var post_facing := Vector2.UP
var post_aiming := false
var post_start := Vector2.UP
var post_skill := false
var deploy_limit := 4
var withdrawing := false
var withdraw_serial := -1
var retreat_until := -1.
var relay_target := -1
var relay_owner := -1
var retreat_btn: Button
var cost_snapshot := -1
var command_saved := false
var rejoin_delay := RejoinSeconds
var effects: Array[Dictionary] = []
var hits_log: Array[Dictionary] = []
var contributions := {}


# Match records live outside the combat dictionaries. Returning operators
# retain their tally and a delayed projectile keeps its original owner.
func credit(source: Dictionary, term: String, value := 1.) -> void:
	if value<=0. or not source.has("id") or not source.has("_serial"): return
	if term=="skills":
		if not relics.is_empty(): loadout.cast(source,clock)
		if source.has("_drill_output"): source["_drill_until"]=clock+1.
	var key: String = str(source.id)
	if not contributions.has(key):
		contributions[key]={"first":snappedf(clock,.01),"deploys":0.,"damage":0.,"healing":0.,"hits":0.,"skills":0.,"kills":0.,"contact":0.,"hurt":0.,"guard":0.}
	var row: Dictionary=contributions[key]
	row[term]=float(row.get(term,0.))+value


func _report() -> Dictionary:
	var logbook:=contributions.duplicate(true)
	for row in logbook.values():
		for term in row.keys(): row[term]=snappedf(row[term],.01)
	return logbook

var strikes: Array[Dictionary] = []
var visual_cache: Dictionary = {}
var rng := RandomNumberGenerator.new()

var starting_life := 8
var life := 8
var starting_shield := 0
var taken := 0
var killed := 0
var spilled := 0
var boss_killed := false
var boss: Dictionary = {}
var boss_controller: BossBattle
var queue_cursor := 0
var clock := 0.0
var accumulator := 0.0
var assist := false
var demo_playback := false
var accelerated := false
var assist_clock := 0.0
var selected_team := 0
var selected_reserve := -1
var drawer_open := false
var placing := false
var inspect_team := -1
var touch_button: Button
var paused := false
var ended := false
var left_held := false
var right_held := false
var left_kick := 0.0
var right_kick := 0.0
var rescue_spent := false
var best_combo := 0
var reserve_page := 0
const Desktop := preload("res://ui/desktop_controls.gd")
const Marks := preload("res://ui/interface_marks.gd")
const Plate := preload("res://ui/ship_plate.gd")
var march:=preload("res://journey/encounter.gd").new()
var call_btn: Button
var assist_btn: Button
var deploy_btn: Button
var chrome: Control
var pause_btn: Button
var reserve_visible: Array[int] = []
var touch_mapping := TouchMap.defaults()
var touch_labels := TouchMap.mobile()
var keyboard_held := [false,false]
var swipe_fingers: Dictionary = {}
var swipe_owner := NoPointer
var reserve_pointer := NoPointer

var exit_btn: Button
var resume_btn: Button
var team_buttons: Array[Button] = []
var overlay: Control
var drag_origin := Vector2.ZERO
var drag_at := Vector2.ZERO
var drag_id := -1



func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	impact.attach(self)
	skill_show.attach(self)
	_build_controls()
	if not encounter.is_empty():
		_begin()


func setup(spec: Dictionary, picked: Array, hp: int, items: Array) -> void:
	encounter = spec.duplicate(true)
	if encounter.is_empty():
		encounter = {"id": "entry", "title": "森林中继", "floor": 1, "map_index": 0}
	deploy_limit = maxi(1,int(encounter.get("deploy_limit",4)))
	roster.clear()
	var extras: Dictionary=encounter.get("blessings",{})
	starting_shield=maxi(0,int(extras.get("shield",0)))
	loadout=RelicEffects.new(picked,items,int(encounter.get("seed",321)),extras,hp)
	for i in range(picked.size()):
		if picked[i] is Dictionary:
			var member: Dictionary = picked[i].duplicate(true)
			member["_serial"] = roster.size()
			member["_paid"] = 0
			member["hp_max"] = float(member.get("hp", 115.0 + 14.0 * float(member.get("rarity", 5)))) * _promotion(member, 1.18)
			if not items.is_empty(): loadout.apply(member,Operators.is_highland(member))
			member["hp"] = member.hp_max
			member["charge"] = 0.0
			member["attack_module"] = member.get("attack_module", {"狙击":"rapid_shot", "术师":"arts_cast"}.get(member.get("class",""), "contact"))
			member["pass_target"] = -1
			member["shots_left"] = 0
			member["next_basic"] = 0.0
			member["followup_at"] = 0.0
			if member.get("trial_operator",false):
				Operators.prepare(member)
			roster.append(member)
	starting_life = maxi(0, hp)
	life = starting_life + starting_shield + loadout.bonus_life
	relics = items.duplicate()
	if is_node_ready():
		_begin()


func activate_demo(fast: bool = false) -> void:
	assist = true
	demo_playback = true
	accelerated = fast
	paused = false
	_refresh_controls()


func simulate(seconds: float) -> void:
	var steps := maxi(0, roundi(seconds / Step))
	impact.simulating = true
	skill_show.finish()
	skill_show.clear_hold()
	impact.cancel_motion()
	for tick in range(steps):
		if ended or encounter.is_empty():
			break
		_step(Step)
	impact.simulating = false


func _begin() -> void:
	rng.seed = int(encounter.get("seed", 321))
	level = Maps.layout(int(encounter.get("map_index", 0)),int(encounter.get("board_variant",0)))

	zoom = level.zoom
	world_bounds = Rect2(Field.position / zoom, Field.size / zoom)
	rim = level.rim
	return_wings.reset(level)
	if DisplayServer.get_name() != "headless":
		if ground==null:
			ground = TextureRect.new()
			ground.name = "Ground"
			add_child(ground)
		Surface.prepare(ground,level)
	paddle_angles.fill(RestAngle)
	rising.fill(false)
	swing_id.fill(0)
	_update_blade_polygons()
	fever.reset()
	field_fx.reset()
	enemy_offense.shots.clear()
	impact.reset()
	skill_show.reset()
	panel_hits = 0
	next_chime = 0.0
	pf_launches = 0
	sword_casts.clear()
	launch_speed_scale = sqrt(1.0 / zoom)
	var launch_squad := roster.any(func(m): return m.get("trial_operator",false))
	waves = Maps.schedule(int(encounter.get("floor", 1)), bool(encounter.get("boss", false)), level,
		launch_squad and roster.size() > TeamCapacity, encounter.get("variant") == "urgent")
	waves=march.begin(encounter,level,waves)
	teams.clear()
	pending.clear()
	recovering.clear()
	foes.clear()
	effects.clear()
	strikes.clear()
	hits_log.clear()
	command_saved = false
	rejoin_delay = RejoinSeconds * (0.9 if roster.any(func(m): return m.get("skill_kind") == "silver_slash") else 1.0)
	clock = 0.
	dp=clampf(float(march.task.get("advance",InitialDP))+float(loadout.squad.get("start_dp",0)),0.,MaxDP)
	post_pick = -1
	post_facing = Vector2.UP
	post_aiming = false
	withdrawing = false
	withdraw_serial = -1
	retreat_until = -1.
	placing = false
	inspect_team = -1
	deployed.clear()
	contributions.clear()
	program.reset(self)
	potential.reset(self)
	if potential.active: program.enabled = true
	program.extra_posts.clear()
	for i in roster.size():
		var op := roster[i]
		if op.get("kit",{}).has("neighbor"):
			Operators.gain(op,op.kit.neighbor,clock)
			op["quicker"] = true
			if i>0 and roster[i-1].get("trial_operator",false):
				Operators.gain(roster[i-1],1.,clock)
				roster[i-1]["quicker"] = true
	var first := Operators.opening_teams(roster,str(encounter.get("leader_id","")))
	for i in roster.size():
		var op: Dictionary=roster[i]
		if not first.is_empty() and first[0][0]==i:
			_new_team(op,Vector2.INF,true)
		else:
			pending.append(op)
	queue_cursor = 0
	taken = 0
	killed = 0
	spilled = 0
	boss_killed = false
	boss = {}
	boss_controller = null
	if encounter.get("boss",false):
		boss_controller = BossBattle.new()
		boss = boss_controller.setup(self)
		loadout.enemy(boss)
		foes.append(boss)
	accumulator = 0.0
	assist = encounter.get("formations") is Dictionary and encounter.formations.get("auto_start",false)==true
	demo_playback = false
	accelerated = false
	assist_clock = 0.0
	selected_team = 0
	selected_reserve = -1
	reserve_page = 0
	drawer_open = false
	paused = false
	ended = false
	rescue_spent = false
	best_combo = 0
	_release_flippers()
	_refresh_controls()
	queue_redraw()


func _process(delta: float) -> void:
	if encounter.is_empty(): return
	if ended:
		impact.finish_frame(self,delta)
		return
	if not paused and skill_show.busy():
		skill_show.advance(minf(delta,0.075))
	elif not paused and skill_show.hold_left > 0.0:
		skill_show.advance_release(minf(delta,0.075))
	elif not paused:
		skill_show.advance_release(minf(delta,0.075))
		_check_skill_hold()
		var scale := 0.1 if drawer_open or _skill_previewing() else (16.0 if accelerated else 1.0)
		if scale != 1.0: impact.cancel_motion()
		accumulator += impact.spend(minf(delta, 0.075)) * scale
		while accumulator >= Step and not ended:
			accumulator -= Step
			_step(Step)
			if skill_show.busy():
				accumulator = 0.0
				break
			if impact.stop_remaining > 0.0:
				accumulator = impact.spend(accumulator)
				# Even a long frame must present the contact tick. Carry unused
				# time into the next frame rather than skipping over the recoil.
				break
	impact.present(self)
	if drawer_open and _budget()!=cost_snapshot and reserve_pointer==NoPointer:
		_refresh_controls()
	_update_labels()
	queue_redraw()


func boss_seconds_left() -> float:
	# Keep ceil-based HUD seconds stable at exact 120 Hz boundaries.
	return maxf(0.0,snappedf(BossBattle.LIMIT-clock,.000001))


func _step(dt: float) -> void:
	if not boss.is_empty() and boss_killed:
		_finish(true, "首领已击败")
		return
	clock += dt
	gain_cost(dt*NaturalDP)
	impact.advance(clock)
	fever.advance(dt)
	_advance_blades(dt)
	while queue_cursor < waves.size() and clock >= waves[queue_cursor].time and not encounter.get("drill",false):
		_spawn_enemy(waves[queue_cursor])
		queue_cursor += 1
	program.field_tick(dt)
	LiveField.sync_posts(level)
	FieldActions.step(self,dt)
	_move_enemies(dt)
	if life <= 0:
		_finish(false, "保护点已失守")
		return
	_return_operators()
	if assist and not drawer_open and swipe_fingers.is_empty():
		_assist_field(dt)
	# A reused team slot can place a post before the squad it follows.
	# Commit all physical motion before consuming the one-step post ledger.
	for team in teams:
		if not team.highland: _move_team(team,dt)
	for team in teams:
		if team.highland: _move_team(team,dt)
	Links.advance(self)
	_advance_swords()
	field_fx.advance_panels(self,dt)
	_use_strikes()
	if boss.is_empty() or not boss_killed: _enemy_attack(dt)
	for i in range(foes.size() - 1, -1, -1):
		if foes[i].hp <= 0:
			foes.remove_at(i)
	for i in range(effects.size() - 1, -1, -1):
		if clock >= effects[i].until:
			effects.remove_at(i)
	if not boss.is_empty():
		if boss_killed: _finish(true, "首领已击败")
		elif boss_seconds_left() < 0.000001: _finish(false, "未能及时击败首领")
	elif foes.is_empty() and queue_cursor >= waves.size():
		_finish(true, "保护点仍在运行")


func cue(id: String, point := Vector2.INF, trim := 0., pitch := 1.) -> void:
	if impact.simulating or accelerated or not is_visible_in_tree(): return
	var pan := 0. if point == Vector2.INF else clampf(point.x * zoom / 360. - 1., -1., 1.)
	cued.emit(id, pan, trim, pitch)


func _spawn_enemy(entry: Dictionary) -> void:
	if queue_cursor > 0 and entry.get("wave", 0) > waves[queue_cursor-1].get("wave", 0):
		cue("wave")
	var template: Dictionary = Maps.enemy(level.world,entry.kind)
	var bias := 1.0 + maxf(0.0, float(entry.floor - 1)) * 0.10
	var multiplier := 1.10 if encounter.get("variant") == "urgent" else 1.0
	# Deep rooms already spread interceptions across a much wider field.
	# Keep normal bodies within the single surveyor's contact-hit budget.
	template.hp *= multiplier * (1.0 + 0.04 * maxf(0.0,float(entry.floor-1)))
	for field in ["armor", "attack"]:
		template[field] *= multiplier * bias
	template["pack"] = entry.get("pack",false)
	if template.pack:
		template.hp = 11.0 + entry.floor
		template.armor = 0.0
		template.speed *= 1.15
	template["hp_max"] = template.hp
	template.merge({"kind": entry.kind, "id": queue_cursor,
		"slow": 0.0, "flash": 0.0, "cool": 0.55, "locked": {},
		"fires": 0, "enhanced": bool(entry.enhance) and multiplier > 1.0, "leaked": false}, true)
	Sortie.spawn(self,template,entry)
	if march.live: march.amend(template,entry,self)
	loadout.enemy(template)
	foes.append(template)


func _move_enemies(dt: float) -> void:
	for foe in foes:
		# A stunned or downed enemy still finishes its brief impact flash.
		foe.flash = maxf(0.0, foe.flash - dt)
		var warning: bool = foe.get("motion", "") == "warning"
		if not Sortie.advance(self,foe,dt):
			if not warning and foe.get("motion", "") == "warning": cue("alert", foe.at)
			continue
		foe.leaked = true
		foe.hp = 0.0
		spilled += 1
		var cost := int(foe.leak)
		if not rescue_spent and cost==1 and "rescue_rope" in relics:
			rescue_spent = true
			cost -= 1
		life = maxi(0, life - cost)
		cue("breach" if cost > 0 else "guard", foe.at)
		if life<starting_life and loadout.squad.has("full_hp"): loadout.lose_cap(roster)
		taken += cost
		_fx("ring", foe.at, foe.at, Red, 58.0, 0.5)
		if life <= 0:
			return


func _auto_skill(member: Dictionary) -> bool:
	if member.get("trial_operator",false): return member.activation == "自动"
	return member.get("active_module", "") == "power_strike" or member.get("skill_kind", "") == "double_shot"


func _promotion(operative: Dictionary, multiplier: float) -> float:
	return multiplier if bool(operative.get("promoted", false)) else 1.0


func _launch_room(at: Vector2, first_step: Vector2) -> bool:
	if level.has("solids"):
		return GroundSolids.segment_clear(level,at,at+first_step,Radius+.45,false)
	for fixtures in [level.hardware,level.get("banks",[])]:
		for item: Dictionary in fixtures:
			var size_: float = Radius+item.radius+.45
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(at,item.a,item.b) if item.a!=item.b else item.a
			if at.distance_squared_to(near)<size_*size_: return false
			if not first_step.is_zero_approx():
				var ahead := Geometry2D.get_closest_point_to_segment(near,at,at+first_step)
				if near.distance_squared_to(ahead)<size_*size_: return false
	return true


func _safe_launch(at: Vector2, velocity: Vector2) -> Vector2:
	if _launch_room(at,Vector2.ZERO): return at
	# Only a blocked automatic spawn moves. Try the closest clear spot
	# first and keep enough room for the first few ticks of ascent.
	var step := velocity.normalized()*30.0
	for radius in range(2,110,2):
		for i in 24:
			var point := at+Vector2.RIGHT.rotated(i*TAU/24.0)*radius
			if point.y>level.paddle_center.y-42.0 or not Geometry2D.is_point_in_polygon(point,rim): continue
			if _launch_room(point,step): return point
	return at


func _opening_velocity(start: Vector2, drift: float) -> Vector2:
	# Gravity uses native board units. Clear the first intercept on every zoom.
	var crest: Vector2 = level.frame*Vector2(180.,81.)
	var climb := maxf(0.,start.y-crest.y)
	return Vector2(drift*launch_speed_scale,-sqrt(2.*640.*HostScale*climb))

func _new_team(operative: Dictionary, landing := Vector2.INF, opening := false, facing := Vector2.UP) -> void:
	if _deployed_count()>=deploy_limit or (not opening and not _room_to_open(operative)):
		return
	var n := teams.size()
	for i in range(teams.size()):
		if teams[i].members.is_empty():
			n = i
			break
	var offset := Vector2(0,-64) if n == 3 else Vector2((n - 1) * 64.0, 0)
	var velocity := _opening_velocity(level.paddle_center+LaunchOffset+offset,(n-1)*75.)
	var upper: bool = _needs_post(operative) and not (opening and operative.get("deployment",operative.get("role",""))=="both")
	var start := landing
	var post := -1
	if upper:
		post = level.get("posts",[]).find(start)
		if not Highland.vacant(self,post): return
		velocity = Vector2.ZERO
	elif landing==Vector2.INF:
		start = _safe_launch(level.paddle_center+LaunchOffset+offset,velocity)
	var team := {"id": n, "at": start, "prev": start, "vel": velocity,
		"highland":upper, "meet_target":-1, "meet_until":-1.0,
		"members": [operative], "contacts": {}, "dash_at": -1.0, "combo": 0,
		"facing":Vector2.UP,"travel":0.0,
		"last_swing": [-1,-1], "relay_ready": {}, "dash_refill": -1.0, "panel_ready": 0.0,
		"recover": 0.0, "hit_flipper": 0.0}
	if upper:
		Highland.install(self,team,post,facing)
		var preferred := selected_team
		if preferred>=0 and preferred<teams.size() and teams[preferred].highland and not teams[preferred].members.is_empty():
			preferred=teams[preferred].members[0].get("linked_team",-1)
		operative["linked_team"] = preferred if _valid_link(preferred) else _first_ground()
	else:
		operative.erase("linked_team")
		_reset_formation(team)
	if n == teams.size():
		teams.append(team)
	else:
		teams[n] = team
	selected_team = n
	if operative.has("id"): deployed[operative.id] = true
	credit(operative,"deploys")
	loadout.deployed(operative,clock)
	Operators.deploy(self,operative)


# Resolve a tracked enemy before other contacts made by the same body on the
# same physics tick. Do not attract distant foes or reorder the enemy queue.
func _contact_order(team: Dictionary, starts: Array[Vector2]) -> Array:
	if not potential.active or foes.size()<2: return foes
	for i in range(mini(starts.size(),team.members.size())):
		var op: Dictionary = team.members[i]
		if not ((op.name=="谜图" and op.get("rank",1)>=4) or (op.name=="铎铃" and op.get("rank",1)>=3)): continue
		var at := _body(team,i)
		var found := []
		for enemy in foes:
			if enemy.hp<=0. or program.flying(enemy) or team.contacts.has(Vector2i(int(enemy.id),int(op._serial))): continue
			var near := Geometry2D.get_closest_point_to_segment(enemy.at,starts[i],at+Vector2(.001,0.))
			if near.distance_to(enemy.at)<float(enemy.radius)+(Radius if i==0 else 14.): found.append(enemy)
		if found.size()<2: continue
		var first: Dictionary=found[0]
		potential.choose(op,found)
		if is_same(first,found[0]): return foes
		var order := foes.duplicate()
		order.erase(found[0])
		order.insert(order.find(first),found[0])
		return order
	return foes


func _move_team(team: Dictionary, dt: float) -> void:
	team.travel = 0.0
	if team.members.is_empty():
		return
	if team.highland:
		Highland.move(self,team,dt)
		team.travel=team.get("travel_credit",0.)
		team["travel_credit"]=0.
		_advance_members(team,dt)
		team.travel=0.
		return
	if team.recover > 0.0:
		Blades.advance_catch(self,team,dt)
		return
	if team.has("low_returns") and (not assist or team.at.y*zoom<Maps.PAINT_RECT.get_center().y):
		team.erase("low_returns")
	team.hit_flipper = maxf(0.0, team.hit_flipper - dt)
	if team.has("next_ramp"):
		if clock>team.next_ramp.until:
			team.erase("next_ramp")
		elif team.hit_flipper>0. and team.vel.y<0.:
			var order: Dictionary = team.next_ramp
			team.erase("next_ramp")
			_dash(team,order)
	dt = GroundDash.windup(self,team,dt)
	if dt<.000001:
		team.prev = team.at
		team.travel = 0.
		_advance_members(team,Step)
		return
	var riding := SkyRail.riding(team)
	if team.members.is_empty(): return
	var old: Vector2 = team.at
	var body_before: Array[Vector2] = []
	for i in range(team.members.size()):
		body_before.append(_body(team, i))
	team.prev = old
	var in_run := GroundRoutes.advance(self,team,dt)
	if not in_run and not SkyRail.advance(self,team,dt):
		team.vel.y += Blades.GRAVITY * HostScale * dt
		team.vel = team.vel.limit_length(1000.0*HostScale*launch_speed_scale)
		team.at += team.vel * dt
		_resolve_rim(team)
	if not riding and not SkyRail.riding(team):
		GroundSolids.resolve(self,team,old)
		FieldActions.cross_ball(self,team,old,dt)
		if team.members.is_empty(): return
		if team.erase("skip_sweep"):
			team.prev=team.at
			team.travel=0.
			_advance_members(team,dt)
			return
		if not in_run:
			_resolve_flippers(team)
			if team.at.y>=level.paddle_center.y-119.: _resolve_rim(team)
	elif riding and not SkyRail.riding(team):
		GroundSolids.resolve(self,team,team.at)
	var mouth: Vector2 = level.drain_center
	if team.at.y >= mouth.y and absf(team.at.x-mouth.x) < level.drain_half_width and team.vel.y > 0:
		_drain(team)
		return
	_record_formation(team)
	var traveled: float = team.at.distance_to(old)
	team.travel = traveled / HostScale
	if not team.vel.is_zero_approx(): team.facing = team.vel.normalized()
	_advance_members(team,dt)
	if riding or SkyRail.riding(team): return
	for foe in _contact_order(team,body_before):
		if foe.hp <= 0:
			continue
		for i in range(team.members.size()):
			if foe.hp <= 0.0:
				break
			var member: Dictionary = team.members[i]
			var at := _body(team, i)
			var key := Vector2i(int(foe.id), int(member._serial))
			var contact := float(foe.radius) + (Radius if i == 0 else 14.0)
			if team.contacts.has(key):
				if at.distance_to(foe.at) > contact + 7.0:
					team.contacts.erase(key)
				continue
			var near := Geometry2D.get_closest_point_to_segment(foe.at, body_before[i], at + Vector2(0.001, 0.0))
			if near.distance_to(foe.at) >= contact:
				continue
			team.contacts[key] = true
			var normal := Impact.contact_normal(body_before[i],at,foe.at,contact,team.vel)
			team.contact_axis = -normal
			if potential.active: potential.event("body",member,foe,{"lead":i==0})
			if i>0 and not _uses_highland(member): credit(member,"rear_contact")
			if i == 0:
				credit(member,"contact")
				Operators.contact_charge(self,team)
				# Fast launches carve through the marching rank. The rear guard
				# still catches a direct hit and turns the ball around.
				if foe.get("pack",false) and not _uses_highland(member) and team.vel.length() >= 320.*launch_speed_scale:
					_damage(foe,foe.hp,member,team.id,TeamColors[team.id],"直击",old)
					if team.get("pierce_until",-1.) > clock:
						Links.pierce(self,team,foe)
					team.erase("contact_axis")
					continue
			if member.get("trial_operator",false):
				Operators.contact(self,team,member,at,foe)
			elif member.attack_module == "contact" and foe.hp > 0.0:
				var power := (13.0 + float(member.get("rarity", 5)) * 2.0) * _promotion(member, 1.09)
				var boosted: bool = member.get("active_module", "") == "power_strike" and member.charge >= 1.0
				if boosted:
					member.charge = 0.0
					power *= 2.4
					_fx("slash", at, foe.at, Gold, 48.0, 0.32)
				elif _auto_skill(member):
					member.charge = minf(1.0, member.charge + 0.34)
				_damage(foe, power, member, team.id, TeamColors[team.id], "强力击" if boosted else "直击")
			team.erase("contact_axis")
			if i == 0:
				team.vel = Impact.rebound(team.vel,normal)


func _advance_members(team: Dictionary, dt: float) -> void:
	if not team.highland and team.travel>0. and not team.members.is_empty() and team.recover<=0.:
		for post in teams:
			if not post.highland or post.members.is_empty(): continue
			if _link_id(post.members[0])==team.id:
				post["travel_credit"]=float(post.get("travel_credit",0.))+float(team.travel)
	for member: Dictionary in team.members.duplicate():
		var i: int = team.members.find(member)
		if i<0: continue
		var at := _body(team,i)
		if member.get("trial_operator",false):
			if not relics.is_empty(): loadout.advance(self,member,dt)
			Operators.advance(self,team,member,at,team.facing,dt)
			continue
		if not _auto_skill(member):
			var distance: float = team.travel
			member.charge = minf(1.0, float(member.charge) + distance / 560.0 * 40.0 / float(member.get("sw", 450.0)))
		if member.attack_module != "contact":
			_ranged_pass(team,member,at)


# A single pass follows one target until it dies or leaves the outer radius.
# Speed and range are rechecked for the sniper's second ordinary attack.
func _ranged_pass(team: Dictionary, member: Dictionary, at: Vector2) -> void:
	var sniper: bool = member.attack_module == "rapid_shot"
	var reach := SniperReach if sniper else CasterReach
	var focus: Dictionary = {}
	var candidate: Dictionary = {}
	var nearest := reach
	for foe in foes:
		if foe.hp <= 0.0:
			continue
		var distance: float = at.distance_to(foe.at)
		if foe.id == member.pass_target and distance <= reach + PassRelease:
			focus = foe
		if distance <= nearest:
			candidate = foe
			nearest = distance
	if focus.is_empty():
		member.pass_target = -1
		member.shots_left = 0
	if team.highland and member.shots_left<=0 and clock>=member.next_basic:
		focus = {}
	if not team.highland and team.vel.length() < PassSpeed:
		return
	var haste := 1.+loadout.haste(member,int(encounter.get("ingots",0)),life,clock)
	if focus.is_empty():
		if candidate.is_empty() or clock < member.next_basic:
			return
		focus = candidate
		member.pass_target = focus.id
		member.shots_left = 2 if sniper else 1
		member.followup_at = clock
		member.next_basic = clock + (0.60 if sniper else 1.15) / haste
	if member.shots_left <= 0 or clock < member.followup_at or at.distance_to(focus.at) > reach:
		return
	member.shots_left -= 1
	member.followup_at = clock + 0.16 / haste
	var power := (11.0 if sniper else 22.0) * _promotion(member, 1.09)
	var tone := Color("#f9c56d") if sniper else Color("#b3a4ff")
	if sniper:
		var double: bool = _auto_skill(member) and member.charge >= 1.0
		if double:
			member.charge = 0.0
			_queue_basic(team, member, at, focus, "双发", power, tone, 0.06, 0.08)
		elif _auto_skill(member):
			member.charge = minf(1.0, member.charge + 0.25)
		_queue_basic(team, member, at, focus, "双发" if double else "速射", power, tone, 0.06)
	else:
		_fx("arts_mark", at, focus.at, tone, 45.0, 0.28)
		_queue_basic(team, member, at, focus, "术击", power, tone, 0.28)


func _queue_basic(team: Dictionary, member: Dictionary, at: Vector2, foe: Dictionary, kind: String, power: float, tone: Color, travel: float, windup := 0.0) -> void:
	var launch := clock + windup
	if windup <= 0.: cue("arts" if kind == "术击" else "arrow", at)
	var job := {"at":launch + travel, "kind":kind, "from":at, "target":foe.at, "member":member,
		"owner":team.id, "power":power, "color":tone, "focus":foe.id}
	if kind != "术击":
		_fx("bolt", at, foe.at, tone, 6.0, windup + travel)
		job.bolt = effects.back()
		job.bolt.start = launch
		job.bolt.until = job.at
		job.released = windup <= 0.0
	if member.get("trial_operator",false): job["generation"] = member.generation
	if potential.active: potential.attach(job,member._serial)
	strikes.append(job)


# After all hits for this tick, discard arrows whose target left the field.
# Ground-targeted arts and skill ticks retain their own targeting rules.
func _track_bolts() -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var job: Dictionary = strikes[i]
		if not job.has("bolt"):
			continue
		var bolt: Dictionary = job.bolt
		if job.has("generation") and (job.member.generation!=job.generation or not program.present(job.member)):
			bolt.until = clock
			strikes.remove_at(i)
			continue
		var target := {}
		for foe in foes:
			if foe.id == job.focus and foe.hp > 0.0:
				target = foe
				break
		if target.is_empty() and potential.active: target = potential.retarget(job)
		if target.is_empty():
			if potential.active: potential.complete(job)
			bolt.until = clock
			strikes.remove_at(i)
			continue
		bolt.b = target.at
		# Sample the moving shooter once at release.
		if not job.released and clock + 1.0e-8 >= bolt.start:
			var squad := teams[job.owner]
			var slot: int = squad.members.find(job.member)
			if slot >= 0:
				job.from = _body(squad, slot)
			bolt.a = job.from
			bolt.start = minf(bolt.start, clock)
			job.released = true
			cue("arrow", job.from)


func _resolve_basic(job: Dictionary) -> void:
	if job.has("generation") and (job.member.generation!=job.generation or not program.present(job.member)): return
	if job.has("batch") and not potential.resume(job): return
	if job.kind == "术击":
		_fx("arts_burst", job.target, job.target, job.color, 45.0, 0.28)
	for foe in foes:
		if foe.hp <= 0.0:
			continue
		if job.kind == "术击":
			if foe.at.distance_to(job.target) > 45.0:
				continue
		elif foe.id != job.focus:
			continue
		else:
			job.bolt.b = foe.at
		_damage(foe, job.power, job.member, job.owner, job.color, job.kind,job.from)
	if potential.active: potential.complete(job)


func _add_member(team: Dictionary, operative: Dictionary, opening := false) -> void:
	if _deployed_count()>=deploy_limit or (not opening and not _can_join(team,operative)):
		return
	team.members.append(operative)
	if operative.has("id"): deployed[operative.id] = true
	credit(operative,"deploys")
	loadout.deployed(operative,clock)
	Operators.deploy(self,operative)
	if team.highland: return
	var at := _body(team, team.members.size() - 1)
	for foe in foes:
		if at.distance_to(foe.at) < float(foe.radius) + 14.0:
			team.contacts[Vector2i(int(foe.id), int(operative._serial))] = true


func _resolve_rim(team: Dictionary) -> void:
	if team.highland: return
	const clearance := Radius + RailRadius
	var nearest_sq := clearance*clearance
	var surface := Vector2.ZERO
	var inside := Vector2.ZERO
	# The bank is one continuous surface. The cap of an adjacent line segment
	# must not kick a rolling ball sideways before it reaches that corner.
	for i in range(1,rim.size()):
		var start := rim[i-1]
		var end := rim[i]
		var contact := Geometry2D.get_closest_point_to_segment(team.at,start,end)
		var distance_sq: float = team.at.distance_squared_to(contact)
		if distance_sq < nearest_sq:
			nearest_sq = distance_sq
			surface = contact
			inside = -(end-start).normalized().orthogonal()
	if inside.is_zero_approx(): return
	var offset: Vector2 = team.at-surface
	var normal := offset.normalized() if offset.dot(inside)>0 else inside
	team.at = surface+normal*clearance
	var incoming: float = team.vel.dot(normal)
	if incoming < 0.0:
		if incoming * zoom < -140.: cue("rail", surface, clampf(-incoming * zoom * .008 - 4., -3., 3.))
		if surface.y >= level.shoulder_y: return_wings.roll(surface,clock)
		var elasticity := .30 if surface.y >= level.shoulder_y else .91
		team.vel -= normal*incoming*(1.0+elasticity)


func _update_blade_polygons() -> void:
	for side in 2:
		blade_polygons[side] = Blades.polygon(side,level.hinges[side],paddle_angles[side],HostScale*2.0)


func _advance_blades(dt: float) -> void:
	_blade_step = dt
	_launch_flight.advance(self)
	var changed := false
	for side in 2:
		var angle: float = paddle_angles[side]
		_blade_from[side] = angle
		var held := left_held if side == 0 else right_held
		var endpoint := -Blades.RAISE if side == 0 else Blades.RAISE
		if rising[side]:
			paddle_angles[side] = move_toward(angle,endpoint,dt*Blades.UP_SPEED)
			if is_equal_approx(paddle_angles[side],endpoint): rising[side] = false
		else:
			if side==0: left_kick = 0.
			else: right_kick = 0.
			if not held: paddle_angles[side] = move_toward(angle,0,dt*Blades.DOWN_SPEED)
		changed = changed or not is_equal_approx(angle,paddle_angles[side])
	if changed: _update_blade_polygons()


func _resolve_flippers(team: Dictionary) -> void:
	if team.highland: return
	if team.at.y < level.paddle_center.y-119.0: return
	var since_launch: float = Blades.LAUNCH_COOLDOWN-team.hit_flipper
	var clearing: bool = since_launch<Blades.OPPOSITE_GRACE and team.vel.y<0.
	# A manual ramp dash can bend the outgoing shot back across the rising
	# face. A tip shot needs two extra ticks to clear the returning bevel.
	if since_launch<Blades.OPPOSITE_GRACE+2.*Step and team.vel.y<0. and team.get("ramp_id",-1)>=0 and clock<team.get("ramp_until",-1.): return
	for side in 2:
		# A shot crossing the tips gets a short clearance window, exactly
		# as in SquadBall.resolve_paddles. It can still hit its own blade.
		if clearing and team.get("launch_side",-1)!=side: continue
		var hot := left_kick > 0 if side == 0 else right_kick > 0
		var hit := {}
		if hot and team.hit_flipper<=0. and absf(paddle_angles[side])>absf(_blade_from[side]):
			hit = Blades.sweep(team.prev,team.at,Radius,level.hinges[side],side,_blade_from[side],paddle_angles[side],_blade_step)
		if hit.is_empty(): hit = Blades.contact(team.at,Radius,blade_polygons[side])
		if hit.is_empty(): continue
		team.erase("echo_until")
		if not hot and is_zero_approx(paddle_angles[side]):
			Blades.seat(hit,blade_polygons[side],team.at,Radius,side)
		var normal: Vector2 = hit.normal
		team.at = hit.at
		var incoming: float = team.vel.dot(normal)
		if assist and not hot and team.hit_flipper <= 0 and incoming < 0 and normal.y < -.1 and not rising[side] \
				and team.vel.y >= -30. and Blades.auto_stroke(team,hit.surface,level.paddle_center):
			_start_stroke(side)
			hot = left_kick>0 if side==0 else right_kick>0
		if hot and team.last_swing[side] != swing_id[side] and team.hit_flipper <= 0 and (incoming < 0 or team.vel.y > -30) and normal.y < -.1:
			team.last_swing[side] = swing_id[side]
			if side==0: left_kick = 0.
			else: right_kick = 0.
			_bat(team,side,hit.surface,normal,hit.get("angle",paddle_angles[side]))
			team.at += team.vel*hit.get("remaining",0.)
			return
		if incoming >= 0: continue
		if potential.active and absf(incoming)<110.: team["cradled"] = clock+.12
		var tangential: Vector2 = team.vel.slide(normal)
		var speed_scale := HostScale*launch_speed_scale
		if incoming > -24*speed_scale:
			team.vel = tangential
		else:
			var rebound := -incoming*.05477
			team.vel = tangential.move_toward(Vector2.ZERO,(-incoming+rebound)*.59161)+normal*rebound


func _tip(side: int) -> Vector2:
	return blade_polygons[side][2]


var _blade_from := [RestAngle,RestAngle]
var _blade_step := Step
var _launch_flight := preload("res://battle/paddle_flight.gd").new()


func _bat(team: Dictionary, side: int, point := Vector2.INF, normal := Vector2.ZERO, angle := INF) -> void:
	if team.highland: return
	if assist: team.low_returns = team.get("low_returns",0)+1
	return_wings.kick(side,clock,team.combo)
	var hinge: Vector2 = level.hinges[side]
	if not is_finite(angle): angle = paddle_angles[side]
	if not point.is_finite(): point = hinge+Vector2(48 if side==0 else -48,12).rotated(angle)*HostScale
	var unit := HostScale*launch_speed_scale
	team.vel = Blades.launch(side,(point-hinge)/HostScale,team.vel/unit,normal,angle)*unit
	team.ride = {}
	team.launch_side = side
	team.erase("releasing")
	team.hit_flipper = Blades.LAUNCH_COOLDOWN
	team["cradled"] = -1.
	team["flight_serial"]=int(team.get("flight_serial",0))+1
	for op in team.members:
		if op.get("kit",{}).has("meet"): op.struck.clear()
	if potential.active:
		for op in team.members: potential.event("paddle",op,{},{"val":side,"at":point})
	team.pierce_until = clock+.72
	team.dash_at = clock
	team.meet_target = -1
	_launch_flight.begin(self,team)
	if is_instance_valid(paddle_audio) and DisplayServer.get_name()!="headless":
		paddle_audio.volume_db = Blades.LAUNCH_DB
		paddle_audio.play()
	var rank := Blades.level(team.combo)
	team.combo = 0
	if rank > 0:
		_cast_pf(team,rank)
	for finger: Dictionary in swipe_fingers.values():
		if finger.team == team.id: finger.batted = true


func _drain(team: Dictionary) -> void:
	if team.highland or team.members.is_empty() or team.recover>0.: return
	cue("drain")
	SkyRail.clear(team)
	team.erase("ground_run")
	team.road_until = -1.
	team.erase("releasing")
	team.erase("next_ramp")
	_clear_meeting(team)
	team.pierce_until = -1.
	team.combo = 0
	team.contacts.clear()
	Blades.catch_ball(self,team)
	var leader: Dictionary = team.members[0]
	_harm_member(team, leader, FallDamage, false,{"fall":true},false,Vector2.UP)
	_fx("ring", level.drain_center-Vector2(0,27), Vector2.ZERO, Gold, 36.0, 0.38)


func _threat_distance(foe: Dictionary) -> float:
	return Sortie.priority(foe)

func _push_foe(foe: Dictionary, origin: Vector2, amount: float) -> void:
	Sortie.push(self,foe,origin,amount)

func _threat(from: Vector2 = Vector2.INF) -> Dictionary:
	var best := {}
	var score := INF
	for f in foes:
		if f.hp<=0 or f.get("is_boss",false): continue
		var priority := _threat_distance(f)
		if not boss.is_empty() and priority>350.: continue
		if from.is_finite(): priority += from.distance_to(f.at)*.24
		if priority<score:
			score = priority
			best = f
	if best.is_empty() and not boss.is_empty() and boss.hp>0.: return boss
	return best
# Tappable targets are visible units and the mouths of actual routes.
func _dash_target(at: Vector2) -> Dictionary:
	var target := {}
	var closest := INF
	for foe: Dictionary in foes:
		if foe.hp <= 0: continue
		var distance := at.distance_to(foe.at*zoom)
		var range_ := maxf(42.0,foe.radius*zoom) if foe.get("is_boss",false) else 42.0
		if distance < minf(closest,range_):
			closest = distance
			target = foe
	var path := GroundRoutes.target(self,at)
	if not path.is_empty() and path.at.distance_to(at/zoom)*zoom<closest: return path
	var ramp := SkyRail.target(self,at)
	if not ramp.is_empty() and ramp.at.distance_to(at/zoom)*zoom<closest: return ramp
	return target


func _valid_link(index: int) -> bool:
	return index>=0 and index<teams.size() and not teams[index].highland and not teams[index].members.is_empty()


func _first_ground() -> int:
	for t in teams:
		if not t.highland and not t.members.is_empty(): return t.id
	return -1


func _link_id(op: Dictionary) -> int:
	if not op.has("post_id"): return op.get("group",-1)
	var id: int = op.get("linked_team",-1)
	if not _valid_link(id):
		id = _first_ground()
		op["linked_team"] = id
	return id


func _change_link() -> void:
	if not drawer_open or not placing or inspect_team<0 or inspect_team>=teams.size(): return
	var post := teams[inspect_team]
	if not post.highland or post.members.is_empty(): return
	var member: Dictionary = post.members[0]
	var current := _link_id(member)
	for offset in range(1,teams.size()):
		var candidate := posmod(current+offset,teams.size())
		if not _valid_link(candidate): continue
		post.travel=0.
		post["travel_credit"]=0.
		member["linked_team"]=candidate
		_refresh_controls()
		break


func _nearest_ground(team: Dictionary) -> Dictionary:
	var nearest := {}
	var best := INF
	for ally in teams:
		if ally.highland or ally.members.is_empty() or ally.recover > 0.0:
			continue
		var distance: float = team.at.distance_squared_to(ally.at)
		if distance < best:
			best = distance
			nearest = ally
	return nearest


func _clear_meeting(team: Dictionary) -> void:
	team.meet_target = -1
	for squad in teams:
		if squad.meet_target == team.id:
			squad.meet_target = -1


func _dash(team: Dictionary, target: Dictionary = {}) -> void:
	GroundDash.start(self,team,target)


func _add_combo(team: Dictionary, amount: int) -> void:
	if amount <= 0: return
	var previous: int = team.combo
	team.combo += amount
	best_combo = maxi(best_combo,team.combo)
	if int(team.combo / 25) > int(previous / 25):
		cue("combo", team.at, 0., 1. + .06 * mini(5, int(team.combo/25)))
	if int(team.combo / 200) > int(previous / 200):
		_cast_pf(team,3)


func play_bumper(charged: bool) -> void:
	if impact.simulating or clock < next_chime or DisplayServer.get_name() == "headless" or accelerated:
		return
	next_chime = clock+0.09
	bumper_audio.pitch_scale = 1.23 if charged else .86
	bumper_audio.play()


func charge_bumper(team: Dictionary, token: String) -> void:
	if team.highland: return
	if clock < float(team.relay_ready.get(token,-1.0)): return
	team.relay_ready[token] = clock+0.9
	if potential.active and not team.members.is_empty(): potential.event("gadget",team.members[0],{},{"kind":"bumper","token":token})
	if team.dash_at > clock:
		team.dash_at = clock
		team.dash_refill = clock+0.65
	_add_combo(team,3)
	_gain_fever(15.0)


func _gain_fever(points: float) -> void:
	var before: int = fever.activations
	fever.gain(points)
	if fever.activations > before: cue("fever")


func _cast_pf(team: Dictionary, rank: int = 1) -> void:
	if team.highland: return
	cue("power", team.at, rank - 3., 1.12 - .06 * rank)
	var cast := {"rank":rank,"start":clock,"team":team,"member":team.members[0],
		"at":team.at,"swing":0,"combo_hits":0,"fever_paid":false}
	sword_casts.append(cast)
	pf_launches += 1


func _advance_swords() -> void:
	for i in range(sword_casts.size()-1,-1,-1):
		var cast := sword_casts[i]
		var rank: int = cast.rank
		var team: Dictionary = cast.team
		var age: float = clock-cast.start
		if team.members.is_empty() or team.recover > 0 or team.highland or not cast.member in team.members or age >= field_fx.sword_life(rank):
			sword_casts.remove_at(i)
			continue
		cast.at = team.at
		var duration := PF.duration("sword",rank)
		var swings: int = PF.SWORD_HITS[rank]
		var interval := (duration-0.12)/(swings-1)
		while cast.swing < swings and age+0.00001 >= cast.swing*interval:
			cast.swing += 1
			for foe: Dictionary in foes:
				if foe.hp <= 0 or team.at.distance_to(foe.at) > PF.sword_radius(rank)+foe.radius: continue
				# DLC hit points use a smaller scale than the host's 100x attack factor.
				_damage(foe,12.0*PF.SWORD_HIT_DAMAGE[rank],cast.member,team.id,Gold,"PF",team.at,cast.swing==1 or cast.swing==swings)
				if not cast.fever_paid:
					cast.fever_paid = true
					_gain_fever([0,5,8,12][rank])
				if cast.combo_hits < 24:
					cast.combo_hits += 1
					_add_combo(team,1)


func _damage(foe: Dictionary, amount: float, source: Dictionary, team: int, color: Color, tag: String, origin := Vector2.INF, accent := true, passed := {}) -> void:
	if foe.hp <= 0.0:
		return
	if loadout.squad.has("quarantine") and foe.get("infected",foe.get("kind","") in ["slime","walker","runner","crawler"]) and source.has("_serial"):
		amount*=1.5
		foe["silence_t"]=clock+3.
	var previous_hp: float = foe.hp
	var arts: bool = tag in ["术击","反击电弧","强力法术"] or (tag == "技能" and source.get("attack_module") == "arts_cast")
	var award := potential.outgoing(source,foe,amount,tag,arts) if potential.active else {}
	if not award.is_empty():
		amount = maxf(0.,award.val)
		arts = award.arts
	if amount<=0. or foe.hp<=0.: return
	previous_hp = foe.hp
	var original_pen: float = source.get("ignore_armor",0.)
	if award.has("flat_pen") and not arts: award["pen"] = float(award.get("pen",0.))+minf(100.,float(award.flat_pen)*100./maxf(.01,foe.armor))
	var old_magic: float = source.get("ignore_magic",0.)
	if award.has("res_pen"): source["ignore_magic"] = old_magic+award.res_pen
	if award.has("pen"): source["ignore_armor"] = original_pen+award.pen
	var actual := amount if tag in ["真击","元素"] or award.get("pierce",false) else Operators.damage(self,foe,amount,source,arts)
	if award.has("pen"): source["ignore_armor"] = original_pen
	if award.has("res_pen"): source["ignore_magic"] = old_magic
	if award.has("floor"): actual = maxf(actual,amount*award.floor*.01)
	if not relics.is_empty(): actual *= loadout.damage(source,tag,arts,award.get("pierce",false))
	if foe.get("guard_until",0.0)>clock: actual *= .5
	if foe.get("down_until",0.0) > clock: actual *= 1.5
	elif foe.get("is_boss",false) and foe.phase=="active" and foe.move=="cooling": actual *= 1.5
	if program.enabled: actual = program.before_damage(foe,source,actual,tag,award.get("accurate",false))
	if actual<=0.: return
	foe.hp = maxf(0.0, foe.hp - actual)
	credit(source,"damage",minf(previous_hp,actual))
	credit(source,"hits")
	if march.live: march.hit(self,foe,source)
	if foe.hp<=0.: credit(source,"kills")
	if source.get("kit",{}).has("momentum"): source["damage_seen"] = int(source.get("damage_seen",0))+1
	var slow_before: float = foe.slow
	if tag in ["直击", "强力击"]:
		foe.slow += 1.0
	if tag in ["直击","强力击","速射","术击","双发","强力法术","反击电弧","水流","高压水炮","合击","引燃","贯穿"] or (tag == "真银斩" and source.get("trial_operator",false)):
		_add_combo(teams[team],1)
		if not source.get("joined_music",false): _gain_fever(1)
	var knocked_down: bool = foe.kind == "boss" and fever.hit_boss(1)
	if knocked_down:
		foe.down_until = clock+4.0
		foe.locked = {}
	hits_log.append({"time": snappedf(clock, 0.001), "enemy": foe.id, "source": source.get("id"), "team": team,
		"kind": tag, "damage": actual, "slow_before": slow_before, "slow_after": foe.slow})
	if hits_log.size() > 600:
		hits_log.pop_front()
	_fx("hit", foe.at, foe.at, color, 24.0, 0.30, "%.0f" % actual)
	if foe.hp>0 and foe.kind in ["heavy","boss"]:
		var side := 1.0 if foe.at.x*zoom<590 else -1.0
		effects.back().a.x += side*(foe.radius+46./zoom)
	var striker := teams[team]
	if origin == Vector2.INF: origin = source.get("last_pos",striker.at)
	var direct := tag in ["直击","强力击"]
	var axis := origin.direction_to(foe.at)
	if direct: axis = striker.get("contact_axis",axis)
	if axis.is_zero_approx(): axis = striker.facing
	if knocked_down: foe.down_side = 1.0 if axis.x >= 0.0 else -1.0
	var interrupted: bool = foe.get("is_boss",false) and boss_controller.hit(clock,axis,tag,knocked_down)
	var point: Vector2 = foe.at - axis*foe.radius if direct else foe.at
	var reaction := "skill"
	if foe.hp <= 0.0:
		reaction = "final" if foe.kind == "boss" else "kill"
	elif knocked_down:
		reaction = "down"
	elif interrupted:
		reaction = "break"
	elif not foe.get("is_boss",false) and not foe.get("locked",{}).is_empty() and foe.locked.hp-previous_hp < foe.hp_max*0.35 and foe.locked.hp-foe.hp >= foe.hp_max*0.35:
		reaction = "break"
	elif tag == "PF":
		reaction = "pf" if accent else "ranged"
	elif direct:
		reaction = "direct"
	elif tag in ["速射","术击","双发","水流"]:
		reaction = "ranged"
	impact.receive(self,foe,reaction,point,axis,previous_hp)
	var heavy: bool = Impact.CUES[reaction].priority>=3
	var ready: Dictionary = foe.get_or_add("impact_ready",{})
	if clock>=ready.get(reaction,-1.0):
		effects.back().merge({"point":point,"direction":axis,"reaction":reaction,"heavy":heavy})
		ready[reaction] = clock+(.11 if heavy else .064)
	if foe.hp <= 0.0:
		killed += 1
		if foe.kind == "boss":
			boss_killed = true
		_fx("ring", foe.at, foe.at, color, foe.radius + 18.0, 0.38)
	if potential.active: potential.landed(source,foe,minf(actual,previous_hp),award)
	if program.enabled:
		program.after_damage(foe,source,minf(actual,previous_hp),arts,tag)
		if arts and not program.walls.is_empty() and tag in ["术击","强力法术"] and source.get("attack_module","")!="contact" and program.present(source):
			program.flame_crossing(foe,origin,foe.at,passed)


func _cast(index: int) -> void:
	if index < 0 or selected_team >= teams.size() or drawer_open or paused or ended:
		return
	var squad: Dictionary = teams[selected_team]
	if index >= squad.members.size() or squad.recover > 0.0:
		return
	var operative: Dictionary = squad.members[index]
	if operative.get("skill_kind","none") == "none":
		return
	if program.enabled and program.detonate_ore(operative): return
	if operative.has("kit") and program.closeable(operative):
		program.close(operative)
		return
	if _auto_skill(operative):
		return
	if operative.charge < 1.0:
		if not potential.loan_ready(operative) or (operative.has("kit") and not program.legal(operative,operative.template,true)): return
		potential.event("castReady",operative)
		if operative.charge<1.: return
	if not operative.has("kit"): operative.charge = 0.0
	_skill_action(operative, _body(squad, index), squad.id)


func _skill_action(operative: Dictionary, from: Vector2, owner: int) -> void:
	if operative.get("skill_kind","none") == "none": return
	if operative.get("trial_operator",false):
		Operators.activate(self,teams[owner],operative,from,teams[owner].facing)
		return
	var threat := _threat(from)
	var kind := str(operative.get("skill_kind", "slash"))
	var target: Vector2 = threat.get("at", from)
	if kind in ["pulse", "heal"]:
		target = from
	var color := Color.from_string(str(operative.get("skill_color", "#72dfc3")), Teal)
	var power := float(operative.get("skill_damage", 38.0)) * _promotion(operative, 1.14)
	var reach := float(operative.get("skill_range", 145.0))
	if operative.get("id") == "silverash":
		kind = "truesilver"
		var heading := from.direction_to(target)
		if heading.is_zero_approx():
			heading = Vector2.UP
		target = from + heading * reach * 0.55
	_fx(kind, from, target, color, reach, 1.8)
	var texture := _texture(operative.get("skill_art", ""))
	if texture != null:
		effects.append({"kind": "art", "a": from, "b": target, "color": color, "size": 1.7, "start": clock,
			"operative": operative, "texture": texture, "until": clock + 2.0 })
	var hit_points: Array = operative.get("hit_ticks", [])
	if kind == "truesilver" and hit_points.is_empty():
		hit_points = [64, 75, 87]
	if hit_points.is_empty():
		match kind:
			"volcano", "chain", "storm": hit_points = [20, 37, 57]
			"shots": hit_points = [18, 28, 38, 50]
			_: hit_points = [24]
	var frame_rate := float(operative.get("skill_fps", 60))
	for when in hit_points:
		strikes.append({"at": clock + float(when) / maxf(1.0, frame_rate), "kind": kind,
			"from": from, "target": target, "member": operative, "owner": owner, "power": power,
			"reach": reach, "color": color, "focus": threat.get("id", -1)})


func _use_strikes() -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var job: Dictionary = strikes[i]
		if job.at > clock:
			continue
		strikes.remove_at(i)
		if job.kind in ["速射", "双发", "术击"]:
			_resolve_basic(job)
			continue
		if job.kind == "heal" and job.owner >= 0 and job.owner < teams.size():
			for ally in teams[job.owner].members:
				if program.can_receive(ally,job.get("member",{})):
					credit(job.get("member",{}),"healing",minf(ally.hp_max-ally.hp,loadout.care(job.power)))
					loadout.recover(self,ally,job.power)
		var aim: Vector2 = job.target
		if job.kind in ["shots", "chain"]:
			for foe in foes:
				if foe.hp > 0.0 and foe.id == job.focus:
					aim = foe.at
					break
		for foe in foes:
			if foe.hp <= 0.0:
				continue
			var center: Vector2 = job.from if job.kind in ["pulse", "heal"] else aim
			var reaches: bool = foe.at.distance_to(center) < job.reach
			if job.kind == "truesilver":
				var offset: Vector2 = foe.at - job.from
				reaches = offset.length() <= job.reach and offset.normalized().dot(job.from.direction_to(aim)) >= -0.17
			if job.kind == "slash":
				reaches = reaches or foe.at.distance_to(Geometry2D.get_closest_point_to_segment(foe.at, job.from, aim + Vector2(0.001, 0.0))) < job.reach * 0.6
			if reaches:
				_damage(foe, job.power, job.member, job.owner, job.color, "真银斩" if job.kind == "truesilver" else "技能",job.from)
		_fx(job.kind, job.from, aim, job.color, job.reach, 0.42)
	_track_bolts()


func _enemy_attack(dt: float) -> void:
	enemy_offense.advance(self,dt)
	if boss_controller: boss_controller.advance(self,dt)
	for foe in foes:
		if foe.get("is_boss",false): continue
		if foe.get("pack",false) or foe.get("motion","roam")!="roam": continue
		if foe.hp <= 0.0 or foe.get("down_until",0.0) > clock or foe.get("stun_until",0.0) > clock or foe.get("silence_t",0.)>clock or (program.enabled and program.silence(foe)):
			foe.locked = {}
			continue
		foe.cool = maxf(0.0, foe.cool - dt*(program.attack_rate(foe) if program.enabled else 1.))
		if not foe.locked.is_empty():
			# A concentrated hit during the tell breaks the cast. The next
			# attack must wind up again, even if the previous lock expired.
			if foe.locked.hp-foe.hp >= foe.hp_max*0.35:
				foe.locked = {}
				foe.cool = 0.75
				_fx(EnemyOffense.BURST,foe.at,foe.at,Color.WHITE,0.28,0.30)
			elif foe.locked.at <= clock:
				_fire_enemy(foe)
			continue
		if foe.cool > 0.0:
			continue
		var target := _enemy_target(foe)
		if target.is_empty():
			continue
		foe.locked = EnemyOffense.plan(foe,target,clock,world_bounds)


func _enemy_target(foe: Dictionary) -> Dictionary:
	var target := EnemyOffense.target(self,foe)
	if potential.active and target.has("serial") and not target.has("lure"):
		var actor := program.actor(target.serial)
		var box := {"kind":"locked","target":target,"arts":foe.ranged and (foe.move in ["orb","orbit","summon","ring"] or foe.action in ["dark_thunder","curse_bullets"])}
		potential.event("focus",actor,foe,box)
		target = box.target
	return target


func _fire_enemy(foe: Dictionary) -> void:
	var locked: Dictionary = foe.locked
	foe.locked = {}
	foe.fires += 1
	foe.cool = foe.cooldown
	if foe.enhanced and int(foe.fires) % 2 == 1:
		foe.cool = 0.42
	if locked.get("whiff",false):
		_fx("hit",locked.point,locked.point,Color("#c1feff"),18.,.28,"落空")
		return
	cue("enemy", foe.at, 0., 1. if foe.ranged else .78)
	enemy_offense.fire(self,foe,locked)


# Like the host's SquadBall, walk the path backwards by distance. A main-game
# interval (38) spans one lead sprite. Use the field's own visible sprite size.
# Cache both slots once per physics step so hits, healing and drawing agree.
func _reset_formation(team: Dictionary) -> void:
	team.prev = team.at
	team.tail = [team.at]
	team.followers = [team.at,team.at]
	team.spacing = Operators.cell(self)
	for member in team.members:
		member.last_pos = team.at


func _record_formation(team: Dictionary, gap_limit := INF) -> void:
	var path: Array = team.tail
	var head: Vector2 = team.at
	var gap := Operators.cell(self)
	if path.is_empty() or head.distance_squared_to(path[0]) > (3.*gap)**2:
		_reset_formation(team)
		return
	# After the rail exit, let slots spread back out as new ground is covered.
	# Even the last slot advances, without stepping backwards onto the bridge.
	gap = minf(gap,minf(gap_limit,team.spacing+head.distance_to(team.prev)*.46))
	team.spacing = gap
	if head.distance_squared_to(path[0]) >= .25:
		path.push_front(head)
	var slots: Array = team.followers
	var slot := 0
	var remaining := gap
	var from := head
	for i in path.size():
		var to: Vector2 = path[i]
		var span := from.distance_to(to)
		if span <= 0.: continue
		while remaining <= span:
			slots[slot] = from.lerp(to,remaining/span)
			slot += 1
			if slot == slots.size():
				# Discard older corners, keeping the segment under the last slot.
				path.resize(i+1)
				return
			remaining += gap
		remaining -= span
		from = to
	# Launch, return or teleport: never invent a point on the far side of a wall.
	for i in range(slot,slots.size()):
		slots[i] = from


func _body(team: Dictionary, index: int) -> Vector2:
	if index>=0 and index<team.members.size() and team.members[index].has("stand"): return team.members[index].stand
	if team.highland or index == 0 or team.tail.size() < 2:
		return team.at
	return team.followers[index-1]


func _harm_member(team: Dictionary, member: Dictionary, damage: float, enemy_hit := true, _context: Dictionary = {}, arts := false, direction := Vector2.ZERO) -> void:
	if member.hp<=0. or not team.members.has(member): return
	var attacker: Dictionary = _context.get("foe",{})
	if enemy_hit and damage>0. and not relics.is_empty():
		if loadout.prevent(self,member,arts,_context):
			credit(member,"guard",damage)
			_fx("ring",_body(team,team.members.find(member)),Vector2.ZERO,Operators.ARTS,25.,.18)
			return
		if _context.get("elemental",false): damage*=1.-.01*loadout.squad.get("element_guard",0.)
	if enemy_hit and member.get("trial_operator",false):
		if potential.active and _context.has("terrain"):
			var patch := {"kind":"terrain","val":damage,"tile":_context.terrain,"arts":arts}
			potential.event("resource",member,{},patch)
			damage = patch.val
			if damage<=0.: return
		if potential.active:
			var pending_damage := {"arts":arts,"val":damage,"terrain":_context.has("terrain"),"redirect":_context.get("redirect","")}
			potential.event("targeted",member,attacker,pending_damage)
			damage = pending_damage.val
			if damage<=0.: return
		var before_shield: float = member.get("shield",0.)+member.get("arts_shield",0.)
		var payable: bool = member.get("recovery","")=="受击" and damage>0. and not _context.has("terrain") and not _context.get("dot",false) and not _context.get("fall",false)
		var receipt := {}
		damage = program.incoming(member,damage,arts,attacker,not _context.has("terrain") and not _context.get("unavoidable",false),receipt)
		var after_shield: float = member.get("shield",0.)+member.get("arts_shield",0.)
		credit(member,"guard",before_shield-after_shield)
		if potential.active:
			if before_shield>after_shield:
				potential.event("block",member,attacker,{"val":before_shield-after_shield,"broke":after_shield<=0.,"complete":damage<=0.,"arts":arts},member)
			if member.erase("detonate_now"):
				program.detonate_safety(member)
				return
			damage = potential.incoming(member,attacker,damage,arts,receipt)
		if payable and receipt.get("connected",false) and not receipt.get("avoided",false):
			program.grant(member,1.)
	if not _context.get("exit",false):
		if potential.active: damage = potential.lethal(member,attacker,damage,arts,enemy_hit)
		if program.enabled:
			damage = program.lethal(member,damage,enemy_hit or _context.get("recoil",false))
	if member.erase("counter_due") and program.active(member):
		if member.ammo_left<=0: program.finish(member)
		elif program.volley(member,program.position(member),program.axis(member),member.live): program.consume(member,member.live)
	if member.hp<=0. or not team.members.has(member): return
	var previous_hp: float = member.hp
	member.hp = maxf(0.0, float(member.hp) - damage)
	if enemy_hit:
		credit(member,"hurt",previous_hp-member.hp)
		if member.hp<previous_hp and member.hp>0. and loadout.squad.has("hurt_sp"): program.grant(member,loadout.squad.hurt_sp)
	if member.has("rescue_mark"): program.rescue(member,previous_hp,attacker)
	var lost_at := _body(team,team.members.find(member))
	if damage > 0.0 and (enemy_hit or _context.get("fall",false)):
		if direction.is_zero_approx(): direction = -team.facing
		impact.receive(self,member,"lost" if member.hp <= 0.0 else "hurt",lost_at,direction,previous_hp)
		_fx("hurt",lost_at,lost_at,Color.WHITE,1.4 if member.hp <= 0.0 else 1.0,0.24)
		effects.back().direction = direction.normalized()
		member.hurt_until = clock + 0.18
	if enemy_hit and damage>0. and potential.active:
		potential.event("hurt",member,attacker,{"val":minf(damage,previous_hp),"arts":arts,"before":previous_hp})
	if member.hp <= 0.0:
		var falling := {"exit":_context.get("exit",false),"hostile":enemy_hit}
		if potential.active:
			if not falling.exit: potential.event("death",member,attacker,falling)
			potential.leave(member)
		_fx(EnemyOffense.BURST,lost_at,lost_at,Color.WHITE,0.68,0.55)
		program.leave(member)
		team.members.erase(member)
		if falling.has("successor"):
			var successor := program.actor(falling.successor)
			if team.members.has(successor):
				team.members.erase(successor)
				team.members.push_front(successor)
		# A casualty shifts portrait slots. Keep the held paddle but never
		# deliver the pending release to a different operator.
		for index in swipe_fingers:
			if swipe_fingers[index].team==team.id:
				swipe_fingers[index].team = -1
				if swipe_owner==index: swipe_owner = NoPointer
		if team.members.is_empty():
			_clear_meeting(team)
		var delay := rejoin_delay - (3.0 if command_saved else 0.0)
		delay = maxf(1.,Operators.rejoin(member,delay,true)-program.reserve_bonus-float(falling.get("rejoin",0.)))
		delay = maxf(1.,delay*float(falling.get("factor",1.))*float(member.get("_relic_rejoin",1.)))
		program.reserve_bonus = 0.
		command_saved = false
		recovering.append({"member": member, "ready_at": clock + delay})
		recovering.sort_custom(func(a,b): return a.ready_at < b.ready_at)
		if team.members.is_empty() and team.id == selected_team:
			for squad: Dictionary in teams:
				if not squad.members.is_empty():
					selected_team = squad.id
					break
		_refresh_controls()


func _return_operators() -> void:
	while not recovering.is_empty() and recovering[0].ready_at <= clock:
		var member: Dictionary = recovering.pop_front().member
		member.hp = member.hp_max
		if member.get("trial_operator",false): Operators.prepare(member)
		# Only a deployment-specific preload repeats. Ordinary initial SP is a
		# once-per-battle benefit, including when changing a post to a follower.
		if member.get("id","") not in ["char_376_therex","char_607_cspec"]:
			member.charge=0.
			# prepare() also fills the extra charges of stock skills from initial SP.
			# Clearing only the visible bar would restore a full cast on the next tick.
			if member.has("carry"): member.carry=0.
		member.pass_target = -1
		member.shots_left = 0
		pending.append(member)
		if drawer_open and selected_reserve<0: selected_reserve = 0
		_refresh_controls()


# Select an eligible operator before looking at the purse. Without this
# reservation a cheap late recruit can always take the last deployment slot.
func _automatic_post(op: Dictionary) -> Dictionary:
	var plans: Variant=encounter.get("plot",{})
	if not plans is Dictionary or plans.is_empty(): return Highland.suggest(self,op)
	var assigned: Variant=plans.get(op.id)
	if assigned is Array and assigned.size()==2 and Highland.vacant(self,int(assigned[0])) and int(assigned[1]) in [0,1,2,3]:
		return {"at":level.posts[int(assigned[0])],"facing":Highland.DIRECTIONS[int(assigned[1])],"id":int(assigned[0])}
	var reserved: Array=[]
	for other in pending:
		if other==op: continue
		var pos: Variant=plans.get(other.id)
		if pos is Array and pos.size()==2: reserved.append(int(pos[0]))
	var plan:=Highland.suggest(self,op,-1,reserved)
	return plan if not plan.is_empty() else Highland.suggest(self,op)


func _auto_deploy() -> void:
	if pending.is_empty() or _deployed_count()>=deploy_limit: return
	var setting: Dictionary=encounter.formations if encounter.get("formations") is Dictionary else {}
	var first: String=str(setting.get("first",""))
	var leader: String=str(encounter.get("leader_id","-"))
	if first==leader: first=""
	var unescorted:=_first_ground()<0
	var shooters:=0
	var active_melee:=false
	var mobile_count:=0
	var wide: bool=(level.gates.size()>=3 or int(encounter.get("floor",1))>=3) and pending.any(func(unit):return not _needs_post(unit))
	for team in teams:
		if team.members.is_empty(): continue
		if team.highland and team.members[0].attack_module!="heal": shooters+=1
		if not team.highland and not _uses_highland(team.members[0]):
			active_melee=true
			mobile_count+=1
	var offers: Array[Dictionary]=[]
	var slots:=deploy_limit-_deployed_count()
	for i in pending.size():
		var op: Dictionary=pending[i]
		var cost:=_price(op)
		if cost>MaxDP: continue
		var id: String=str(op.get("id",""))
		var cmd: String=setting.get(id,"auto") if id!=leader else "auto"
		var join:=_join_target(op)
		var new_ok:=_room_to_open(op)
		var required:=_needs_post(op)
		if not new_ok and join<0: continue
		var medic: bool=op.attack_module=="heal"
		var own:=join<0
		if new_ok:
			match cmd:
				"post": own=required or own
				"follow": pass
				"separate": own=not required or own
				_:
					if required: own=shooters<2 or medic or own
					elif not _uses_highland(op) and op.attack_module=="contact":
						# Give a melee recruit coming to a ranged leader a body
						# of its own. A lone rear guard has few collision chances.
						own=not active_melee or own or (mobile_count<2 and wide)
		var priority: bool=not first.is_empty() and first==id
		var score:=int(op.get("_serial",i))*5
		if unescorted:
			if not required: score-=2000
			if id==leader: score-=1000
		if priority: score-=500
		if wide and (boss.is_empty() or shooters>=2) and shooters>=1 and not required and mobile_count<2 and cmd=="auto": score-=46
		if required and shooters<2 and not medic:
			# An airborne boss can roam between distant perches. Establish
			# two firing lanes before spending the entire purse on tanks.
			var covering: bool=not boss.is_empty() and op.attack_module!="push_shot" and cmd!="follow"
			score-=48 if covering else 2
			if shooters==0 and mobile_count>=2 and cmd=="auto": score-=18
		if medic and cmd=="auto" and not priority:
			if wide and mobile_count<2 and active_melee: score+=34
			elif shooters<1 and slots>=2: score+=6
			elif shooters>=2 and slots==1 and _room_to_open(op): score-=12
		offers.append({"i":i,"seat":-1 if own else join,"post":required and own,"cost":cost,"score":score,"priority":priority,"medic":medic,"mobile":not required,"explicit":cmd!="auto"})
	if offers.is_empty(): return
	offers.sort_custom(func(a,c):return a.score<c.score)
	var pick: Dictionary=offers.front()
	# When no ball is on the field, restore a legal affordable mover now.
	# A high-priority order can wait for the ball to return.
	if unescorted and pick.cost>_budget():
		for option in offers:
			if option.mobile and option.cost<=_budget():
				pick=option
				break
	if pick.cost>_budget():
		# A healthy duo may wait. A lone leader may use one cheap ally
		# first, while keeping a free seat and time for the main recruit.
		if pick.priority or unescorted: return
		var flagship: bool=pending[pick.i].get("_serial",0)<=1
		var assembled:=_deployed_count()>=2
		if flagship and (assembled or slots<=1): return
		# Once both opening choices are deployed, use free slots for
		# affordable reinforcements instead of serially saving for each.
		# With two moving squads or one slot left, save the remaining
		# cost for the first damage-dealing sentry.
		if (slots==1 or mobile_count>=2) and shooters==0 and pick.post and not pick.medic: return
		if slots==1 and (pick.explicit or pick.cost-_budget()<=3 or (pick.mobile and mobile_count<2 and wide)): return
		for option in offers:
			if wide and option.medic and mobile_count<2 and not option.explicit: continue
			if option.cost<=_budget() and (assembled or not option.medic):
				pick=option
				break
		if pick.cost>_budget(): return
	var plan:=_automatic_post(pending[pick.i]) if pick.post else {}
	var watching:=selected_team
	if not _commit_deployment(pick.i,pick.seat,plan.get("at",Vector2.INF),plan.get("facing",Vector2.UP)): return
	if watching>=0 and watching<teams.size() and not teams[watching].members.is_empty():
		selected_team=watching
	_refresh_controls()


# Same reach, launch vector and cooldown as a tap. Give a nearby rusher
# priority over a closer idle target, and aim just ahead during the windup.
func _assist_dash(team: Dictionary) -> Dictionary:
	var focus: Dictionary={}
	var best:=INF
	var reach:=GroundDash.REACH*HostScale
	for foe: Dictionary in foes:
		if foe.hp<=0. or program.flying(foe): continue
		var gap: float=team.at.distance_to(foe.at)-foe.radius
		if gap>reach: continue
		var priority: float=gap
		match foe.get("motion",""):
			"rush","warning": priority+=Sortie.priority(foe)*.35-2.*reach
			_:
				if foe.get("is_boss",false): priority-=reach*.28
		if priority>=best: continue
		best=priority
		focus=foe
	if not focus.is_empty() and focus.get("motion","")=="rush":
		var ahead: Vector2=Sortie.predict(focus,GroundDash.WINDUP*focus.rush_speed)
		if team.at.distance_to(ahead)<=reach+focus.radius: return {"at":ahead,"radius":focus.radius}
	return focus


func _assist_field(dt: float) -> void:
	assist_clock -= dt
	if assist_clock > 0.0:
		return
	assist_clock = 0.29
	_auto_deploy()
	for team in teams:
		if team.members.is_empty() or team.recover > 0.0:
			continue
		if not team.highland and clock >= team.dash_at and team.at.y < level.paddle_center.y-Blades.AUTO_DASH_GAP:
			_dash(team,_assist_dash(team))
		if foes.is_empty():
			continue
		for operative: Dictionary in team.members.duplicate():
			var index: int = team.members.find(operative)
			if index<0: continue
			if operative.get("trial_operator",false):
				if not Operators.wants_cast(self,operative,_body(team,index),team.facing): continue
			elif not demo_playback: continue
			if operative.get("skill_kind","none") != "none" and operative.charge >= 1.0 and not _auto_skill(operative):
				if not operative.has("kit"): operative.charge = 0.0
				_skill_action(operative, _body(team, index), team.id)


func _room_to_open(operative: Dictionary) -> bool:
	var count := _live_teams()
	if count>=MaxTeams or _deployed_count()>=deploy_limit: return false
	if not _needs_post(operative): return true
	# Reserve one launch slot while the last ground operator is down.
	if (count==MaxTeams-1 or _deployed_count()==deploy_limit-1) and not teams.any(func(t): return not t.highland and not t.members.is_empty()) and roster.any(func(op): return not _uses_highland(op)): return false
	for i in level.get("posts",[]).size():
		if Highland.vacant(self,i): return true
	return false


func _can_join(team: Dictionary, operative: Dictionary) -> bool:
	return _deployed_count()<deploy_limit and not team.highland and operative.get("deployment",operative.get("role","ground"))!="highland" and not team.members.is_empty() and team.members.size()<Operators.team_capacity(false)


func _join_target(operative: Dictionary) -> int:
	for team in teams:
		if _can_join(team,operative):
			return team.id
	return -1


func _deployed_count(ground_only := false) -> int:
	var count := 0
	for team in teams:
		if not ground_only or not team.highland: count += team.members.size()
	return count


func _live_teams() -> int:
	var active := 0
	for team in teams:
		if not team.members.is_empty():
			active += 1
	return active


func _finish(win: bool, reason: String) -> void:
	skill_show.reset()
	if ended:
		return
	cue("win" if win else "loss")
	ended = true
	drawer_open = false
	paused = false
	drag_id = -1
	# Spend temporary objective life first, discard the unused portion on return.
	var result := {"win": win, "life": mini(life,starting_life), "life_before": starting_life, "leaks": spilled,
		"kills": killed, "reason": reason, "shield":clampi(life-starting_life,0,starting_shield),
		"lost_life": maxi(0,taken-loadout.bonus_life-starting_shield), "boss_killed": boss_killed,
		"boss_defeated": boss_killed, "duration": snappedf(clock, 0.01), "combo": best_combo,
		"pf_launches":pf_launches, "fevers":fever.activations, "fever_panel_hits":panel_hits,
		"map_id": encounter.get("id", ""), "variant": encounter.get("variant", "normal"),
		"deployed":deployed.keys(),"contributions":_report(),"practice":encounter.get("practice",false),"drill":encounter.get("drill",false)}
	if march.live: result["objective"]=march.stats.duplicate(true)
	if impact.hold_victory(self,result):
		_release_flippers()
		_refresh_controls()
		return
	finished.emit(result)


func _fx(kind: String, a: Vector2, b: Vector2, tone: Color, radius: float, duration: float, caption: String = "") -> void:
	if kind == "dash" or kind == "heal": cue(kind, a)
	effects.append({"kind": kind, "a": a, "b": b, "color": tone, "size": radius,
		"start": clock, "until": clock + duration, "caption": caption})
	if kind=="hit":
		# Assign one stable label position at impact, so old numbers never
		# jump sideways when another arrow arrives or a neighbour expires.
		var slot := 0
		for i in range(effects.size()-2,-1,-1):
			var prior := effects[i]
			if prior.kind=="hit" and prior.b.distance_to(b)*zoom<42.:
				slot = (int(prior.get("slot",0))+1)%4
				break
		effects.back().slot = slot


func _texture(input: Variant) -> Texture2D:
	if input is Texture2D:
		return input
	var path := str(input)
	if not path.begins_with("res://"):
		return null
	if not visual_cache.has(path):
		visual_cache[path] = load(path) if ResourceLoader.exists(path, "Texture2D") else null
	return visual_cache[path]


const Print := preload("res://ui/desk_print.gd")


func _button(parent: Node, rect: Rect2, caption: String, callback: Callable, primary := false, font_size: int = 22) -> Button:
	var item := Button.new()
	parent.add_child(item)
	item.position = rect.position
	item.size = rect.size
	item.text = caption
	item.focus_mode = Control.FOCUS_NONE
	item.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	item.add_theme_font_size_override("font_size",font_size)
	if primary:
		Plate.stamp(item)
	else:
		Plate.imprint(item)
	if callback.is_valid():
		item.pressed.connect(callback)
	return item


func _build_controls() -> void:
	paddle_audio = AudioStreamPlayer.new()
	paddle_audio.bus = &"Effects"
	paddle_audio.stream = preload("res://battle/native/flipper.mp3")
	paddle_audio.volume_db = -28
	add_child(paddle_audio)
	bumper_audio = AudioStreamPlayer.new()
	bumper_audio.bus = &"Effects"
	bumper_audio.stream = preload("res://assets/beacon/native/audio/se_pin_hit.mp3")
	bumper_audio.volume_db = -23
	add_child(bumper_audio)
	chrome = Control.new()
	chrome.name = "BattleHUD"
	chrome.mouse_filter = MOUSE_FILTER_IGNORE
	chrome.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chrome.draw.connect(_draw_interface)
	add_child(chrome)
	pause_btn = _icon_button(self, Rect2(2,2,70,67), "pause", "暂停", _pause)
	pause_btn.name = "PauseBattle"
	assist_btn = _button(self,Rect2(568,4,145,61),"开启托管",_toggle_assist,true,22)
	deploy_btn = _icon_button(self,Rect2(648,447,72,108),"drawer","展开部署",_toggle_drawer)
	deploy_btn.name = "OpenReserve"
	retreat_btn = _button(self,Rect2(289,1204,146,65),"撤回",_withdraw_post,false,22)
	retreat_btn.name = "WithdrawPost"
	call_btn=_button(self,Rect2(449,1203,258,66),"提前迎敌",_call_wave,true,21)
	call_btn.name="CallNext"
	call_btn.hide()
	for i in range(MaxTeams):
		var tile := _button(self,Rect2(13+110*i,1135,108,65),"",_select_team.bind(i),false,19)
		tile.name = "Squad%d" % (i+1)
		tile.clip_text = true
		team_buttons.append(tile)
	exit_btn = _button(self,Rect2(194,831,332,78),"返回工作台",_request_back,false,26)
	exit_btn.name = "ReturnToBase"
	resume_btn = _button(self,Rect2(181,724,358,91),"继续战斗",_pause,true,30)


func _call_wave() -> void:
	if not march.call_wave(self): return
	call_btn.hide()
	_refresh_controls()
	queue_redraw()


func _request_back() -> void:
	if paused:
		back_requested.emit()


func _pause() -> void:
	paused = not paused
	cue("tap", Vector2.INF, 3., .8 if paused else 1.12)
	skill_show.pause(paused)
	_release_flippers()
	if paused and drawer_open:
		_close_drawer()
	_refresh_controls()


func _icon_button(parent: Node, bounds: Rect2, id: String, title: String, on_press: Callable, mirrored := false) -> Button:
	var button := Button.new()
	button.position = bounds.position
	button.size = bounds.size
	button.focus_mode = Control.FOCUS_NONE
	button.accessibility_name = title
	button.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.draw.connect(func():
		var current := "resume" if id == "pause" and paused else id
		var icon_rect := Rect2(Vector2.ZERO,button.size).grow(-15)
		var tone := Plate.PAPER
		if id == "drawer":
			if mirrored:
				tone = Plate.PEN
			else:
				icon_rect.position.x += 7
				tone = Plate.GOLD if not pending.is_empty() else Plate.INK
				Marks.paint(button,current,Rect2(icon_rect.position+Vector2(2,4),icon_rect.size),Color("#1e1812dc"),true)
		if button.is_pressed(): tone = Plate.RUST if mirrored else Plate.GOLD
		Marks.paint(button,current,icon_rect,tone,id == "drawer" and not mirrored)
	)
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button


func _toggle_assist() -> void:
	assist = not assist
	cue("tap", Vector2.INF, 2., 1.15 if assist else .9)
	demo_playback = false
	accelerated = false
	_refresh_controls()


func _select_team(index: int) -> void:
	if index < teams.size() and not teams[index].members.is_empty():
		if index != selected_team: cue("tap", teams[index].at)
		selected_team = index
		retreat_until = -1.
		_update_labels()


func _viewing_post() -> bool:
	return not paused and not ended and not drawer_open and selected_team<teams.size() and teams[selected_team].highland and not teams[selected_team].members.is_empty()


func _relay_squad() -> int:
	if not _viewing_post(): return -1
	var operative: Dictionary = teams[selected_team].members[0]
	if not operative.get("post_relay",false) or not program.active(operative): return -1
	var nearest := INF
	var result := -1
	for squad in teams:
		if squad.highland or squad.members.is_empty() or squad.members.size()>=Operators.team_capacity(false): continue
		var dist: float = squad.at.distance_squared_to(teams[selected_team].at)
		if dist<nearest:
			nearest = dist
			result = squad.id
	return result


func _relay_member(destination: int) -> void:
	if destination<0 or destination!=_relay_squad(): return
	var post := teams[selected_team]
	var operative: Dictionary = post.members.pop_back()
	_clear_meeting(post)
	var squad := teams[destination]
	operative.erase("post_id")
	operative.erase("linked_team")
	operative.erase("facing")
	operative["group"] = destination
	squad.members.append(operative)
	var point := _body(squad,squad.members.size()-1)
	cue("withdraw", post.at)
	_fx("bolt",post.at,point,program.ink(operative),Operators.cell(self)*.35,.22)
	potential.event("switch",operative,{},{"kind":"march"})
	selected_team = destination
	retreat_until = -1.
	_refresh_controls()


func _withdraw_post() -> void:
	if not _viewing_post() or skill_show.busy(): return
	if retreat_until<=clock or relay_target!=_relay_squad() or relay_owner!=teams[selected_team].members[0]._serial:
		relay_owner = teams[selected_team].members[0]._serial
		relay_target = _relay_squad()
		retreat_until = clock+2.5
		_update_labels()
		return
	var destination := _relay_squad()
	if destination>=0:
		_relay_member(destination)
		return
	_withdraw_member(teams[selected_team].members[0]._serial)


func _withdraw_member(serial: int) -> bool:
	if paused or ended or skill_show.busy(): return false
	for team in teams:
		if not team.highland and _deployed_count(true)<=1: continue
		for op: Dictionary in team.members:
			if op._serial!=serial: continue
			if potential.active: potential.leave(op,true)
			program.leave(op)
			team.members.erase(op)
			if team.members.is_empty():
				_clear_meeting(team)
				if selected_team==team.id:
					for other in teams:
						if other.members.is_empty(): continue
						selected_team = other.id
						if not other.highland: break
			gain_cost(floorf(op._paid*.5))
			cue("withdraw", team.at)
			recovering.append({"member":op,"ready_at":clock+maxf(1.,(Operators.rejoin(op,rejoin_delay)-float(op.get("fast_rejoin",0.)))*float(op.get("_relic_rejoin",1.)))})
			recovering.sort_custom(func(a,b): return a.ready_at<b.ready_at)
			retreat_until = -1.
			withdrawing = false
			withdraw_serial = -1
			_refresh_controls()
			return true
	return false


func _withdraw_menu(open: bool, serial := -1) -> void:
	if not drawer_open or placing: return
	withdrawing = open
	withdraw_serial = serial if open else -1
	_refresh_controls()


func _withdraw_controls() -> void:
	_button(overlay,Rect2(10,1135,106,60),"返回",_withdraw_menu.bind(false),false,22).name = "CancelWithdraw"
	var row := 0
	var chosen := {}
	for team in teams:
		if team.members.is_empty(): continue
		var top := 250+155*row
		var protected: bool = not team.highland and _deployed_count(true)==1
		var label := "%d队  %s"%[team.id+1,_formation(team.highland)]
		_drawer_label(overlay,label,Rect2(492,top,111,36),20,Plate.CLOTH)
		if protected: _drawer_label(overlay,"留守",Rect2(613,top,90,36),20,Plate.PENCIL)
		for i in team.members.size():
			var op: Dictionary = team.members[i]
			var area := Rect2(487+75*i,top+38,72,105)
			var selected: bool = not protected and op._serial==withdraw_serial
			var button := _button(overlay,area,"",_withdraw_menu.bind(true,op._serial))
			button.name = "Withdraw_"+str(op.get("id",op._serial))
			button.accessibility_name = op.name+"留守" if protected else "选择撤回"+op.name
			button.disabled = protected
			_portrait(overlay,op,Rect2(area.position+Vector2(4,1),Vector2(64,64)))
			var caption := Rect2(area.position+Vector2(0,65),Vector2(72,36))
			if selected:
				chosen = op
				Print.place(overlay,"stamp",caption)
			_drawer_label(overlay,_brief(op),caption,16 if str(op.name).length()>4 else 18,Plate.INK if selected else Plate.PEN)
		row += 1
	var amount := 0
	if not chosen.is_empty():
		amount = floori(chosen._paid*.5)
		_drawer_label(overlay,_brief(chosen),Rect2(121,1135,200,60),25,Plate.PEN)
		_drawer_label(overlay,"返还 %d 费"%amount,Rect2(22,1200,177,63),22,Plate.CLOTH)
		# Yato's first shortened return is spent only on a confirmed withdrawal.
		var seconds := ceili(maxf(1.,(Operators.rejoin(chosen.duplicate(),rejoin_delay)-float(chosen.get("fast_rejoin",0.)))*float(chosen.get("_relic_rejoin",1.))))
		_drawer_label(overlay,"再部署  %d 秒"%seconds,Rect2(204,1200,236,63),22,Plate.RUST)
	var confirm := _button(overlay,Rect2(491,900,211,74),"确认撤回",_withdraw_member.bind(withdraw_serial),not chosen.is_empty(),23)
	confirm.name = "ConfirmWithdraw"
	confirm.disabled = chosen.is_empty()


func _start_stroke(side: int) -> void:
	if rising[side] or absf(paddle_angles[side]) >= Blades.RAISE-.0001: return
	rising[side] = true
	swing_id[side] += 1
	if side == 0: left_kick = 1.
	else: right_kick = 1.
	if is_instance_valid(paddle_audio) and (side == 0 or not rising[0]) and DisplayServer.get_name() != "headless":
		paddle_audio.volume_db = Blades.SWING_DB
		paddle_audio.play()


func _flip(side: int, down: bool) -> void:
	var held := down and not drawer_open and not paused
	var previous := left_held if side == 0 else right_held
	if held and not previous: _start_stroke(side)
	if side == 0: left_held = held
	else: right_held = held


func _dash_active() -> void:
	if not paused and not drawer_open and not skill_show.busy() and selected_team < teams.size():
		_dash(teams[selected_team])


func _update_labels() -> void:
	if pause_btn == null:
		return
	pause_btn.accessibility_name = "继续作战" if paused else "暂停"
	pause_btn.queue_redraw()
	assist_btn.text = "托管中" if assist else "开启托管"
	assist_btn.accessibility_name = "切换至手动" if assist else "开启托管"
	assist_btn.visible = not paused and not drawer_open and not _skill_previewing()
	assist_btn.disabled = paused
	call_btn.visible=march.ready(self)
	if call_btn.visible:
		call_btn.text=march.label(self)
		call_btn.accessibility_name="提前迎敌，"+call_btn.text
	exit_btn.visible = paused
	resume_btn.visible = paused
	deploy_btn.visible = not drawer_open and not paused and _has_deployment()
	deploy_btn.disabled = paused
	deploy_btn.queue_redraw()
	retreat_btn.visible = _viewing_post()
	if retreat_btn.visible:
		var price: int = teams[selected_team].members.front()._paid
		if retreat_until>clock and (relay_target!=_relay_squad() or relay_owner!=teams[selected_team].members.front()._serial): retreat_until = -1.
		retreat_btn.text = "确认撤回 +%d"%(price/2) if clock<retreat_until else "撤回 +%d"%(price/2)
		var dest := _relay_squad()
		if dest>=0: retreat_btn.text = "确认随队" if clock<retreat_until else "随队 %d"%(dest+1)
	var live_count := _live_teams()
	var column := 0
	var pitch := 110 if live_count == MaxTeams else 146
	for i in range(team_buttons.size()):
		var tile := team_buttons[i]
		var live: bool = i < teams.size() and not teams[i].members.is_empty()
		tile.visible = not drawer_open and live and live_count > 1
		tile.disabled = paused or not live
		if not live: continue
		tile.position.x = 13 + column*pitch
		tile.size.x = pitch-2
		column += 1
		var active := i == selected_team
		if not tile.has_meta("selected") or bool(tile.get_meta("selected")) != active:
			tile.set_meta("selected",active)
			if active: Plate.stamp(tile)
			else: Plate.imprint(tile)
		var title := "%d队 %s\n%s" % [i+1,_formation(teams[i].highland),_brief(teams[i].members[0])]
		if teams[i].highland:
			var linked := _link_id(teams[i].members[0])
			if linked>=0: title="%d台 联%d队\n%s"%[i+1,linked+1,_brief(teams[i].members[0])]
		if tile.text != title:
			tile.text = title
			tile.accessibility_name = "切换到"+title.replace("\n"," ")


func _has_deployment() -> bool:
	return not pending.is_empty() or not recovering.is_empty() or _focus_post()>=0 or _deployed_count(true)>1


func _focus_post() -> int:
	for i in [inspect_team,selected_team]:
		if i>=0 and i<teams.size() and teams[i].highland and not teams[i].members.is_empty(): return i
	for team in teams:
		if team.highland and not team.members.is_empty(): return team.id
	return -1


func _toggle_drawer() -> void:
	if ended or paused or skill_show.busy() or skill_show.hold_left > 0.0:
		return
	if not drawer_open and not _has_deployment(): return
	if drawer_open:
		_close_drawer()
	else:
		drawer_open = true
		cue("drawer")
		placing = false
		inspect_team = -1
		_release_flippers()
		left_kick = 0.0
		right_kick = 0.0
		reserve_page = 0
		post_pick = -1
		withdrawing = false
		withdraw_serial = -1
		post_skill = false
		retreat_until = -1.
		selected_reserve = -1 if pending.is_empty() else 0
		_refresh_controls()


func _close_drawer() -> void:
	if drawer_open and not paused: cue("drawer", Vector2.INF, -3., .78)
	drawer_open = false
	withdrawing = false
	withdraw_serial = -1
	post_aiming = false
	placing = false
	inspect_team = -1
	touch_button = null
	post_pick = -1
	selected_reserve = -1
	drag_id = -1
	reserve_pointer = NoPointer
	_refresh_controls()


func _refresh_controls() -> void:
	# Pause and drawer controls must repaint with their paper backing,
	# including when play is suspended before the next simulation tick.
	queue_redraw()
	_update_labels()
	if overlay != null:
		# A casualty can replace the controls between touch-down and release.
		# A release must never select the member now occupying that location.
		if touch_button!=null and touch_button!=deploy_btn:
			touch_button = null
			reserve_pointer = NoPointer
		overlay.hide()
		overlay.queue_free()
		overlay = null
	if not drawer_open or not is_node_ready():
		return
	overlay = Control.new()
	cost_snapshot = _budget()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	if inspect_team>=0:
		inspect_team = _focus_post()
		if inspect_team<0: placing = false
	if placing:
		_placement_controls()
		return
	_icon_button(overlay,Rect2(646,116,70,73),"drawer","收起部署",_close_drawer,true).name = "CloseReserve"
	if withdrawing:
		_withdraw_controls()
		return
	reserve_visible.assign(range(pending.size()))
	var page_count := maxi(1,ceili(float(reserve_visible.size())/ReservePageSize))
	reserve_page = clampi(reserve_page,0,page_count-1)
	for i in _page_slots():
		var index := reserve_visible[i]
		var operative := pending[index]
		var rect := _reserve_rect(index)
		var selected := selected_reserve == index
		var paper := Rect2(rect.position+Vector2(0,-5 if selected else 0),rect.size)
		Print.place(overlay,"pass",Rect2(paper.position+Vector2(2,4),paper.size),Color("#24170c70"))
		var affordable := _can_pay(operative)
		Print.place(overlay,"pass",paper,(Color.WHITE if selected else Color("#ebdfcc")) if affordable else Color("#b6ab96"))
		var card := _button(overlay,rect,"",_select_reserve.bind(index))
		card.name = "Reserve_"+str(operative.get("id",operative._serial))
		# Drag ownership remains with the native touch handler.
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.accessibility_name = "%s %s %d费%s" % [operative.name,_formation(_needs_post(operative)),_price(operative),"" if affordable else "，费用不足"]
		_portrait(overlay,operative,Rect2(paper.position+Vector2(5,23),Vector2(62,63)))
		_drawer_label(overlay,"%d"%_price(operative),Rect2(paper.position+Vector2(64,20),Vector2(31,29)),20,Plate.CLOTH if affordable else Plate.RUST)
		var title := Rect2(paper.position+Vector2(1,85),Vector2(97,31))
		if selected: Print.place(overlay,"stamp",title)
		_drawer_label(overlay,_brief(operative),title,17 if str(operative.name).length()>5 else 20,Plate.INK if selected else Plate.PEN)
	if page_count > 1:
		var prior := _button(overlay,Rect2(486,655,79,60),"上一页",_change_reserve_page.bind(-1),false,20)
		prior.disabled = reserve_page <= 0
		_drawer_label(overlay,"%d / %d"%[reserve_page+1,page_count],Rect2(565,655,62,60),18,Plate.PENCIL)
		var following := _button(overlay,Rect2(628,655,79,60),"下一页",_change_reserve_page.bind(1),false,20)
		following.disabled = reserve_page + 1 >= page_count
	var choosing := selected_reserve >= 0 and selected_reserve < pending.size()
	if _can_withdraw():
		_button(overlay,Rect2(162,1135,148,62),"撤回干员",_withdraw_menu.bind(true),false,22).name = "WithdrawMenu"
	if _focus_post()>=0:
		_button(overlay,Rect2(314,1135,151,62),"全场射程",_inspect_posts,false,22).name = "InspectPosts"
	if choosing and (_room_to_open(pending[selected_reserve]) or _join_target(pending[selected_reserve])>=0):
		_button(overlay,Rect2(314,1202,151,63),"选择落点",_start_placing,true,22).name = "PickLanding"
	if choosing and _needs_post(pending[selected_reserve]) and _join_target(pending[selected_reserve])<0:
		var room := _room_to_open(pending[selected_reserve])
		var full := "部署已满" if _deployed_count()>=deploy_limit else "队伍已满"
		_drawer_label(overlay,"高台  %d 处"%level.posts.size() if room else full,_team_rect(0),23,Plate.CLOTH if room else Plate.RUST)
		return
	for i in teams.size():
		var squad := teams[i]
		var count: int = squad.members.size()
		if count == 0: continue
		var rect := _team_rect(i)
		var role := _formation(squad.highland)
		if not choosing or not _can_join(squad,pending[selected_reserve]):
			_drawer_label(overlay,"%d队\n%s"%[i+1,role],Rect2(rect.position,Vector2(45,rect.size.y)),19,Plate.PENCIL)
			for member in count:
				_portrait(overlay,squad.members[member],Rect2(rect.position+Vector2(46+member*53,13),Vector2(52,55)))
			continue
		var choice := _button(overlay,rect,"",_deploy_squad.bind(i))
		choice.disabled = not _can_pay(pending[selected_reserve])
		choice.name = "JoinSquad%d" % (i+1)
		choice.accessibility_name = "加入%d队"%(i+1)
		_portrait(overlay,squad.members[0],Rect2(rect.position+Vector2(9,10),Vector2(60,60)))
		_drawer_label(overlay,choice.accessibility_name,Rect2(rect.position+Vector2(72,4),Vector2(126,37)),23,Plate.PENCIL if choice.disabled else Plate.CLOTH)
		_drawer_label(overlay,"%s  %d / %d"%[role,count,TeamCapacity],Rect2(rect.position+Vector2(72,41),Vector2(126,31)),19,Plate.PENCIL)
	if choosing and _room_to_open(pending[selected_reserve]):
		var high := _needs_post(pending[selected_reserve])
		var caption := "选择高台" if high else "新建地面队"
		var available := _can_pay(pending[selected_reserve])
		var create := _button(overlay,_team_rect(-1),caption,_start_placing if high else _deploy_squad.bind(-1),available,24)
		create.disabled = not available
		create.name = "NewSquad"


func _can_withdraw() -> bool:
	return _deployed_count(true)>1 or _focus_post()>=0


func _start_placing() -> void:
	if not drawer_open or withdrawing or selected_reserve<0 or selected_reserve>=pending.size(): return
	if _deployed_count()>=deploy_limit: return
	placing = true
	inspect_team = -1
	_refresh_controls()


func _cancel_placement() -> void:
	if placing and inspect_team < 0: cue("cancel", Vector2.INF, -4.)
	placing = false
	post_aiming = false
	inspect_team = -1
	post_pick = -1
	post_skill = false
	touch_button = null
	drag_id = -1
	reserve_pointer = NoPointer
	_refresh_controls()


func _inspect_posts(slot := -1) -> void:
	if not drawer_open: return
	inspect_team = slot if slot>=0 else _focus_post()
	if inspect_team<0: return
	placing = true
	var op: Dictionary = teams[inspect_team].members.front()
	post_skill = op.get("active_until",0.)>clock or op.get("skill_kind")=="gravity"
	_refresh_controls()


func _offer_team_buttons(op: Dictionary) -> bool:
	return (post_pick<0 or drag_id>=0) and _join_target(op)>=0


func _placement_controls() -> void:
	var inspecting := inspect_team>=0
	_button(overlay,Rect2(10,1135,106,60),"返回" if inspecting else "取消",_cancel_placement,false,22).name = "CancelPlacement"
	if not inspecting and (selected_reserve<0 or selected_reserve>=pending.size()): return
	var op: Dictionary = teams[inspect_team].members.front() if inspecting else pending[selected_reserve]
	_drawer_label(overlay,_brief(op),Rect2(121,1135,159,60),24,Plate.PEN)
	if inspecting:
		_drawer_label(overlay,Highland.NAMES[Highland.DIRECTIONS.find(teams[inspect_team].facing)],Rect2(278,1135,167,60),21,Plate.CLOTH)
		var i := 0
		for t in teams:
			if not t.highland or t.members.is_empty(): continue
			_button(overlay,Rect2(12+132*i,1202,126,65),"%d队 %s"%[t.id+1,_brief(t.members.front())],_inspect_posts.bind(t.id),inspect_team==t.id,18).name = "Inspect%d"%t.id
			i += 1
		var linked := _link_id(op)
		if linked>=0:
			var can_switch := teams.any(func(t): return not t.highland and t.id!=linked and not t.members.is_empty())
			var link := _button(overlay,Rect2(406,1202,138,65),"联动 %d 队"%(linked+1),_change_link,false,21)
			link.name = "LinkSquad"
			link.disabled = not can_switch
			link.accessibility_name = ("切换关联小队，当前" if can_switch else "关联") + "%d队"%(linked+1)
		_button(overlay,Rect2(553,1202,153,65),"收起",_close_drawer,false,23).name = "CloseReserve"
	else:
		var cost := _price(op)
		var hint := "费用 %d / %d"%[_budget(),cost] if _can_pay(op) else "还差 %d 费"%(cost-_budget())
		_drawer_label(overlay,hint,Rect2(282,1135,166,60),21,Plate.CLOTH if _can_pay(op) else Plate.RUST)
		if _offer_team_buttons(op) or not _needs_post(op):
			for t in teams:
				if not _can_join(t,op): continue
				var entry := _button(overlay,_team_rect(t.id),"加入 %d 队"%(t.id+1),_deploy_squad.bind(t.id),false,21)
				entry.name = "JoinSquad%d"%(t.id+1)
				entry.disabled = not _can_pay(op)
			if not _needs_post(op) and _room_to_open(op):
				var create := _button(overlay,_team_rect(-1),"新建地面队",_deploy_squad.bind(-1),_can_pay(op),21)
				create.name = "NewSquad"
				create.disabled = not _can_pay(op)
			if not _needs_post(op): return
	if not op.get("skill_mask",[]).is_empty():
		var locked: bool = op.get("skill_kind")=="gravity"
		if locked: post_skill = true
		for i in 2:
			var mode := _button(overlay,Rect2(464+i*124,1135,118,60),["普攻范围","技能范围"][i],_preview_mask.bind(i==1),post_skill==(i==1),20)
			mode.name = ["NormalMask","SkillMask"][i]
			mode.disabled = locked and i==0


func _preview_mask(skill: bool) -> void:
	post_skill = skill
	_refresh_controls()


func _drawer_label(parent: Control, value: String, bounds: Rect2, font_size: int, tone: Color) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = bounds.position
	label.size = bounds.size
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for line in value.split("\n"):
		font_size = _fit_type(line,bounds.size.x-3.,font_size)
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",Plate.display_face())
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tone)
	parent.add_child(label)


func _portrait(parent: Control, member: Dictionary, bounds: Rect2) -> void:
	var face := TextureRect.new()
	face.texture = _texture(member.get("face", member.get("portrait", "")))
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.position = bounds.position
	face.size = bounds.size
	parent.add_child(face)


func _change_reserve_page(amount: int) -> void:
	if reserve_visible.is_empty(): return
	reserve_page = clampi(reserve_page+amount,0,(reserve_visible.size()-1)/ReservePageSize)
	post_pick = -1
	post_skill = false
	selected_reserve = reserve_visible[reserve_page * ReservePageSize]
	_refresh_controls()


func _page_slots() -> Array:
	var first := reserve_page * ReservePageSize
	return range(first,mini(first + ReservePageSize,reserve_visible.size()))


func _reserve_rect(index: int) -> Rect2:
	var slot := reserve_visible.find(index) - ReservePageSize * reserve_page
	return Rect2(494 + 106 * (slot % 2), 257 + 134 * (slot / 2), 99, 124)


func _team_rect(index: int) -> Rect2:
	var row := 0
	for team in teams:
		if team.id == index: break
		if not team.members.is_empty(): row += 1
	if placing: return Rect2(12+174*row,1202,168,65)
	var start := 726 if reserve_visible.size() > ReservePageSize else 264 + 134 * ceili(reserve_visible.size() * 0.5)
	if reserve_visible.is_empty(): start = 214
	return Rect2(493, start + row * 85, 207, 80)


func _select_reserve(index: int) -> void:
	if index < 0 or index >= pending.size():
		return
	if selected_reserve!=index:
		post_pick = -1
		post_skill = false
	selected_reserve = index
	_refresh_controls()


func _uses_highland(member: Dictionary) -> bool:
	return Operators.is_highland(member)


# With a ranged-only crew, re-establish a moving leader before opening
# another platform. A strict highland-only record can never fill this role.
func _ranged_lead(member: Dictionary) -> bool:
	if member.get("deployment",member.get("role",""))!="both" or _first_ground()>=0: return false
	return member.get("id","") == encounter.get("leader_id","-") or roster.all(func(op):return _uses_highland(op))


func _needs_post(member: Dictionary) -> bool:
	return _uses_highland(member) and not _ranged_lead(member)


func _formation(highland: bool) -> String:
	return "高台" if highland else "地面"


func gain_cost(amount: float) -> void:
	dp = clampf(dp+amount,0.,MaxDP)


func _price(op: Dictionary) -> int:
	return Operators.cost(op)


func _budget() -> int:
	return floori(dp+.000001)


func _can_pay(op: Dictionary) -> bool:
	return _budget()>=_price(op)


func _commit_deployment(slot: int, index: int, landing: Vector2, facing: Vector2) -> bool:
	if slot<0 or slot>=pending.size() or ended or paused or _deployed_count()>=deploy_limit: return false
	var operative := pending[slot]
	if not _can_pay(operative): return false
	if index < 0:
		if not _room_to_open(operative): return false
		if _needs_post(operative) and not Highland.vacant(self,level.get("posts",[]).find(landing)): return false
		if _ranged_lead(operative) and landing!=Vector2.INF and (not level.rallies.has(landing) or not _rally_clear(landing)): return false
		_new_team(operative,landing,false,facing)
	else:
		if index >= teams.size() or not _can_join(teams[index],operative): return false
		_add_member(teams[index], operative)
		selected_team = index
	operative._paid = _price(operative)
	gain_cost(-operative._paid)
	cue("deploy", landing if index < 0 else teams[index].at, -4. if assist else 0.)
	pending.remove_at(slot)
	retreat_until = -1.
	return true


func _deploy_squad(index: int, landing := Vector2.INF, facing := Vector2.UP) -> void:
	if _commit_deployment(selected_reserve,index,landing,facing):
		_close_drawer()
	else:
		cue("cancel")


func set_touch_mapping(value: Dictionary) -> void:
	touch_mapping = TouchMap.normalize(value)
	_release_flippers()


func handle_back() -> void:
	if encounter.is_empty() or ended: return
	if swipe_owner!=NoPointer: _release_flippers()
	elif placing: _cancel_placement()
	elif withdrawing: _withdraw_menu(false)
	elif drawer_open: _close_drawer()
	else: _pause()


func _input(event: InputEvent) -> void:
	if encounter.is_empty() or ended or not is_visible_in_tree():
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		# All combat touches, including the HUD, are handled natively. A
		# duplicate mouse-up must never reach a newly opened button below it.
		get_viewport().set_input_as_handled()
		return
	if drawer_open and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if reserve_pointer==NoPointer and not placing and not withdrawing: _change_reserve_page(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.echo:
		var mapped := Desktop.translate(event.keycode)
		if event.pressed:
			match mapped:
				KEY_TAB: _toggle_drawer()
				KEY_ESCAPE: handle_back()
				KEY_1, KEY_2, KEY_3, KEY_4:
					if not drawer_open and not paused:
						_select_team(mapped - KEY_1)
				KEY_SPACE: _dash_active()
				KEY_Q, KEY_W, KEY_E: _cast([KEY_Q, KEY_W, KEY_E].find(mapped))
		if mapped in [KEY_A, KEY_D]:
			keyboard_held[0 if mapped==KEY_A else 1] = event.pressed and not paused and not drawer_open
			_sync_field_paddles()
		return
	var press := false
	var move := false
	var canceled := false
	var pointer := MousePointer
	if event is InputEventScreenTouch:
		pointer = event.index
		press = event.pressed
		canceled = event.canceled
	elif event is InputEventScreenDrag:
		pointer = event.index
		move = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		press = event.pressed
	elif event is InputEventMouseMotion:
		move = true
	else:
		return
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	if pointer>=0:
		if reserve_pointer==pointer and touch_button!=null:
			_release_touch_button(at,move,canceled)
			get_viewport().set_input_as_handled()
			return
		if press and not canceled and not swipe_fingers.has(pointer):
			var button := _hud_button_at(at)
			if button!=null:
				if reserve_pointer==NoPointer:
					reserve_pointer = pointer
					touch_button = button
				get_viewport().set_input_as_handled()
				return
	if paused: return
	var consumed := _reserve_input(pointer, at, press, move, canceled) if drawer_open else _field_input(pointer, at, press, move, canceled)
	if consumed:
		get_viewport().set_input_as_handled()


func _hud_button_at(at: Vector2) -> Button:
	for button: Button in [pause_btn,assist_btn,deploy_btn,exit_btn,resume_btn,retreat_btn,call_btn]:
		if button.visible and not button.disabled and button.get_rect().has_point(at): return button
	for button in team_buttons:
		if button.visible and not button.disabled and button.get_rect().has_point(at): return button
	return null


func _field_press_allowed(at: Vector2) -> bool:
	# The bottom edge also responds to thumbs, except over squad controls.
	return Rect2(0,112,720,1168).has_point(at) and _hud_button_at(at)==null

func _by_paddle() -> bool:
	if selected_team >= teams.size():
		return false
	var team: Dictionary = teams[selected_team]
	if team.highland or team.members.is_empty() or team.recover > 0:
		return false
	for side in 2:
		var pivot: Vector2 = level.hinges[side]
		var contact := Geometry2D.get_closest_point_to_segment(team.at,pivot,_tip(side))
		if team.at.distance_to(contact) < Radius + 27.0:
			return true
	return false


func _touch_action(pointer: int, at: Vector2) -> String:
	if pointer<0 or touch_mapping.mode=="original": return "both"
	return touch_mapping[TouchMap.region_at(at,Vector2(720,1280),touch_mapping)]


func _portrait_at(at: Vector2) -> int:
	for i in 3:
		if Rect2(84+153*i,5,139,56).has_point(at): return i
	return -1


func _field_input(pointer: int, at: Vector2, press: bool, move: bool, canceled: bool) -> bool:
	if press and not canceled:
		if swipe_fingers.has(pointer): return true
		var slot := _portrait_at(at)
		var aim := false
		var serial := -1
		if slot>=0 and selected_team<teams.size() and slot<teams[selected_team].members.size():
			var member: Dictionary = teams[selected_team].members[slot]
			aim = program.enabled and program.aimable(member)
			serial = int(member.get("_serial",-1))
		if slot>=0 and pointer==MousePointer and not aim:
			_cast(slot)
			return true
		if slot<0 and not _field_press_allowed(at): return false
		var action := "portrait" if slot>=0 else _touch_action(pointer,at)
		swipe_fingers[pointer] = {"origin":at, "at":at, "time":Time.get_ticks_msec(),
			"action":action, "slot":slot, "aim":aim, "serial":serial, "moved":false, "swiped":false,
			"team":selected_team, "batted":_by_paddle()}
		_sync_field_paddles()
		return true
	if not swipe_fingers.has(pointer):
		return false
	var finger: Dictionary = swipe_fingers[pointer]
	finger.at = at
	var motion: Vector2 = at - finger.origin
	if motion.length() > TapDistance:
		finger.moved = true
		if swipe_owner == NoPointer and finger.slot<0 and finger.team==selected_team: swipe_owner = pointer
	if not finger.swiped and motion.length() >= SwipeDistance:
		finger.swiped = true
		_sync_field_paddles()
	if move:
		return true
	var selecting := swipe_owner==pointer
	var tap: bool = not selecting and not finger.moved and (Time.get_ticks_msec() - int(finger.time)) <= TapSeconds * 1000.0
	swipe_fingers.erase(pointer)
	if selecting: swipe_owner = NoPointer
	_sync_field_paddles()
	if canceled or selected_team!=finger.team or selected_team>=teams.size() or skill_show.busy():
		return true
	if selecting:
		_cast(_swipe_slot(motion))
	elif finger.slot>=0:
		if finger.slot>=teams[selected_team].members.size(): return true
		var member: Dictionary = teams[selected_team].members[finger.slot]
		if finger.get("serial",-1)!=member.get("_serial",-1): return true
		if tap and _portrait_at(at)==finger.slot: _cast(finger.slot)
		elif finger.get("aim",false) and finger.moved and Field.has_point(at):
			var where := at/zoom
			if not program.detonate_ore(member,where): program.mark_site(member,where)
	elif tap and finger.action in ["both","dash"] and _touch_action(pointer,at)==finger.action and _field_press_allowed(at):
		var active := teams[selected_team]
		if not active.highland:
			var order := _dash_target(at)
			if finger.batted or _by_paddle():
				# A press at the flipper is an ordinary flip. Only an explicit
				# ramp tap reserves the following dash, and only for this stroke.
				if order.has("ramp") or order.has("road"):
					order.until = clock+.15
					active.next_ramp = order
			else:
				_dash(active,order)
	return true


# The WF touch skill selector has three 80-degree sectors starting at 150°.
# Returning a swipe to the dead zone, or releasing downward, cancels it.
func _swipe_slot(motion: Vector2) -> int:
	if motion.length_squared() < SwipeDistance * SwipeDistance:
		return -1
	var angle := fposmod(rad_to_deg(motion.angle()) - 150.0, 360.0)
	return floori(angle / 80.0) if angle < 240.0 else -1


func _check_skill_hold() -> void:
	if swipe_owner!=NoPointer or swipe_fingers.is_empty(): return
	var now := Time.get_ticks_msec()
	for index in swipe_fingers:
		var finger: Dictionary = swipe_fingers[index]
		if index<0 or finger.slot>=0 or finger.team!=selected_team: continue
		if now-int(finger.time)>=TapSeconds*1000.0:
			swipe_owner = index
			return


func _skill_inspecting() -> bool:
	if not swipe_fingers.has(swipe_owner) or selected_team>=teams.size() or skill_show.busy():
		return false
	if swipe_fingers[swipe_owner].team!=selected_team: return false
	var squad: Dictionary = teams[selected_team]
	return squad.recover<=0.0 and squad.members.any(func(member): return member.get("skill_kind","none")!="none")


func _skill_previewing() -> bool:
	# Uncharged skills are available for inspection without slowing combat.
	return _skill_inspecting() and teams[selected_team].members.any(func(member): return member.get("skill_kind","none")!="none" and (((member.charge>=1.0 or potential.loan_ready(member)) and not _auto_skill(member)) or program.closeable(member)))


func _sync_field_paddles() -> void:
	var left: bool = keyboard_held[0]
	var right: bool = keyboard_held[1]
	for finger: Dictionary in swipe_fingers.values():
		if finger.swiped: continue
		left = left or finger.action in ["both","lpaddle"]
		right = right or finger.action in ["both","rpaddle"]
	_flip(0,left)
	_flip(1,right)


func _card_at(at: Vector2) -> int:
	if not drawer_open or placing or withdrawing: return -1
	for i in _page_slots():
		var index := reserve_visible[i]
		if _reserve_rect(index).has_point(at):
			return index
	return -1


func _release_touch_button(at: Vector2, move: bool, canceled: bool) -> bool:
	if move: return true
	var button := touch_button
	touch_button = null
	reserve_pointer = NoPointer
	if not canceled and is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and button.get_rect().has_point(at):
		button.pressed.emit()
	return true


func _reserve_input(pointer: int, at: Vector2, press: bool, move: bool, canceled: bool) -> bool:
	if not drawer_open: return false
	if press and not canceled:
		if reserve_pointer!=NoPointer: return true
		var card := _card_at(at)
		if card<0 and (not Field.has_point(at) or (not placing and at.x>=DrawerX)):
			# Handle real touch buttons once. Mouse events follow Godot's GUI
			# path; emulated duplicates are suppressed in _input.
			if pointer<0 or overlay==null: return false
			for node in overlay.get_children():
				if node is Button and not node.disabled and node.mouse_filter!=Control.MOUSE_FILTER_IGNORE and node.get_rect().has_point(at):
					touch_button = node
					reserve_pointer = pointer
					return true
			return false
		if withdrawing: return true
		reserve_pointer = pointer
		drag_id = card
		drag_origin = at
		drag_at = at
		# The first release locks the post. Only a new gesture may pay for it.
		post_aiming = placing and inspect_team<0 and post_pick>=0 and card<0
		if post_aiming: post_start = post_facing
		if card>=0: _select_reserve(card)
		return true
	if reserve_pointer!=pointer: return reserve_pointer!=NoPointer
	if touch_button!=null:
		return _release_touch_button(at,move,canceled)
	drag_at = at
	if post_aiming:
		var delta := at-drag_origin
		var ready := not canceled and delta.length()>=PostSwipe
		post_facing = post_start
		if ready:
			post_facing = Vector2(signf(delta.x),0.) if absf(delta.x)>absf(delta.y) else Vector2(0.,signf(delta.y))
		queue_redraw()
		if move and not canceled: return true
		post_aiming = false
		reserve_pointer = NoPointer
		if ready and Highland.vacant(self,post_pick):
			_deploy_squad(-1,level.posts[post_pick],post_facing)
		return true
	if drag_id>=0 and not placing and not canceled and at.distance_to(drag_origin)>TapDistance:
		_start_placing()
	if move:
		if placing and drag_id>=0 and drag_id<pending.size() and _needs_post(pending[drag_id]):
			_pick_post(at,pending[drag_id])
		queue_redraw()
		return true
	var index := drag_id
	reserve_pointer = NoPointer
	drag_id = -1
	if canceled:
		if index>=0: _cancel_placement()
		return true
	if index>=0 and not placing: return true
	if not placing and at.x>=DrawerX: return true
	if inspect_team>=0 or (not placing and Field.has_point(at)):
		var hit := Highland.locate(self,at)
		for t in teams:
			if t.highland and not t.members.is_empty() and t.post_id==hit:
				_inspect_posts(t.id)
				return true
		if inspect_team>=0: return true
	if selected_reserve>=0:
		_apply_drop(at,index>=0)
	return true


func _release_flippers() -> void:
	post_aiming = false
	keyboard_held.fill(false)
	rising.fill(false)
	left_kick = 0
	right_kick = 0
	swipe_fingers.clear()
	swipe_owner = NoPointer
	reserve_pointer = NoPointer
	touch_button = null
	drag_id = -1
	left_held = false
	right_held = false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if ended or encounter.is_empty() or not is_node_ready(): return
		if encounter.get("drill",false):
			# The lesson owns its clock and input gate. Preserve its current
			# controls and any post already locked by a completed first drag.
			if post_aiming: post_facing = post_start
			if drag_id>=0 and placing: _cancel_placement()
			_release_flippers()
			queue_redraw()
		elif paused:
			_release_flippers()
		else:
			_pause()


func _pick_post(at: Vector2, op: Dictionary) -> void:
	var found := Highland.locate(self,at)
	if not Highland.vacant(self,found): found = -1
	if found==post_pick: return
	post_pick = found
	if post_pick>=0: post_facing = Highland.suggest(self,op,post_pick).facing


func _apply_drop(where: Vector2, from_card := false) -> void:
	if withdrawing or selected_reserve<0 or selected_reserve>=pending.size(): return
	var op := pending[selected_reserve]
	if not Field.has_point(where):
		if from_card and where.y>=1202.:
			for team in teams:
				if _can_join(team,op) and _team_rect(team.id).has_point(where):
					_deploy_squad(team.id)
					break
			if drawer_open and not _needs_post(op) and _room_to_open(op) and _team_rect(-1).has_point(where):
				_deploy_squad(-1)
		if from_card and drawer_open: _cancel_placement()
		return
	if _needs_post(op):
		if post_pick<0 and Highland.locate(self,where)<0:
			for team in teams:
				if _can_join(team,op) and where.distance_to(team.at*zoom)<44.:
					_deploy_squad(team.id)
					return
		if not _room_to_open(op):
			if from_card: _cancel_placement()
			return
		_pick_post(where,op)
		if post_pick>=0:
			_start_placing()
		elif from_card:
			_cancel_placement()
		else:
			_refresh_controls()
		return
	var board_at := where/zoom
	var occupied := false
	var nearest := -1
	var radius := 44.
	for team in teams:
		if team.highland or team.members.is_empty() or team.recover>0: continue
		var distance := board_at.distance_to(team.at)*zoom
		if distance>=radius: continue
		occupied = true
		if _can_join(team,op):
			nearest = team.id
			radius = distance
	if nearest>=0:
		_deploy_squad(nearest)
	elif not occupied and _room_to_open(op):
		for rally: Vector2 in level.rallies:
			if _rally_clear(rally) and board_at.distance_to(rally)*zoom<=36.:
				_deploy_squad(-1,rally)
				break
	if drawer_open and from_card: _cancel_placement()


func _rally_clear(rally: Vector2) -> bool:
	for team in teams:
		if not team.highland and not team.members.is_empty() and team.recover <= 0.0 and rally.distance_to(team.at)*zoom < 44.0:
			return false
	return true

func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if encounter.is_empty() or level.is_empty():
		return
	var view_scale := Vector2.ONE
	draw_set_transform(Vector2.ZERO, 0.0, view_scale * zoom)
	_draw_field()
	var field := Transform2D(0,view_scale*zoom,0,Vector2.ZERO)
	field_fx.draw_panels(self,field)
	skill_show.shade(self,field)
	_draw_sustained(field)
	# The travelling crescent passes behind the wielder's hands and blade.
	for effect in effects:
		if effect.kind == "fan" and effect.has("opening"):
			SkillBurst.draw(self,effect,(clock-effect.start)/(effect.until-effect.start),field)
	draw_set_transform_matrix(field)
	Highland.draw(self,level)
	program.draw_units()
	_draw_units()
	_draw_teams(false)
	_draw_teams(true)
	draw_set_transform_matrix(field)
	program.draw_aim()
	for cast: Dictionary in sword_casts:
		field_fx.draw_sword(self,field,cast.rank,clock-cast.start,cast.at)
	_draw_effects(field)
	draw_set_transform_matrix(field)
	Sortie.paint(self)
	if drawer_open:
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(0, 108, 720, 1172), Color("#070b1059"))
		draw_set_transform(Vector2.ZERO, 0.0, view_scale * zoom)
		_draw_deploy_targets()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _skill_inspecting(): _draw_skill_wheel()
	if chrome: chrome.queue_redraw()

func _draw_interface() -> void:
	if encounter.is_empty() or level.is_empty(): return
	if drawer_open: _draw_deployment()
	_draw_hud()
	if paused:
		Plate.wash(chrome,Rect2(0,112,720,1010),Color("#19120ca3"),Color("#130e0ace"))
		Print.paint(chrome,"record",Rect2(111,281,512,747),Color("#180e09a0"))
		Print.paint(chrome,"record",Rect2(104,270,512,747))
		var title := "−%d 层    %s" % [int(encounter.get("floor",1)),encounter.get("title","")]
		if march.live: title=str(march.task.get("site","远征"))+"    "+str(encounter.title)
		chrome.draw_string(Plate.display_face(),Vector2(104,548),"战斗暂停",HORIZONTAL_ALIGNMENT_CENTER,512,52,Plate.PEN)
		chrome.draw_string(Plate.display_face(),Vector2(104,611),title,HORIZONTAL_ALIGNMENT_CENTER,512,28,Plate.CLOTH)
		var stats := "%s     击倒 %d     漏过 %d" % [level.tactic,killed,spilled]
		if not boss.is_empty(): stats = "守住中继，在 %d 秒内击败%s" % [ceili(boss_seconds_left()),boss.name]
		if march.live:
			stats=march.caption(self)
			chrome.draw_string(Plate.body_face(),Vector2(104,696),"击倒 %d    漏敌 %d    提前迎敌 %d 次"%[killed,spilled,march.stats.early],HORIZONTAL_ALIGNMENT_CENTER,512,21,Plate.CLOTH)
		chrome.draw_string(Plate.body_face(),Vector2(104,649 if march.live else 669),stats,HORIZONTAL_ALIGNMENT_CENTER,512,23 if march.live else 24,Plate.PENCIL)


func _text(value: String, at: Vector2, height: int, color: Color = Ink) -> void:
	draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _skin(id: String, box: Rect2, tint: Color = Color.WHITE) -> void:
	var texture := _texture(BattleArt + id + ".png")
	if texture != null:
		draw_texture_rect(texture, box, false, tint)




func _draw_field() -> void:
	var view := (DrawerScale if drawer_open else Vector2.ONE)*zoom
	var field := Transform2D(0,view,0,Vector2.ZERO)
	Hardware.banks(self,level,field)
	Hardware.Art.draw(self,level,field,clock,self)
	GroundRoutes.draw(self,level,field,clock)
	Links.draw(self,field)
	TableMeter.draw(self,field)

	Surface.Relief.breeze(self,field)
	for gate: Vector2 in level.gates:
		Hardware.station(self,gate,false)
	Hardware.draw_world(self)
	SkyRail.draw(self,field)
	# Finish the raised surface before units. Large airborne sprites must
	# keep their silhouette, while riders still draw above ground teams.
	SkyRail.overpass(self,field)
	for core: Vector2 in level.goals:
		Hardware.station(self,core,true)
	for item: Dictionary in level.hardware:
		Hardware.draw(self,item,field)
	var combo := Blades.charge(self)
	return_wings.draw(self,field,combo)
	for i in 2:
		Blades.draw_blade(self,field,i,level.hinges[i],paddle_angles[i],HostScale*2.0,combo,return_wings.bearing)
	_launch_flight.draw(self,field)


func _draw_sustained(field: Transform2D) -> void:
	var cell := Operators.cell(self)
	for team: Dictionary in teams:
		if team.recover > 0.0: continue
		for i in team.members.size():
			var m: Dictionary = team.members[i]
			var left: float = m.get("active_until",0.0) - clock
			if left <= 0.0 or not m.get("trial_operator",false): continue
			var age: float = m.duration-left
			var intensity := smoothstep(.06,.48,age)*smoothstep(.0,.25,left)
			if intensity <= 0.0: continue
			var pos := _body(team,i)
			match m.skill_kind:
				"arc_burst":
					SkillBurst.sustain_arc(self,field,pos,team.facing,cell,Operators.sweep_reach(self,false),age,intensity)
				"swift_arts","heal_boost":
					var span := cell*(1.0 if i == 0 else .74)
					SkillSupport.sustain(self,field,pos,span,m.skill_kind=="swift_arts",age,intensity)


func _draw_units() -> void:
	if not boss_killed or boss.is_empty(): impact.draw_departing(self)
	if boss_controller: boss_controller.actor.draw(self,boss)
	for foe in foes:
		if foe.hp <= 0.0 or foe.get("is_boss",false):
			continue
		var at: Vector2 = foe.at.round()
		var size_: float = foe.radius
		var half_height := size_
		var slowed: bool = foe.slow > 0.0 or foe.get("halt_until",0.0) > clock or foe.get("stun_until",0.0) > clock
		var pose := at + Impact.recoil(foe,clock,zoom)
		var sheet := _texture(Maps.ROOT + str(foe.source_id) + ".png")
		if sheet:
			var row := 0
			var phase := clock*6.0 + float(foe.id)
			var down: float = foe.get("down_until",0.0) - clock
			if down > 0.0 or foe.get("stun_until",0.0) > clock:
				# Cancel the attack pose along with the windup.
				phase = 0.0
			elif not foe.locked.is_empty():
				row = 1
				phase = clampf(1.0-(float(foe.locked.at)-clock)/foe.windup,0.0,0.999)*8
				EnemyOffense.windup(self,foe,phase/8.0)
				pose -= foe.locked.dir*phase*0.65
			elif clock-foe.get("fired_at",-1.0) < 0.32:
				row = 2
				phase = clampf((clock-foe.fired_at)/0.32,0.0,0.999)*8
				pose += foe.strike_dir*sin(phase*PI/8.0)*(-4.0 if foe.ranged else 15.0)
			var native_frame := Rect2(posmod(int(phase),8)*112,row*112,112,112)
			foe.impact_frame = native_frame
			var tint := Color("#84edff") if slowed else Color.WHITE
			if down > 0.0:
				# Settle the sprite only, keeping the hit area and HP label fixed.
				var lean := smoothstep(0.0,0.14,4.0-down)*smoothstep(0.0,0.22,down)
				var field := Transform2D(0,(DrawerScale if drawer_open else Vector2.ONE)*zoom,0,Vector2.ZERO)
				var angle: float = foe.get("down_side",1.0)*lean*0.35
				draw_set_transform_matrix(field*Transform2D(angle,pose+Vector2.DOWN*lean*6.0/zoom))
				half_height = EnemyOffense.draw_body(self,foe,sheet,native_frame,Vector2.ZERO,tint)
				draw_set_transform_matrix(field)
			else:
				half_height = EnemyOffense.draw_body(self,foe,sheet,native_frame,pose,tint)
		if foe.get("pack",false) and foe.hp >= foe.hp_max: continue
		var bar := Vector2(maxf(size_*2.0+10.0,(46.0 if foe.kind in ["boss","heavy"] else 32.0)/zoom),maxf(5.0,4.0/zoom))
		var bar_at := at-Vector2(bar.x*0.5,half_height+bar.y+5.0/zoom)
		_bar(bar_at,bar,foe.hp/foe.hp_max,Red,Impact.health_tail(foe,clock)/foe.hp_max)
		if foe.kind in ["boss","heavy"]:
			var label_at := bar_at-Vector2(0,4.0/zoom)
			var font := get_theme_default_font()
			var points := maxi(17,ceili(15.0/zoom))
			var label_width := font.get_string_size(foe.name,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
			label_at.x = minf(label_at.x,world_bounds.end.x-label_width)
			draw_string_outline(font,label_at,str(foe.name),HORIZONTAL_ALIGNMENT_LEFT,-1,points,ceili(4.0/zoom),Color("#18202a"))
			_text(str(foe.name),label_at,points,Ink)
		if foe.enhanced:
			Marks.paint(self,"elite",Rect2(bar_at+Vector2(bar.x+3.0/zoom,0),Vector2.ONE*maxf(22,18.0/zoom)))


func _draw_teams(on_rail: bool) -> void:
	var layer := []
	for team in teams:
		if (team.highland or not team.get("ride",{}).is_empty())!=on_rail: continue
		if team.members.is_empty(): continue
		Hardware.Sprites.wake(self,team,TeamColors[team.id])
		# A fast rider must remain visible as it passes a stationary post.
		if team.highland: layer.push_front(team)
		else: layer.append(team)
	for team: Dictionary in layer:
		var tone: Color = TeamColors[team.id]
		for i in range(team.members.size() - 1, -1, -1):
			var place := _body(team, i)+GroundDash.offset(team,Radius)
			# Size the visible pixels, excluding each sprite's transparent border.
			# Preserve the camera ratio at depth and ease the size on close boards.
			var span := Operators.cell(self)*(1.0 if i == 0 else .74)
			if team.highland:
				span = Operators.cell(self)*.88
				place.y -= span*.23
			# Set the feet on the flipper face without offsetting hit tests.
			var near_blades := smoothstep(-120.0,-28.0,place.y-level.paddle_center.y)
			place.y -= maxf(0.0,span*.40-Radius*.90)*near_blades
			_draw_operative(team.members[i], place, span, tone, team.vel)
			var orbs: Array = team.members[i].get("motes_orbit",[])
			for dust in orbs.size():
				if orbs[dust]>clock: continue
				for k in 5:
					var ray := Vector2.from_angle(clock*1.94+dust*TAU/3.-.048*k)
					var tip := place+ray*Operators.cell(self)*.81
					draw_circle(tip,span*(.078-.009*k),Color("#9876fa",.33-.065*k),true,-1.,true)
					if k==0: draw_circle(tip,span*.036,Color("#fff2ce"),true,-1.,true)
			if i == 0 and _live_teams() > 1:
				var tag := str(int(team.id)+1)
				var points := roundi(11.0+10.0/zoom)
				var pos := place+Vector2(span*.52,-span*.25)
				draw_string_outline(get_theme_default_font(),pos,tag,HORIZONTAL_ALIGNMENT_LEFT,-1,points,ceili(4/zoom),Dark)
				_text(tag,pos,points,tone)
	if on_rail: _draw_underpass_trace()


# At a direct crossing the elevated operator can cover the entire ball.
# Reveal only a faint print of its actual sprite through the upper layer.
func _draw_underpass_trace() -> void:
	var span := Operators.cell(self)
	for team in teams:
		if team.highland or not team.get("ride",{}).is_empty() or team.members.is_empty() or team.recover>0.: continue
		var near := INF
		for post in teams:
			if not post.highland: continue
			for slot in post.members.size():
				near = minf(near,team.at.distance_to(_body(post,slot)))
		if near>span*.92: continue
		var weight := 1.-smoothstep(span*.15,span*.92,near)
		var leader: Dictionary = team.members.front()
		var tex := _operative_frame(leader,team.vel)
		if tex==null: continue
		var frame := Hardware.Sprites.prepare(self,tex)
		var source: Rect2 = frame.area
		var aspect := 1./DrawerScale.x if drawer_open else 1.
		var size_ := Vector2(span*aspect*source.size.x/source.size.y,span)
		var rect := Rect2(team.at-Vector2(0.,span*.1)-size_*.5,size_)
		if leader.get("trial_operator",false):
			var pose := Hardware.Sprites.Pose.frame(self,leader,team.at,span,tex)
			if pose.is_empty(): pose = Hardware.Sprites.Pose.idle(self,leader,team.at,span,team.vel)
			if not pose.is_empty():
				tex = pose.tex
				frame = Hardware.Sprites.prepare(self,tex)
				source = pose.source
				rect = pose.rect
				size_ = rect.size
		for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			draw_texture_rect_region(frame.mask,Rect2(rect.position+axis*1.7/zoom,size_),source,Color("#b0fff7",weight*.21))
		draw_texture_rect_region(tex,rect,source,Color(.9,1.,1.,weight*.56))


func _operative_frame(member: Dictionary, velocity: Vector2) -> Texture2D:
	var poses: Array = member.get("walk_back" if velocity.y < -100.0 else "walk_front", [])
	var path := str(member.get("sprite", ""))
	if not poses.is_empty() and not member.has("post_id"):
		path = str(poses[(floori(clock * 9.0) + int(member._serial)) % poses.size()])
	return _texture(path)


func _draw_operative(member: Dictionary, at: Vector2, span: float, tone: Color, velocity: Vector2) -> void:
	var tex := _operative_frame(member,velocity)
	var width := span / DrawerScale.x if drawer_open else span
	if tex != null:
		var anchor := at + Impact.recoil(member,clock,zoom)
		var tint := Color.WHITE
		var aura := Color.TRANSPARENT
		var active := false
		if member.get("trial_operator",false) and member.has("active_until"):
			if clock < member.active_until:
				active = true
				aura = {"arc_burst":Operators.ARC,"swift_arts":Operators.ARTS,"heal_boost":Operators.HEAL}.get(member.skill_kind,Operators.ICE)
			elif member.charge >= 1.0 and not _auto_skill(member):
				aura = SPFull
			elif clock < member.rest_until:
				tint = Color("#aaa6cc")
			if clock < member.action_until:
				anchor += member.aim * sin((member.action_until-clock)*PI/0.19)*span*0.14
		if clock < member.get("hurt_until",-1.0):
			tint = Color.WHITE.lerp(Color("#ff7864"),clampf((member.hurt_until-clock)/0.12,0.0,1.0))
		if member.get("prostrate",false): tint = Color("#ad86a6")
		Hardware.Sprites.actor(self,tex,anchor,span,tone,tint,aura,active,member,velocity)
	else:
		_text(str(member.get("name", "?")).substr(0, 1), at + Vector2(-10, 7), 20, tone)
	if member.has("charge"):
		var bar_width := width*.81
		var height := maxf(3.4,2.5/zoom)
		var origin := at + Vector2(-bar_width*.5,span*.43+2.0/zoom)
		_bar(origin,Vector2(bar_width,height),float(member.hp)/float(member.hp_max),HPGreen,Impact.health_tail(member,clock)/member.hp_max)
		_bar(origin+Vector2(0,height+1.2/zoom),Vector2(bar_width,height),member.charge,SPFull if member.charge >= 1.0 else SPBlue)


func _bar(at: Vector2, rect: Vector2, ratio: float, fill: Color, previous := 0.0) -> void:
	draw_rect(Rect2(at - Vector2(1, 1), rect + Vector2(2, 2)), Dark)
	if previous > ratio:
		draw_rect(Rect2(at,Vector2(rect.x * minf(1.0,previous),rect.y)),Color("#ffe3be"))
	draw_rect(Rect2(at, Vector2(rect.x * clampf(ratio, 0.0, 1.0), rect.y)), fill)


func _draw_effects(field: Transform2D) -> void:
	enemy_offense.draw_shots(self)
	for effect in effects:
		if effect.start>clock or effect.kind in ["hit","hurt","skill_name"]: continue
		var phase := clampf((clock-effect.start)/maxf(.01,effect.until-effect.start),0.,1.)
		if effect.has("opening"):
			if effect.kind == "fan": continue
			if effect.kind in ["electric","spray"]:
				SkillBurst.draw(self,effect,phase,field)
			else:
				SkillSupport.draw(self,effect,phase,field)
			continue
		match effect.kind:
			"converge","ice":
				Links.effect(self,field,effect,phase)
			EnemyOffense.BURST, EnemyOffense.CLAW:
				EnemyOffense.draw_impact(self,effect,phase)
			"art":
				_draw_sprite_effect(effect)
			_:
				Hardware.Sprites.attack(self,effect,phase,Color(effect.color,1.-phase))
	for effect in effects:
		if effect.start<=clock and effect.has("direction") and effect.kind in ["hit","hurt"]:
			Hardware.Sprites.contact(self,field,effect)
	for effect in effects:
		if effect.start>clock or effect.kind not in ["hit","skill_name"]: continue
		var a: Vector2 = effect.a
		var duration: float = effect.until - effect.start
		var phase := clampf((clock - effect.start) / maxf(0.01, duration), 0.0, 1.0)
		var tone: Color = effect.color
		tone.a = 1.0 - phase
		match effect.kind:
			"skill_name":
				var font := get_theme_default_font()
				var points := ceili(23.0/zoom)
				var label_width := font.get_string_size(effect.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
				var p := a - Vector2(label_width*0.5, maxf(38,38/zoom)+phase*28)
				p.x = clampf(p.x,world_bounds.position.x,world_bounds.end.x-label_width)
				p.y = maxf(p.y,world_bounds.position.y+points)
				draw_string_outline(font,p,effect.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points,5,Color(Dark,tone.a))
				_text(effect.caption,p,points,tone)
			"hit":
				var heavy: bool = effect.get("heavy",false)
				var size := 21.0 if heavy else 16.0
				var points := ceili(maxf(size*1.06,size/zoom)*(1.+(.22 if heavy else .1)*(1.-smoothstep(0.,.26,phase))))
				var width := get_theme_default_font().get_string_size(effect.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
				var offset: Vector2 = [Vector2.ZERO,Vector2(29,-9),Vector2(-26,-15),Vector2(5,-32)][effect.get("slot",0)]
				var pos := a-Vector2(width*.5,0.)+(offset-Vector2(0,25.+sqrt(phase)*32.))/zoom
				pos.x = clampf(pos.x,5./zoom,715./zoom-width)
				pos.y = maxf(pos.y,118./zoom+points)
				if heavy: tone = Color("#ffdd88")
				tone.a = 1.-smoothstep(.48,1.,phase)
				draw_string_outline(get_theme_default_font(),pos,effect.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points,ceili(3.5/zoom),Color(Dark,tone.a))
				_text(effect.caption,pos,points,tone)


func _draw_sprite_effect(effect: Dictionary) -> void:
	var member: Dictionary = effect.operative
	var frame_size: Array = member.get("skill_frame_size", [101, 98])
	var foot: Array = member.get("skill_foot", [51, 72])
	var count := maxi(1, int(member.get("skill_frame_count", 1)))
	var columns := maxi(1, int(member.get("skill_art_columns", 1)))
	var f := floori(float(member.get("skill_fps", 60)) * (clock - effect.start))
	if f >= count:
		return
	var frame := Vector2(frame_size[0], frame_size[1])
	var clip := Rect2(Vector2(f % columns, int(f / columns)) * frame, frame)
	var where: Vector2 = effect.a if str(member.get("skill_kind", "")) in ["slash", "pulse"] else effect.b
	var factor := 2.4
	var out := Rect2(where.round() - Vector2(foot[0], foot[1]) * factor, frame * factor)
	draw_texture_rect_region(effect.texture, out, clip)


func _fit_type(value: String, span: float, requested: int) -> int:
	var font := Plate.display_face()
	var pts := requested
	while pts>15 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x>span: pts -= 1
	return pts


func _brief(op: Dictionary) -> String:
	return str(op.get("short_name",op.name))


func _hud_fit(value: String, at: Vector2, span: float, points: int, tone := Plate.PEN) -> void:
	var font := Plate.display_face()
	var pts := _fit_type(value,span,points)
	var shown := value
	if font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x>span:
		while shown.length()>1 and font.get_string_size(shown+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x>span: shown = shown.left(-1)
		shown += "…"
	chrome.draw_string(font,at,shown,HORIZONTAL_ALIGNMENT_LEFT,span,pts,tone)


func _hud_words(value: String, at: Vector2, points: int, tone := Plate.PEN) -> void:
	chrome.draw_string(Plate.display_face(),at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tone)


func _hud_meter(at: Vector2, span: Vector2, ratio: float, color: Color) -> void:
	Print.paint(chrome,"paper",Rect2(at,span),Color("#91776085"))
	if ratio > 0.0:
		Print.paint(chrome,"paper",Rect2(at,Vector2(span.x*minf(1.0,ratio),span.y)),color)


func _kill_total() -> String:
	return "击倒   %d / %d" % [killed,waves.size()] if boss.is_empty() else "击倒   %d" % killed


func _draw_hud() -> void:
	var urgent: bool = encounter.get("variant") == "urgent"
	var wave := 1 if queue_cursor == 0 else int(waves[mini(queue_cursor-1,waves.size()-1)].wave)
	Plate.wash(chrome,Rect2(0,0,720,112),Plate.DESK,Plate.DEEP)
	if selected_team < teams.size():
		var party: Array = teams[selected_team].members
		var paper_width := 31 + 153 * party.size() if not party.is_empty() else 319
		if not party.is_empty() or not recovering.is_empty():
			Print.paint(chrome,"paper",Rect2(71,-8,paper_width,81),Color("#170c097c"))
			Print.paint(chrome,"paper",Rect2(68,-12,paper_width,81))
		if party.is_empty() and not recovering.is_empty():
			_hud_words("%s　%d 秒" % [_brief(recovering[0].member),ceili(recovering[0].ready_at-clock)],Vector2(92,42),21,Plate.RUST)
		for i in party.size():
			var x := 89+i*153
			var op: Dictionary = party[i]
			var face := _texture(op.get("face",op.get("sprite","")))
			if face:
				var shine := clampf((op.get("potential_glow",-1.)-clock)/.42,0.,1.)
				if shine>0.:
					var glow: Color = op.potential_color
					glow.a = shine
					chrome.draw_texture_rect(face,Rect2(x-5,2,61,61),false,glow)
				chrome.draw_texture_rect(face,Rect2(x,7,51,51),false)
			_hud_meter(Vector2(x+56,9),Vector2(83,11),op.hp/op.hp_max,Plate.CLOTH)
			if op.get("skill_kind","none") == "none":
				_hud_words("%d / %d"%[ceili(op.hp),ceili(op.hp_max)],Vector2(x+56,48),17)
				continue
			_hud_meter(Vector2(x+56,23),Vector2(83,8),op.charge,Plate.RUST if op.charge>=1.0 else Color("#337285"))
			var status := "%d%%" % floori(op.charge*100)
			var ink := Plate.PEN
			if op.get("trial_operator",false):
				var shortcut: String = TouchMap.GESTURES[i] if touch_labels else Desktop.keycap([KEY_Q,KEY_W,KEY_E][i])
				if clock < op.active_until:
					status = "%.1f 秒" % (op.active_until-clock)
					ink = Plate.CLOTH
				elif clock < op.rest_until:
					status = "停攻"
					ink = Plate.PENCIL
				elif op.charge >= 1.0:
					status = "自动" if _auto_skill(op) else (shortcut if touch_labels or shortcut.length()>2 else shortcut+" 点按")
					ink = Plate.RUST
				else:
					status = ("自动 " if _auto_skill(op) else shortcut+" ")+status
			if op.has("kit"): status = program.display_meter(op,status)
			_hud_words(status,Vector2(x+56,54),16 if status.length()>7 else 19,ink)
	if drawer_open or _skill_previewing():
		_hud_words("× 0.1",Vector2(600,43),24,Plate.GOLD)
	var severity := Plate.DANGER if urgent else Plate.INK
	if boss.is_empty():
		if urgent: Marks.paint(chrome,"urgent",Rect2(19,77,26,26),severity)
		var room: String=str(encounter.title) if march.live else "−%d 层   %s" % [int(encounter.get("floor",1)),encounter.get("title","森林中继")]
		_hud_words(room,Vector2(53 if urgent else 20,99),21 if room.length()>9 else 22,severity)
		var caption: String=march.PATTERNS[march.task.form][0] if march.live else level.tactic
		_hud_words(caption,Vector2(257,99),21,Plate.MUTED)
		var reading := "演习" if encounter.get("drill",false) else "波次   %d / %d" % [wave,march.wave_count]
		_hud_words(reading,Vector2(565,99),22,Plate.INK)
	else:
		var left := ceili(boss_seconds_left())
		var vulnerable: bool = boss.down_until>clock
		var tone := Plate.CYAN if vulnerable else Plate.DANGER
		var ratio: float = boss.hp/boss.hp_max
		_hud_words("击破" if vulnerable else str(boss.name),Vector2(20,99),22,tone)
		_hud_meter(Vector2(152,83),Vector2(178,15),ratio,tone)
		_hud_words("%d%%"%ceili(ratio*100.),Vector2(339,99),20,Plate.INK)
		_hud_words("%02d:%02d"%[left/60,left%60],Vector2(579,100),28,Plate.DANGER if left<=15 else Plate.GOLD)
	var shield := Plate.DANGER if life <= 2 else Plate.CYAN
	Marks.paint(chrome,"integrity",Rect2(419,76,28,28),shield)
	_hud_words(str(life),Vector2(456,99),24,shield)
	if drawer_open: return
	_hud_words("费 %d"%_budget(),Vector2(491,99),20,Plate.GOLD)
	Plate.wash(chrome,Rect2(0,1122,720,158),Plate.DEEP,Plate.DESK)
	Print.paint(chrome,"paper",Rect2(-22,1123,767,178))
	field_fx.draw_gauges(self,chrome)
	if selected_team < teams.size():
		var active: Dictionary = teams[selected_team]
		var combo: int = active.combo
		var rank := Blades.level(combo)
		var remaining := maxf(0.0,active.dash_at-clock)
		var tone := Plate.PENCIL if remaining > 0 else Plate.CLOTH
		if active.get("dash_refill",-1.0)>clock and remaining == 0:
			tone = Plate.RUST
		if _live_teams() < 2:
			_hud_words(_kill_total(),Vector2(25,1178),24)
			_hud_words("漏过   %d" % spilled,Vector2(255,1178),23,Plate.RUST if spilled else Plate.PENCIL)
		if active.highland:
			_hud_words(Highland.NAMES[Highland.DIRECTIONS.find(active.facing)],Vector2(30,1246),24,Plate.CLOTH)
		else:
			_hud_words("%d 连击" % combo,Vector2(24,1252),31,Plate.RUST if rank > 0 else Plate.PEN)
			if rank > 0: _hud_words("PF  %d" % rank,Vector2(172,1252),25,Plate.RUST)
		if not active.members.is_empty() and active.recover <= 0:
			if not active.highland:
				var status := "冲刺" if remaining<=0. else "%.1f 秒" % remaining
				_hud_words(status,Vector2(294,1236),21,tone)
				_hud_meter(Vector2(294,1246),Vector2(124,10),1.-remaining/active.get("dash_period",1.35),tone)
	if call_btn.visible: return
	if march.live and march.surge>clock:
		_hud_words("提前迎敌   %d 次"%march.stats.early,Vector2(463,1250),21,Plate.RUST)
	elif encounter.get("drill",false):
		_hud_words("在场   %d / %d"%[_deployed_count(),deploy_limit],Vector2(492,1250),21,Plate.CLOTH)
	elif queue_cursor < waves.size():
		var next := waves[queue_cursor]
		var kind: String = "兵群" if next.get("pack",false) else {"runner":"快敌","thrower":"远袭","crawler":"步兵","heavy":"重敌"}[next.kind]
		var delay := maxi(0,ceili(next.time-clock))
		_hud_words("下批   %s   %d 秒" % [kind,delay],Vector2(463,1250),21,Plate.RUST if delay <= 3 else Plate.PENCIL)
	else:
		_hud_words("场上剩余   %d" % foes.size(),Vector2(463,1250),21,Plate.PENCIL)


func _draw_deployment() -> void:
	var capacity := "在场 %d / %d"%[_deployed_count(),deploy_limit]
	var full := _deployed_count()>=deploy_limit
	if placing:
		Plate.wash(chrome,Rect2(0,1122,720,158),Plate.DEEP,Plate.DESK)
		Print.paint(chrome,"paper",Rect2(-22,1123,767,178))
		if inspect_team<0 and selected_reserve>=0 and selected_reserve<pending.size() and _needs_post(pending[selected_reserve]):
			if not _offer_team_buttons(pending[selected_reserve]):
				_hud_words(capacity,Vector2(28,1241),22,Plate.CLOTH)
			if post_pick>=0 and drag_id<0:
				var ready := post_aiming and drag_at.distance_to(drag_origin)>=PostSwipe
				var status := "松开部署" if ready else "滑动定向"
				if not _can_pay(pending[selected_reserve]): status = "费用不足"
				_hud_words(Highland.NAMES[Highland.DIRECTIONS.find(post_facing)],Vector2(340,1241),24,Plate.CLOTH)
				_hud_words(status,Vector2(558,1241),24,Plate.RUST)
		return
	Plate.wash(chrome,Rect2(DrawerX,110,720-DrawerX,1170),Plate.DESK,Plate.DEEP)
	Plate.wash(chrome,Rect2(0,1122,DrawerX,158),Plate.DEEP,Plate.DESK)
	Print.paint(chrome,"paper",Rect2(-18,1124,503,174))
	chrome.draw_set_transform(Vector2(736,63),PI*.5)
	Print.paint(chrome,"paper",Rect2(6,5,1264,268),Color("#24170ca8"))
	Print.paint(chrome,"paper",Rect2(0,0,1264,268),Color("#f7eddd"))
	chrome.draw_set_transform(Vector2.ZERO)
	_hud_words("费用 %d / %d" % [_budget(),int(MaxDP)],Vector2(496,152),22,Plate.CLOTH)
	_hud_meter(Vector2(497,161),Vector2(145,6),1. if dp>=MaxDP else dp-floorf(dp),Plate.CLOTH)
	_hud_words(capacity,Vector2(496,198),22,Plate.RUST if full else Plate.CLOTH)
	if withdrawing:
		_hud_words("撤回干员",Vector2(496,234),20,Plate.PENCIL)
		return
	var index := drag_id if drag_id >= 0 else selected_reserve
	if index >= 0 and index < pending.size():
		var op := pending[index]
		var role := _formation(_needs_post(op))
		var cost := _price(op)
		_hud_words(str(op.get("class",""))+" "+role,Vector2(494,232),20,Plate.CLOTH)
		var hint := "%d 费"%cost if cost<=_budget() else "差 %d 费"%(cost-_budget())
		_hud_words("已满" if full else hint,Vector2(618,232),20,Plate.PENCIL if not full and cost<=_budget() else Plate.RUST)
		_hud_fit(_brief(op),Vector2(24,1185),133 if _can_withdraw() else 176,29)
		if not _can_withdraw(): _hud_words(str(op.get("basic_label","")),Vector2(209,1184),23,Plate.PENCIL)
		var skill := str(op.get("skill",""))
		if not skill.is_empty():
			_hud_fit(skill.trim_suffix("·自动"),Vector2(24,1250),206,25,Plate.RUST)
			_hud_words("自动" if _auto_skill(op) else "手动",Vector2(237,1249),22,Plate.CLOTH)
		else:
			_hud_words("生命   %d / %d"%[ceili(op.hp),ceili(op.hp_max)],Vector2(24,1250),24,Plate.CLOTH)
	else:
		_hud_words(_kill_total(),Vector2(24,1184),24)
		_hud_words("漏过   %d" % spilled,Vector2(255,1250),23,Plate.RUST if spilled else Plate.PENCIL)
		_hud_words("场上剩余   %d" % foes.size(),Vector2(24,1250),22,Plate.CLOTH)
	var shown := mini(recovering.size(),5)
	var start := 1237-32*(shown-1)
	for i in shown:
		var wait: Dictionary = recovering[i]
		var message := "%s　%d 秒" % [_brief(wait.member),ceili(wait.ready_at-clock)]
		if i==shown-1 and recovering.size()>shown: message = "另 %d 人恢复中"%(recovering.size()-i)
		_hud_fit(message,Vector2(498,start+i*32),208,20,Plate.RUST)

func _draw_deploy_targets() -> void:
	if not drawer_open: return
	if withdrawing: return
	if not placing or inspect_team>=0:
		Highland.draw_occupied(self,_focus_post())
	if inspect_team>=0: return
	var index := drag_id if drag_id >= 0 else selected_reserve
	if index < 0 or index >= pending.size(): return
	if _needs_post(pending[index]):
		if _room_to_open(pending[index]): Highland.draw_target(self,pending[index],post_pick,post_facing)
		if post_pick>=0: return
	for team in teams:
		if _can_join(team,pending[index]) and team.recover <= 0:
			var diameter := Vector2.ONE * (125.0 + sin(clock*9.0)*6.0) / zoom
			draw_texture_rect(Hardware.Sprites.HALO,Rect2(team.at-diameter*.5,diameter),false,TeamColors[team.id])
	if not _needs_post(pending[index]) and _room_to_open(pending[index]):
		for rally: Vector2 in level.rallies:
			if not _rally_clear(rally): continue
			var extent := Vector2(49,49) / zoom
			Marks.paint(self,"rally",Rect2(rally-extent*0.5,extent))
	_draw_dragged(index)


func _draw_dragged(index: int) -> void:
	# Keep both the sprite and the destination visible above a fingertip.
	if drag_id>=0 and placing:
		var tex := _texture(pending[index].get("sprite",""))
		if tex:
			var p := drag_at + Vector2(0,72 if drag_at.y < 222 else -72)
			p = p.clamp(Vector2(35,149),Vector2(685,1086)).round()
			draw_set_transform(Vector2.ZERO)
			draw_texture_rect(tex,Rect2(p-Vector2(34,34),Vector2(68,68)),false)


func _draw_skill_wheel() -> void:
	var finger: Dictionary = swipe_fingers[swipe_owner]
	var chosen := _swipe_slot(finger.at - finger.origin)
	var anchor: Vector2 = finger.origin.clamp(Vector2(204,416),Vector2(516,991))
	Plate.wash(self,Rect2(0,112,720,1010),Color("#17110e89"),Color("#120e0bc0"))
	var members: Array = teams[selected_team].members
	for slot in members.size():
		var hero: Dictionary = members[slot]
		if hero.get("skill_kind","none") == "none": continue
		var ready: bool = ((hero.charge >= 1.0 or potential.loan_ready(hero)) and not _auto_skill(hero)) or program.closeable(hero)
		var active := slot == chosen and ready
		var middle := anchor + Vector2.from_angle(deg_to_rad(190+slot*80)) * (146 if active else 130)
		draw_set_transform(middle,deg_to_rad((slot-1)*10.0))
		Print.paint(self,"pass",Rect2(-51,-76,110,158),Color("#170d0ab4"))
		Print.paint(self,"pass",Rect2(-55,-81,110,158),Color.WHITE if ready else Color("#b9ae96"))
		var portrait := _texture(hero.get("face",hero.get("sprite","")))
		if portrait: draw_texture_rect(portrait,Rect2(-40,-52,80,80),false,Color.WHITE if ready else Color("#ad9e88"))
		var status := ("收技" if program.closeable(hero) else str(hero.get("short_name",hero.name))) if ready else ("自动" if _auto_skill(hero) else "%d%%"%floori(hero.charge*100))
		if active: Print.paint(self,"stamp",Rect2(-53,29,106,36))
		draw_string(Plate.display_face(),Vector2(-52,53),status,HORIZONTAL_ALIGNMENT_CENTER,104,20,Plate.INK if active else Plate.PEN)
		draw_set_transform(Vector2.ZERO)
		if active:
			Print.paint(self,"paper",Rect2(anchor-Vector2(139,296),Vector2(278,61)))
			draw_string(Plate.display_face(),anchor-Vector2(139,258),str(hero.get("skill","")),HORIZONTAL_ALIGNMENT_CENTER,278,25,Plate.RUST)
