extends Node

## Central economy, 16-stage progression, BigNumber scaling, stations, helpers, decor,
## daily goals, rush hour, offline earnings, branch passive income, prestige,
## sub-upgrades/requirements, dirty-save batching, and character customization (Autoload: Game).

const BigNumberScript := preload("res://scripts/core/big_number.gd")

signal cash_changed(total: int)
signal stack_changed(kind: String, count: int, capacity: int)
signal order_changed(remaining: int)
signal upgrade_changed(id: String, level: int)
signal station_upgraded(station_id: String, axis: String, level: int)
signal pad_completed(id: String)
signal stage_changed(stage_number: int, stage_name: String, is_transformation: bool)
signal helper_unlocked(helper_id: String, level: int)
signal conveyor_unlocked(conveyor_id: String, machine_id: String)
signal sub_upgrade_completed(sub_id: String)
signal decor_unlocked(stage_num: int, decor_id: String)
signal rush_hour_changed(active: bool, remaining_sec: float, multiplier: float)
signal daily_goals_updated()
signal mission_progress(mission_id: String, current: Variant, target: Variant)
signal mission_completed(mission_id: String)
signal offline_earnings_ready(amount: int, elapsed_sec: int)
signal prestige_completed(generation: int, multiplier: float)
signal character_customized(char_id: String, skin_id: String, outfit_id: String, display_name: String)
signal settings_changed(sound_enabled: bool, music_enabled: bool)
signal game_loaded()
signal game_reset()
signal gameplay_entered(from_continue: bool)

const ECONOMY_PATH := "res://data/economy.json"
const SAVE_PATH := "user://save.json"
const SAVE_TMP_PATH := "user://save.tmp.json"
const SAVE_BAK_PATH := "user://save.bak.json"
const SETTINGS_PATH := "user://settings.json"
const SAVE_VERSION := 2
const SAVE_FLUSH_INTERVAL_SEC := 6.0

const CORE_STATIONS := ["bakery", "taameya", "assembly", "counter", "tables"]
const PLAYER_TRACK_IDS := ["capacity", "bakery_speed", "production_speed", "speed", "collect_radius", "more_customers", "tool_power"]
const RUSH_COOLDOWN_SEC := 180.0
const RUSH_DEFAULT_MULT := 2.0

const CHARACTER_PRESETS: Array[Dictionary] = [
	{"id": "moallem", "label": "المعلم الأصلي", "primary": Color("#D97706"), "accent": Color("#FDE68A")},
	{"id": "ostaz", "label": "الأستاذ السريع", "primary": Color("#0F766E"), "accent": Color("#99F6E4")},
	{"id": "shatra", "label": "المعلمة الشاطرة", "primary": Color("#BE123C"), "accent": Color("#FECDD3")},
	{"id": "chef", "label": "شيف السلسلة", "primary": Color("#1D4ED8"), "accent": Color("#BFDBFE")},
]

const SKIN_PRESETS: Array[Dictionary] = [
	{"id": "warm", "label": "قمحي دافئ", "color": Color("#C68B59")},
	{"id": "light", "label": "فاتح", "color": Color("#E8B999")},
	{"id": "bronze", "label": "برونزي", "color": Color("#A96E44")},
	{"id": "deep", "label": "أسمر داكن", "color": Color("#73452A")},
]

const OUTFIT_PRESETS: Array[Dictionary] = [
	{"id": "classic", "label": "مريلة حارة كلاسيك", "primary": Color("#92400E"), "secondary": Color("#FEF3C7")},
	{"id": "emerald", "label": "بدلة مطعم أخضر", "primary": Color("#065F46"), "secondary": Color("#D1FAE5")},
	{"id": "royal", "label": "طقم ملكي أزرق", "primary": Color("#1E3A8A"), "secondary": Color("#FDE047")},
	{"id": "crimson", "label": "طقم معلم عنابي", "primary": Color("#881337"), "secondary": Color("#FDE68A")},
]

var cash: int = 0
var cash_bn: BigNumberScript = BigNumberScript.zero()
var lifetime_earnings_bn: BigNumberScript = BigNumberScript.zero()
var total_stars_earned: int = 0

var carry_capacity: int = 10
var player_speed: float = 4.2
var collect_radius: float = 2.0
var tool_power: float = 1.0

var bread_value: int = 3
var taameya_value: int = 5
var sandwich_price: int = 15

var bakery_interval: float = 2.2
var bakery_capacity: int = 6
var bakery_initial_bread: int = 1

var assembly_time: float = 0.85
var assembly_max_bread: int = 12
var assembly_max_taameya: int = 12
var assembly_max_tray: int = 12
var taameya_interval: float = 0.24

var current_stage: int = 1
var max_stage_unlocked: int = 1
var decor_tokens: int = 0
var prestige_count: int = 0
var prestige_currency: int = 0

var player_name: String = "المعلم"
var player_character: String = "moallem"
var player_skin: String = "warm"
var player_outfit: String = "classic"

var _stage_name: String = "عربية الفول"

var _base_carry_capacity: int = 10
var _base_player_speed: float = 4.2
var _base_collect_radius: float = 2.0
var _base_tool_power: float = 1.0

var _base_bakery_interval: float = 2.2
var _min_bakery_interval: float = 0.45
var _base_bakery_capacity: int = 6
var _base_assembly_time: float = 0.85
var _min_assembly_time: float = 0.25
var _base_assembly_max_bread: int = 12
var _base_assembly_max_taameya: int = 12
var _base_assembly_max_tray: int = 12
var _base_taameya_interval: float = 0.24
var _min_taameya_interval: float = 0.10

var _income_slope_a: float = 0.08
var _milestones_cfg: Array = [
	{"level": 10, "mult": 2.0},
	{"level": 25, "mult": 2.0},
	{"level": 50, "mult": 2.0},
]
var _prestige_star_divisor: float = 5000000.0
var _prestige_star_coeff: float = 3.0
var _prestige_star_bonus: float = 0.10
var _final_pad_station_gate_share: float = 0.6
var _stage_cost_scale: Array = []
var _stage_cost_growth_r: Array = []
var _stage_price_mult: Array = []
var _prestige_generations_cfg: Array = []

var _items_cfg: Dictionary = {}
var _stages_cfg: Array = []
var _upgrades_cfg: Dictionary = {}
var _sub_upgrades_cfg: Dictionary = {}
var _stations_cfg: Dictionary = {}
var _conveyor_upgrades_cfg: Dictionary = {}
var _helpers_cfg: Dictionary = {}
var _decor_cfg: Dictionary = {}
var _prestige_perks_cfg: Dictionary = {}
var _pads_cfg: Dictionary = {}
var _missions_cfg: Array = []
var _missions_by_id: Dictionary = {}
var _upgrade_pads_cfg: Array = []

var _completed_missions: Dictionary = {}
var _claimed_missions: Dictionary = {}
var _mission_stage_customers: Dictionary = {}
var _mission_lifetime_customers: int = 0
var _mission_stage_upgrades_bought: Dictionary = {}
var _mission_lifetime_upgrades_bought: int = 0
var _mission_stage_cash_earned: Dictionary = {}
var _mission_last_progress_sig: Dictionary = {}
var _evaluating_missions: bool = false

var _upgrade_levels: Dictionary = {
	"capacity": 1,
	"bakery_speed": 1,
	"production_speed": 1,
	"speed": 1,
	"collect_radius": 1,
	"more_customers": 1,
	"tool_power": 1,
}
var _completed_sub_upgrades: Dictionary = {}
var _station_levels: Dictionary = {}
var _helper_levels: Dictionary = {}
var _unlocked_stations: Dictionary = {}
var _unlocked_conveyors: Dictionary = {}
var _unlocked_decor: Dictionary = {}
var _prestige_perks: Dictionary = {}
var _completed_pads: Dictionary = {}
var _pad_paid: Dictionary = {}

var _daily_goals: Array = []
var _daily_streak: int = 0
var _last_daily_day: int = 0
var _last_goals_day: int = 0

var _rush_active: bool = false
var _rush_remaining: float = 0.0
var _rush_mult: float = 1.0
var _rush_cooldown: float = RUSH_COOLDOWN_SEC

var _pending_offline_cash: int = 0
var _pending_offline_cash_bn: BigNumberScript = BigNumberScript.zero()
var _pending_offline_elapsed: int = 0
var _branch_passive_cash: Dictionary = {}
var _branch_tick_accum: float = 0.0

var _last_stack_kind: String = ""
var _last_stack_count: int = 0

var _save_dirty: bool = false
var _save_accum: float = 0.0
var _save_write_count: int = 0

var sound_enabled: bool = true
var music_enabled: bool = true
var _in_main_menu: bool = false
var _skip_menu_override: bool = false
var _corrupt_backup_saved: bool = false


func _ready() -> void:
	_load_economy()
	load_settings()
	_init_daily_goals_if_needed()
	_recalculate_stats()
	if should_skip_main_menu():
		_in_main_menu = false
		load_game(false)
	else:
		_in_main_menu = true
		inspect_save_file()


func _process(delta: float) -> void:
	if _rush_active:
		_rush_remaining -= delta
		if _rush_remaining <= 0.0:
			_rush_active = false
			_rush_remaining = 0.0
			_rush_mult = 1.0
			_rush_cooldown = RUSH_COOLDOWN_SEC
			_recalculate_stats()
			rush_hour_changed.emit(false, 0.0, 1.0)
	else:
		_rush_cooldown -= delta
		if _rush_cooldown <= 0.0:
			_rush_cooldown = RUSH_COOLDOWN_SEC
			trigger_rush_hour(25.0)

	_branch_tick_accum += delta
	if _branch_tick_accum >= 1.0:
		var whole_secs: int = int(_branch_tick_accum)
		_branch_tick_accum -= float(whole_secs)
		_tick_branch_passive_income(whole_secs)

	if _save_dirty:
		_save_accum += delta
		if _save_accum >= SAVE_FLUSH_INTERVAL_SEC:
			save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if not _in_main_menu:
			flush_save_if_dirty()


func set_skip_main_menu(skip: bool) -> void:
	_skip_menu_override = skip


func should_skip_main_menu() -> bool:
	if _skip_menu_override:
		return true
	var env_val: String = OS.get_environment("MALIK_SKIP_MENU").strip_edges().to_lower()
	if env_val == "1" or env_val == "true" or env_val == "yes":
		return true
	for arg in OS.get_cmdline_args():
		if arg == "--skip-menu" or arg == "--skip-main-menu":
			return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--skip-menu" or arg == "--skip-main-menu":
			return true
	return false


func is_in_main_menu() -> bool:
	return _in_main_menu


func set_in_main_menu(in_menu: bool) -> void:
	_in_main_menu = in_menu


func is_sound_enabled() -> bool:
	return sound_enabled


func is_music_enabled() -> bool:
	return music_enabled


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	save_settings()
	settings_changed.emit(sound_enabled, music_enabled)


func set_music_enabled(enabled: bool) -> void:
	if music_enabled == enabled:
		return
	music_enabled = enabled
	save_settings()
	settings_changed.emit(sound_enabled, music_enabled)


func save_settings() -> void:
	var data := {
		"sound_enabled": sound_enabled,
		"music_enabled": music_enabled,
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.flush()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var raw := file.get_as_text()
	if raw.strip_edges().is_empty():
		return
	var json := JSON.new()
	if json.parse(raw) != OK or not (json.data is Dictionary):
		return
	var data: Dictionary = json.data
	if data.has("sound_enabled"):
		sound_enabled = bool(data["sound_enabled"])
	if data.has("music_enabled"):
		music_enabled = bool(data["music_enabled"])


func _backup_corrupt_save(raw_text: String) -> void:
	var bak := FileAccess.open(SAVE_BAK_PATH, FileAccess.WRITE)
	if bak != null:
		bak.store_string(raw_text)
		bak.flush()
		_corrupt_backup_saved = true


func inspect_save_file() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {"valid": false, "corrupt": false, "reason": "missing"}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {"valid": false, "corrupt": false, "reason": "unreadable"}
	var raw: String = file.get_as_text()
	file = null
	if raw.strip_edges().is_empty():
		return {"valid": false, "corrupt": false, "reason": "empty"}

	var json := JSON.new()
	var err: int = json.parse(raw)
	if err != OK or not (json.data is Dictionary):
		_backup_corrupt_save(raw)
		return {"valid": false, "corrupt": true, "reason": "parse_error"}

	var data: Dictionary = json.data
	if data.is_empty():
		_backup_corrupt_save(raw)
		return {"valid": false, "corrupt": true, "reason": "empty_object"}

	var has_known_key: bool = (
		data.has("save_version")
		or data.has("version")
		or data.has("cash")
		or data.has("current_stage")
	)
	if not has_known_key:
		_backup_corrupt_save(raw)
		return {"valid": false, "corrupt": true, "reason": "missing_schema"}

	if data.has("save_version") or data.has("version"):
		var ver_raw: Variant = data.get("save_version", data.get("version", 1))
		if not (ver_raw is int or ver_raw is float):
			_backup_corrupt_save(raw)
			return {"valid": false, "corrupt": true, "reason": "bad_version"}
		var ver: int = int(ver_raw)
		if ver < 1 or ver > SAVE_VERSION:
			_backup_corrupt_save(raw)
			return {"valid": false, "corrupt": true, "reason": "unsupported_version"}

	if data.has("progress_started") and not bool(data["progress_started"]):
		return {"valid": false, "corrupt": false, "reason": "not_started"}

	var max_stages: int = get_max_stage_count()
	var stg: int = clampi(int(data.get("current_stage", 1)), 1, max_stages)
	var stg_name: String = str(get_stage_config(stg).get("name", "عربية الفول"))
	var c_bn: BigNumberScript = BigNumberScript.from_variant(data.get("cash", 0))
	if c_bn.mantissa < 0.0:
		c_bn = BigNumberScript.zero()
	var p_name: String = "المعلم"
	if data.has("character") and data["character"] is Dictionary:
		var ch_name: String = str((data["character"] as Dictionary).get("name", "المعلم")).strip_edges()
		if not ch_name.is_empty():
			p_name = ch_name

	return {
		"valid": true,
		"corrupt": false,
		"stage": stg,
		"stage_name": stg_name,
		"cash_bn": c_bn,
		"cash_text": format_number(c_bn),
		"player_name": p_name,
	}


func has_valid_save() -> bool:
	return bool(inspect_save_file().get("valid", false))


func flush_pending_offline_earnings() -> void:
	if _in_main_menu:
		return
	if _pending_offline_cash_bn.is_positive():
		offline_earnings_ready.emit(_pending_offline_cash, _pending_offline_elapsed)


func notify_gameplay_entered(from_continue: bool) -> void:
	_in_main_menu = false
	gameplay_entered.emit(from_continue)
	if from_continue:
		call_deferred("flush_pending_offline_earnings")


func start_new_game(write_fresh_save: bool = true) -> void:
	reset_save()
	if write_fresh_save:
		save_game()


func mark_dirty() -> void:
	_save_dirty = true


func is_save_dirty() -> bool:
	return _save_dirty


func get_save_write_count() -> int:
	return _save_write_count


func flush_save_if_dirty() -> void:
	if _save_dirty:
		save_game()


func _sync_cash_int() -> void:
	cash = maxi(0, cash_bn.to_int())


func add_cash(amount: Variant) -> void:
	add_cash_bn(BigNumberScript.from_variant(amount))


func add_cash_bn(amount: BigNumberScript, from_mission_reward: bool = false) -> void:
	if amount == null or not amount.is_positive():
		return
	cash_bn = cash_bn.add(amount)
	lifetime_earnings_bn = lifetime_earnings_bn.add(amount)
	_sync_cash_int()
	if not from_mission_reward:
		var prev_earned: BigNumberScript = _mission_stage_cash_earned.get(current_stage, BigNumberScript.zero())
		_mission_stage_cash_earned[current_stage] = prev_earned.add(amount)
	cash_changed.emit(cash)
	var delta_int: int = amount.to_int()
	if delta_int > 0:
		_increment_daily_goal_by_id("earn_cash", delta_int)
	if not from_mission_reward:
		_evaluate_missions()
	mark_dirty()


func try_spend(amount: Variant) -> bool:
	return try_spend_bn(BigNumberScript.from_variant(amount))


func try_spend_bn(amount: BigNumberScript) -> bool:
	if amount == null or not amount.is_positive():
		return true
	if not cash_bn.gte(amount):
		return false
	cash_bn = cash_bn.sub_clamped(amount)
	_sync_cash_int()
	cash_changed.emit(cash)
	mark_dirty()
	return true


func get_max_stage_count() -> int:
	return maxi(10, _stages_cfg.size())


func get_stage_number() -> int:
	return current_stage


func get_player_level() -> int:
	## Player level ("لفل") corresponds consistently to highest reached stage (1..get_max_stage_count()).
	return maxi(1, max_stage_unlocked)


func get_stage_name() -> String:
	return _stage_name


func get_stage_config(stage_num: int) -> Dictionary:
	var idx: int = clampi(stage_num, 1, maxi(1, _stages_cfg.size())) - 1
	if idx >= 0 and idx < _stages_cfg.size() and _stages_cfg[idx] is Dictionary:
		return (_stages_cfg[idx] as Dictionary)
	return {"number": 1, "name": "عربية الفول", "price_mult": 1.0, "growth_g": 1.35, "cost_scale": 1.0, "cost_growth_r": 1.35, "income_rate_k": 1.0, "pads": []}


func get_stage_cost_scale(stage_num: int) -> float:
	var s: int = clampi(stage_num, 1, get_max_stage_count())
	var idx: int = s - 1
	if idx >= 0 and idx < _stage_cost_scale.size():
		return maxf(0.01, float(_stage_cost_scale[idx]))
	return maxf(0.01, float(get_stage_config(s).get("cost_scale", 1.0)))


func get_stage_cost_growth_r(stage_num: int) -> float:
	var s: int = clampi(stage_num, 1, get_max_stage_count())
	var idx: int = s - 1
	if idx >= 0 and idx < _stage_cost_growth_r.size():
		return maxf(1.01, float(_stage_cost_growth_r[idx]))
	var cfg := get_stage_config(s)
	return maxf(1.01, float(cfg.get("cost_growth_r", cfg.get("growth_g", 1.35))))


func get_stage_price_mult(stage_num: int) -> float:
	var s: int = clampi(stage_num, 1, get_max_stage_count())
	var idx: int = s - 1
	if idx >= 0 and idx < _stage_price_mult.size():
		return maxf(1.0, float(_stage_price_mult[idx]))
	return maxf(1.0, float(get_stage_config(s).get("price_mult", 1.0)))


func get_milestone_multiplier(lvl: int) -> float:
	var mult: float = 1.0
	for m in _milestones_cfg:
		if m is Dictionary:
			var req_lvl: int = int((m as Dictionary).get("level", 999999))
			var m_val: float = float((m as Dictionary).get("mult", 1.0))
			if lvl >= req_lvl and m_val > 0.0:
				mult *= m_val
	return mult


func get_stage_pads(stage_num: int) -> Array:
	var cfg: Dictionary = get_stage_config(stage_num)
	var pads: Variant = cfg.get("pads", [])
	if pads is Array:
		return (pads as Array).duplicate(true)
	return []


func advance_stage() -> void:
	var max_stages: int = get_max_stage_count()
	if current_stage >= max_stages:
		return
	current_stage += 1
	max_stage_unlocked = maxi(max_stage_unlocked, current_stage)
	_stage_name = str(get_stage_config(current_stage).get("name", _stage_name))
	_recalculate_stats()
	_evaluate_missions()
	stage_changed.emit(current_stage, _stage_name, true)
	mark_dirty()


func switch_stage(stage_num: int) -> void:
	if stage_num < 1 or stage_num > max_stage_unlocked:
		return
	if stage_num == current_stage:
		return
	current_stage = stage_num
	_stage_name = str(get_stage_config(current_stage).get("name", _stage_name))
	_recalculate_stats()
	stage_changed.emit(current_stage, _stage_name, false)
	mark_dirty()


func debug_jump_to_stage(stage_num: int, give_cash: Variant = 0) -> void:
	var target: int = clampi(stage_num, 1, get_max_stage_count())
	current_stage = target
	max_stage_unlocked = maxi(max_stage_unlocked, target)
	_stage_name = str(get_stage_config(target).get("name", _stage_name))

	for st_id in _stations_cfg.keys():
		var st_cfg: Dictionary = _stations_cfg[st_id]
		var unlock_s: int = int(st_cfg.get("unlock_stage", 1))
		if unlock_s <= target:
			_unlocked_stations[str(st_id)] = true

	var give_bn := BigNumberScript.from_variant(give_cash)
	if give_bn.is_positive():
		add_cash_bn(give_bn)

	_recalculate_stats()
	_evaluate_missions()
	stage_changed.emit(current_stage, _stage_name, true)


func get_stage_station_upgrade_progress(stage_num: int) -> Dictionary:
	var s: int = clampi(stage_num, 1, get_max_stage_count())
	var stage_cap: int = int(get_stage_config(s).get("station_levels", 13))
	var bought: int = 0
	var total_available: int = 0
	for st_id_var in _stations_cfg.keys():
		var st_id: String = str(st_id_var)
		var st_cfg: Dictionary = _stations_cfg[st_id_var]
		var unlock_s: int = maxi(1, int(st_cfg.get("unlock_stage", st_cfg.get("unlock_level", 1))))
		if unlock_s > s:
			continue
		var st_max_lvl: int = mini(int(st_cfg.get("max_level", 13)), stage_cap)
		var levels_per_axis: int = maxi(0, st_max_lvl - 1)
		var axes: Dictionary = st_cfg.get("axes", {})
		for axis_var in axes.keys():
			var axis: String = str(axis_var)
			total_available += levels_per_axis
			var cur_lvl: int = station_level(st_id, axis)
			bought += clampi(cur_lvl - 1, 0, levels_per_axis)
	var ratio: float = float(bought) / float(total_available) if total_available > 0 else 1.0
	return {
		"bought": bought,
		"total": total_available,
		"ratio": ratio,
	}


func are_requirements_met(reqs: Array) -> bool:
	for req_var in reqs:
		if not (req_var is Dictionary):
			continue
		var req: Dictionary = req_var
		var req_type: String = str(req.get("type", ""))
		var req_id: String = str(req.get("id", ""))
		var req_lvl: int = int(req.get("level", 1))
		match req_type:
			"sub_upgrade":
				if not is_sub_upgrade_completed(req_id):
					return false
			"upgrade":
				if upgrade_level(req_id) < req_lvl:
					return false
			"station":
				var axis: String = str(req.get("axis", "speed"))
				if station_level(req_id, axis) < req_lvl:
					return false
			"station_unlocked":
				if not is_station_unlocked(req_id):
					return false
			"helper":
				if helper_level(req_id) < req_lvl:
					return false
			"pad":
				if not is_pad_completed(req_id):
					return false
			"stage":
				var req_stage: int = int(req.get("stage", req_lvl))
				if max_stage_unlocked < req_stage:
					return false
			"station_upgrades_share":
				var gate_stage: int = maxi(1, int(req.get("stage", current_stage)))
				var gate_share: float = float(req.get("share", _final_pad_station_gate_share))
				var prog := get_stage_station_upgrade_progress(gate_stage)
				if float(prog.get("ratio", 0.0)) + 1e-6 < gate_share:
					return false
			"mission":
				if not is_mission_completed(req_id):
					return false
	return true


func get_missing_requirements(reqs: Array) -> Array[String]:
	var missing: Array[String] = []
	for req_var in reqs:
		if not (req_var is Dictionary):
			continue
		var req: Dictionary = req_var
		var req_type: String = str(req.get("type", ""))
		var req_id: String = str(req.get("id", ""))
		var req_lvl: int = int(req.get("level", 1))
		match req_type:
			"sub_upgrade":
				if not is_sub_upgrade_completed(req_id):
					var scfg: Dictionary = _sub_upgrades_cfg.get(req_id, {})
					missing.append(str(scfg.get("label", req_id)))
			"upgrade":
				if upgrade_level(req_id) < req_lvl:
					var ucfg: Dictionary = _upgrades_cfg.get(req_id, {})
					var ulbl: String = str(ucfg.get("label", req_id))
					missing.append("%s لفل %s" % [ulbl, format_number(req_lvl)] if req_lvl > 1 else ulbl)
			"station":
				var axis: String = str(req.get("axis", "speed"))
				if station_level(req_id, axis) < req_lvl:
					var stcfg: Dictionary = _stations_cfg.get(req_id, {})
					var stlbl: String = str(stcfg.get("label", req_id))
					missing.append("%s لفل %s" % [stlbl, format_number(req_lvl)])
			"station_unlocked":
				if not is_station_unlocked(req_id):
					var stcfg_u: Dictionary = _stations_cfg.get(req_id, {})
					var stlbl_u: String = str(stcfg_u.get("label", req_id))
					missing.append("فتح %s" % stlbl_u)
			"helper":
				if helper_level(req_id) < req_lvl:
					var hcfg: Dictionary = _helpers_cfg.get(req_id, {})
					var hlbl: String = str(hcfg.get("label", req_id))
					missing.append("%s لفل %s" % [hlbl, format_number(req_lvl)] if req_lvl > 1 else hlbl)
			"pad":
				if not is_pad_completed(req_id):
					var plbl: String = get_pad_label(req_id)
					missing.append(plbl if not plbl.is_empty() else req_id)
			"stage":
				var req_stage: int = int(req.get("stage", req_lvl))
				if max_stage_unlocked < req_stage:
					missing.append("المرحلة %s" % format_number(req_stage))
			"station_upgrades_share":
				var gate_stage: int = maxi(1, int(req.get("stage", current_stage)))
				var gate_share: float = float(req.get("share", _final_pad_station_gate_share))
				var prog := get_stage_station_upgrade_progress(gate_stage)
				var ratio: float = float(prog.get("ratio", 0.0))
				if ratio + 1e-6 < gate_share:
					var pct_have: int = int(floor(ratio * 100.0 + 1e-6))
					var pct_req: int = int(round(gate_share * 100.0))
					missing.append("ترقيات المحطات %d%% / %d%%" % [pct_have, pct_req])
			"mission":
				if not is_mission_completed(req_id):
					missing.append(_format_mission_missing_label(req_id))
	return missing


func get_missing_requirements_text(reqs: Array) -> String:
	var missing := get_missing_requirements(reqs)
	if missing.is_empty():
		return ""
	return "يتطلب: " + "، ".join(missing)


func is_sub_upgrade_completed(sub_id: String) -> bool:
	return bool(_completed_sub_upgrades.get(sub_id, false))


func _get_early_cost_mult(cfg: Dictionary, s: int) -> float:
	if s <= 2 and cfg.has("stage_1_2_mult"):
		return maxf(0.01, float(cfg["stage_1_2_mult"]))
	if s == 1 and cfg.has("stage_1_mult"):
		return maxf(0.01, float(cfg["stage_1_mult"]))
	if s <= 2 and cfg.has("early_mult"):
		return maxf(0.01, float(cfg["early_mult"]))
	return 1.0


func sub_upgrade_cost_bn(sub_id: String) -> BigNumberScript:
	var cfg: Dictionary = _sub_upgrades_cfg.get(sub_id, {})
	if cfg.is_empty():
		return BigNumberScript.zero()
	var base_cost: float = float(cfg.get("base_cost", 40))
	var s: int = maxi(1, max_stage_unlocked)
	var scale: float = get_stage_cost_scale(s) if bool(cfg.get("use_stage_cost_scale", true)) else 1.0
	var early_m: float = _get_early_cost_mult(cfg, s)
	return BigNumberScript.from_float(base_cost * scale * early_m).round5()


func sub_upgrade_cost(sub_id: String) -> int:
	return sub_upgrade_cost_bn(sub_id).to_int()


func is_sub_upgrade_unlocked(sub_id: String) -> bool:
	var cfg: Dictionary = _sub_upgrades_cfg.get(sub_id, {})
	if cfg.is_empty():
		return false
	var req_level: int = maxi(1, int(cfg.get("unlock_level", 1)))
	if get_player_level() < req_level:
		return false
	var reqs: Variant = cfg.get("requires", [])
	if reqs is Array:
		return are_requirements_met(reqs as Array)
	return true


func buy_sub_upgrade(sub_id: String) -> bool:
	if not _sub_upgrades_cfg.has(sub_id):
		return false
	if is_sub_upgrade_completed(sub_id):
		return false
	if not is_sub_upgrade_unlocked(sub_id):
		return false
	var cost_bn := sub_upgrade_cost_bn(sub_id)
	if not try_spend_bn(cost_bn):
		return false
	_completed_sub_upgrades[sub_id] = true
	_recalculate_stats()
	_record_upgrade_purchased()
	sub_upgrade_completed.emit(sub_id)
	upgrade_changed.emit(sub_id, 1)
	mark_dirty()
	return true


func get_sub_upgrades_for(parent_upgrade_id: String) -> Array[String]:
	var result: Array[String] = []
	for key in _sub_upgrades_cfg.keys():
		var sid := str(key)
		var cfg: Dictionary = _sub_upgrades_cfg[key]
		if str(cfg.get("parent_upgrade", "")) == parent_upgrade_id:
			result.append(sid)
	return result


func upgrade_level(id: String) -> int:
	if _is_specialty_upgrade(id):
		return int(_upgrade_levels.get(id, 0))
	return int(_upgrade_levels.get(id, 1))


func upgrade_cost_bn(id: String) -> BigNumberScript:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	if cfg.is_empty():
		return BigNumberScript.zero()
	var s: int = maxi(1, max_stage_unlocked)
	var base_cost: float = float(cfg.get("base_cost", 40))
	var scale: float = get_stage_cost_scale(s) if bool(cfg.get("use_stage_cost_scale", true)) else 1.0
	var early_m: float = _get_early_cost_mult(cfg, s)
	var cfg_growth: float = float(cfg.get("growth", 1.35))
	var r: float = float(cfg["growth_override"]) if cfg.has("growth_override") else maxf(cfg_growth, get_stage_cost_growth_r(s))
	var lvl: int = upgrade_level(id)
	var n: int = maxi(1, lvl + 1) if _is_specialty_upgrade(id) else maxi(1, lvl)
	var base_scaled := BigNumberScript.from_float(base_cost * scale * early_m)
	var mult := BigNumberScript.from_float(r).pow_float(float(n - 1))
	return base_scaled.mul(mult).round5()


func upgrade_cost(id: String) -> int:
	return upgrade_cost_bn(id).to_int()


func is_upgrade_maxed(id: String) -> bool:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	if cfg.is_empty():
		return true
	var max_lvl: int = int(cfg.get("max_level", 20))
	return upgrade_level(id) >= max_lvl


func get_upgrade_unlock_level(id: String) -> int:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	return maxi(1, int(cfg.get("unlock_level", 1)))


func is_upgrade_unlocked_for_level(id: String) -> bool:
	return get_player_level() >= get_upgrade_unlock_level(id)


func is_upgrade_requirements_met(id: String) -> bool:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	var reqs: Variant = cfg.get("requires", [])
	if reqs is Array:
		return are_requirements_met(reqs as Array)
	return true


func get_upgrade_missing_text(id: String) -> String:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	var reqs: Variant = cfg.get("requires", [])
	if reqs is Array:
		return get_missing_requirements_text(reqs as Array)
	return ""


func buy_upgrade(id: String) -> bool:
	if not _upgrades_cfg.has(id):
		return false
	if not is_upgrade_unlocked_for_level(id):
		return false
	if not is_upgrade_requirements_met(id):
		return false
	if is_upgrade_maxed(id):
		return false
	var cost_bn := upgrade_cost_bn(id)
	if not try_spend_bn(cost_bn):
		return false
	_apply_upgrade(id)
	_record_upgrade_purchased()
	mark_dirty()
	return true


func get_cheapest_upgrade_id() -> String:
	var best_id: String = ""
	var best_cost: BigNumberScript = null
	for id in PLAYER_TRACK_IDS:
		if not _upgrades_cfg.has(id) or not is_upgrade_unlocked_for_level(id) or not is_upgrade_requirements_met(id) or is_upgrade_maxed(id):
			continue
		var cost_bn := upgrade_cost_bn(id)
		if best_cost == null or cost_bn.lt(best_cost):
			best_cost = cost_bn
			best_id = id
	return best_id


func station_level(station_id: String, axis: String) -> int:
	var key := _station_axis_key(station_id, axis)
	return int(_station_levels.get(key, 1))


func station_upgrade_cost_bn(station_id: String, axis: String) -> BigNumberScript:
	var st_cfg: Dictionary = _stations_cfg.get(station_id, {})
	var axes: Dictionary = st_cfg.get("axes", {})
	var axis_cfg: Dictionary = axes.get(axis, {})
	var base_cost: float = float(axis_cfg.get("base_cost", 50))
	var s: int = maxi(1, max_stage_unlocked)
	var scale: float = get_stage_cost_scale(s)
	var early_m: float = _get_early_cost_mult(axis_cfg, s) if (axis_cfg.has("early_mult") or axis_cfg.has("stage_1_2_mult") or axis_cfg.has("stage_1_mult")) else _get_early_cost_mult(st_cfg, s)
	var cfg_growth: float = float(axis_cfg.get("growth", 1.35))
	var r: float = maxf(cfg_growth, get_stage_cost_growth_r(s))
	var n: int = maxi(1, station_level(station_id, axis))
	var base_scaled := BigNumberScript.from_float(base_cost * scale * early_m)
	var mult := BigNumberScript.from_float(r).pow_float(float(n - 1))
	return base_scaled.mul(mult).round5()


func station_upgrade_cost(station_id: String, axis: String) -> int:
	return station_upgrade_cost_bn(station_id, axis).to_int()


func is_station_upgrade_maxed(station_id: String, axis: String) -> bool:
	var st_cfg: Dictionary = _stations_cfg.get(station_id, {})
	if st_cfg.is_empty():
		return true
	var stage_cap: int = int(get_stage_config(max_stage_unlocked).get("station_levels", 13))
	var max_lvl: int = mini(int(st_cfg.get("max_level", 13)), stage_cap)
	return station_level(station_id, axis) >= max_lvl


func get_station_unlock_level(station_id: String) -> int:
	var st_cfg: Dictionary = _stations_cfg.get(station_id, {})
	return maxi(1, int(st_cfg.get("unlock_level", st_cfg.get("unlock_stage", 1))))


func is_station_unlocked_for_level(station_id: String) -> bool:
	return get_player_level() >= get_station_unlock_level(station_id)


func buy_station_upgrade(station_id: String, axis: String) -> bool:
	if not _stations_cfg.has(station_id):
		return false
	if not is_station_unlocked_for_level(station_id) or not is_station_unlocked(station_id):
		return false
	var axes: Dictionary = _stations_cfg[station_id].get("axes", {})
	if not axes.has(axis):
		return false
	if is_station_upgrade_maxed(station_id, axis):
		return false
	var cost_bn := station_upgrade_cost_bn(station_id, axis)
	if not try_spend_bn(cost_bn):
		return false
	_apply_station_upgrade(station_id, axis)
	_record_upgrade_purchased()
	mark_dirty()
	return true


func get_station_visual_tier(station_id: String) -> int:
	var ups: int = (
		(station_level(station_id, "speed") - 1)
		+ (station_level(station_id, "capacity") - 1)
		+ (station_level(station_id, "quality") - 1)
	)
	return clampi(1 + int(ups / 3), 1, 3)


func is_station_unlocked(station_id: String) -> bool:
	if station_id in CORE_STATIONS:
		return true
	return bool(_unlocked_stations.get(station_id, false))


func get_conveyor_upgrade_ids() -> Array[String]:
	var ordered: Array[String] = []
	for cid in ["conveyor_bakery", "conveyor_taameya", "conveyor_potato", "conveyor_egg", "conveyor_pickles", "conveyor_platter"]:
		if _conveyor_upgrades_cfg.has(cid):
			ordered.append(cid)
	for k in _conveyor_upgrades_cfg.keys():
		var ks := str(k)
		if not ordered.has(ks):
			ordered.append(ks)
	return ordered


func get_conveyor_upgrade_id_for_machine(machine_id: String) -> String:
	for k in _conveyor_upgrades_cfg.keys():
		var cfg: Dictionary = _conveyor_upgrades_cfg[k]
		if str(cfg.get("machine_id", "")) == machine_id:
			return str(k)
	var candidate := "conveyor_" + machine_id
	if _conveyor_upgrades_cfg.has(candidate):
		return candidate
	return ""


func _resolve_conveyor_upgrade_id(id_or_machine: String) -> String:
	if _conveyor_upgrades_cfg.has(id_or_machine):
		return id_or_machine
	return get_conveyor_upgrade_id_for_machine(id_or_machine)


func is_conveyor_unlocked(id_or_machine: String) -> bool:
	var cid: String = _resolve_conveyor_upgrade_id(id_or_machine)
	if cid.is_empty():
		return false
	return bool(_unlocked_conveyors.get(cid, false))


func get_conveyor_unlock_level(conveyor_id: String) -> int:
	var cid: String = _resolve_conveyor_upgrade_id(conveyor_id)
	var cfg: Dictionary = _conveyor_upgrades_cfg.get(cid, {})
	return maxi(1, int(cfg.get("unlock_level", 3)))


func is_conveyor_unlocked_for_level(conveyor_id: String) -> bool:
	return get_player_level() >= get_conveyor_unlock_level(conveyor_id)


func is_conveyor_requirements_met(conveyor_id: String) -> bool:
	var cid: String = _resolve_conveyor_upgrade_id(conveyor_id)
	var cfg: Dictionary = _conveyor_upgrades_cfg.get(cid, {})
	if cfg.is_empty():
		return false
	var reqs: Variant = cfg.get("requires", [])
	if reqs is Array:
		return are_requirements_met(reqs as Array)
	return true


func get_conveyor_missing_text(conveyor_id: String) -> String:
	var cid: String = _resolve_conveyor_upgrade_id(conveyor_id)
	var cfg: Dictionary = _conveyor_upgrades_cfg.get(cid, {})
	var reqs: Variant = cfg.get("requires", [])
	if reqs is Array:
		return get_missing_requirements_text(reqs as Array)
	return ""


func conveyor_upgrade_cost_bn(conveyor_id: String) -> BigNumberScript:
	var cid: String = _resolve_conveyor_upgrade_id(conveyor_id)
	var cfg: Dictionary = _conveyor_upgrades_cfg.get(cid, {})
	if cfg.is_empty():
		return BigNumberScript.zero()
	var base_cost: float = float(cfg.get("base_cost", 160))
	var s: int = maxi(1, max_stage_unlocked)
	var scale: float = get_stage_cost_scale(s) if bool(cfg.get("use_stage_cost_scale", true)) else 1.0
	var early_m: float = _get_early_cost_mult(cfg, s)
	var r: float = float(cfg.get("growth_override", maxf(float(cfg.get("growth", 1.35)), get_stage_cost_growth_r(s))))
	var n: int = 1
	var base_scaled := BigNumberScript.from_float(base_cost * scale * early_m)
	var mult := BigNumberScript.from_float(r).pow_float(float(n - 1))
	return base_scaled.mul(mult).round5()


func conveyor_upgrade_cost(conveyor_id: String) -> int:
	return conveyor_upgrade_cost_bn(conveyor_id).to_int()


func buy_conveyor_upgrade(conveyor_id: String) -> bool:
	var cid: String = _resolve_conveyor_upgrade_id(conveyor_id)
	if cid.is_empty() or not _conveyor_upgrades_cfg.has(cid):
		return false
	if is_conveyor_unlocked(cid):
		return false
	if not is_conveyor_unlocked_for_level(cid):
		return false
	if not is_conveyor_requirements_met(cid):
		return false
	var cost_bn := conveyor_upgrade_cost_bn(cid)
	if not try_spend_bn(cost_bn):
		return false
	_unlocked_conveyors[cid] = true
	var machine_id: String = str((_conveyor_upgrades_cfg[cid] as Dictionary).get("machine_id", ""))
	_recalculate_stats()
	_record_upgrade_purchased()
	conveyor_unlocked.emit(cid, machine_id)
	mark_dirty()
	return true


func get_item_price_bn(item_kind: String) -> BigNumberScript:
	var base_val: int = 15
	if _items_cfg.has(item_kind) and _items_cfg[item_kind] is Dictionary:
		base_val = int((_items_cfg[item_kind] as Dictionary).get("value", 15))

	var stage_price_mult: float = get_stage_price_mult(current_stage)
	var stage_sqrt_mult: float = sqrt(maxf(1.0, stage_price_mult))

	var st_id: String = _station_for_item(item_kind)
	var qual_lvl: int = station_level(st_id, "quality") if not st_id.is_empty() else 1
	var level_scale: float = (1.0 + _income_slope_a * float(maxi(0, qual_lvl - 1))) * get_milestone_multiplier(qual_lvl)

	var counter_qual_lvl: int = station_level("counter", "quality")
	var other_quality_bonus: float = float(counter_qual_lvl - 1) * 0.04
	if item_kind == "sandwich":
		other_quality_bonus += float(station_level("bakery", "quality") - 1) * 0.06
		other_quality_bonus += float(station_level("taameya", "quality") - 1) * 0.06
	var other_quality_mult: float = 1.0 + other_quality_bonus

	var manager_bonus: float = (
		float(helper_level("manager_bakery")) * 0.05
		+ float(helper_level("manager_cart")) * 0.06
		+ float(helper_level("cashier")) * 0.06
	)
	var manager_mult: float = 1.0 + manager_bonus

	var specialty_bonus: float = 0.0
	for up_id in _upgrades_cfg.keys():
		var ucfg: Dictionary = _upgrades_cfg[up_id]
		if ucfg.has("price_bonus"):
			var ulvl: int = upgrade_level(str(up_id))
			if ulvl > 0:
				specialty_bonus += float(ulvl) * float(ucfg.get("price_bonus", 0.0))
	for sub_id in _completed_sub_upgrades.keys():
		if bool(_completed_sub_upgrades[sub_id]):
			var scfg: Dictionary = _sub_upgrades_cfg.get(sub_id, {})
			if scfg.has("price_bonus"):
				specialty_bonus += float(scfg.get("price_bonus", 0.0))
	var specialty_mult: float = 1.0 + specialty_bonus

	var decor_mult: float = get_decor_bonus_mult()
	var rush_mult: float = get_rush_multiplier()
	var prestige_mult: float = get_prestige_multiplier()

	var total_mult: float = stage_sqrt_mult * level_scale * other_quality_mult * manager_mult * specialty_mult * decor_mult * rush_mult * prestige_mult
	return BigNumberScript.from_int(base_val).mul_float(total_mult)


func get_item_price(item_kind: String) -> int:
	var bn := get_item_price_bn(item_kind)
	var rounded: int = maxi(1, bn.to_int())
	if item_kind == "sandwich" and get_decor_bonus_mult() > 1.0:
		var without_decor := bn.mul_float(1.0 / get_decor_bonus_mult())
		if rounded <= maxi(1, without_decor.to_int()):
			return maxi(1, int(ceil(bn.to_float())))
	return rounded


func is_helper_unlocked(helper_id: String) -> bool:
	return helper_level(helper_id) > 0


func helper_level(helper_id: String) -> int:
	return int(_helper_levels.get(helper_id, 0))


func helper_upgrade_cost_bn(helper_id: String) -> BigNumberScript:
	var cfg: Dictionary = _helpers_cfg.get(helper_id, {})
	if cfg.is_empty():
		return BigNumberScript.zero()
	var base_cost: float = float(cfg.get("base_cost", 100))
	var s: int = maxi(1, max_stage_unlocked)
	var scale: float = get_stage_cost_scale(s)
	var early_m: float = _get_early_cost_mult(cfg, s)
	var r: float = maxf(1.4, get_stage_cost_growth_r(s))
	var n: int = maxi(1, helper_level(helper_id) + 1)
	var base_scaled := BigNumberScript.from_float(base_cost * scale * early_m)
	var mult := BigNumberScript.from_float(r).pow_float(float(n - 1))
	return base_scaled.mul(mult).round5()


func helper_upgrade_cost(helper_id: String) -> int:
	return helper_upgrade_cost_bn(helper_id).to_int()


func is_helper_maxed(helper_id: String) -> bool:
	var cfg: Dictionary = _helpers_cfg.get(helper_id, {})
	if cfg.is_empty():
		return true
	return helper_level(helper_id) >= int(cfg.get("max_level", 5))


func get_helper_unlock_level(helper_id: String) -> int:
	var cfg: Dictionary = _helpers_cfg.get(helper_id, {})
	return maxi(1, int(cfg.get("unlock_level", cfg.get("intro_stage", 2))))


func is_helper_unlocked_for_level(helper_id: String) -> bool:
	return is_helper_unlocked(helper_id) or (get_player_level() >= get_helper_unlock_level(helper_id))


func buy_helper_upgrade(helper_id: String) -> bool:
	if not _helpers_cfg.has(helper_id):
		return false
	if not is_helper_unlocked_for_level(helper_id):
		return false
	if is_helper_maxed(helper_id):
		return false
	var cost_bn := helper_upgrade_cost_bn(helper_id)
	if not try_spend_bn(cost_bn):
		return false
	var prev_lvl: int = helper_level(helper_id)
	var new_lvl: int = prev_lvl + 1
	_helper_levels[helper_id] = new_lvl
	if helper_id == "delivery_rider":
		_unlocked_stations["delivery"] = true
	if prev_lvl == 0:
		_sync_helper_unlock_pads(helper_id)
	_recalculate_stats()
	_record_upgrade_purchased()
	helper_unlocked.emit(helper_id, new_lvl)
	mark_dirty()
	return true


func get_cleaner_speed_mult() -> float:
	return pow(0.92, float(helper_level("cleaner")))


func get_cleaner_tip_mult() -> float:
	return 1.0 + 0.05 * float(helper_level("cleaner"))


func get_patience_mult() -> float:
	return 1.0 + 0.20 * float(helper_level("tea_boy"))


func get_cashier_serve_mult() -> float:
	return pow(0.92, float(helper_level("cashier")))


func _sync_helper_unlock_pads(helper_id: String) -> void:
	for pid_var in _pads_cfg.keys():
		var pid: String = str(pid_var)
		var pcfg: Variant = _pads_cfg[pid_var]
		if pcfg is Dictionary and str((pcfg as Dictionary).get("helper_id", "")) == helper_id:
			if not bool(_completed_pads.get(pid, false)):
				_completed_pads[pid] = true
				_pad_paid[pid] = pad_cost_bn(pid)
				var st_unlock: String = str((pcfg as Dictionary).get("station_unlock", ""))
				if not st_unlock.is_empty():
					_unlocked_stations[st_unlock] = true
				pad_completed.emit(pid)


func is_decor_unlocked(stage_num: int, decor_id: String) -> bool:
	var key := "%d:%s" % [stage_num, decor_id]
	return bool(_unlocked_decor.get(key, false))


func get_decor_unlock_level(decor_id: String) -> int:
	var cfg: Dictionary = _decor_cfg.get(decor_id, {})
	return maxi(1, int(cfg.get("unlock_level", 1)))


func is_decor_unlocked_for_level(decor_id: String) -> bool:
	return get_player_level() >= get_decor_unlock_level(decor_id)


func decor_cash_cost_bn(stage_num: int, decor_id: String) -> BigNumberScript:
	var cfg: Dictionary = _decor_cfg.get(decor_id, {})
	if cfg.is_empty():
		return BigNumberScript.zero()
	var s: int = maxi(1, maxi(stage_num, max_stage_unlocked))
	var base_cost: float = float(cfg.get("cash_cost", 100)) * float(s)
	var scale: float = get_stage_cost_scale(s)
	var early_m: float = _get_early_cost_mult(cfg, s)
	return BigNumberScript.from_float(base_cost * scale * early_m).round5()


func decor_cash_cost(stage_num: int, decor_id: String) -> int:
	return decor_cash_cost_bn(stage_num, decor_id).to_int()


func buy_decor(stage_num: int, decor_id: String) -> bool:
	if stage_num < 1 or stage_num > get_max_stage_count():
		return false
	if not _decor_cfg.has(decor_id):
		return false
	if not is_decor_unlocked_for_level(decor_id):
		return false
	if is_decor_unlocked(stage_num, decor_id):
		return false
	var cfg: Dictionary = _decor_cfg[decor_id]
	var cost_bn := decor_cash_cost_bn(stage_num, decor_id)
	var token_cost: int = int(cfg.get("token_cost", 1))
	if not cash_bn.gte(cost_bn) or decor_tokens < token_cost:
		return false
	if not try_spend_bn(cost_bn):
		return false
	decor_tokens = maxi(0, decor_tokens - token_cost)
	var key := "%d:%s" % [stage_num, decor_id]
	_unlocked_decor[key] = true
	_recalculate_stats()
	_record_upgrade_purchased()
	decor_unlocked.emit(stage_num, decor_id)
	mark_dirty()
	return true


func get_decor_bonus_mult() -> float:
	var bonus: float = 0.0
	for key in _unlocked_decor.keys():
		if not bool(_unlocked_decor[key]):
			continue
		var parts: PackedStringArray = str(key).split(":")
		if parts.size() >= 2:
			var decor_id: String = parts[1]
			var cfg: Dictionary = _decor_cfg.get(decor_id, {})
			bonus += float(cfg.get("bonus", 0.02))
	return 1.0 + bonus


func pad_cost_bn(id: String) -> BigNumberScript:
	var cfg: Dictionary = _pads_cfg.get(id, {})
	var bn := BigNumberScript.from_variant(cfg.get("cost", 40))
	return bn if bn.is_positive() else BigNumberScript.from_int(40)


func pad_cost(id: String) -> int:
	return pad_cost_bn(id).to_int()


func complete_pad(id: String) -> void:
	if bool(_completed_pads.get(id, false)):
		return
	_completed_pads[id] = true
	_pad_paid[id] = pad_cost_bn(id)

	var cfg: Dictionary = _pads_cfg.get(id, {})

	var upgrade_id: String = str(cfg.get("upgrade_id", ""))
	if not upgrade_id.is_empty() and _upgrades_cfg.has(upgrade_id):
		if not is_upgrade_maxed(upgrade_id):
			_apply_upgrade(upgrade_id)

	var helper_id: String = str(cfg.get("helper_id", ""))
	if not helper_id.is_empty() and _helpers_cfg.has(helper_id):
		if not is_helper_maxed(helper_id):
			var new_hlvl: int = maxi(1, helper_level(helper_id) + 1)
			_helper_levels[helper_id] = new_hlvl
			helper_unlocked.emit(helper_id, new_hlvl)

	var st_id: String = str(cfg.get("station_id", ""))
	var st_axis: String = str(cfg.get("axis", ""))
	if not st_id.is_empty() and not st_axis.is_empty() and _stations_cfg.has(st_id):
		if not is_station_upgrade_maxed(st_id, st_axis):
			_apply_station_upgrade(st_id, st_axis)

	var st_unlock: String = str(cfg.get("station_unlock", ""))
	if not st_unlock.is_empty():
		_unlocked_stations[st_unlock] = true

	_recalculate_stats()
	if not upgrade_id.is_empty() or not helper_id.is_empty() or not st_id.is_empty() or not st_unlock.is_empty():
		_record_upgrade_purchased()
	else:
		_evaluate_missions()
	pad_completed.emit(id)

	if bool(cfg.get("is_transform", false)):
		var next_stage: int = int(cfg.get("next_stage", current_stage + 1))
		if next_stage > current_stage and next_stage <= get_max_stage_count():
			advance_stage()
			return

	mark_dirty()


func is_pad_completed(id: String) -> bool:
	return bool(_completed_pads.get(id, false))


func get_pad_label(id: String) -> String:
	var cfg: Dictionary = _pads_cfg.get(id, {})
	return str(cfg.get("label", ""))


func get_pad_paid_bn(id: String) -> BigNumberScript:
	if _pad_paid.has(id):
		return BigNumberScript.from_variant(_pad_paid[id])
	return BigNumberScript.zero()


func get_pad_paid(id: String) -> int:
	return get_pad_paid_bn(id).to_int()


func set_pad_paid_bn(id: String, paid: Variant) -> void:
	var paid_bn := BigNumberScript.from_variant(paid)
	var cost_bn := pad_cost_bn(id)
	if paid_bn.mantissa < 0.0:
		paid_bn = BigNumberScript.zero()
	elif paid_bn.gt(cost_bn):
		paid_bn = cost_bn
	_pad_paid[id] = paid_bn
	mark_dirty()


func set_pad_paid(id: String, paid: int) -> void:
	set_pad_paid_bn(id, paid)


func is_pad_soft_gate_met(id: String) -> bool:
	var cfg: Dictionary = _pads_cfg.get(id, {})
	var reqs_var: Variant = cfg.get("requires", [])
	if reqs_var is Array and not (reqs_var as Array).is_empty():
		if not are_requirements_met(reqs_var as Array):
			return false

	var req_var: Variant = cfg.get("requirement", {})
	if req_var is Dictionary and not (req_var as Dictionary).is_empty():
		return are_requirements_met([req_var])
	return true


func get_pad_requirement_text(id: String) -> String:
	if is_pad_soft_gate_met(id):
		return ""
	var cfg: Dictionary = _pads_cfg.get(id, {})
	var reqs_var: Variant = cfg.get("requires", [])
	if reqs_var is Array and not (reqs_var as Array).is_empty():
		var txt := get_missing_requirements_text(reqs_var as Array)
		if not txt.is_empty():
			return txt
	var req: Dictionary = cfg.get("requirement", {})
	var req_lvl: int = int(req.get("level", 1))
	return "يتطلب مستوى %s" % format_number(req_lvl)


func record_customer_served(_item_kind: String, _cash_earned: Variant = 0) -> void:
	_init_daily_goals_if_needed()
	_increment_daily_goal_by_id("serve_customers", 1)
	_increment_daily_goal_by_id("serve_items", 1)
	_mission_stage_customers[current_stage] = int(_mission_stage_customers.get(current_stage, 0)) + 1
	_mission_lifetime_customers += 1
	_evaluate_missions()
	mark_dirty()


func record_customers_served_batch(count: int) -> void:
	if count <= 0:
		return
	_init_daily_goals_if_needed()
	_increment_daily_goal_by_id("serve_customers", count)
	_increment_daily_goal_by_id("serve_items", count)
	_mission_stage_customers[current_stage] = int(_mission_stage_customers.get(current_stage, 0)) + count
	_mission_lifetime_customers += count
	_evaluate_missions()
	mark_dirty()


func record_delivery_completed() -> void:
	_init_daily_goals_if_needed()
	_increment_daily_goal_by_id("serve_customers", 1)
	_increment_daily_goal_by_id("serve_items", 1)
	_mission_stage_customers[current_stage] = int(_mission_stage_customers.get(current_stage, 0)) + 1
	_mission_lifetime_customers += 1
	_evaluate_missions()
	mark_dirty()


func get_daily_goals() -> Array:
	_init_daily_goals_if_needed()
	return _daily_goals.duplicate(true)


func claim_daily_goal(idx: int) -> bool:
	_init_daily_goals_if_needed()
	if idx < 0 or idx >= _daily_goals.size():
		return false
	var goal: Dictionary = _daily_goals[idx]
	if bool(goal.get("claimed", false)):
		return false
	if int(goal.get("progress", 0)) < int(goal.get("target", 1)):
		return false
	goal["claimed"] = true
	_daily_goals[idx] = goal

	var today: int = _current_day_index()
	if _last_daily_day == 0:
		_daily_streak = 1
		_last_daily_day = today
	elif today > _last_daily_day:
		var diff: int = today - _last_daily_day
		if diff <= 2:
			_daily_streak = mini(7, _daily_streak + 1)
		else:
			_daily_streak = 1
		_last_daily_day = today

	var streak_bonus: float = 1.0 + 0.1 * float(maxi(0, _daily_streak - 1))
	var reward_cash: int = int(round(float(goal.get("reward_cash", 50)) * streak_bonus))
	var reward_tokens: int = int(goal.get("reward_tokens", 1))
	decor_tokens += reward_tokens
	if reward_cash > 0:
		add_cash(reward_cash)
	daily_goals_updated.emit()
	mark_dirty()
	return true


func get_daily_streak() -> int:
	return _daily_streak


func trigger_rush_hour(duration_sec: float = 25.0) -> void:
	_rush_active = true
	_rush_remaining = maxf(1.0, duration_sec)
	_rush_mult = RUSH_DEFAULT_MULT
	_recalculate_stats()
	rush_hour_changed.emit(true, _rush_remaining, _rush_mult)


func is_rush_hour_active() -> bool:
	return _rush_active


func get_rush_multiplier() -> float:
	return _rush_mult if _rush_active else 1.0


func get_pending_offline_cash() -> int:
	return _pending_offline_cash


func get_pending_offline_cash_bn() -> BigNumberScript:
	return _pending_offline_cash_bn.clone()


func get_pending_offline_elapsed() -> int:
	return _pending_offline_elapsed


func claim_offline_earnings(doubled: bool = false) -> int:
	var payout_bn := _pending_offline_cash_bn.mul_float(2.0 if doubled else 1.0)
	var payout: int = payout_bn.to_int()
	_pending_offline_cash_bn = BigNumberScript.zero()
	_pending_offline_cash = 0
	_pending_offline_elapsed = 0
	if payout_bn.is_positive():
		add_cash_bn(payout_bn)
		save_game()
	return payout


func debug_simulate_offline(seconds: int) -> int:
	var amount_bn := _calculate_offline_earnings_bn(seconds)
	_pending_offline_cash_bn = amount_bn
	_pending_offline_cash = amount_bn.to_int()
	_pending_offline_elapsed = maxi(0, seconds)
	if _pending_offline_cash > 0:
		offline_earnings_ready.emit(_pending_offline_cash, _pending_offline_elapsed)
	return _pending_offline_cash


func can_prestige() -> bool:
	return max_stage_unlocked >= 7


func get_prestige_reward() -> int:
	if not can_prestige():
		return 0
	var divisor := BigNumberScript.from_float(maxf(1.0, _prestige_star_divisor))
	var ratio := lifetime_earnings_bn.div(divisor)
	var earned_total: int = int(floor(_prestige_star_coeff * ratio.sqrt_bn().to_float()))
	return maxi(0, earned_total - total_stars_earned)


func prestige_perk_level(perk_id: String) -> int:
	return int(_prestige_perks.get(perk_id, 0))


func get_prestige_multiplier() -> float:
	var star_mult: float = 1.0 + _prestige_star_bonus * float(total_stars_earned)
	var perk_lvl: int = prestige_perk_level("income_boost")
	return star_mult * (1.0 + 0.15 * float(perk_lvl))


func get_prestige_generation_info(gen_num: int = -1) -> Dictionary:
	var target_gen: int = (prestige_count + 1) if gen_num < 0 else gen_num
	target_gen = clampi(target_gen, 1, maxi(1, _prestige_generations_cfg.size()))
	if target_gen - 1 >= 0 and target_gen - 1 < _prestige_generations_cfg.size():
		var entry: Variant = _prestige_generations_cfg[target_gen - 1]
		if entry is Dictionary:
			return (entry as Dictionary).duplicate(true)
	return {"generation": target_gen, "title": "الجيل %s" % format_number(target_gen), "description": ""}


func buy_prestige_perk(perk_id: String) -> bool:
	if not _prestige_perks_cfg.has(perk_id):
		return false
	var cfg: Dictionary = _prestige_perks_cfg[perk_id]
	var max_lvl: int = int(cfg.get("max_level", 1))
	var cur_lvl: int = prestige_perk_level(perk_id)
	if cur_lvl >= max_lvl:
		return false
	var star_cost: int = int(cfg.get("star_cost", 1))
	if prestige_currency < star_cost:
		return false
	prestige_currency -= star_cost
	_prestige_perks[perk_id] = cur_lvl + 1
	_recalculate_stats()
	save_game()
	return true


func do_prestige() -> bool:
	if not can_prestige():
		return false
	var reward: int = get_prestige_reward()
	prestige_count += 1
	total_stars_earned += reward
	prestige_currency += reward

	current_stage = 1
	max_stage_unlocked = 1
	_stage_name = str(get_stage_config(1).get("name", "عربية الفول"))
	cash_bn = BigNumberScript.zero()
	_sync_cash_int()
	_pending_offline_cash_bn = BigNumberScript.zero()
	_pending_offline_cash = 0
	_pending_offline_elapsed = 0

	_completed_pads.clear()
	_pad_paid.clear()
	_station_levels.clear()
	_helper_levels.clear()
	_unlocked_stations.clear()
	_unlocked_conveyors.clear()
	_branch_passive_cash.clear()
	_completed_sub_upgrades.clear()
	_clear_missions_state()

	_upgrade_levels.clear()
	for id in _upgrades_cfg.keys():
		if not _is_specialty_upgrade(str(id)):
			_upgrade_levels[str(id)] = 1

	if prestige_perk_level("start_helper") > 0:
		_helper_levels["shop_boy"] = 1

	_recalculate_stats()
	prestige_completed.emit(prestige_count, get_prestige_multiplier())
	cash_changed.emit(cash)
	stage_changed.emit(current_stage, _stage_name, true)
	save_game()
	return true


func get_branch_passive_cash_bn(stage_num: int) -> BigNumberScript:
	if _branch_passive_cash.has(stage_num):
		return BigNumberScript.from_variant(_branch_passive_cash[stage_num])
	return BigNumberScript.zero()


func get_branch_passive_cash(stage_num: int) -> int:
	return get_branch_passive_cash_bn(stage_num).to_int()


func collect_branch_passive_cash(stage_num: int) -> int:
	var amount_bn := get_branch_passive_cash_bn(stage_num)
	if not amount_bn.is_positive():
		return 0
	var amount_int: int = amount_bn.to_int()
	_branch_passive_cash[stage_num] = BigNumberScript.zero()
	add_cash_bn(amount_bn)
	mark_dirty()
	return amount_int


func get_character_presets() -> Array[Dictionary]:
	return CHARACTER_PRESETS.duplicate(true)


func get_skin_presets() -> Array[Dictionary]:
	return SKIN_PRESETS.duplicate(true)


func get_outfit_presets() -> Array[Dictionary]:
	return OUTFIT_PRESETS.duplicate(true)


func set_player_name(new_name: String) -> void:
	var cleaned: String = new_name.strip_edges()
	if cleaned.is_empty():
		cleaned = "المعلم"
	if cleaned.length() > 20:
		cleaned = cleaned.substr(0, 20)
	if cleaned == player_name:
		return
	player_name = cleaned
	mark_dirty()
	character_customized.emit(player_character, player_skin, player_outfit, player_name)


func set_player_character(char_id: String) -> void:
	if not _is_valid_preset_id(CHARACTER_PRESETS, char_id):
		return
	if char_id == player_character:
		return
	player_character = char_id
	mark_dirty()
	character_customized.emit(player_character, player_skin, player_outfit, player_name)


func set_player_skin(skin_id: String) -> void:
	if not _is_valid_preset_id(SKIN_PRESETS, skin_id):
		return
	if skin_id == player_skin:
		return
	player_skin = skin_id
	mark_dirty()
	character_customized.emit(player_character, player_skin, player_outfit, player_name)


func set_player_outfit(outfit_id: String) -> void:
	if not _is_valid_preset_id(OUTFIT_PRESETS, outfit_id):
		return
	if outfit_id == player_outfit:
		return
	player_outfit = outfit_id
	mark_dirty()
	character_customized.emit(player_character, player_skin, player_outfit, player_name)


func _is_valid_preset_id(presets: Array[Dictionary], target_id: String) -> bool:
	for entry in presets:
		if str(entry.get("id", "")) == target_id:
			return true
	return false


func notify_stack(kind: String, count: int) -> void:
	_last_stack_kind = kind
	_last_stack_count = count
	stack_changed.emit(kind, count, carry_capacity)


func notify_order(remaining: int) -> void:
	order_changed.emit(remaining)


func save_game() -> bool:
	var serialized_pad_paid := {}
	for k in _pad_paid.keys():
		serialized_pad_paid[str(k)] = BigNumberScript.from_variant(_pad_paid[k]).to_save_string()

	var serialized_branch := {}
	for s_key in _branch_passive_cash.keys():
		serialized_branch[str(s_key)] = BigNumberScript.from_variant(_branch_passive_cash[s_key]).to_save_string()

	var serialized_m_cash := {}
	for ms_key in _mission_stage_cash_earned.keys():
		serialized_m_cash[str(ms_key)] = BigNumberScript.from_variant(_mission_stage_cash_earned[ms_key]).to_save_string()

	var serialized_m_cust := {}
	for mc_key in _mission_stage_customers.keys():
		serialized_m_cust[str(mc_key)] = int(_mission_stage_customers[mc_key])

	var serialized_m_ups := {}
	for mu_key in _mission_stage_upgrades_bought.keys():
		serialized_m_ups[str(mu_key)] = int(_mission_stage_upgrades_bought[mu_key])

	var data := {
		"save_version": SAVE_VERSION,
		"progress_started": true,
		"cash": cash_bn.to_save_string(),
		"lifetime_earnings": lifetime_earnings_bn.to_save_string(),
		"total_stars_earned": total_stars_earned,
		"current_stage": current_stage,
		"max_stage_unlocked": max_stage_unlocked,
		"upgrade_levels": _upgrade_levels,
		"completed_sub_upgrades": _completed_sub_upgrades,
		"station_levels": _station_levels,
		"helper_levels": _helper_levels,
		"unlocked_stations": _unlocked_stations,
		"unlocked_conveyors": _unlocked_conveyors,
		"unlocked_decor": _unlocked_decor,
		"decor_tokens": decor_tokens,
		"prestige_count": prestige_count,
		"prestige_currency": prestige_currency,
		"prestige_perks": _prestige_perks,
		"completed_pads": _completed_pads,
		"pad_paid": serialized_pad_paid,
		"daily_goals": _daily_goals,
		"daily_streak": _daily_streak,
		"last_daily_day": _last_daily_day,
		"last_goals_day": _last_goals_day,
		"missions_state": {
			"completed": _completed_missions,
			"claimed": _claimed_missions,
			"stage_customers": serialized_m_cust,
			"lifetime_customers": _mission_lifetime_customers,
			"stage_upgrades_bought": serialized_m_ups,
			"lifetime_upgrades_bought": _mission_lifetime_upgrades_bought,
			"stage_cash_earned": serialized_m_cash,
		},
		"branch_passive_cash": serialized_branch,
		"character": {
			"name": player_name,
			"character": player_character,
			"skin": player_skin,
			"outfit": player_outfit,
		},
		"last_save_unix_time": int(Time.get_unix_time_from_system()),
	}
	var json_text: String = JSON.stringify(data)
	var tmp_file := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if tmp_file == null:
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file = null

	if not FileAccess.file_exists(SAVE_TMP_PATH):
		return false

	# Keep previous valid save in save.bak.json unless we are preserving a corrupt save backup
	if FileAccess.file_exists(SAVE_PATH) and not _corrupt_backup_saved:
		var prev_file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if prev_file != null:
			var prev_text := prev_file.get_as_text()
			prev_file = null
			if not prev_text.strip_edges().is_empty():
				var bak_file := FileAccess.open(SAVE_BAK_PATH, FileAccess.WRITE)
				if bak_file != null:
					bak_file.store_string(prev_text)
					bak_file.flush()

	var abs_tmp: String = ProjectSettings.globalize_path(SAVE_TMP_PATH)
	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var rename_err: int = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(abs_save)
		rename_err = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		var direct := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct == null:
			return false
		direct.store_string(json_text)
		direct.flush()
		if FileAccess.file_exists(SAVE_TMP_PATH):
			DirAccess.remove_absolute(abs_tmp)

	_corrupt_backup_saved = false
	_save_write_count += 1
	_save_dirty = false
	_save_accum = 0.0
	return true


func load_game(defer_offline_popup: bool = false) -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var raw: String = file.get_as_text()
	file = null
	if raw.strip_edges().is_empty():
		return false
	var json := JSON.new()
	if json.parse(raw) != OK or not (json.data is Dictionary):
		_backup_corrupt_save(raw)
		return false
	var data: Dictionary = json.data
	if data.is_empty():
		_backup_corrupt_save(raw)
		return false
	var ver: int = int(data.get("save_version", data.get("version", 1)))
	if ver < 1 or ver > SAVE_VERSION:
		_backup_corrupt_save(raw)
		return false
	var max_stages: int = get_max_stage_count()

	_pending_offline_cash = 0
	_pending_offline_cash_bn = BigNumberScript.zero()
	_pending_offline_elapsed = 0
	_rush_active = false
	_rush_remaining = 0.0
	_rush_mult = 1.0
	_rush_cooldown = RUSH_COOLDOWN_SEC

	if data.has("cash"):
		cash_bn = BigNumberScript.from_variant(data["cash"])
		if cash_bn.mantissa < 0.0:
			cash_bn = BigNumberScript.zero()
		_sync_cash_int()
	else:
		cash_bn = BigNumberScript.zero()
		_sync_cash_int()

	if data.has("current_stage"):
		current_stage = clampi(int(data["current_stage"]), 1, max_stages)
	else:
		current_stage = 1
	if data.has("max_stage_unlocked"):
		max_stage_unlocked = clampi(int(data["max_stage_unlocked"]), current_stage, max_stages)
	else:
		max_stage_unlocked = maxi(1, current_stage)
	_stage_name = str(get_stage_config(current_stage).get("name", "عربية الفول"))

	_upgrade_levels.clear()
	for id in _upgrades_cfg.keys():
		var k := str(id)
		if not _is_specialty_upgrade(k):
			_upgrade_levels[k] = 1
	_completed_sub_upgrades.clear()
	_station_levels.clear()
	_helper_levels.clear()
	_unlocked_stations.clear()
	_unlocked_conveyors.clear()
	_unlocked_decor.clear()
	_prestige_perks.clear()
	_completed_pads.clear()
	_pad_paid.clear()
	_branch_passive_cash.clear()
	_clear_missions_state()

	if data.has("upgrade_levels") and data["upgrade_levels"] is Dictionary:
		var saved_levels: Dictionary = data["upgrade_levels"]
		for key in saved_levels.keys():
			var k := str(key)
			var min_lvl := 0 if _is_specialty_upgrade(k) else 1
			_upgrade_levels[k] = maxi(min_lvl, int(saved_levels[key]))

	if data.has("completed_sub_upgrades") and data["completed_sub_upgrades"] is Dictionary:
		var saved_sub: Dictionary = data["completed_sub_upgrades"]
		for key in saved_sub.keys():
			if bool(saved_sub[key]):
				_completed_sub_upgrades[str(key)] = true

	if data.has("station_levels") and data["station_levels"] is Dictionary:
		var saved_st: Dictionary = data["station_levels"]
		for key in saved_st.keys():
			_station_levels[str(key)] = maxi(1, int(saved_st[key]))

	if data.has("helper_levels") and data["helper_levels"] is Dictionary:
		var saved_hl: Dictionary = data["helper_levels"]
		for key in saved_hl.keys():
			_helper_levels[str(key)] = maxi(0, int(saved_hl[key]))

	if data.has("unlocked_stations") and data["unlocked_stations"] is Dictionary:
		_unlocked_stations = (data["unlocked_stations"] as Dictionary).duplicate()

	if data.has("unlocked_conveyors") and data["unlocked_conveyors"] is Dictionary:
		var saved_conv: Dictionary = data["unlocked_conveyors"]
		for key in saved_conv.keys():
			if bool(saved_conv[key]):
				_unlocked_conveyors[str(key)] = true

	if data.has("unlocked_decor") and data["unlocked_decor"] is Dictionary:
		_unlocked_decor = (data["unlocked_decor"] as Dictionary).duplicate()

	decor_tokens = maxi(0, int(data.get("decor_tokens", 0)))
	prestige_count = maxi(0, int(data.get("prestige_count", 0)))
	prestige_currency = maxi(0, int(data.get("prestige_currency", 0)))
	if data.has("prestige_perks") and data["prestige_perks"] is Dictionary:
		var saved_pp: Dictionary = data["prestige_perks"]
		for key in saved_pp.keys():
			_prestige_perks[str(key)] = maxi(0, int(saved_pp[key]))

	if data.has("lifetime_earnings"):
		lifetime_earnings_bn = BigNumberScript.from_variant(data["lifetime_earnings"])
		if lifetime_earnings_bn.mantissa < 0.0:
			lifetime_earnings_bn = BigNumberScript.zero()
	else:
		lifetime_earnings_bn = cash_bn.clone()

	if data.has("total_stars_earned"):
		total_stars_earned = maxi(0, int(data["total_stars_earned"]))
	else:
		total_stars_earned = maxi(0, prestige_currency)

	if data.has("completed_pads") and data["completed_pads"] is Dictionary:
		_completed_pads = (data["completed_pads"] as Dictionary).duplicate()
	if data.has("pad_paid") and data["pad_paid"] is Dictionary:
		var saved_paid: Dictionary = data["pad_paid"]
		for key in saved_paid.keys():
			var paid_bn := BigNumberScript.from_variant(saved_paid[key])
			if paid_bn.mantissa < 0.0:
				paid_bn = BigNumberScript.zero()
			_pad_paid[str(key)] = paid_bn

	_daily_streak = maxi(0, int(data.get("daily_streak", 0)))
	_last_daily_day = maxi(0, int(data.get("last_daily_day", 0)))
	_last_goals_day = maxi(0, int(data.get("last_goals_day", 0)))
	if data.has("daily_goals") and data["daily_goals"] is Array:
		_daily_goals = (data["daily_goals"] as Array).duplicate(true)
	else:
		_daily_goals.clear()
	_init_daily_goals_if_needed()

	if data.has("branch_passive_cash") and data["branch_passive_cash"] is Dictionary:
		var saved_bp: Dictionary = data["branch_passive_cash"]
		for key in saved_bp.keys():
			var bn_val := BigNumberScript.from_variant(saved_bp[key])
			if bn_val.mantissa < 0.0:
				bn_val = BigNumberScript.zero()
			_branch_passive_cash[int(key)] = bn_val

	if data.has("missions_state") and data["missions_state"] is Dictionary:
		var ms: Dictionary = data["missions_state"]
		if ms.has("completed") and ms["completed"] is Dictionary:
			for mk in (ms["completed"] as Dictionary).keys():
				if bool((ms["completed"] as Dictionary)[mk]):
					_completed_missions[str(mk)] = true
		if ms.has("claimed") and ms["claimed"] is Dictionary:
			for mk2 in (ms["claimed"] as Dictionary).keys():
				if bool((ms["claimed"] as Dictionary)[mk2]):
					_claimed_missions[str(mk2)] = true
		if ms.has("stage_customers") and ms["stage_customers"] is Dictionary:
			for sk in (ms["stage_customers"] as Dictionary).keys():
				_mission_stage_customers[int(sk)] = maxi(0, int((ms["stage_customers"] as Dictionary)[sk]))
		_mission_lifetime_customers = maxi(0, int(ms.get("lifetime_customers", 0)))
		if ms.has("stage_upgrades_bought") and ms["stage_upgrades_bought"] is Dictionary:
			for sk2 in (ms["stage_upgrades_bought"] as Dictionary).keys():
				_mission_stage_upgrades_bought[int(sk2)] = maxi(0, int((ms["stage_upgrades_bought"] as Dictionary)[sk2]))
		_mission_lifetime_upgrades_bought = maxi(0, int(ms.get("lifetime_upgrades_bought", 0)))
		if ms.has("stage_cash_earned") and ms["stage_cash_earned"] is Dictionary:
			for sk3 in (ms["stage_cash_earned"] as Dictionary).keys():
				var e_bn := BigNumberScript.from_variant((ms["stage_cash_earned"] as Dictionary)[sk3])
				if e_bn.mantissa < 0.0:
					e_bn = BigNumberScript.zero()
				_mission_stage_cash_earned[int(sk3)] = e_bn
		_sync_mission_progress_sigs()

	player_name = "المعلم"
	player_character = "moallem"
	player_skin = "warm"
	player_outfit = "classic"
	if data.has("character") and data["character"] is Dictionary:
		var ch: Dictionary = data["character"]
		var saved_name: String = str(ch.get("name", "المعلم")).strip_edges()
		player_name = saved_name if not saved_name.is_empty() else "المعلم"
		var saved_char: String = str(ch.get("character", "moallem"))
		player_character = saved_char if _is_valid_preset_id(CHARACTER_PRESETS, saved_char) else "moallem"
		var saved_skin: String = str(ch.get("skin", "warm"))
		player_skin = saved_skin if _is_valid_preset_id(SKIN_PRESETS, saved_skin) else "warm"
		var saved_outfit: String = str(ch.get("outfit", "classic"))
		player_outfit = saved_outfit if _is_valid_preset_id(OUTFIT_PRESETS, saved_outfit) else "classic"

	_recalculate_stats()
	rush_hour_changed.emit(false, 0.0, 1.0)
	game_loaded.emit()
	cash_changed.emit(cash)
	stage_changed.emit(current_stage, _stage_name, false)
	character_customized.emit(player_character, player_skin, player_outfit, player_name)
	daily_goals_updated.emit()

	if data.has("last_save_unix_time"):
		var last_ts: int = int(data["last_save_unix_time"])
		var now_ts: int = int(Time.get_unix_time_from_system())
		var elapsed: int = maxi(0, now_ts - last_ts)
		if elapsed >= 60:
			var amount_bn := _calculate_offline_earnings_bn(elapsed)
			if amount_bn.is_positive():
				_pending_offline_cash_bn = amount_bn
				_pending_offline_cash = amount_bn.to_int()
				_pending_offline_elapsed = mini(elapsed, _get_offline_cap_seconds())
				if not defer_offline_popup and not _in_main_menu:
					offline_earnings_ready.emit.call_deferred(_pending_offline_cash, _pending_offline_elapsed)

	if ver < SAVE_VERSION:
		save_game()
	else:
		_save_dirty = false
		_save_accum = 0.0
	return true


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	_completed_pads.clear()
	_pad_paid.clear()
	_station_levels.clear()
	_helper_levels.clear()
	_unlocked_stations.clear()
	_unlocked_conveyors.clear()
	_unlocked_decor.clear()
	_prestige_perks.clear()
	_branch_passive_cash.clear()
	_completed_sub_upgrades.clear()
	_clear_missions_state()
	_daily_goals.clear()
	_daily_streak = 0
	_last_daily_day = 0
	_last_goals_day = 0
	_pending_offline_cash = 0
	_pending_offline_cash_bn = BigNumberScript.zero()
	_pending_offline_elapsed = 0
	_rush_active = false
	_rush_remaining = 0.0
	_rush_mult = 1.0
	_rush_cooldown = RUSH_COOLDOWN_SEC
	_save_dirty = false
	_save_accum = 0.0

	current_stage = 1
	max_stage_unlocked = 1
	decor_tokens = 0
	prestige_count = 0
	prestige_currency = 0
	total_stars_earned = 0
	cash_bn = BigNumberScript.zero()
	lifetime_earnings_bn = BigNumberScript.zero()
	_sync_cash_int()

	player_name = "المعلم"
	player_character = "moallem"
	player_skin = "warm"
	player_outfit = "classic"

	_upgrade_levels = {
		"capacity": 1,
		"bakery_speed": 1,
		"production_speed": 1,
		"speed": 1,
		"collect_radius": 1,
		"more_customers": 1,
		"tool_power": 1,
	}

	_last_stack_kind = ""
	_last_stack_count = 0

	_load_economy()
	_init_daily_goals_if_needed()
	_recalculate_stats()
	rush_hour_changed.emit(false, 0.0, 1.0)
	game_reset.emit()
	cash_changed.emit(cash)
	stack_changed.emit(_last_stack_kind, _last_stack_count, carry_capacity)
	stage_changed.emit(current_stage, _stage_name, false)
	character_customized.emit(player_character, player_skin, player_outfit, player_name)
	daily_goals_updated.emit()


static func format_number(value: Variant) -> String:
	return BigNumberScript.from_variant(value).format()


func _apply_upgrade(id: String) -> void:
	var new_level: int = upgrade_level(id) + 1
	_upgrade_levels[id] = new_level
	_recalculate_stats()
	upgrade_changed.emit(id, new_level)


func _apply_station_upgrade(station_id: String, axis: String) -> void:
	var key := _station_axis_key(station_id, axis)
	var new_lvl: int = station_level(station_id, axis) + 1
	_station_levels[key] = new_lvl
	_recalculate_stats()
	station_upgraded.emit(station_id, axis, new_lvl)


func _recalculate_stats() -> void:
	var cap_step: int = int(_upgrades_cfg.get("capacity", {}).get("step", 2))
	var spd_step: float = float(_upgrades_cfg.get("speed", {}).get("step", 0.4))
	var rad_step: float = float(_upgrades_cfg.get("collect_radius", {}).get("step", 0.25))
	var pow_step: float = float(_upgrades_cfg.get("tool_power", {}).get("step", 0.2))
	var bakery_step: float = float(_upgrades_cfg.get("bakery_speed", {}).get("step", 0.5))
	var prod_step: float = float(_upgrades_cfg.get("production_speed", {}).get("step", 0.4))

	carry_capacity = _base_carry_capacity + (upgrade_level("capacity") - 1) * cap_step
	player_speed = _base_player_speed + float(upgrade_level("speed") - 1) * spd_step
	collect_radius = _base_collect_radius + float(upgrade_level("collect_radius") - 1) * rad_step
	tool_power = _base_tool_power + float(upgrade_level("tool_power") - 1) * pow_step

	var tool_speed_mult: float = 1.0 + maxf(0.0, tool_power - 1.0) * 0.5
	var mgr_bakery_mult: float = pow(0.92, float(helper_level("manager_bakery")))
	var mgr_cart_mult: float = pow(0.92, float(helper_level("manager_cart")))
	var cook_mult: float = pow(0.92, float(helper_level("cook")))
	var fryer_chef_mult: float = pow(0.92, float(helper_level("fryer_chef")))

	var bakery_mult: float = 1.0 + float(upgrade_level("bakery_speed") - 1) * bakery_step
	var bakery_st_mult: float = pow(0.94, float(station_level("bakery", "speed") - 1))
	bakery_interval = maxf(_min_bakery_interval * 0.6, (_base_bakery_interval / maxf(0.1, bakery_mult)) * bakery_st_mult * mgr_bakery_mult)
	bakery_capacity = _base_bakery_capacity + (station_level("bakery", "capacity") - 1) * 2

	var prod_mult: float = (1.0 + float(upgrade_level("production_speed") - 1) * prod_step) * tool_speed_mult
	var assembly_st_mult: float = pow(0.94, float(station_level("assembly", "speed") - 1))
	var taameya_st_mult: float = pow(0.94, float(station_level("taameya", "speed") - 1))
	assembly_time = maxf(_min_assembly_time * 0.5, (_base_assembly_time / maxf(0.1, prod_mult)) * assembly_st_mult * mgr_cart_mult * cook_mult)
	taameya_interval = maxf(_min_taameya_interval * 0.5, (_base_taameya_interval / maxf(0.1, prod_mult)) * taameya_st_mult * fryer_chef_mult)

	var assembly_cap_bonus: int = station_level("assembly", "capacity") - 1
	assembly_max_bread = _base_assembly_max_bread + assembly_cap_bonus
	assembly_max_taameya = _base_assembly_max_taameya + assembly_cap_bonus
	assembly_max_tray = _base_assembly_max_tray + assembly_cap_bonus

	sandwich_price = get_item_price("sandwich")


func _get_stage_growth_g(stage_num: int) -> float:
	return float(get_stage_config(stage_num).get("growth_g", 1.35))


func _is_specialty_upgrade(id: String) -> bool:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	return cfg.has("price_bonus")


func _station_axis_key(station_id: String, axis: String) -> String:
	return "%s:%s" % [station_id, axis]


func _station_for_item(item_kind: String) -> String:
	match item_kind:
		"bread":
			return "bakery"
		"taameya":
			return "taameya"
		"sandwich":
			return "assembly"
		"potato":
			return "potato"
		"egg":
			return "egg"
		"pickles":
			return "pickles"
		"platter":
			return "platter"
	return "assembly"


func _has_any_helper_or_manager() -> bool:
	for k in _helper_levels.keys():
		if int(_helper_levels[k]) > 0:
			return true
	return false


func _get_offline_cap_seconds() -> int:
	var bonus_hours: int = mini(2, prestige_perk_level("offline_cap"))
	return (2 + bonus_hours) * 3600


func _calculate_offline_earnings_bn(seconds: int) -> BigNumberScript:
	if seconds <= 0 or not _has_any_helper_or_manager():
		return BigNumberScript.zero()
	var capped_sec: int = mini(seconds, _get_offline_cap_seconds())
	var stage_cfg: Dictionary = get_stage_config(current_stage)
	var k_rate: float = float(stage_cfg.get("income_rate_k", 1.0))
	var price_mult: float = get_stage_price_mult(current_stage)
	var total_helper_lvls: int = 0
	for k in _helper_levels.keys():
		total_helper_lvls += int(_helper_levels[k])
	var helper_factor: float = clampf(0.30 + 0.04 * float(total_helper_lvls), 0.30, 0.50)
	var per_sec: float = k_rate * price_mult * helper_factor * get_prestige_multiplier()
	var total_bn := BigNumberScript.from_float(per_sec * float(capped_sec))
	return BigNumberScript.max_bn(BigNumberScript.from_int(1), total_bn.floor_bn())


func _calculate_offline_earnings(seconds: int) -> int:
	return _calculate_offline_earnings_bn(seconds).to_int()


func _tick_branch_passive_income(seconds: int) -> void:
	if seconds <= 0:
		return
	var max_stages: int = get_max_stage_count()
	for s in range(7, max_stages + 1):
		if s > max_stage_unlocked or s == current_stage:
			continue
		var mgr_id := "branch_manager_%d" % s
		var mgr_lvl: int = helper_level(mgr_id)
		if mgr_lvl <= 0:
			continue
		var stage_cfg: Dictionary = get_stage_config(s)
		var k_rate: float = float(stage_cfg.get("income_rate_k", 2.4))
		var price_mult: float = get_stage_price_mult(s)
		var per_sec: float = k_rate * price_mult * 0.35 * (1.0 + 0.25 * float(mgr_lvl - 1)) * get_prestige_multiplier()
		var gain_bn := BigNumberScript.max_bn(BigNumberScript.from_int(1), BigNumberScript.from_float(per_sec).floor_bn()).mul_float(float(seconds))
		var cur_bn := get_branch_passive_cash_bn(s)
		_branch_passive_cash[s] = cur_bn.add(gain_bn)


func _current_day_index() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


func _init_daily_goals_if_needed() -> void:
	var today: int = _current_day_index()
	if _daily_goals.size() == 3 and _last_goals_day == today:
		return
	_last_goals_day = today
	var s: int = maxi(1, current_stage)
	var pmult: float = get_stage_price_mult(s)
	var cash_target: int = maxi(150, int(round(150.0 * pmult)))
	_daily_goals = [
		{
			"id": "serve_customers",
			"label": "خدمة %s زبائن" % format_number(5 * s),
			"target": 5 * s,
			"progress": 0,
			"reward_cash": maxi(45, int(round(45.0 * pmult))),
			"reward_tokens": 1,
			"claimed": false,
		},
		{
			"id": "earn_cash",
			"label": "جمع %s عملة" % format_number(cash_target),
			"target": cash_target,
			"progress": 0,
			"reward_cash": maxi(75, int(round(75.0 * pmult))),
			"reward_tokens": 2,
			"claimed": false,
		},
		{
			"id": "serve_items",
			"label": "تقديم %s طلب" % format_number(15 * s),
			"target": 15 * s,
			"progress": 0,
			"reward_cash": maxi(120, int(round(120.0 * pmult))),
			"reward_tokens": 2,
			"claimed": false,
		},
	]


func _increment_daily_goal_by_id(goal_id: String, delta: int) -> void:
	if delta <= 0:
		return
	_init_daily_goals_if_needed()
	var changed: bool = false
	for i in range(_daily_goals.size()):
		var g: Dictionary = _daily_goals[i]
		if str(g.get("id", "")) == goal_id and not bool(g.get("claimed", false)):
			var tgt: int = int(g.get("target", 1))
			var prev: int = int(g.get("progress", 0))
			var next_p: int = mini(tgt, prev + delta)
			if next_p != prev:
				g["progress"] = next_p
				_daily_goals[i] = g
				changed = true
	if changed:
		daily_goals_updated.emit()


func _load_economy() -> void:
	_set_default_economy()
	if not FileAccess.file_exists(ECONOMY_PATH):
		return
	var file := FileAccess.open(ECONOMY_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	var cfg: Dictionary = parsed

	cash_bn = BigNumberScript.from_variant(cfg.get("starting_cash", 0))
	_sync_cash_int()
	sandwich_price = int(cfg.get("sandwich_price", 15))
	_base_carry_capacity = int(cfg.get("base_carry_capacity", 10))
	_base_player_speed = float(cfg.get("base_player_speed", 4.2))
	_base_collect_radius = float(cfg.get("base_collect_radius", 2.0))
	_base_tool_power = float(cfg.get("base_tool_power", 1.0))

	var t_cfg_var: Variant = cfg.get("economy_tuning_placeholders", cfg.get("economy_tuning", null))
	if t_cfg_var is Dictionary:
		var t_cfg: Dictionary = t_cfg_var
		_income_slope_a = float(t_cfg.get("income_slope_a", 0.08))
		if t_cfg.has("milestones") and t_cfg["milestones"] is Array:
			_milestones_cfg = (t_cfg["milestones"] as Array).duplicate(true)
		_prestige_star_divisor = float(t_cfg.get("prestige_star_divisor", 5000000.0))
		_prestige_star_coeff = float(t_cfg.get("prestige_star_coeff", 3.0))
		_prestige_star_bonus = float(t_cfg.get("prestige_star_bonus_per_star", 0.10))
		_final_pad_station_gate_share = float(t_cfg.get("final_pad_station_gate_share", 0.6))
		if t_cfg.has("stage_cost_scale") and t_cfg["stage_cost_scale"] is Array:
			_stage_cost_scale = (t_cfg["stage_cost_scale"] as Array).duplicate()
		if t_cfg.has("stage_cost_growth_r") and t_cfg["stage_cost_growth_r"] is Array:
			_stage_cost_growth_r = (t_cfg["stage_cost_growth_r"] as Array).duplicate()
		if t_cfg.has("stage_price_mult") and t_cfg["stage_price_mult"] is Array:
			_stage_price_mult = (t_cfg["stage_price_mult"] as Array).duplicate()

	if cfg.has("prestige_generations") and cfg["prestige_generations"] is Array:
		_prestige_generations_cfg = (cfg["prestige_generations"] as Array).duplicate(true)

	if cfg.has("items") and cfg["items"] is Dictionary:
		_items_cfg = (cfg["items"] as Dictionary).duplicate(true)
		if _items_cfg.has("bread") and _items_cfg["bread"] is Dictionary:
			bread_value = int((_items_cfg["bread"] as Dictionary).get("value", 3))
		if _items_cfg.has("taameya") and _items_cfg["taameya"] is Dictionary:
			taameya_value = int((_items_cfg["taameya"] as Dictionary).get("value", 5))
		if _items_cfg.has("sandwich") and _items_cfg["sandwich"] is Dictionary:
			sandwich_price = int((_items_cfg["sandwich"] as Dictionary).get("value", sandwich_price))

	if cfg.has("bakery") and cfg["bakery"] is Dictionary:
		var b_cfg: Dictionary = cfg["bakery"]
		_base_bakery_interval = float(b_cfg.get("base_interval", 2.2))
		_min_bakery_interval = float(b_cfg.get("min_interval", 0.45))
		_base_bakery_capacity = maxi(1, int(b_cfg.get("capacity", 6)))
		bakery_capacity = _base_bakery_capacity
		bakery_initial_bread = clampi(int(b_cfg.get("initial_bread", 1)), 0, bakery_capacity)

	if cfg.has("assembly") and cfg["assembly"] is Dictionary:
		var a_cfg: Dictionary = cfg["assembly"]
		_base_assembly_time = float(a_cfg.get("base_cook_time", 0.85))
		_min_assembly_time = float(a_cfg.get("min_cook_time", 0.25))
		_base_assembly_max_bread = maxi(1, int(a_cfg.get("max_bread_buffer", 12)))
		_base_assembly_max_taameya = maxi(1, int(a_cfg.get("max_taameya_buffer", 12)))
		_base_assembly_max_tray = maxi(1, int(a_cfg.get("max_output_tray", 12)))
		assembly_max_bread = _base_assembly_max_bread
		assembly_max_taameya = _base_assembly_max_taameya
		assembly_max_tray = _base_assembly_max_tray

	if cfg.has("taameya_fryer") and cfg["taameya_fryer"] is Dictionary:
		var tf_cfg: Dictionary = cfg["taameya_fryer"]
		_base_taameya_interval = float(tf_cfg.get("base_pickup_interval", 0.24))
		_min_taameya_interval = float(tf_cfg.get("min_pickup_interval", 0.10))

	if cfg.has("stages") and cfg["stages"] is Array:
		_stages_cfg = (cfg["stages"] as Array).duplicate(true)

	if cfg.has("stage") and cfg["stage"] is Dictionary:
		var stage_cfg: Dictionary = cfg["stage"]
		current_stage = clampi(int(stage_cfg.get("number", 1)), 1, get_max_stage_count())
		_stage_name = str(stage_cfg.get("name", "عربية الفول"))

	if cfg.has("sub_upgrades") and cfg["sub_upgrades"] is Dictionary:
		_sub_upgrades_cfg = (cfg["sub_upgrades"] as Dictionary).duplicate(true)

	if cfg.has("upgrades") and cfg["upgrades"] is Dictionary:
		_upgrades_cfg = (cfg["upgrades"] as Dictionary).duplicate(true)
		for key in _upgrades_cfg.keys():
			var k := str(key)
			if not _upgrade_levels.has(k) and not _is_specialty_upgrade(k):
				_upgrade_levels[k] = 1

	if cfg.has("stations") and cfg["stations"] is Dictionary:
		_stations_cfg = (cfg["stations"] as Dictionary).duplicate(true)

	if cfg.has("conveyor_upgrades") and cfg["conveyor_upgrades"] is Dictionary:
		_conveyor_upgrades_cfg = (cfg["conveyor_upgrades"] as Dictionary).duplicate(true)

	if cfg.has("helpers") and cfg["helpers"] is Dictionary:
		_helpers_cfg = (cfg["helpers"] as Dictionary).duplicate(true)

	if cfg.has("decor_sets") and cfg["decor_sets"] is Dictionary:
		_decor_cfg = (cfg["decor_sets"] as Dictionary).duplicate(true)

	if cfg.has("prestige_perks") and cfg["prestige_perks"] is Dictionary:
		_prestige_perks_cfg = (cfg["prestige_perks"] as Dictionary).duplicate(true)

	if cfg.has("pads") and cfg["pads"] is Dictionary:
		_pads_cfg = (cfg["pads"] as Dictionary).duplicate(true)

	_missions_cfg.clear()
	_missions_by_id.clear()
	if cfg.has("missions") and cfg["missions"] is Array:
		_missions_cfg = (cfg["missions"] as Array).duplicate(true)
		for m_var in _missions_cfg:
			if m_var is Dictionary and (m_var as Dictionary).has("id"):
				var mid := str((m_var as Dictionary)["id"])
				_missions_by_id[mid] = m_var

	_upgrade_pads_cfg.clear()
	if cfg.has("upgrade_pads") and cfg["upgrade_pads"] is Array:
		_upgrade_pads_cfg = (cfg["upgrade_pads"] as Array).duplicate(true)

	# Ensure all stage pad definitions are also registered in _pads_cfg
	for stage_entry in _stages_cfg:
		if not (stage_entry is Dictionary):
			continue
		var s_pads: Variant = (stage_entry as Dictionary).get("pads", [])
		if s_pads is Array:
			for p in (s_pads as Array):
				if p is Dictionary and (p as Dictionary).has("id"):
					var pid := str((p as Dictionary)["id"])
					_pads_cfg[pid] = (p as Dictionary).duplicate(true)


func _set_default_economy() -> void:
	cash_bn = BigNumberScript.zero()
	_sync_cash_int()
	bread_value = 3
	taameya_value = 5
	sandwich_price = 15
	_base_carry_capacity = 10
	_base_player_speed = 4.2
	_base_collect_radius = 2.0
	_base_tool_power = 1.0
	_base_bakery_interval = 2.2
	_min_bakery_interval = 0.45
	_base_bakery_capacity = 6
	bakery_capacity = 6
	bakery_initial_bread = 1
	_base_assembly_time = 0.85
	_min_assembly_time = 0.25
	_base_assembly_max_bread = 12
	_base_assembly_max_taameya = 12
	_base_assembly_max_tray = 12
	assembly_max_bread = 12
	assembly_max_taameya = 12
	assembly_max_tray = 12
	_base_taameya_interval = 0.24
	_min_taameya_interval = 0.10
	_income_slope_a = 0.08
	_milestones_cfg = [
		{"level": 10, "mult": 2.0},
		{"level": 25, "mult": 2.0},
		{"level": 50, "mult": 2.0},
	]
	_prestige_star_divisor = 5000000.0
	_prestige_star_coeff = 3.0
	_prestige_star_bonus = 0.10
	_final_pad_station_gate_share = 0.6
	_stage_cost_scale = []
	_stage_cost_growth_r = []
	_stage_price_mult = []
	_prestige_generations_cfg = []
	_sub_upgrades_cfg = {}
	_conveyor_upgrades_cfg = {}
	current_stage = 1
	max_stage_unlocked = 1
	_stage_name = "عربية الفول"
	_items_cfg = {
		"bread": {"label": "عيش", "value": 3},
		"taameya": {"label": "طعمية", "value": 5},
		"sandwich": {"label": "ساندوتش", "value": 15},
	}
	_upgrades_cfg = {
		"capacity": {"label": "سعة أكبر", "base_cost": 40, "growth": 1.35, "step": 2, "max_level": 20, "is_player_track": true},
		"bakery_speed": {"label": "فرن أسرع", "base_cost": 30, "growth": 1.35, "step": 0.5, "max_level": 15, "is_player_track": true},
		"production_speed": {"label": "تحضير أسرع", "base_cost": 50, "growth": 1.35, "step": 0.4, "max_level": 15, "is_player_track": true},
		"speed": {"label": "سرعة أكبر", "base_cost": 60, "growth": 1.35, "step": 0.4, "max_level": 15, "is_player_track": true},
	}
	_pads_cfg = {
		"upgrade_bakery_speed": {"cost": 30, "upgrade_id": "bakery_speed", "label": "فرن أسرع"},
		"upgrade_capacity": {"cost": 60, "upgrade_id": "capacity", "label": "سعة أكبر"},
		"upgrade_production_speed": {"cost": 120, "upgrade_id": "production_speed", "label": "تحضير أسرع"},
		"stage_1_transform": {"cost": 240, "is_transform": true, "next_stage": 2, "label": "الكشك"},
	}


# ---------------------------------------------------------------------------
# Missions System (shop progress + generic milestones)
# ---------------------------------------------------------------------------

func _clear_missions_state() -> void:
	_completed_missions.clear()
	_claimed_missions.clear()
	_mission_stage_customers.clear()
	_mission_lifetime_customers = 0
	_mission_stage_upgrades_bought.clear()
	_mission_lifetime_upgrades_bought = 0
	_mission_stage_cash_earned.clear()
	_mission_last_progress_sig.clear()


func _record_upgrade_purchased() -> void:
	_mission_stage_upgrades_bought[current_stage] = int(_mission_stage_upgrades_bought.get(current_stage, 0)) + 1
	_mission_lifetime_upgrades_bought += 1
	_evaluate_missions()


func get_all_missions_config() -> Array:
	return _missions_cfg.duplicate(true)


func get_mission_config(mission_id: String) -> Dictionary:
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if cfg is Dictionary:
		return (cfg as Dictionary).duplicate(true)
	return {}


func is_mission_completed(mission_id: String) -> bool:
	return bool(_completed_missions.get(mission_id, false))


func is_mission_claimed(mission_id: String) -> bool:
	return bool(_claimed_missions.get(mission_id, false))


func is_mission_unlocked(mission_id: String) -> bool:
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if not (cfg is Dictionary):
		return false
	var reqs: Variant = (cfg as Dictionary).get("requires", [])
	if reqs is Array and not (reqs as Array).is_empty():
		return are_requirements_met(reqs as Array)
	return true


func get_mission_target_bn(mission_id: String) -> BigNumberScript:
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if not (cfg is Dictionary):
		return BigNumberScript.from_int(1)
	var tgt := BigNumberScript.from_variant((cfg as Dictionary).get("target", 1))
	return tgt if tgt.is_positive() else BigNumberScript.from_int(1)


func get_mission_progress_bn(mission_id: String) -> BigNumberScript:
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if not (cfg is Dictionary):
		return BigNumberScript.zero()
	var m: Dictionary = cfg
	var m_type: String = str(m.get("type", ""))
	var m_stage: int = int(m.get("stage", 0))
	var scope: String = str(m.get("scope", "stage" if m_stage > 0 else "lifetime"))
	var target_id: String = str(m.get("target_id", ""))
	match m_type:
		"serve_customers":
			var cnt: int = int(_mission_stage_customers.get(m_stage, 0)) if (scope == "stage" and m_stage > 0) else _mission_lifetime_customers
			return BigNumberScript.from_int(cnt)
		"buy_upgrade":
			var ucnt: int = int(_mission_stage_upgrades_bought.get(m_stage, 0)) if (scope == "stage" and m_stage > 0) else _mission_lifetime_upgrades_bought
			return BigNumberScript.from_int(ucnt)
		"earn_cash":
			if scope == "stage" and m_stage > 0:
				var st_bn: Variant = _mission_stage_cash_earned.get(m_stage, null)
				if st_bn is BigNumberScript:
					return (st_bn as BigNumberScript).clone()
				return BigNumberScript.zero()
			return lifetime_earnings_bn.clone()
		"upgrade_level":
			var kind: String = str(m.get("target_kind", "upgrade"))
			if kind == "station":
				var axis: String = str(m.get("axis", "speed"))
				return BigNumberScript.from_int(station_level(target_id, axis))
			elif kind == "helper":
				return BigNumberScript.from_int(helper_level(target_id))
			else:
				return BigNumberScript.from_int(upgrade_level(target_id))
		"hire_helper":
			if not target_id.is_empty():
				return BigNumberScript.from_int(1 if helper_level(target_id) > 0 else 0)
			var hired: int = 0
			for hk in _helper_levels.keys():
				if int(_helper_levels[hk]) > 0:
					hired += 1
			return BigNumberScript.from_int(hired)
		"unlock_station":
			if not target_id.is_empty():
				return BigNumberScript.from_int(1 if is_station_unlocked(target_id) else 0)
			var st_open: int = 0
			for sk in _unlocked_stations.keys():
				if bool(_unlocked_stations[sk]):
					st_open += 1
			return BigNumberScript.from_int(st_open)
		"unlock_conveyor":
			if not target_id.is_empty():
				return BigNumberScript.from_int(1 if is_conveyor_unlocked(target_id) else 0)
			var conv_cnt: int = 0
			for ck in _unlocked_conveyors.keys():
				if bool(_unlocked_conveyors[ck]):
					conv_cnt += 1
			return BigNumberScript.from_int(conv_cnt)
	return BigNumberScript.zero()


func get_mission_progress_ratio(mission_id: String) -> float:
	if is_mission_completed(mission_id):
		return 1.0
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if not (cfg is Dictionary):
		return 0.0
	var m: Dictionary = cfg
	var cur_bn := get_mission_progress_bn(mission_id)
	var tgt_bn := get_mission_target_bn(mission_id)
	var m_type: String = str(m.get("type", ""))
	if m_type == "upgrade_level":
		var kind: String = str(m.get("target_kind", "upgrade"))
		var tid: String = str(m.get("target_id", ""))
		var starts_at_1: bool = (kind == "station") or (kind == "upgrade" and not _is_specialty_upgrade(tid))
		if starts_at_1:
			var cur_i: int = cur_bn.to_int()
			var tgt_i: int = maxi(2, tgt_bn.to_int())
			return clampf(float(maxi(0, cur_i - 1)) / float(tgt_i - 1), 0.0, 1.0)
	if not tgt_bn.is_positive():
		return 1.0
	return clampf(cur_bn.div(tgt_bn).to_float(), 0.0, 1.0)


func get_missions_for_stage(stage_num: int = -1, include_generic: bool = true) -> Array[Dictionary]:
	var s: int = current_stage if stage_num < 0 else clampi(stage_num, 1, get_max_stage_count())
	var out: Array[Dictionary] = []
	for m_var in _missions_cfg:
		if not (m_var is Dictionary):
			continue
		var m: Dictionary = m_var
		var ms: int = int(m.get("stage", 0))
		if ms != s and not (include_generic and ms == 0):
			continue
		var mid: String = str(m.get("id", ""))
		var cur_bn := get_mission_progress_bn(mid)
		var tgt_bn := get_mission_target_bn(mid)
		var clamped_bn := BigNumberScript.min_bn(cur_bn, tgt_bn)
		var completed: bool = is_mission_completed(mid)
		if completed:
			clamped_bn = tgt_bn.clone()
		var rew_cash_bn := BigNumberScript.from_variant(m.get("reward_cash", 0))
		var rew_tokens: int = int(m.get("reward_tokens", 0))
		out.append({
			"id": mid,
			"stage": ms,
			"type": str(m.get("type", "")),
			"text": str(m.get("text", mid)),
			"current_bn": clamped_bn,
			"target_bn": tgt_bn,
			"current_text": format_number(clamped_bn),
			"target_text": format_number(tgt_bn),
			"ratio": get_mission_progress_ratio(mid),
			"completed": completed,
			"claimed": is_mission_claimed(mid),
			"unlocked": is_mission_unlocked(mid),
			"reward_cash_bn": rew_cash_bn,
			"reward_tokens": rew_tokens,
			"requires": m.get("requires", []),
		})
	return out


func claim_mission(mission_id: String) -> bool:
	if not is_mission_completed(mission_id):
		return false
	if is_mission_claimed(mission_id):
		return false
	return _grant_mission_reward_once(mission_id)


func _grant_mission_reward_once(mission_id: String) -> bool:
	if is_mission_claimed(mission_id):
		return false
	_claimed_missions[mission_id] = true
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if cfg is Dictionary:
		var m: Dictionary = cfg
		var rew_cash_bn := BigNumberScript.from_variant(m.get("reward_cash", 0))
		var rew_tokens: int = int(m.get("reward_tokens", 0))
		if rew_tokens > 0:
			decor_tokens += rew_tokens
		if rew_cash_bn.is_positive():
			add_cash_bn(rew_cash_bn, true)
	mark_dirty()
	return true


func _sync_mission_progress_sigs() -> void:
	_mission_last_progress_sig.clear()
	for m_var in _missions_cfg:
		if m_var is Dictionary:
			var mid: String = str((m_var as Dictionary).get("id", ""))
			var cur_bn := get_mission_progress_bn(mid)
			_mission_last_progress_sig[mid] = cur_bn.to_save_string()


func _evaluate_missions() -> void:
	if _evaluating_missions or _missions_cfg.is_empty():
		return
	_evaluating_missions = true
	var any_newly_completed := true
	var guard_iters := 0
	while any_newly_completed and guard_iters < 6:
		any_newly_completed = false
		guard_iters += 1
		for m_var in _missions_cfg:
			if not (m_var is Dictionary):
				continue
			var m: Dictionary = m_var
			var mid: String = str(m.get("id", ""))
			if mid.is_empty() or is_mission_completed(mid):
				continue
			var m_stage: int = int(m.get("stage", 0))
			if m_stage > 0 and m_stage > max_stage_unlocked:
				continue
			if not is_mission_unlocked(mid):
				continue
			var cur_bn := get_mission_progress_bn(mid)
			var tgt_bn := get_mission_target_bn(mid)
			var sig: String = cur_bn.to_save_string()
			var prev_sig: String = str(_mission_last_progress_sig.get(mid, ""))
			if sig != prev_sig:
				_mission_last_progress_sig[mid] = sig
				mission_progress.emit(mid, cur_bn.to_int(), tgt_bn.to_int())
			if cur_bn.gte(tgt_bn):
				_completed_missions[mid] = true
				any_newly_completed = true
				if bool(m.get("auto_claim", true)):
					_grant_mission_reward_once(mid)
				mission_completed.emit(mid)
				mark_dirty()
	_evaluating_missions = false


func _format_mission_missing_label(mission_id: String) -> String:
	var cfg: Variant = _missions_by_id.get(mission_id, null)
	if not (cfg is Dictionary):
		return mission_id
	var m: Dictionary = cfg
	var txt: String = str(m.get("text", mission_id))
	var cur_bn := get_mission_progress_bn(mission_id)
	var tgt_bn := get_mission_target_bn(mission_id)
	var m_type: String = str(m.get("type", ""))
	if m_type in ["serve_customers", "buy_upgrade", "earn_cash"] and tgt_bn.gt(BigNumberScript.from_int(1)):
		var clamped := BigNumberScript.min_bn(cur_bn, tgt_bn)
		return "%s (%s/%s)" % [txt, format_number(clamped), format_number(tgt_bn)]
	return txt


# ---------------------------------------------------------------------------
# Stage Progress Info (Top HUD Progress Bar) & Upgrade Pad Catalog APIs
# ---------------------------------------------------------------------------

func get_stage_final_pad_id(stage_num: int = -1) -> String:
	var s: int = current_stage if stage_num < 0 else clampi(stage_num, 1, get_max_stage_count())
	var pads: Array = get_stage_pads(s)
	for p in pads:
		if p is Dictionary and bool((p as Dictionary).get("is_final_pad", false)):
			return str((p as Dictionary).get("id", ""))
	if not pads.is_empty() and pads[pads.size() - 1] is Dictionary:
		return str((pads[pads.size() - 1] as Dictionary).get("id", ""))
	return ""


func is_stage_ready_for_transform(stage_num: int = -1) -> bool:
	var final_id: String = get_stage_final_pad_id(stage_num)
	if final_id.is_empty():
		return false
	if is_pad_completed(final_id):
		return false
	return is_pad_soft_gate_met(final_id)


func get_stage_progress_info(stage_num: int = -1) -> Dictionary:
	var s: int = current_stage if stage_num < 0 else clampi(stage_num, 1, get_max_stage_count())
	var final_id: String = get_stage_final_pad_id(s)
	if final_id.is_empty():
		return {
			"stage": s,
			"final_pad_id": "",
			"ratio": 1.0,
			"percent": 100,
			"ready": true,
			"completed": true,
			"missing_text": "جاهز: افتح المرحلة الجديدة",
			"missing_items": [],
		}
	var cfg: Dictionary = _pads_cfg.get(final_id, {})
	var reqs: Array = cfg.get("requires", []) if cfg.get("requires", []) is Array else []
	var completed: bool = is_pad_completed(final_id)
	var ready: bool = completed or is_pad_soft_gate_met(final_id)
	if ready:
		return {
			"stage": s,
			"final_pad_id": final_id,
			"ratio": 1.0,
			"percent": 100,
			"ready": true,
			"completed": completed,
			"missing_text": "جاهز: افتح المرحلة الجديدة",
			"missing_items": [],
		}

	var total_weight: float = 0.0
	var earned_weight: float = 0.0
	var best_missing_priority: int = 999
	var best_missing_text: String = ""
	var all_missing: Array[String] = []

	for req_var in reqs:
		if not (req_var is Dictionary):
			continue
		var req: Dictionary = req_var
		var req_type: String = str(req.get("type", ""))
		var req_id: String = str(req.get("id", ""))
		var w: float = 1.0
		var r: float = 0.0
		var item_missing: String = ""
		var prio: int = 50
		match req_type:
			"mission":
				w = 1.25
				r = get_mission_progress_ratio(req_id)
				if not is_mission_completed(req_id):
					item_missing = _format_mission_missing_label(req_id)
					prio = 10
			"pad":
				w = 1.0
				if is_pad_completed(req_id):
					r = 1.0
				else:
					var pcost := pad_cost_bn(req_id)
					var ppaid := get_pad_paid_bn(req_id)
					r = clampf(ppaid.div(pcost).to_float(), 0.0, 0.95) if pcost.is_positive() else 0.0
					var plbl: String = get_pad_label(req_id)
					item_missing = plbl if not plbl.is_empty() else req_id
					prio = 20
			"station_upgrades_share":
				w = 2.0
				var gate_stage: int = maxi(1, int(req.get("stage", s)))
				var gate_share: float = maxf(0.01, float(req.get("share", _final_pad_station_gate_share)))
				var prog := get_stage_station_upgrade_progress(gate_stage)
				var raw_ratio: float = float(prog.get("ratio", 0.0))
				r = clampf(raw_ratio / gate_share, 0.0, 1.0)
				if raw_ratio + 1e-6 < gate_share:
					var pct_have: int = int(floor(raw_ratio * 100.0 + 1e-6))
					var pct_req: int = int(round(gate_share * 100.0))
					item_missing = "ترقيات المحطات %d%% / %d%%" % [pct_have, pct_req]
					prio = 30
			"upgrade":
				w = 1.0
				var req_lvl: int = maxi(1, int(req.get("level", 1)))
				var cur_lvl: int = upgrade_level(req_id)
				if cur_lvl >= req_lvl:
					r = 1.0
				else:
					var base_l: int = 0 if _is_specialty_upgrade(req_id) else 1
					r = clampf(float(maxi(0, cur_lvl - base_l)) / float(maxi(1, req_lvl - base_l)), 0.0, 0.99)
					var ucfg: Dictionary = _upgrades_cfg.get(req_id, {})
					item_missing = "%s لفل %s" % [str(ucfg.get("label", req_id)), format_number(req_lvl)]
					prio = 25
			"station":
				w = 1.0
				var req_lvl2: int = maxi(1, int(req.get("level", 1)))
				var axis2: String = str(req.get("axis", "speed"))
				var cur_lvl2: int = station_level(req_id, axis2)
				if cur_lvl2 >= req_lvl2:
					r = 1.0
				else:
					r = clampf(float(maxi(0, cur_lvl2 - 1)) / float(maxi(1, req_lvl2 - 1)), 0.0, 0.99)
					var stcfg2: Dictionary = _stations_cfg.get(req_id, {})
					item_missing = "%s لفل %s" % [str(stcfg2.get("label", req_id)), format_number(req_lvl2)]
					prio = 25
			"helper":
				w = 1.0
				var req_lvl3: int = maxi(1, int(req.get("level", 1)))
				var cur_lvl3: int = helper_level(req_id)
				if cur_lvl3 >= req_lvl3:
					r = 1.0
				else:
					r = clampf(float(cur_lvl3) / float(req_lvl3), 0.0, 0.99)
					var hcfg3: Dictionary = _helpers_cfg.get(req_id, {})
					item_missing = str(hcfg3.get("label", req_id))
					prio = 22
			"sub_upgrade":
				w = 1.0
				r = 1.0 if is_sub_upgrade_completed(req_id) else 0.0
				if r < 1.0:
					var scfg3: Dictionary = _sub_upgrades_cfg.get(req_id, {})
					item_missing = str(scfg3.get("label", req_id))
					prio = 22
			_:
				w = 1.0
				r = 1.0 if are_requirements_met([req]) else 0.0
		total_weight += w
		earned_weight += w * clampf(r, 0.0, 1.0)
		if not item_missing.is_empty():
			all_missing.append(item_missing)
			if prio < best_missing_priority:
				best_missing_priority = prio
				best_missing_text = item_missing

	var ratio_val: float = clampf(earned_weight / maxf(0.001, total_weight), 0.0, 0.999)
	var pct: int = clampi(int(floor(ratio_val * 100.0 + 1e-6)), 0, 99)
	var line: String = ("ناقص: %s" % best_missing_text) if not best_missing_text.is_empty() else "ناقص: أكمل متطلبات المرحلة"
	return {
		"stage": s,
		"final_pad_id": final_id,
		"ratio": ratio_val,
		"percent": pct,
		"ready": false,
		"completed": false,
		"missing_text": line,
		"missing_items": all_missing,
	}


func get_upgrade_pads_catalog() -> Array:
	return _upgrade_pads_cfg


func get_upgrade_pads_for_cluster(cluster_id: String) -> Array:
	var out: Array = []
	for entry in _upgrade_pads_cfg:
		if entry is Dictionary and str((entry as Dictionary).get("cluster", "")) == cluster_id:
			out.append(entry)
	return out
