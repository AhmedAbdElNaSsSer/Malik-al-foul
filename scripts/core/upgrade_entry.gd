extends RefCounted

## Shared static helper for upgrade_pads catalog entries.
## Used by both ground UpgradePads (unlock_pad.gd) and the Upgrades drawer (upgrades_drawer.gd).

const BigNumberScript := preload("res://scripts/core/big_number.gd")

const AXIS_LABELS_AR := {
	"speed": "سرعة",
	"capacity": "سعة",
	"quality": "جودة",
}


static func is_maxed(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	match tt:
		"upgrade":
			return Game.is_upgrade_maxed(tid)
		"sub_upgrade":
			return Game.is_sub_upgrade_completed(tid)
		"station":
			return Game.is_station_upgrade_maxed(tid, axis)
		"conveyor":
			return Game.is_conveyor_unlocked(tid)
		"helper":
			return Game.is_helper_maxed(tid)
		"decor":
			return Game.is_decor_unlocked(Game.current_stage, tid)
	return true


static func get_unlock_level(e: Dictionary) -> int:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.get_upgrade_unlock_level(tid)
		"sub_upgrade":
			var scfg: Dictionary = Game._sub_upgrades_cfg.get(tid, {})
			return maxi(1, int(scfg.get("unlock_level", e.get("unlock_level", 1))))
		"station":
			return Game.get_station_unlock_level(tid)
		"conveyor":
			return Game.get_conveyor_unlock_level(tid)
		"helper":
			return Game.get_helper_unlock_level(tid)
		"decor":
			return Game.get_decor_unlock_level(tid)
	return maxi(1, int(e.get("unlock_level", 1)))


static func is_level_ok(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.is_upgrade_unlocked_for_level(tid)
		"sub_upgrade":
			return Game.get_player_level() >= get_unlock_level(e)
		"station":
			return Game.is_station_unlocked_for_level(tid)
		"conveyor":
			return Game.is_conveyor_unlocked_for_level(tid)
		"helper":
			return Game.is_helper_unlocked_for_level(tid)
		"decor":
			return Game.is_decor_unlocked_for_level(tid)
	return true


static func is_reqs_ok(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.is_upgrade_requirements_met(tid)
		"sub_upgrade":
			return Game.is_sub_upgrade_unlocked(tid)
		"station":
			return Game.is_station_unlocked(tid)
		"conveyor":
			return Game.is_conveyor_requirements_met(tid)
		"helper":
			return true
		"decor":
			return true
	return true


static func get_missing_reqs_text(e: Dictionary) -> String:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.get_upgrade_missing_text(tid)
		"sub_upgrade":
			var scfg: Dictionary = Game._sub_upgrades_cfg.get(tid, {})
			var reqs: Variant = scfg.get("requires", [])
			if reqs is Array:
				return Game.get_missing_requirements_text(reqs as Array)
			return ""
		"station":
			if not Game.is_station_unlocked(tid):
				var st_lbl: String = str(Game._stations_cfg.get(tid, {}).get("label", tid))
				return "يتطلب: فتح %s" % st_lbl
			return ""
		"conveyor":
			return Game.get_conveyor_missing_text(tid)
	return ""


static func get_cost_bn(e: Dictionary) -> BigNumberScript:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	match tt:
		"upgrade":
			return Game.upgrade_cost_bn(tid)
		"sub_upgrade":
			return Game.sub_upgrade_cost_bn(tid)
		"station":
			return Game.station_upgrade_cost_bn(tid, axis)
		"conveyor":
			return Game.conveyor_upgrade_cost_bn(tid)
		"helper":
			return Game.helper_upgrade_cost_bn(tid)
		"decor":
			return Game.decor_cash_cost_bn(Game.current_stage, tid)
	return BigNumberScript.zero()


static func is_affordable(e: Dictionary) -> bool:
	var cost_bn := get_cost_bn(e)
	if not Game.cash_bn.gte(cost_bn):
		return false
	if str(e.get("target_type", "")) == "decor":
		var tid: String = str(e.get("target_id", ""))
		var tok_cost: int = int(Game._decor_cfg.get(tid, {}).get("token_cost", 1))
		if Game.decor_tokens < tok_cost:
			return false
	return true


static func execute_purchase(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	match tt:
		"upgrade":
			return Game.buy_upgrade(tid)
		"sub_upgrade":
			return Game.buy_sub_upgrade(tid)
		"station":
			return Game.buy_station_upgrade(tid, axis)
		"conveyor":
			return Game.buy_conveyor_upgrade(tid)
		"helper":
			return Game.buy_helper_upgrade(tid)
		"decor":
			return Game.buy_decor(Game.current_stage, tid)
	return false


static func get_display_info(e: Dictionary) -> Dictionary:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	var title_ar: String = tid
	var lv_line: String = ""
	var cur_lvl: int = 0
	var max_lvl: int = 1
	match tt:
		"upgrade":
			var ucfg: Dictionary = Game._upgrades_cfg.get(tid, {})
			title_ar = str(ucfg.get("label", tid))
			cur_lvl = Game.upgrade_level(tid)
			max_lvl = int(ucfg.get("max_level", 20))
			lv_line = "Lv %s -> %s" % [Game.format_number(cur_lvl), Game.format_number(cur_lvl + 1)]
		"sub_upgrade":
			title_ar = str(Game._sub_upgrades_cfg.get(tid, {}).get("label", tid))
			cur_lvl = 1 if Game.is_sub_upgrade_completed(tid) else 0
			max_lvl = 1
			lv_line = "0 -> 1"
		"station":
			var st_cfg: Dictionary = Game._stations_cfg.get(tid, {})
			var st_lbl: String = str(st_cfg.get("label", tid))
			var ax_lbl: String = str(AXIS_LABELS_AR.get(axis, axis))
			title_ar = "%s (%s)" % [st_lbl, ax_lbl]
			cur_lvl = Game.station_level(tid, axis)
			var stage_cap: int = int(Game.get_stage_config(Game.max_stage_unlocked).get("station_levels", 13))
			max_lvl = mini(int(st_cfg.get("max_level", 13)), stage_cap)
			lv_line = "Lv %s -> %s" % [Game.format_number(cur_lvl), Game.format_number(cur_lvl + 1)]
		"conveyor":
			title_ar = str(Game._conveyor_upgrades_cfg.get(tid, {}).get("label", tid))
			cur_lvl = 1 if Game.is_conveyor_unlocked(tid) else 0
			max_lvl = 1
			lv_line = "0 -> 1"
		"helper":
			var hcfg: Dictionary = Game._helpers_cfg.get(tid, {})
			title_ar = str(hcfg.get("label", tid))
			cur_lvl = Game.helper_level(tid)
			max_lvl = int(hcfg.get("max_level", 5))
			lv_line = "Lv %s -> %s" % [Game.format_number(cur_lvl), Game.format_number(cur_lvl + 1)]
		"decor":
			title_ar = str(Game._decor_cfg.get(tid, {}).get("label", tid))
			cur_lvl = 1 if Game.is_decor_unlocked(Game.current_stage, tid) else 0
			max_lvl = 1
			lv_line = "0 -> 1"
	return {
		"title": title_ar,
		"level_line": lv_line,
		"level": cur_lvl,
		"max_level": max_lvl,
	}
