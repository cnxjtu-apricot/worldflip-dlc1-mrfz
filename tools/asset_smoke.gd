extends SceneTree
## Exercises the copied WF effect graph and roster data without needing a render surface.

const NativeEffectClip = preload("res://assets/promotion/native_effect_clip.gd")
const FieldEffects = preload("res://battle/host_field_effects.gd")
const Sprites := preload("res://battle/field_sprites.gd")
const Maps := preload("res://battle/maps.gd")
const Relief := preload("res://battle/field_relief.gd")
const Surface := preload("res://battle/field_surface.gd")
const NATIVE_DIR := "res://assets/promotion/native/"
const FOUNDER_IDS := [
	"char_172_svrash", "char_107_liskam", "char_123_fang", "char_124_kroos",
	"char_278_orchid", "char_277_sqrrel", "char_501_durin", "char_285_medic2",
]


func _initialize() -> void:
	if preload("res://ui/star_stone.gd").ART.get_size()!=Vector2(35,35):
		push_error("Expected native wallet stone")
		quit(1)
		return
	var roster: Array = read_json("res://assets/roster.json")
	if not check_audio() or not check_folio() or not check_roster(roster) or not check_reveal() or not check_power_flip() or not check_field_art() or not check_skill_art(roster):
		quit(1)
		return
	print("Verified %d operators, their roster textures, native reveals and PF impact." % roster.size())
	quit()


func check_audio() -> bool:
	const Sound := preload("res://audio/soundscape.gd")
	for bus in [&"Music", &"Effects"]:
		if AudioServer.get_bus_index(bus) <= 0:
			push_error("Missing audio bus " + str(bus))
			return false
	var tracks: Array = Sound.AMBIENT + Sound.Biome.NAMES
	for track in tracks:
		var music := load("res://audio/music/%s.ogg" % track) as AudioStreamOggVorbis
		if not music or music.get_length() < 60. or not music.loop or music.loop_offset != 0.:
			push_error("Missing or non-looping music " + track)
			return false
	for id in Sound.Effects.CUES:
		var sample := load("res://audio/sfx/%s.wav" % id) as AudioStreamWAV
		if not sample or sample.get_length() < .04 or sample.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			push_error("Invalid sound effect " + id)
			return false
	print("Verified %d music loops and %d one-shots." % [tracks.size(), Sound.Effects.CUES.size()])
	return true


func check_folio() -> bool:
	const Art := preload("res://ui/folio_art.gd")
	var sheets := {
		"patrol":["green","amber","frost"],
		"interface":["folio","stall"],
		"interface/edition":["stamps","fieldscenes","panorama","book","event","journal","keyboard","investigation","orders"],
		"interface/journey_second":["arrows","dossier","mission","professions","range","region","team","tickets","waypoints"],
		"interface/cabin_review":["chevron","dispatch","relay_base"],
		"interface/directory":["impressions","delivery","passes","tabs","register","dossier","stage","mode_stamps","training_sheet","patrol_ink","combat_record","favorite_on","favorite_off"],
		"interface/journey_review":["candidate","envelope","nodes","region","route","team"],
		"story":["camp","gate","bridge","relay","both","chef","orbsignal","smirk","askride_yes"]
	}
	var count := 0
	for folder in sheets:
		for name_ in sheets[folder]:
			var path := "res://assets/%s/%s.png"%[folder,name_]
			var art := load(path) as Texture2D
			if not art or art.get_width()<1 or art.get_height()<1:
				push_error("Missing UI texture "+path)
				return false
			if name_ in ["combat_record","favorite_on","favorite_off"]:
				var cutout := art.get_image()
				if not cutout or not cutout.has_mipmaps() or cutout.get_used_rect().has_area()==false or cutout.get_pixel(0,0).a>.01:
					push_error("Invalid cutout or missing mipmaps "+path)
					return false
			count+=1
	for entry in Art.PRINTS:
		var part := Art.icon(entry) as AtlasTexture
		if not part or not Rect2(Vector2.ZERO,part.atlas.get_size()).encloses(part.region):
			push_error("UI crop outside atlas "+str(entry))
			return false
	const Run := preload("res://route.gd")
	for entry in Run.RELICS:
		var icon:=Run.relic_texture(entry.icon)
		if not icon or icon.resource_path!="res://assets/prts/%s.png"%entry.source_id:
			push_error("Wrong relic art "+entry.name)
			return false
	print("Verified %d UI textures, %d symbols and %d PRTS reference images."%[count,Art.PRINTS.size(),Run.RELICS.size()])
	return true


func check_idle(id: String, clip: Dictionary, sheet: Image) -> bool:
	const Portrait := preload("res://roster/idle_portrait.gd")
	const Pose := preload("res://battle/skill_pose.gd")
	var fine := read_png(Portrait.SHEET%id)
	if not fine or fine.get_width()!=504 or clip.ms.size()!=6: return false
	var faces := {}
	var bodies := {}
	var board := {"clock":0., "drawer_open":false}
	var ground := {"id":id}
	var post := {"id":id, "post_id":0}
	var elapsed := 0
	for i in clip.ms.size():
		board.clock = float(elapsed)/1000.
		for back in [true,false]:
			var frame := Pose.idle_index(clip,board.clock,back)
			if frame!=int(clip.back if back else clip.front)+i: return false
			post.facing = Vector2.UP if back else Vector2.LEFT
			var moving := Pose.idle(board,ground,Vector2.ZERO,60.,post.facing*500.)
			var standing := Pose.idle(board,post,Vector2.ZERO,60.,Vector2.ZERO)
			if moving.source!=Pose._region(frame) or standing.source!=moving.source: return false
			if moving.rect!=standing.rect or (standing.rect.size.x<0.)!=(post.facing.x<0.): return false
			var body := sheet.get_region(Rect2i(Pose._region(frame)))
			if not body.get_used_rect().has_area(): return false
			if not back: bodies[hash(body.get_data())] = true
		var face := fine.get_region(Rect2i(63*i,0,63,64))
		if not face.get_used_rect().has_area() or not Rect2i(Portrait.VIEW).encloses(face.get_used_rect()): return false
		faces[hash(face.get_data())] = true
		elapsed += int(clip.ms[i])
	return faces.size()>=3 and bodies.size()>=3 and Pose.idle_index(clip,float(elapsed)/1000.)==0


func check_skill_art(roster: Array) -> bool:
	const SkillBanner := preload("res://battle/skill_banner.gd")
	const SkillDirector := preload("res://battle/skill_director.gd")
	const Poses := preload("res://battle/skill_pose.gd")
	var pose_data: Dictionary = read_json(Poses.ROOT+"clips.json")
	var checked := 0
	if pose_data.size()!=roster.size(): return false
	for actor: Dictionary in roster:
		var id: String = actor.id
		var sheet := read_png(Poses.ROOT+id+".png")
		if not pose_data.has(id) or sheet == null or sheet.is_empty(): return false
		var effects := read_png(Poses.ROOT+id+"_fx.png")
		if effects==null or not effects.get_used_rect().has_area(): return false
		if effects.get_size()!=Vector2i(896,sheet.get_height()*3): return false
		var data: Dictionary = pose_data[id]
		if not check_idle(id,data.idle,sheet):
			push_error("Missing or cropped idle poses: "+id)
			return false
		if data.height <= 0 or data.release >= data.skill.length: return false
		for action in ["attack","skill","hold","tired"]:
			if not data.has(action): continue
			var clip: Dictionary = data[action]
			for back in [false,true]:
				var ms := 0
				for duration in clip.ms:
					var rect := Rect2i(Poses._cell(clip,ms,back))
					if not Rect2i(Vector2i.ZERO,sheet.get_size()).encloses(rect) or not sheet.get_region(rect).get_used_rect().has_area():
						push_error("Empty skill pose %s %s at %d" % [id,action,ms])
						return false
					ms += int(duration)
					checked += 1
				if ms != int(clip.length): return false
		var key := SkillBanner.cutin(id)
		var dimensions := Vector2(768,512) if actor.has("kit") else Vector2(1536,1024)
		if not key or key.get_size()!=dimensions or key.resource_path!=actor.cutin:
			push_error("Wrong cut-in or dimensions for "+actor.name)
			return false
		if not key.get_image().get_used_rect().has_area(): return false
	if SkillDirector.INTRO.get_length()<=0: return false
	for sound: AudioStream in SkillDirector.CUES.values():
		if not sound or sound.get_length() <= 0.0: return false
	for branch in ["charge_yellow","strengthen_yellow","enhancing_regeneration","heal"]:
		var clip := NativeEffectClip.load_clip("skill_support",branch,"res://battle/native")
		var visible := false
		for frame in 96:
			for pose in clip.render_poses(frame):
				if pose.texture == null: return false
				if pose.alpha > 0.0: visible = true
		if not visible:
			push_error("No visible effect for "+branch)
			return false
	print("Verified %d attack/skill frames, %d idle frames, %d cut-ins and cast audio." % [checked,roster.size()*18,roster.size()])
	return true


func check_field_art() -> bool:
	for pair in [[Sprites.HITS,Sprites.CELLS],[Sprites.SURGES,Sprites.SHOTS],[Maps.Links.ATLAS,Maps.Links.CUTS]]:
		var pixels: Image = pair[0].get_image()
		if pixels==null: return false
		for region: Rect2 in pair[1]:
			if not Rect2i(Vector2i.ZERO,pixels.get_size()).encloses(Rect2i(region)): return false
			if not pixels.get_region(Rect2i(region)).get_used_rect().has_area(): return false
	const Biome := Maps.Biome
	var sheets := [Maps.Contour.BANKS,Maps.Spur.SPURS,Relief.COVER,Sprites.HITS,Sprites.SURGES,Maps.Links.ATLAS,
		Biome.RAILS,Biome.DECKS,Biome.HAZARDS,preload("res://battle/table_meter.gd").CURRENT]
	for kit in ["panels_a","panels_b","stations","blocks_a","blocks_b"]:
		sheets.append(load(Biome.COURTS+kit+".png"))
	for site in Maps.WORLDS.size():
		sheets.append(Biome.fixture(Maps.WORLDS[site],0).atlas)
		for edition in Maps.DEPTHS:
			var level:=Maps.layout(site,edition)
			var land:Texture2D=Biome.ground(level)
			var expected:=Vector2(1448,1086) if edition<2 else Vector2(1774,887)
			if not land or land.resource_path!=Biome.land_path(level.site,edition) or land.get_size()!=expected or not land.get_image().has_mipmaps():
				push_error("Missing survey or mip levels on "+level.backdrop)
				return false
		for objective in [true,false]:
			var unit:=Biome.landmark(site,objective)
			var atlas:Image=unit.atlas.get_image()
			if not Rect2i(Vector2i.ZERO,atlas.get_size()).encloses(Rect2i(unit.region)) or not atlas.get_region(Rect2i(unit.region)).get_used_rect().has_area():
				push_error("Missing scenery in "+unit.atlas.resource_path)
				return false
			if not sheets.has(unit.atlas): sheets.append(unit.atlas)
	for sheet: Texture2D in sheets:
		var art := sheet.get_image()
		if not art or art.detect_alpha()==Image.ALPHA_NONE or not art.has_mipmaps():
			push_error("Missing transparency or mip levels on "+sheet.resource_path)
			return false
	print("Verified %d transparent atlases and 33 effect and switch regions." % sheets.size())
	return true


func check_roster(roster: Array) -> bool:
	if roster.size()!=473 or roster.filter(func(actor): return actor.founder).size()!=FOUNDER_IDS.size():
		push_error("Expected 473 dossiers including eight founders")
		return false
	var seen := {}
	for actor: Dictionary in roster:
		var id := str(actor.get("id", ""))
		if seen.has(id):
			push_error("Duplicate actor ID: " + id)
			return false
		seen[id] = true
		if actor.founder!=(id in FOUNDER_IDS) or not actor.get("trial_operator",false) or actor.has("test_actor"):
			push_error("Unexpected trial operator: " + id)
			return false
		if actor.has("kit") and (actor.move.is_empty() or actor.natural_interval<=0. or actor.recovery not in ["自回","攻回","受击","部署"] or not ResourceLoader.exists(actor.cutin)):
			push_error("Invalid ability or missing cut-in "+id)
			return false
		if actor.cost<=0 or actor.range_mask.is_empty() or actor.ownership_id.is_empty() or actor.duplicates.size()!=3:
			push_error("Missing deployment or ownership data: "+id)
			return false
		if actor.get("skill_kind", "none") == "none" or str(actor.get("skill", "")).is_empty():
			push_error("Missing operator skill: " + id)
			return false
		var textures: Array = [actor.get("full_art", ""), actor.get("face", ""), actor.get("sprite", ""), actor.get("portrait", "")]
		for path: String in textures:
			if not path.begins_with("res://assets/actors/%s/" % id) or not ResourceLoader.exists(path, "Texture2D"):
				push_error("Missing imported roster texture for %s: %s" % [id, path])
				return false
			var image := read_png(path)
			var expected := Vector2i(15,16) if path == actor.sprite else Vector2i(31,32)
			if image == null or image.is_empty() or image.get_size() != expected or not image.get_used_rect().has_area():
				push_error("Invalid roster texture for %s: %s" % [id, path])
				return false
	return true


func check_reveal() -> bool:
	var clip_graph: Dictionary = read_json(NATIVE_DIR + "amulet_get.parts.json")
	var timeline: Dictionary = read_json(NATIVE_DIR + "amulet_get.timeline.json")
	var atlas: Array = read_json(NATIVE_DIR + "native_atlas.json")
	var slices: Array = read_json(NATIVE_DIR + "parts.json")
	var entries := {}
	for slice in slices:
		var index := atlas.find_custom(func(row): return row.n == slice.name)
		var image := read_png(NATIVE_DIR + slice.file)
		if index < 0 or image.is_empty():
			push_error("Could not decode native reveal part " + slice.name)
			return false
		var trim: Dictionary = atlas[index]
		entries[slice.name] = {
			"texture": ImageTexture.create_from_image(image),
			"fx": trim.get("fx", 0.0),
			"fy": trim.get("fy", 0.0),
			"drawable": slice.get("drawable", true),
		}
	var sampler = NativeEffectClip.from_data(clip_graph, entries, timeline)
	if not sampler.valid or sampler.render_poses(8.0).is_empty() or sampler.render_poses(35.0).is_empty():
		push_error("Native reveal graph failed validation: " + str(sampler.errors))
		return false
	if ResourceLoader.exists(NATIVE_DIR + "amulet_get_a.png"):
		var runtime_sampler = NativeEffectClip.load_clip("native", "amulet_get", "res://assets/promotion")
		if not runtime_sampler.valid or runtime_sampler.render_poses(35.0).is_empty():
			push_error("Imported native reveal failed: " + str(runtime_sampler.errors))
			return false
	return true


func check_power_flip() -> bool:
	var effects := FieldEffects.new()
	# Inclusive one-based boundaries in the three original spin timelines.
	var expected := [[14,28,0],[41,82,108],[41,82,104]]
	for rank in range(1,4):
		var clip := effects.sword_clip(rank)
		var boundaries: Array = expected[rank-1]
		var start: Dictionary = clip.sequence("start")
		var loop: Dictionary = clip.sequence("loop")
		var ending: Dictionary = clip.sequence("end")
		if not clip.valid or start.get("begin",0)!=1 or start.get("end",0)!=boundaries[0] or loop.get("begin",0)!=boundaries[0]+1 or loop.get("end",0)!=boundaries[1]:
			push_error("Wrong sword PF start/loop markers at rank "+str(rank))
			return false
		var final_frame: int = boundaries[1]-1
		if rank == 1:
			if not ending.is_empty() or not is_equal_approx(effects.sword_life(1),70.0/60.0+0.12):
				push_error("PF1 must use the native fade fallback")
				return false
		else:
			if ending.get("begin",0)!=boundaries[1]+1 or ending.get("end",0)!=boundaries[2]:
				push_error("Wrong sword PF end markers at rank "+str(rank))
				return false
			final_frame = int(ending.begin)+3
		if clip.render_poses(8).is_empty() or clip.render_poses(int(loop.begin)+3).is_empty() or clip.render_poses(final_frame).is_empty():
			push_error("Missing rendered sword PF layer at rank "+str(rank))
			return false
	return true


func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func read_png(path: String) -> Image:
	var texture := load(path) as Texture2D
	if texture != null:
		return texture.get_image()
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	return image
