extends CanvasLayer
## A private practice save, sharing the live counter, voucher, stage and input
## handlers. No synthetic taps advance a lesson. Only observed actions do.
const Plate := preload("res://ui/ship_plate.gd")
const Print := preload("res://ui/desk_print.gd")
const Store := preload("res://store.gd")
const Desktop := preload("res://ui/desktop_controls.gd")
const TouchMap := preload("res://battle/touch_map.gd")
const GUEST := "char_102_texas"
const ARCHER := "char_124_kroos"
const FIELD := Rect2(0,112,720,1010)
var app
var board
var kept := {}
var step := ""
var note: Control
var heading: Label
var prompt: Label
var leave: Button
var target := ""
var focus := Rect2()
var pointers := {}
var ended := false
var cost := 0
var before_cast := 0
var cast_key := KEY_W
var impact_time := 0.
var advance: Button
var pointer: TextureRect

func start(host) -> void:
	app = host
	layer = 12
	kept = {"profile":host.profile,"run":host.run,"order":host.departure_order,"supply":host.landing_supply,
		"leader":host.initial_leader,"slot":host.opening_slot,"origin":host.region_origin}
	host.profile = Store.empty()
	for key in ["keyboard","base_volume","battle_volume","music_volume","sfx_volume"]:
		if kept.profile.has(key): host.profile[key]=kept.profile[key]
	host.profile.touch = TouchMap.normalize(kept.profile.get("touch"))
	host.profile.merge({"gacha_seed":52,"muted":kept.profile.get("muted",false),"briefing_read":true})
	host.profile.gacha_credits = 100
	host.run = host.profile.run
	host.departure_order = host.DEPARTURE_ORDER.duplicate()
	host.opening_slot = 0
	host.landing_supply = false
	host.open_gacha(finish,"退出演习")
	pointer = TextureRect.new()
	pointer.texture = preload("res://ui/interface_marks.gd").art("resume")
	pointer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pointer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pointer.size = Vector2(33,37)
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pointer)
	pointer.hide()
	note = Control.new()
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(note)
	note.size = Vector2(668,184)
	Print.place(note,"paper",Rect2(2,5,668,184),Color("#190e07a1"))
	Print.place(note,"paper",Rect2(0,0,668,184))
	heading = app.caption("",Rect2(39,19,432,44),29,Plate.CLOTH,false,note)
	prompt = app.wrapped("",Rect2(40,61,591,94),23,Plate.PEN,note)
	leave = app.action("退出演习",Rect2(486,13,148,57),finish,Plate.RUST,true,note)
	leave.name = "LeaveDrill"
	advance = app.action("结束演习",Rect2(175,218,318,86),finish,Plate.GOLD,true,note)
	advance.name = "FinishDrill"
	advance.hide()
	_prompt("counter","01　信标寻访","用演习的 100 星导石点「单次寻访」。\n本关不消耗你的星导石，也不改变存档。","PullOne",785)

func finish() -> void:
	if ended: return
	ended = true
	set_process_input(false)
	set_process(false)
	app.lesson = null
	app.profile = kept.profile
	app.run = kept.run
	app.departure_order = kept.order
	app.initial_leader = kept.leader
	app.opening_slot = kept.slot
	app.landing_supply = kept.supply
	app.region_origin = kept.origin
	app.region()
	queue_free()

func _prompt(key: String, title: String, text: String, button := "", y := 826, area := Rect2()) -> void:
	step = key
	heading.text = title
	prompt.text = text
	target = button
	focus = area
	note.position = Vector2(26,y)

func _button(id: String) -> Control:
	var root: Node = board.overlay if app.page=="battle" and is_instance_valid(board) and is_instance_valid(board.overlay) else app.screen
	return root.find_child(id,true,false) as Control

func _accepts(p: Vector2) -> bool:
	if step=="skill" and app.mobile and FIELD.has_point(p):
		return not note.get_rect().has_point(p) and not board.deploy_btn.get_rect().has_point(p)
	if step in ["posting","facing","income"] and FIELD.has_point(p):
		return not board.deploy_btn.visible or not board.deploy_btn.get_rect().has_point(p)
	if focus.has_area() and focus.has_point(p): return true
	if not target.is_empty():
		var key := _button(target)
		return is_instance_valid(key) and key.is_visible_in_tree() and key.get_global_rect().has_point(p)
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var action := Desktop.translate(event.keycode)
		if action==KEY_ESCAPE and event.pressed:
			finish.call_deferred()
		elif step=="skill" and action==cast_key: return
		get_viewport().set_input_as_handled()
		return
	var touch := event is InputEventScreenTouch
	if not touch and not event is InputEventMouseButton: return
	var id: int = event.index if touch else -1
	if event.pressed:
		var p: Vector2 = app.get_global_transform_with_canvas().affine_inverse()*event.position
		var quit_hit := (leave.visible and leave.get_global_rect().has_point(p)) or (advance.visible and advance.get_global_rect().has_point(p))
		if quit_hit:
			get_viewport().set_input_as_handled()
			finish.call_deferred()
			return
		pointers[id] = _accepts(p)
		if not pointers[id]: get_viewport().set_input_as_handled()
	else:
		if not pointers.get(id,true): get_viewport().set_input_as_handled()
		pointers.erase(id)

func offer_voucher() -> void:
	# Fixed rehearsal roll gives the same ground vanguard every time. The
	# actual roster/hope predicates still decide whether she may enlist.
	app.run.phase = "voucher"
	app.run.return_phase = "map"
	app.run.voucher_role = "先锋"
	app.run.seed = 7319
	_prompt("voucher","03　局内招募","战后招募券能把已持有的干员招进本次调查。\n点德克萨斯的「招募」，花费 3 希望。","Recruit_"+GUEST,837)

func _begin_field() -> void:
	board = app.stage
	board.set_process(false)
	board.encounter.drill = true
	board.queue_redraw()
	cost = int(app.operator(GUEST).cost)
	_prompt("open","04　战场费用","芬免费首发，占 1 个部署名额。现在有 10 费。\n点右侧箭头打开部署区，准备部署克洛丝。","OpenReserve",824)

func _ground() -> Dictionary:
	for team in board.teams:
		for op in team.members:
			if op.id==GUEST: return op
	return {}

func _prepare_skill() -> void:
	for team in board.teams:
		for i in team.members.size():
			var op: Dictionary = team.members[i]
			if op.id!=GUEST: continue
			board._select_team(team.id)
			board.Operators.gain(op,op.sp_cost,board.clock)
			# Put the real light enemies in sword-rain reach, even after a
			# player chose a separate rally instead of joining the leader.
			var at: Vector2 = board._body(team,i)
			for side in [-1,1]:
				var entry: Dictionary = board.waves[board.queue_cursor].duplicate()
				entry.pack = true
				board._spawn_enemy(entry)
				board.queue_cursor += 1
				board.foes.back().at = at+Vector2(side*30,-25)/board.zoom
			board._update_labels()
			board.queue_redraw()
			before_cast = board._budget()
			cast_key = [KEY_Q,KEY_W,KEY_E][i]
			var text := "队内技能键依次是 %s、%s、%s。\n技力已满，点顶部第%s个头像或按 %s 放剑雨。"%[Desktop.keycap(KEY_Q),Desktop.keycap(KEY_W),Desktop.keycap(KEY_E),["一","二","三"][i],Desktop.keycap(cast_key)]
			if app.mobile:
				text = "长按战场预览，左滑、上滑、右滑对应队内三人。\n%s松手放剑雨，也可点顶部第%s个头像。" % [TouchMap.GESTURES[i],["一","二","三"][i]]
			_prompt("skill","06　主动技能",text,"",145,Rect2(84+153*i,5,139,56))
			return

func _indicate() -> void:
	pointer.hide()
	if step=="done" or (is_instance_valid(board) and (board.placing or board.drag_id>=0)): return
	var bounds := focus
	if not target.is_empty():
		var key := _button(target)
		if not is_instance_valid(key) or not key.is_visible_in_tree(): return
		bounds = key.get_global_rect()
	if not bounds.has_area(): return
	pointer.flip_h = bounds.position.x<46
	var dx := 4.+4.*sin(Time.get_ticks_msec()*.008)
	var x := bounds.end.x+dx if pointer.flip_h else bounds.position.x-33.-dx
	if step=="voucher": x+=38.
	pointer.position = Vector2(x,bounds.get_center().y-18.)
	pointer.modulate = Plate.GOLD if app.page in ["gacha","battle"] and step!="receipt" else Plate.RUST
	pointer.show()

func _process(delta: float) -> void:
	if ended: return
	_indicate()
	if step in ["counter","receipt","starter","voucher","route"]:
		match step:
			"counter":
				if app.profile.gacha_serial==1:
					app.gacha._show_dossier()
					_prompt("receipt","01　局外持有","收下德克萨斯的履历。正式寻访获得的干员\n会留在名录里。每次出发还要单独招募。","Collect",568)
			"receipt":
				if app.gacha._mode=="counter":
					app.starter_page()
					_prompt("starter","02　三人出发","首发队长免费上场，另外两人消耗费用部署。\n保留芬、克洛丝和梓兰，点「三人出发」。","StartInvestigation",810)
			"voucher":
				if app.page=="map" and GUEST in app.run.team:
					_prompt("route","03　随队名单","现在有 4 人随队。初始最多携带 6 人，超出后\n可在「编队」换人。点「进入作战」。","EnterNode",492)
			"route":
				if app.page=="battle": _begin_field()
		return
	if not is_instance_valid(board): return
	if board.paused and DisplayServer.get_name()!="headless" and not get_window().has_focus(): return
	if board.paused:
		board._pause()
		# Focus loss cancels a drag and closes the drawer in combat. Return
		# to the last valid step without repeating any purchase or payment.
		if step in ["posting","facing","choose_ground","join","withdraw","pick","confirm"] and not board.drawer_open:
			board._toggle_drawer()
			if step in ["posting","facing"]: step = "open"
			elif step in ["choose_ground","join"]: step = "open_ground"
			else: step = "open_withdraw"
	if step in ["income","casting"]:
		board._process(delta)
	elif step=="skill" and app.mobile:
		# Keep combat frozen while showing the live directional selector.
		board._check_skill_hold()
		board.queue_redraw()
	match step:
		"open":
			if board.drawer_open:
				_prompt("posting","04　高台落位","把克洛丝拖到任意亮起的高台，松开锁定位置。\n如果松在空地上，可以重新拖动。","Reserve_"+ARCHER,864)
		"posting":
			if board.placing and board.post_pick>=0 and board.drag_id<0:
				_prompt("facing","04　朝向与射程","再按下战场，向敌人入口滑动。看准射程后松开，\n花 9 费部署。短滑不扣费，可以重新定向。","",859)
		"facing":
			if not board.drawer_open and board._deployed_count()==2:
				var hint := "按住战场挥板，空中轻点冲刺。"
				if app.mobile and board.touch_mapping.mode=="split":
					var zones: Dictionary = board.touch_mapping
					hint = "左板在%s，右板在%s。" % [TouchMap.TITLES[zones.find_key("lpaddle")],TouchMap.TITLES[zones.find_key("rpaddle")]]
				_prompt("income","05　等待费用","克洛丝会自动射击。每秒恢复 1.5 费，等到 11 费。\n"+hint,"",146)
		"income":
			if board._budget()>=cost and not board.teams[0].recover>0.:
				board._release_flippers()
				_prompt("open_ground","05　地面编队","费用够了。点右侧箭头打开部署区。\n每名队员单独计入部署人数，初始上限 4 人。","OpenReserve",803)
		"open_ground":
			if board.drawer_open:
				_prompt("choose_ground","05　地面编队","点德克萨斯的头像。地面干员可以加入一支\n地面队，也可以单独出发。","Reserve_"+GUEST,847)
		"choose_ground":
			if not _ground().is_empty():
				_prepare_skill()
			elif board.selected_reserve>=0 and board.pending[board.selected_reserve].id==GUEST and board.drag_id<0 and not board.placing:
				_prompt("join","05　地面编队","点右侧「加入 1 队」，让她跟随芬。\n即使加入已有小队，也要支付 11 费。","JoinSquad1",854)
		"join":
			if not _ground().is_empty(): _prepare_skill()
		"skill":
			if _ground().charge<1.:
				impact_time = board.clock+.56
				_prompt("casting","06　剑雨","剑雨能眩晕附近敌人，并为队伍回复 6 费。\n自动技能不用点，开启托管也会代放手动技能。","",145)
		"casting":
			if board.clock>=impact_time and not board.skill_show.busy() and board.skill_show.hold_left<=0. and board._budget()>=before_cast+6:
				_prompt("open_withdraw","07　干员撤退","再次点右侧箭头。撤回一名干员可以腾出名额，\n并返还实际部署费用的一半，向下取整。","OpenReserve",803)
		"open_withdraw":
			if board.drawer_open:
				_prompt("withdraw","07　干员撤退","点底部的「撤回干员」。每支队伍可以单独撤员，\n场上至少留一名地面干员。","WithdrawMenu",856)
		"withdraw":
			if board.withdrawing:
				_prompt("pick","07　干员撤退","点右侧的克洛丝，查看返还费用和再部署时间。","Withdraw_"+ARCHER,642)
		"pick":
			if board.withdraw_serial>=0:
				_prompt("confirm","07　干员撤退","克洛丝部署花费 9 费，撤回返还 4 费。\n点「确认撤回」，冷却后她可以再次上场。","ConfirmWithdraw",632)
		"confirm":
			if not board.recovering.is_empty():
				board._close_drawer()
				_prompt("done","演习完成","已返还 4 费，当前在场 2 人。正式调查时，\n从工作台寻访、从地图出发，战后用券扩队。","FinishDrill",771)
				leave.hide()
				advance.show()
