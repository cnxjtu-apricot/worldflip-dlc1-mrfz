extends RefCounted
## Same saved bindings and 720 x 1280 control surface as the base game.
const REGIONS := ["upper", "lower_left", "lower_right"]
const ACTIONS := ["dash", "lpaddle", "rpaddle"]
const TITLES := {"upper":"上方区域", "lower_left":"下方左区", "lower_right":"下方右区"}
const GESTURES := ["左滑","上滑","右滑"]


static func mobile() -> bool:
	return OS.has_feature("android") or OS.get_cmdline_user_args().has("--touch-controls")


static func defaults() -> Dictionary:
	return {"mode":"original", "upper":"dash", "lower_left":"lpaddle", "lower_right":"rpaddle", "split":0.70}


static func normalize(raw: Variant) -> Dictionary:
	var result := defaults()
	if not raw is Dictionary: return result
	if raw.get("mode") in ["original","split"]: result.mode = raw.mode
	var split: Variant = raw.get("split")
	if (split is float or split is int) and is_finite(float(split)):
		result.split = clampf(split,0.50,0.82)
	var actions := []
	for region in REGIONS:
		var action: Variant = raw.get(region)
		if action not in ACTIONS or action in actions: return result
		actions.append(action)
	for region in REGIONS: result[region] = raw[region]
	return result


static func swap(value: Dictionary, region: String, action: String) -> Dictionary:
	var result := normalize(value)
	if region not in REGIONS or action not in ACTIONS: return result
	for other in REGIONS:
		if result[other]==action:
			result[other] = result[region]
			break
	result[region] = action
	return result


static func region_at(at: Vector2, extent: Vector2, value: Dictionary) -> String:
	if at.y < extent.y*value.split: return "upper"
	return "lower_left" if at.x < extent.x*.5 else "lower_right"
