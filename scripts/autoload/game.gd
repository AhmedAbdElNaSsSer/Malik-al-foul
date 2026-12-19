extends Node

## Central economy, 10-stage progression, stations, helpers, decor,
## daily goals, rush hour, offline earnings, branch passive income, and prestige (Autoload: Game).

signal cash_changed(total: int)
signal stack_changed(kind: String, count: int, capacity: int)
signal order_changed(remaining: int)
signal upgrade_changed(id: String, level: int)
signal station_upgraded(station_id: String, axis: String, level: int)
signal pad_completed(id: String)
signal stage_changed(stage_number: int, stage_name: String, is_transformation: bool)
signal helper_unlocked(helper_id: String, level: int)
signal decor_unlocked(stage_num: int, decor_id: String)
signal rush_hour_changed(active: bool, remaining_sec: float, multiplier: float)
signal daily_goals_updated()
signal offline_earnings_ready(amount: int, elapsed_sec: int)
signal prestige_completed(generation: int, multiplier: float)
signal sound_changed(enabled: bool)
signal new_game_started()

const ECONOMY_PATH := "res://data/economy.json"
const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.json"

const CORE_STATIONS := ["bakery", "taameya", "assembly", "counter", "tables"]
const PLAYER_TRACK_IDS := ["capacity", "bakery_speed", "production_speed", "speed", "collect_radius", "more_customers", "tool_power"]
const RUSH_COOLDOWN_SEC := 180.0
const RUSH_DEFAULT_MULT := 2.0

var cash: int = 0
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

var _items_cfg: Dictionary = {}
var _stages_cfg: Array = []
var _upgrades_cfg: Dictionary = {}
var _stations_cfg: Dictionary = {}
var _helpers_cfg: Dictionary = {}
var _decor_cfg: Dictionary = {}
var _prestige_perks_cfg: Dictionary = {}
var _pads_cfg: Dictionary = {}

var _upgrade_levels: Dictionary = {
	"capacity": 1,
	"bakery_speed": 1,
	"production_speed": 1,
	"speed": 1,
	"collect_radius": 1,
	"more_customers": 1,
	"tool_power": 1,
}
var _station_levels: Dictionary = {}
var _helper_levels: Dictionary = {}
var _unlocked_stations: Dictionary = {}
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
var _pending_offline_elapsed: int = 0
var sound_enabled: bool = true
var _branch_passive_cash: Dictionary = {}
var _branch_tick_accum: float = 0.0

var _last_stack_kind: String = ""
var _last_stack_count: int = 0


func _ready() -> void:
	_load_economy()
	_init_daily_goals_if_needed()
	_recalculate_stats()
	load_game()
	_load_settings()
	_apply_audio_settings()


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


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func add_cash(amount: int) -> void:
	if amount <= 0:
		return
	cash += amount
	cash_changed.emit(cash)
	_increment_daily_goal_by_id("earn_cash", amount)


func try_spend(amount: int) -> bool:
	if amount <= 0:
		return true
	if cash < amount:
		return false
	cash -= amount
	cash_changed.emit(cash)
	return true


func get_stage_number() -> int:
	return current_stage


func get_player_level() -> int:
	## Player level ("لفل") corresponds consistently to highest reached stage (1..10).
	return maxi(1, max_stage_unlocked)


func get_stage_name() -> String:
	return _stage_name


func get_stage_config(stage_num: int) -> Dictionary:
	var idx: int = clampi(stage_num, 1, maxi(1, _stages_cfg.size())) - 1
	if idx >= 0 and idx < _stages_cfg.size() and _stages_cfg[idx] is Dictionary:
		return (_stages_cfg[idx] as Dictionary)
	return {"number": 1, "name": "عربية الفول", "price_mult": 1.0, "growth_g": 1.35, "income_rate_k": 1.0, "pads": []}


func get_stage_pads(stage_num: int) -> Array:
	var cfg: Dictionary = get_stage_config(stage_num)
	var pads: Variant = cfg.get("pads", [])
	if pads is Array:
		return (pads as Array).duplicate(true)
	return []


func advance_stage() -> void:
	if current_stage >= 10 or not is_pad_soft_gate_met(get_stage_transform_pad_id()):
		return
	current_stage += 1
	max_stage_unlocked = maxi(max_stage_unlocked, current_stage)
	_stage_name = str(get_stage_config(current_stage).get("name", _stage_name))
	_recalculate_stats()
	stage_changed.emit(current_stage, _stage_name, true)
	save_game()


func switch_stage(stage_num: int) -> void:
	if stage_num < 1 or stage_num > max_stage_unlocked:
		return
	if stage_num == current_stage:
		return
	current_stage = stage_num
	_stage_name = str(get_stage_config(current_stage).get("name", _stage_name))
	_recalculate_stats()
	stage_changed.emit(current_stage, _stage_name, false)
	save_game()


func debug_jump_to_stage(stage_num: int, give_cash: int = 0) -> void:
	var target: int = clampi(stage_num, 1, 10)
	current_stage = target
	max_stage_unlocked = maxi(max_stage_unlocked, target)
	_stage_name = str(get_stage_config(target).get("name", _stage_name))

	for st_id in _stations_cfg.keys():
		var st_cfg: Dictionary = _stations_cfg[st_id]
		var unlock_s: int = int(st_cfg.get("unlock_stage", 1))
		if unlock_s <= target:
			_unlocked_stations[str(st_id)] = true

	if give_cash > 0:
		add_cash(give_cash)

	_recalculate_stats()
	stage_changed.emit(current_stage, _stage_name, true)


func upgrade_level(id: String) -> int:
	if _is_specialty_upgrade(id):
		return int(_upgrade_levels.get(id, 0))
	return int(_upgrade_levels.get(id, 1))


func upgrade_cost(id: String) -> int:
	var cfg: Dictionary = _upgrades_cfg.get(id, {})
	if cfg.is_empty():
		return 0
	if upgrade_level(id) == _initial_upgrade_level(id):
		var pid := _pending_unlock_pad("upgrade_id", id)
		if not pid.is_empty():
			return get_pad_remaining_cost(pid)
	var base_cost: float = float(cfg.get("base_cost", 40))
	var cfg_growth: float = float(cfg.get("growth", 1.35))
	var growth: float = maxf(cfg_growth, _get_stage_growth_g(current_stage)) if bool(cfg.get("is_player_track", false)) else cfg_growth
	var lvl: int = upgrade_level(id)
	var exp_power: int = maxi(0, lvl) if _is_specialty_upgrade(id) else maxi(0, lvl - 1)
	var raw_cost: float = base_cost * pow(growth, float(exp_power))
	return maxi(5, int(round(raw_cost / 5.0)) * 5)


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


func buy_upgrade(id: String) -> bool:
	if not _upgrades_cfg.has(id):
		return false
	if not is_upgrade_unlocked_for_level(id):
		return false
	if is_upgrade_maxed(id):
		return false
	var cost: int = upgrade_cost(id)
	if not try_spend(cost):
		return false
	var prev_lvl: int = upgrade_level(id)
	_apply_upgrade(id)
	if prev_lvl == _initial_upgrade_level(id):
		_sync_upgrade_unlock_pads(id)
	save_game()
	return true


func _sync_upgrade_unlock_pads(upgrade_id: String) -> void:
	for pid_var in _pads_cfg.keys():
		var pid: String = str(pid_var)
		var pcfg: Variant = _pads_cfg[pid_var]
		if pcfg is Dictionary and str((pcfg as Dictionary).get("upgrade_id", "")) == upgrade_id:
			if not bool(_completed_pads.get(pid, false)):
				_completed_pads[pid] = true
				_pad_paid[pid] = pad_cost(pid)
				pad_completed.emit(pid)


func get_cheapest_upgrade_id() -> String:
	var best_id: String = ""
	var best_cost: int = 2147483647
	for id in PLAYER_TRACK_IDS:
		if not _upgrades_cfg.has(id) or not is_upgrade_unlocked_for_level(id) or is_upgrade_maxed(id):
			continue
		var cost: int = upgrade_cost(id)
		if cost < best_cost:
			best_cost = cost
			best_id = id
	return best_id


func station_level(station_id: String, axis: String) -> int:
	var key := _station_axis_key(station_id, axis)
	return int(_station_levels.get(key, 1))


func station_upgrade_cost(station_id: String, axis: String) -> int:
	var pid := _pending_unlock_pad("station_id", station_id, axis)
	if not pid.is_empty():
		return get_pad_remaining_cost(pid)
	var st_cfg: Dictionary = _stations_cfg.get(station_id, {})
	var axes: Dictionary = st_cfg.get("axes", {})
	var axis_cfg: Dictionary = axes.get(axis, {})
	var base_cost: float = float(axis_cfg.get("base_cost", 50))
	var growth: float = _get_stage_growth_g(current_stage)
	var lvl: int = maxi(1, station_level(station_id, axis))
	var raw_cost: float = base_cost * pow(growth, float(lvl - 1))
	return maxi(5, int(round(raw_cost / 5.0)) * 5)


func is_station_upgrade_maxed(station_id: String, axis: String) -> bool:
	var st_cfg: Dictionary = _stations_cfg.get(station_id, {})
	if st_cfg.is_empty():
		return true
	var stage_cap: int = int(get_stage_config(current_stage).get("station_levels", 13))
	var max_lvl: int = maxi(int(st_cfg.get("max_level", 13)), stage_cap)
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
	var pid := _pending_unlock_pad("station_id", station_id, axis)
	if not pid.is_empty():
		return buy_stage_upgrade(pid)
	var cost: int = station_upgrade_cost(station_id, axis)
	if not try_spend(cost):
		return false
	_apply_station_upgrade(station_id, axis)
	save_game()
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


func get_item_price(item_kind: String) -> int:
	var base_val: int = 15
	if _items_cfg.has(item_kind) and _items_cfg[item_kind] is Dictionary:
		base_val = int((_items_cfg[item_kind] as Dictionary).get("value", 15))

	var stage_mult: float = float(get_stage_config(current_stage).get("price_mult", 1.0))

	var st_id: String = _station_for_item(item_kind)
	var qual_lvl: int = station_level(st_id, "quality") if not st_id.is_empty() else 1
	var counter_qual_lvl: int = station_level("counter", "quality")
	var quality_bonus: float = float(qual_lvl - 1) * 0.08 + float(counter_qual_lvl - 1) * 0.04
	if item_kind == "sandwich":
		quality_bonus += float(station_level("bakery", "quality") - 1) * 0.06
		quality_bonus += float(station_level("taameya", "quality") - 1) * 0.06
	var quality_mult: float = 1.0 + quality_bonus

	var manager_bonus: float = float(helper_level("manager_bakery")) * 0.05 + float(helper_level("manager_cart")) * 0.06
	var manager_mult: float = 1.0 + manager_bonus

	var specialty_bonus: float = 0.0
	for up_id in _upgrades_cfg.keys():
		var ucfg: Dictionary = _upgrades_cfg[up_id]
		if ucfg.has("price_bonus"):
			var ulvl: int = upgrade_level(str(up_id))
			if ulvl > 0:
				specialty_bonus += float(ulvl) * float(ucfg.get("price_bonus", 0.0))
	var specialty_mult: float = 1.0 + specialty_bonus

	var decor_mult: float = get_decor_bonus_mult()
	var rush_mult: float = get_rush_multiplier()
	var prestige_mult: float = get_prestige_multiplier()

	var final_val: float = float(base_val) * stage_mult * quality_mult * manager_mult * specialty_mult * decor_mult * rush_mult * prestige_mult
	return maxi(1, int(round(final_val)))


func is_helper_unlocked(helper_id: String) -> bool:
	return helper_level(helper_id) > 0


func helper_level(helper_id: String) -> int:
	# The small shop includes its server, even in old saves. Don't grant a
	# permanent hire to earlier branches or downgrade an experienced server.
	if current_stage == 3 and helper_id == "server":
		return maxi(1, int(_helper_levels.get(helper_id, 0)))
	return int(_helper_levels.get(helper_id, 0))


func helper_upgrade_cost(helper_id: String) -> int:
	if not is_helper_unlocked(helper_id):
		var pid := _pending_unlock_pad("helper_id", helper_id)
		if not pid.is_empty():
			return get_pad_remaining_cost(pid)
	var cfg: Dictionary = _helpers_cfg.get(helper_id, {})
	if cfg.is_empty():
		return 0
	var base_cost: float = float(cfg.get("base_cost", 100))
	var growth: float = maxf(1.4, _get_stage_growth_g(current_stage))
	var lvl: int = helper_level(helper_id)
	var raw_cost: float = base_cost * pow(growth, float(lvl))
	return maxi(5, int(round(raw_cost / 5.0)) * 5)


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
	var cost: int = helper_upgrade_cost(helper_id)
	if not try_spend(cost):
		return false
	var prev_lvl: int = helper_level(helper_id)
	var new_lvl: int = prev_lvl + 1
	_helper_levels[helper_id] = new_lvl
	if helper_id == "delivery_rider":
		_unlocked_stations["delivery"] = true
	if prev_lvl == 0:
		_sync_helper_unlock_pads(helper_id)
	_recalculate_stats()
	helper_unlocked.emit(helper_id, new_lvl)
	save_game()
	return true


func _sync_helper_unlock_pads(helper_id: String) -> void:
	for pid_var in _pads_cfg.keys():
		var pid: String = str(pid_var)
		var pcfg: Variant = _pads_cfg[pid_var]
		if pcfg is Dictionary and str((pcfg as Dictionary).get("helper_id", "")) == helper_id:
			if not bool(_completed_pads.get(pid, false)):
				_completed_pads[pid] = true
				_pad_paid[pid] = pad_cost(pid)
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


func buy_decor(stage_num: int, decor_id: String) -> bool:
	if stage_num < 1 or stage_num > 10:
		return false
	if not _decor_cfg.has(decor_id):
		return false
	if not is_decor_unlocked_for_level(decor_id):
		return false
	if is_decor_unlocked(stage_num, decor_id):
		return false
	var cfg: Dictionary = _decor_cfg[decor_id]
	var cash_cost: int = int(cfg.get("cash_cost", 100)) * stage_num
	var token_cost: int = int(cfg.get("token_cost", 1))
	if cash < cash_cost or decor_tokens < token_cost:
		return false
	if not try_spend(cash_cost):
		return false
	decor_tokens = maxi(0, decor_tokens - token_cost)
	var key := "%d:%s" % [stage_num, decor_id]
	_unlocked_decor[key] = true
	_recalculate_stats()
	decor_unlocked.emit(stage_num, decor_id)
	save_game()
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


func pad_cost(id: String) -> int:
	var cfg: Dictionary = _pads_cfg.get(id, {})
	return int(cfg.get("cost", 40))


func complete_pad(id: String) -> void:
	if is_pad_completed(id) or not is_pad_soft_gate_met(id):
		return
	var cfg: Dictionary = _pads_cfg.get(id, {})
	if bool(cfg.get("is_transform", false)) and id != get_stage_transform_pad_id():
		return
	_completed_pads[id] = true
	_pad_paid[id] = pad_cost(id)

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
	pad_completed.emit(id)

	if bool(cfg.get("is_transform", false)):
		var next_stage: int = int(cfg.get("next_stage", current_stage + 1))
		if next_stage > current_stage and next_stage <= 10:
			advance_stage()
			return

	save_game()


func is_pad_completed(id: String) -> bool:
	return bool(_completed_pads.get(id, false))


func get_pad_remaining_cost(id: String) -> int:
	return maxi(0, pad_cost(id) - get_pad_paid(id))


func get_stage_transform_pad_id(stage_num: int = current_stage) -> String:
	for p_var in get_stage_config(stage_num).get("pads", []):
		if p_var is Dictionary:
			var p: Dictionary = p_var
			if bool(p.get("is_transform", false)):
				return str(p.get("id", ""))
	return ""


func get_station_unlock_pad_id(station_id: String) -> String:
	for pid_var in _pads_cfg.keys():
		var pcfg: Variant = _pads_cfg[pid_var]
		if pcfg is Dictionary and str((pcfg as Dictionary).get("station_unlock", "")) == station_id:
			return str(pid_var)
	return ""


func get_station_unlock_cost(station_id: String) -> int:
	var pid: String = get_station_unlock_pad_id(station_id)
	if pid.is_empty():
		return 0
	return get_pad_remaining_cost(pid)


func buy_station_unlock(station_id: String) -> bool:
	if is_station_unlocked(station_id):
		return false
	if not is_station_unlocked_for_level(station_id):
		return false
	var pid: String = get_station_unlock_pad_id(station_id)
	if pid.is_empty():
		return false
	if not is_pad_soft_gate_met(pid):
		return false
	var cost: int = get_pad_remaining_cost(pid)
	if not try_spend(cost):
		return false
	complete_pad(pid)
	return true


func get_pending_stage_transform() -> String:
	if current_stage >= 10 or max_stage_unlocked > current_stage:
		return ""
	var pid: String = get_stage_transform_pad_id(current_stage)
	return "" if is_pad_completed(pid) else pid


func get_transform_requirements(pid: String) -> Array:
	return _pads_cfg.get(pid, {}).get("requires_pads", [])


func _pending_unlock_pad(field: String, item_id: String, axis: String = "") -> String:
	# The regular tab and stage card sell the same first level, including any deposit.
	for id in get_transform_requirements(get_pending_stage_transform()):
		var cfg: Dictionary = _pads_cfg[id]
		if cfg.get(field, "") != item_id or cfg.get("axis", "") != axis:
			continue
		if not axis.is_empty() and int(cfg.get("credit_level", 0)) != station_level(item_id, axis) + 1:
			continue
		if not is_stage_upgrade_done(id):
			return id
	return ""


func _initial_upgrade_level(id: String) -> int:
	return 0 if _is_specialty_upgrade(id) else 1


func is_stage_upgrade_done(id: String) -> bool:
	if is_pad_completed(id):
		return true
	var cfg: Dictionary = _pads_cfg.get(id, {})
	if cfg.has("upgrade_id"):
		return upgrade_level(cfg.upgrade_id) > _initial_upgrade_level(cfg.upgrade_id) or is_upgrade_maxed(cfg.upgrade_id)
	if cfg.has("station_unlock") and is_station_unlocked(cfg.station_unlock):
		return true
	if cfg.has("helper_id"):
		return is_helper_unlocked(cfg.helper_id)
	if cfg.has("station_id"):
		# Stage 3 sells an extra level even to players who improved the cart earlier.
		if cfg.has("credit_level") and station_level(cfg.station_id, cfg.axis) >= cfg.credit_level:
			return true
		return is_station_upgrade_maxed(cfg.station_id, cfg.axis)
	return false


func get_stage_upgrade_count(pid: String) -> int:
	var requirements := get_transform_requirements(pid)
	if is_pad_completed(pid):
		return requirements.size()
	var done := 0
	for id in requirements:
		if is_stage_upgrade_done(id):
			done += 1
	return done


func buy_stage_upgrade(id: String) -> bool:
	if not get_transform_requirements(get_pending_stage_transform()).has(id) or is_stage_upgrade_done(id):
		return false
	if not is_pad_soft_gate_met(id) or not try_spend(get_pad_remaining_cost(id)):
		return false
	complete_pad(id)
	return true


func can_buy_stage_transform() -> bool:
	var pid := get_pending_stage_transform()
	return not pid.is_empty() and is_pad_soft_gate_met(pid)


func buy_stage_transform() -> bool:
	var pid := get_pending_stage_transform()
	if pid.is_empty() or not is_pad_soft_gate_met(pid):
		return false
	var cost: int = get_pad_remaining_cost(pid)
	if not try_spend(cost):
		return false
	complete_pad(pid)
	return true


func get_pad_label(id: String) -> String:
	var cfg: Dictionary = _pads_cfg.get(id, {})
	return str(cfg.get("label", ""))


func get_pad_paid(id: String) -> int:
	return int(_pad_paid.get(id, 0))


func set_pad_paid(id: String, paid: int) -> void:
	_pad_paid[id] = clampi(paid, 0, pad_cost(id))


func is_pad_soft_gate_met(id: String) -> bool:
	var cfg: Dictionary = _pads_cfg.get(id, {})
	if cfg.get("is_transform", false) and is_pad_completed(id):
		return true
	for required_id in get_transform_requirements(id):
		if not is_stage_upgrade_done(required_id):
			return false
	var req_var: Variant = cfg.get("requirement", {})
	if not (req_var is Dictionary):
		return true
	var req: Dictionary = req_var
	if req.is_empty():
		return true
	var req_type: String = str(req.get("type", ""))
	var req_id: String = str(req.get("id", ""))
	var req_lvl: int = int(req.get("level", 1))
	match req_type:
		"station":
			var axis: String = str(req.get("axis", "speed"))
			return station_level(req_id, axis) >= req_lvl
		"helper":
			return helper_level(req_id) >= req_lvl
		"upgrade":
			return upgrade_level(req_id) >= req_lvl
	return true


func get_pad_requirement_text(id: String) -> String:
	if is_pad_soft_gate_met(id):
		return ""
	for required_id in get_transform_requirements(id):
		if not is_stage_upgrade_done(required_id):
			return "ناقص: %s" % get_pad_label(required_id)
	var cfg: Dictionary = _pads_cfg.get(id, {})
	var req: Dictionary = cfg.get("requirement", {})
	var req_lvl: int = int(req.get("level", 1))
	return "يتطلب مستوى %s" % format_number(req_lvl)


func record_customer_served(_item_kind: String, _cash_earned: int) -> void:
	_init_daily_goals_if_needed()
	_increment_daily_goal_by_id("serve_customers", 1)
	_increment_daily_goal_by_id("serve_items", 1)


func record_delivery_completed() -> void:
	_init_daily_goals_if_needed()
	_increment_daily_goal_by_id("serve_customers", 1)
	_increment_daily_goal_by_id("serve_items", 1)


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
	save_game()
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


func get_pending_offline_elapsed() -> int:
	return _pending_offline_elapsed


func claim_offline_earnings(doubled: bool = false) -> int:
	var payout: int = _pending_offline_cash * (2 if doubled else 1)
	_pending_offline_cash = 0
	_pending_offline_elapsed = 0
	if payout > 0:
		add_cash(payout)
		save_game()
	return payout


func debug_simulate_offline(seconds: int) -> int:
	var amount: int = _calculate_offline_earnings(seconds)
	_pending_offline_cash = amount
	_pending_offline_elapsed = maxi(0, seconds)
	if amount > 0:
		offline_earnings_ready.emit(_pending_offline_cash, _pending_offline_elapsed)
	return amount


func can_prestige() -> bool:
	return max_stage_unlocked >= 7


func get_prestige_reward() -> int:
	if not can_prestige():
		return 0
	var bonus: int = 1 if cash >= 10000 else 0
	return maxi(1, (max_stage_unlocked - 6) * 2 + bonus)


func prestige_perk_level(perk_id: String) -> int:
	return int(_prestige_perks.get(perk_id, 0))


func get_prestige_multiplier() -> float:
	var base_mult: float = pow(1.35, float(prestige_count))
	var perk_lvl: int = prestige_perk_level("income_boost")
	if perk_lvl > 0:
		return base_mult * (1.0 + 0.15 * float(perk_lvl))
	return base_mult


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
	prestige_currency += reward

	current_stage = 1
	max_stage_unlocked = 1
	_stage_name = str(get_stage_config(1).get("name", "عربية الفول"))
	cash = 0

	_completed_pads.clear()
	_pad_paid.clear()
	_station_levels.clear()
	_helper_levels.clear()
	_unlocked_stations.clear()
	_branch_passive_cash.clear()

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


func get_branch_passive_cash(stage_num: int) -> int:
	return int(_branch_passive_cash.get(stage_num, 0))


func collect_branch_passive_cash(stage_num: int) -> int:
	var amount: int = get_branch_passive_cash(stage_num)
	if amount <= 0:
		return 0
	_branch_passive_cash[stage_num] = 0
	add_cash(amount)
	save_game()
	return amount


func notify_stack(kind: String, count: int) -> void:
	_last_stack_kind = kind
	_last_stack_count = count
	stack_changed.emit(kind, count, carry_capacity)


func notify_order(remaining: int) -> void:
	order_changed.emit(remaining)


func save_game() -> void:
	var data := {
		"cash": cash,
		"current_stage": current_stage,
		"max_stage_unlocked": max_stage_unlocked,
		"upgrade_levels": _upgrade_levels,
		"station_levels": _station_levels,
		"helper_levels": _helper_levels,
		"unlocked_stations": _unlocked_stations,
		"unlocked_decor": _unlocked_decor,
		"decor_tokens": decor_tokens,
		"prestige_count": prestige_count,
		"prestige_currency": prestige_currency,
		"prestige_perks": _prestige_perks,
		"completed_pads": _completed_pads,
		"pad_paid": _pad_paid,
		"daily_goals": _daily_goals,
		"daily_streak": _daily_streak,
		"last_daily_day": _last_daily_day,
		"last_goals_day": _last_goals_day,
		"branch_passive_cash": _branch_passive_cash,
		"last_save_unix_time": int(Time.get_unix_time_from_system()),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed

	if data.has("cash"):
		cash = maxi(0, int(data["cash"]))
	if data.has("current_stage"):
		current_stage = clampi(int(data["current_stage"]), 1, 10)
	if data.has("max_stage_unlocked"):
		max_stage_unlocked = clampi(int(data["max_stage_unlocked"]), current_stage, 10)
	else:
		max_stage_unlocked = maxi(1, current_stage)
	_stage_name = str(get_stage_config(current_stage).get("name", "عربية الفول"))

	_upgrade_levels.clear()
	for id in _upgrades_cfg.keys():
		var k := str(id)
		if not _is_specialty_upgrade(k):
			_upgrade_levels[k] = 1
	_station_levels.clear()
	_helper_levels.clear()
	_unlocked_stations.clear()
	_unlocked_decor.clear()
	_prestige_perks.clear()
	_completed_pads.clear()
	_pad_paid.clear()
	_branch_passive_cash.clear()

	if data.has("upgrade_levels") and data["upgrade_levels"] is Dictionary:
		var saved_levels: Dictionary = data["upgrade_levels"]
		for key in saved_levels.keys():
			var k := str(key)
			var min_lvl := 0 if _is_specialty_upgrade(k) else 1
			_upgrade_levels[k] = maxi(min_lvl, int(saved_levels[key]))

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

	if data.has("unlocked_decor") and data["unlocked_decor"] is Dictionary:
		_unlocked_decor = (data["unlocked_decor"] as Dictionary).duplicate()

	if data.has("decor_tokens"):
		decor_tokens = maxi(0, int(data["decor_tokens"]))
	if data.has("prestige_count"):
		prestige_count = maxi(0, int(data["prestige_count"]))
	if data.has("prestige_currency"):
		prestige_currency = maxi(0, int(data["prestige_currency"]))
	if data.has("prestige_perks") and data["prestige_perks"] is Dictionary:
		var saved_pp: Dictionary = data["prestige_perks"]
		for key in saved_pp.keys():
			_prestige_perks[str(key)] = maxi(0, int(saved_pp[key]))

	if data.has("completed_pads") and data["completed_pads"] is Dictionary:
		_completed_pads = (data["completed_pads"] as Dictionary).duplicate()
	if data.has("pad_paid") and data["pad_paid"] is Dictionary:
		var saved_paid: Dictionary = data["pad_paid"]
		for key in saved_paid.keys():
			_pad_paid[str(key)] = maxi(0, int(saved_paid[key]))
	_restore_stage_purchases()

	if data.has("daily_streak"):
		_daily_streak = maxi(0, int(data["daily_streak"]))
	if data.has("last_daily_day"):
		_last_daily_day = maxi(0, int(data["last_daily_day"]))
	if data.has("last_goals_day"):
		_last_goals_day = maxi(0, int(data["last_goals_day"]))
	if data.has("daily_goals") and data["daily_goals"] is Array:
		_daily_goals = (data["daily_goals"] as Array).duplicate(true)
	_init_daily_goals_if_needed()

	if data.has("branch_passive_cash") and data["branch_passive_cash"] is Dictionary:
		var saved_bp: Dictionary = data["branch_passive_cash"]
		for key in saved_bp.keys():
			_branch_passive_cash[int(key)] = maxi(0, int(saved_bp[key]))

	_recalculate_stats()
	cash_changed.emit(cash)
	stage_changed.emit(current_stage, _stage_name, false)

	if data.has("last_save_unix_time"):
		var last_ts: int = int(data["last_save_unix_time"])
		var now_ts: int = int(Time.get_unix_time_from_system())
		var elapsed: int = maxi(0, now_ts - last_ts)
		if elapsed >= 60:
			var amount: int = _calculate_offline_earnings(elapsed)
			if amount > 0:
				_pending_offline_cash = amount
				_pending_offline_elapsed = mini(elapsed, _get_offline_cap_seconds())
				offline_earnings_ready.emit.call_deferred(_pending_offline_cash, _pending_offline_elapsed)


func _restore_stage_purchases() -> void:
	# Old saves can contain only a receipt, only the resulting level, or both.
	# Never replay complete_pad: it would increment levels and trigger transitions.
	for stage in range(1, 10):
		var pid := get_stage_transform_pad_id(stage)
		if pid.is_empty():
			continue
		if is_pad_completed(pid) or get_pad_remaining_cost(pid) == 0:
			max_stage_unlocked = maxi(max_stage_unlocked, stage + 1)
		if stage < max_stage_unlocked:
			_completed_pads[pid] = true
		for id in get_transform_requirements(pid):
			var cfg: Dictionary = _pads_cfg[id]
			var paid := is_pad_completed(id) or get_pad_remaining_cost(id) == 0
			# Delivery is a single unlock, even if only one half was saved.
			if cfg.has("helper_id") and cfg.has("station_unlock"):
				paid = paid or is_stage_upgrade_done(id)
			if not paid:
				continue
			_completed_pads[id] = true
			if cfg.has("helper_id"):
				_helper_levels[cfg.helper_id] = maxi(1, int(_helper_levels.get(cfg.helper_id, 0)))
			if cfg.has("station_unlock"):
				_unlocked_stations[cfg.station_unlock] = true
			if cfg.has("upgrade_id"):
				_upgrade_levels[cfg.upgrade_id] = maxi(upgrade_level(cfg.upgrade_id), _initial_upgrade_level(cfg.upgrade_id) + 1)
			if cfg.has("station_id"):
				var key := _station_axis_key(cfg.station_id, cfg.axis)
				_station_levels[key] = maxi(2, station_level(cfg.station_id, cfg.axis))


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	_completed_pads.clear()
	_pad_paid.clear()
	_station_levels.clear()
	_helper_levels.clear()
	_unlocked_stations.clear()
	_unlocked_decor.clear()
	_prestige_perks.clear()
	_branch_passive_cash.clear()
	_daily_goals.clear()
	_daily_streak = 0
	_last_daily_day = 0
	_last_goals_day = 0
	_pending_offline_cash = 0
	_pending_offline_elapsed = 0
	_rush_active = false
	_rush_remaining = 0.0
	_rush_mult = 1.0
	_rush_cooldown = RUSH_COOLDOWN_SEC

	current_stage = 1
	max_stage_unlocked = 1
	decor_tokens = 0
	prestige_count = 0
	prestige_currency = 0

	_upgrade_levels = {
		"capacity": 1,
		"bakery_speed": 1,
		"production_speed": 1,
		"speed": 1,
		"collect_radius": 1,
		"more_customers": 1,
		"tool_power": 1,
	}

	_load_economy()
	_init_daily_goals_if_needed()
	_recalculate_stats()
	cash_changed.emit(cash)
	stack_changed.emit(_last_stack_kind, _last_stack_count, carry_capacity)
	stage_changed.emit(current_stage, _stage_name, false)


func has_save() -> bool:
	## True when a parseable save with progress exists at SAVE_PATH.
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed is Dictionary and (parsed as Dictionary).has("current_stage")


func has_progress() -> bool:
	## True when starting a new game would discard something (saved or in memory).
	return has_save() or current_stage > 1 or max_stage_unlocked > 1 or cash > 0 or prestige_count > 0 or decor_tokens > 0


func start_new_game() -> void:
	## Resets progress to Stage 1, writes the fresh save and announces the new game
	## so the HUD can show the Stage 1 arrival line.
	reset_save()
	save_game()
	new_game_started.emit()


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	_apply_audio_settings()
	_save_settings()
	sound_changed.emit(sound_enabled)


func toggle_sound() -> bool:
	set_sound_enabled(not sound_enabled)
	return sound_enabled


func _apply_audio_settings() -> void:
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, not sound_enabled)


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		sound_enabled = bool((parsed as Dictionary).get("sound_enabled", true))


func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"sound_enabled": sound_enabled}))


static func format_number(value: int) -> String:
	var neg := value < 0
	var abs_val: int = absi(value)
	if abs_val >= 1000000000:
		var b_str := "%.1fB" % (float(abs_val) / 1000000000.0)
		return ("-" + b_str) if neg else b_str
	if abs_val >= 1000000:
		var m_str := "%.1fM" % (float(abs_val) / 1000000.0)
		return ("-" + m_str) if neg else m_str

	var s := str(abs_val)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if neg else out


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

	var bakery_mult: float = 1.0 + float(upgrade_level("bakery_speed") - 1) * bakery_step
	var bakery_st_mult: float = pow(0.94, float(station_level("bakery", "speed") - 1))
	bakery_interval = maxf(_min_bakery_interval * 0.6, (_base_bakery_interval / maxf(0.1, bakery_mult)) * bakery_st_mult * mgr_bakery_mult)
	bakery_capacity = _base_bakery_capacity + (station_level("bakery", "capacity") - 1) * 2

	var prod_mult: float = (1.0 + float(upgrade_level("production_speed") - 1) * prod_step) * tool_speed_mult
	var assembly_st_mult: float = pow(0.94, float(station_level("assembly", "speed") - 1))
	var taameya_st_mult: float = pow(0.94, float(station_level("taameya", "speed") - 1))
	assembly_time = maxf(_min_assembly_time * 0.6, (_base_assembly_time / maxf(0.1, prod_mult)) * assembly_st_mult * mgr_cart_mult)
	taameya_interval = maxf(_min_taameya_interval * 0.6, (_base_taameya_interval / maxf(0.1, prod_mult)) * taameya_st_mult)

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


func _calculate_offline_earnings(seconds: int) -> int:
	if seconds <= 0 or not _has_any_helper_or_manager():
		return 0
	var capped_sec: int = mini(seconds, _get_offline_cap_seconds())
	var stage_cfg: Dictionary = get_stage_config(current_stage)
	var k_rate: float = float(stage_cfg.get("income_rate_k", 1.0))
	var price_mult: float = float(stage_cfg.get("price_mult", 1.0))
	var total_helper_lvls: int = 0
	for k in _helper_levels.keys():
		total_helper_lvls += int(_helper_levels[k])
	var helper_factor: float = clampf(0.30 + 0.04 * float(total_helper_lvls), 0.30, 0.50)
	var per_sec: float = k_rate * price_mult * helper_factor * get_prestige_multiplier()
	return maxi(1, int(round(per_sec * float(capped_sec))))


func _tick_branch_passive_income(seconds: int) -> void:
	if seconds <= 0:
		return
	for s in range(7, 11):
		if s > max_stage_unlocked or s == current_stage:
			continue
		var mgr_id := "branch_manager_%d" % s
		var mgr_lvl: int = helper_level(mgr_id)
		if mgr_lvl <= 0:
			continue
		var stage_cfg: Dictionary = get_stage_config(s)
		var k_rate: float = float(stage_cfg.get("income_rate_k", 2.4))
		var price_mult: float = float(stage_cfg.get("price_mult", 10.0))
		var per_sec: float = k_rate * price_mult * 0.35 * (1.0 + 0.25 * float(mgr_lvl - 1)) * get_prestige_multiplier()
		var gain: int = maxi(1, int(round(per_sec))) * seconds
		_branch_passive_cash[s] = int(_branch_passive_cash.get(s, 0)) + gain


func _current_day_index() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


func _init_daily_goals_if_needed() -> void:
	var today: int = _current_day_index()
	if _daily_goals.size() == 3 and _last_goals_day == today:
		return
	_last_goals_day = today
	var s: int = maxi(1, current_stage)
	var pmult: float = float(get_stage_config(s).get("price_mult", 1.0))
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

	cash = int(cfg.get("starting_cash", 0))
	sandwich_price = int(cfg.get("sandwich_price", 15))
	_base_carry_capacity = int(cfg.get("base_carry_capacity", 10))
	_base_player_speed = float(cfg.get("base_player_speed", 4.2))
	_base_collect_radius = float(cfg.get("base_collect_radius", 2.0))
	_base_tool_power = float(cfg.get("base_tool_power", 1.0))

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
		var t_cfg: Dictionary = cfg["taameya_fryer"]
		_base_taameya_interval = float(t_cfg.get("base_pickup_interval", 0.24))
		_min_taameya_interval = float(t_cfg.get("min_pickup_interval", 0.10))

	if cfg.has("stage") and cfg["stage"] is Dictionary:
		var stage_cfg: Dictionary = cfg["stage"]
		current_stage = clampi(int(stage_cfg.get("number", 1)), 1, 10)
		_stage_name = str(stage_cfg.get("name", "عربية الفول"))

	if cfg.has("stages") and cfg["stages"] is Array:
		_stages_cfg = (cfg["stages"] as Array).duplicate(true)

	if cfg.has("upgrades") and cfg["upgrades"] is Dictionary:
		_upgrades_cfg = (cfg["upgrades"] as Dictionary).duplicate(true)
		for key in _upgrades_cfg.keys():
			var k := str(key)
			if not _upgrade_levels.has(k) and not _is_specialty_upgrade(k):
				_upgrade_levels[k] = 1

	if cfg.has("stations") and cfg["stations"] is Dictionary:
		_stations_cfg = (cfg["stations"] as Dictionary).duplicate(true)

	if cfg.has("helpers") and cfg["helpers"] is Dictionary:
		_helpers_cfg = (cfg["helpers"] as Dictionary).duplicate(true)

	if cfg.has("decor_sets") and cfg["decor_sets"] is Dictionary:
		_decor_cfg = (cfg["decor_sets"] as Dictionary).duplicate(true)

	if cfg.has("prestige_perks") and cfg["prestige_perks"] is Dictionary:
		_prestige_perks_cfg = (cfg["prestige_perks"] as Dictionary).duplicate(true)

	if cfg.has("pads") and cfg["pads"] is Dictionary:
		_pads_cfg = (cfg["pads"] as Dictionary).duplicate(true)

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
	cash = 0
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
