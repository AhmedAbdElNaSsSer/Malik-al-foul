extends SceneTree

## Headless GDScript Economy Simulator for "ملك الفول"
## Uses the live Game autoload and data/economy.json to simulate active play
## across 6 prestige generations and 16 stages.

const BigNumberScript := preload("res://scripts/core/big_number.gd")

const GENERATIONS_TARGET_STAGES: Array[int] = [8, 10, 12, 14, 15, 16]
const MAX_STAGE_MINUTES_FAILSAFE := 2400.0


var _ran: bool = false


func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true

	var game := root.get_node_or_null("Game")
	if game == null:
		printerr("ERROR: /root/Game autoload not found")
		quit(1)
		return true

	game.call("reset_save")
	var sanity_ok := _run_sanity_checks(game)
	game.call("reset_save")
	var result := _run_full_simulation(game)
	game.call("reset_save")

	print("============================================================")
	print("MALIK EL FOUL - ECONOMY SIMULATION REPORT")
	print("============================================================")
	for gen_info in result["generations"]:
		print("Gen %d: reached Stage %d | time=%.2f h | stars_earned_total=%d | prestige_mult=x%.2f" % [
			gen_info["gen"],
			gen_info["reached_stage"],
			gen_info["hours"],
			gen_info["stars_total"],
			gen_info["prestige_mult"],
		])
	print("------------------------------------------------------------")
	print("Per-stage total active minutes across all 6 generations:")
	var stage_mins: Array = result["stage_total_minutes"]
	for s in range(1, 17):
		print("  Stage %2d: %7.2f min (last gen: %.2f min)" % [
			s,
			float(stage_mins[s]),
			float(result["last_gen_stage_minutes"][s]),
		])
	print("------------------------------------------------------------")
	print("Top 8 longest affordability gaps:")
	for g_info in result["top_gaps"]:
		print("  %.2f min | Gen %d Stage %2d | %s (cost %s)" % [
			g_info["gap_min"], g_info["gen"], g_info["stage"], g_info["item"], g_info["cost"]
		])
	print("------------------------------------------------------------")
	print("Longest gap detail: %.2f min at Gen %d Stage %d waiting for %s (cost %s)" % [
		result["longest_gap_min"],
		result["longest_gap_gen"],
		result["longest_gap_stage"],
		result["longest_gap_item"],
		result["longest_gap_cost"],
	])
	print("SIM_FIRST_HELPER_MIN=%.2f" % result["first_helper_min"])
	print("SIM_LONGEST_GAP_MIN=%.2f" % result["longest_gap_min"])
	print("SIM_TOTAL_HOURS=%.2f" % result["total_hours"])
	print("SIM_TOTAL_SCOPE=6 prestige generations across 16 stages (Gen targets: 8,10,12,14,15,16)")
	var ok: bool = (
		sanity_ok
		and float(result["first_helper_min"]) < 5.0
		and float(result["longest_gap_min"]) <= 20.0
		and float(result["total_hours"]) >= 50.0
		and bool(result["completed_all"])
	)
	print("SIM_SANITY_OK=%s" % str(sanity_ok))
	print("SIM_ALL_PASSED=%s" % str(ok))
	print("============================================================")
	quit(0 if ok else 1)
	return true


func _run_sanity_checks(game: Node) -> bool:
	# 1. Check more_customers exact 50/100/200/400 ladder
	game.call("debug_jump_to_stage", 2, 10000)
	var mc_costs: Array[int] = []
	for _i in range(4):
		mc_costs.append(int(game.call("upgrade_cost", "more_customers")))
		if not bool(game.call("buy_upgrade", "more_customers")):
			print("SANITY FAIL: more_customers buy failed")
			return false
	if mc_costs != [50, 100, 200, 400]:
		print("SANITY FAIL: more_customers ladder=%s expected [50, 100, 200, 400]" % str(mc_costs))
		return false

	# 2. Check station level cap 13 (mini(station_max_level, stage_cap))
	game.call("reset_save")
	game.call("debug_jump_to_stage", 16, "1e25")
	for _i in range(20):
		game.call("buy_station_upgrade", "bakery", "quality")
	var b_qual: int = int(game.call("station_level", "bakery", "quality"))
	if b_qual != 13 or not bool(game.call("is_station_upgrade_maxed", "bakery", "quality")):
		print("SANITY FAIL: bakery quality cap=%d expected 13" % b_qual)
		return false

	# 3. Check 60% station_upgrades_share + missions gate on stage_1_transform
	game.call("reset_save")
	game.call("complete_pad", "upgrade_bakery_speed")
	game.call("complete_pad", "upgrade_capacity")
	game.call("complete_pad", "upgrade_production_speed")
	if bool(game.call("is_pad_soft_gate_met", "stage_1_transform")):
		print("SANITY FAIL: stage_1_transform should be locked at 0% station upgrades & incomplete missions")
		return false
	var req_txt: String = str(game.call("get_pad_requirement_text", "stage_1_transform"))
	if not req_txt.contains("60%"):
		print("SANITY FAIL: missing 60%% text in '%s'" % req_txt)
		return false
	# Buy 60% of stage 1 station upgrades (stage_cap=6 -> 5 upgrades/axis * 15 axes = 75 total -> 45 needed)
	game.call("add_cash", 10000000)
	var bought_cnt: int = 0
	for st_id in ["bakery", "taameya", "assembly", "counter", "tables"]:
		for ax in ["speed", "capacity", "quality"]:
			for _k in range(3):
				if bool(game.call("buy_station_upgrade", st_id, ax)):
					bought_cnt += 1
	# Should STILL be locked until m_s1_serve is done!
	if bought_cnt != 45 or bool(game.call("is_pad_soft_gate_met", "stage_1_transform")):
		print("SANITY FAIL: stage_1_transform should stay locked until Stage 1 serve mission is done (bought=%d)" % bought_cnt)
		return false
	game.call("record_customers_served_batch", 5)
	if not bool(game.call("is_pad_soft_gate_met", "stage_1_transform")):
		print("SANITY FAIL: stage_1_transform gate not met after 60%% station upgrades + missions (%s)" % str(game.call("get_pad_requirement_text", "stage_1_transform")))
		return false

	# 4. Check every stage 1..16's missions are achievable with that stage's own content
	var all_missions: Array = game.call("get_all_missions_config")
	var ups_cfg: Dictionary = game.get("_upgrades_cfg")
	var sts_cfg: Dictionary = game.get("_stations_cfg")
	var hlps_cfg: Dictionary = game.get("_helpers_cfg")
	for m_var in all_missions:
		if not (m_var is Dictionary):
			continue
		var m: Dictionary = m_var
		var ms: int = int(m.get("stage", 0))
		if ms <= 0:
			continue
		var mtype: String = str(m.get("type", ""))
		var tid: String = str(m.get("target_id", ""))
		match mtype:
			"hire_helper":
				if not tid.is_empty():
					if not hlps_cfg.has(tid) or int(game.call("get_helper_unlock_level", tid)) > ms:
						print("SANITY FAIL: stage %d mission %s requires helper %s unlock_level > %d" % [ms, str(m.get("id")), tid, ms])
						return false
			"unlock_station":
				if not tid.is_empty():
					if not sts_cfg.has(tid) or int(game.call("get_station_unlock_level", tid)) > ms:
						print("SANITY FAIL: stage %d mission %s requires station %s unlock_level > %d" % [ms, str(m.get("id")), tid, ms])
						return false
			"upgrade_level":
				var kind: String = str(m.get("target_kind", "upgrade"))
				if kind == "upgrade":
					if not ups_cfg.has(tid) or int(game.call("get_upgrade_unlock_level", tid)) > ms:
						print("SANITY FAIL: stage %d mission %s requires upgrade %s unlock_level > %d" % [ms, str(m.get("id")), tid, ms])
						return false
				elif kind == "station":
					if not sts_cfg.has(tid) or int(game.call("get_station_unlock_level", tid)) > ms:
						print("SANITY FAIL: stage %d mission %s requires station %s unlock_level > %d" % [ms, str(m.get("id")), tid, ms])
						return false

	return true


func _run_full_simulation(game: Node) -> Dictionary:
	var total_minutes: float = 0.0
	var first_helper_min: float = 9999.0
	var longest_gap_min: float = 0.0
	var longest_gap_gen: int = 1
	var longest_gap_stage: int = 1
	var longest_gap_item: String = ""
	var longest_gap_cost: String = "0"

	var stage_total_minutes: Array[float] = []
	var last_gen_stage_minutes: Array[float] = []
	for _i in range(17):
		stage_total_minutes.append(0.0)
		last_gen_stage_minutes.append(0.0)

	var top_gaps: Array[Dictionary] = []
	var generations_report: Array[Dictionary] = []
	var completed_all: bool = true

	for gen_idx in range(GENERATIONS_TARGET_STAGES.size()):
		var gen_num: int = gen_idx + 1
		var target_stage: int = GENERATIONS_TARGET_STAGES[gen_idx]
		var gen_minutes: float = 0.0
		var time_since_purchase_min: float = 0.0

		# Spend available prestige stars on permanent perks at start of Gen 2+
		if gen_num > 1:
			game.call("buy_prestige_perk", "start_helper")
			for _p in range(5):
				game.call("buy_prestige_perk", "income_boost")

		while true:
			var cur_stage: int = int(game.call("get_stage_number"))
			var stage_final_pad := _get_stage_final_pad_id(game, cur_stage)
			if cur_stage >= target_stage and bool(game.call("is_pad_completed", stage_final_pad)):
				break

			var cand := _pick_next_purchase(game, cur_stage, stage_final_pad)
			if cand.is_empty():
				# If only active-play missions (serve_customers / earn_cash) remain for this stage, simulate serving
				if not bool(game.call("is_pad_soft_gate_met", stage_final_pad)):
					var ips_m: BigNumberScript = _estimate_income_per_sec_bn(game)
					game.call("add_cash_bn", ips_m.mul_float(5.0))
					game.call("record_customers_served_batch", 2)
					gen_minutes += 5.0 / 60.0
					total_minutes += 5.0 / 60.0
					stage_total_minutes[cur_stage] += 5.0 / 60.0
					if gen_num == GENERATIONS_TARGET_STAGES.size():
						last_gen_stage_minutes[cur_stage] += 5.0 / 60.0
					continue
				print("EMPTY_CANDIDATES at Gen %d Stage %d" % [gen_num, cur_stage])
				completed_all = false
				break

			var cost_bn: BigNumberScript = cand["cost_bn"]
			var cash_bn: BigNumberScript = game.get("cash_bn")
			var dt_min: float = 0.0
			if cash_bn.lt(cost_bn):
				var needed_bn: BigNumberScript = cost_bn.sub_clamped(cash_bn)
				var ips_bn: BigNumberScript = _estimate_income_per_sec_bn(game)
				if not ips_bn.is_positive():
					completed_all = false
					break
				var dt_sec: float = needed_bn.div(ips_bn).to_float() * 1.0005 + 0.01
				dt_min = maxf(0.0, dt_sec / 60.0)
				if dt_min > MAX_STAGE_MINUTES_FAILSAFE:
					completed_all = false
					print("FAILSAFE timeout at Gen %d Stage %d waiting for %s (cost %s, ips %s/s, dt_min=%.1f)" % [
						gen_num, cur_stage, str(cand["label"]), cost_bn.format(), ips_bn.format(), dt_min
					])
					longest_gap_min = maxf(longest_gap_min, time_since_purchase_min + dt_min)
					longest_gap_gen = gen_num
					longest_gap_stage = cur_stage
					longest_gap_item = str(cand["label"])
					longest_gap_cost = cost_bn.format()
					break

				var earned_bn: BigNumberScript = ips_bn.mul_float(dt_sec)
				game.call("add_cash_bn", earned_bn)
				var served_cnt: int = maxi(1, int(floor(dt_sec * 0.45)))
				game.call("record_customers_served_batch", served_cnt)

			gen_minutes += dt_min
			total_minutes += dt_min
			stage_total_minutes[cur_stage] += dt_min
			if gen_num == GENERATIONS_TARGET_STAGES.size():
				last_gen_stage_minutes[cur_stage] += dt_min

			time_since_purchase_min += dt_min
			if time_since_purchase_min > longest_gap_min:
				longest_gap_min = time_since_purchase_min
				longest_gap_gen = gen_num
				longest_gap_stage = cur_stage
				longest_gap_item = str(cand["label"])
				longest_gap_cost = cost_bn.format()
			if time_since_purchase_min >= 5.0:
				top_gaps.append({
					"gap_min": time_since_purchase_min,
					"gen": gen_num,
					"stage": cur_stage,
					"item": str(cand["label"]),
					"cost": cost_bn.format(),
				})

			var bought := _execute_purchase(game, cand)
			if bought:
				time_since_purchase_min = 0.0
				if gen_num == 1 and cand["kind"] == "helper" and first_helper_min > 9000.0:
					first_helper_min = gen_minutes
			else:
				print("FAILED_PURCHASE at Gen %d Stage %d: %s (cost=%s cash=%s)" % [
					gen_num, cur_stage, str(cand["label"]), cost_bn.format(), (game.get("cash_bn") as BigNumberScript).format()
				])
				completed_all = false
				break

			# If final pad of target_stage was just completed, end this generation
			if cur_stage >= target_stage and bool(game.call("is_pad_completed", stage_final_pad)):
				break

		var stars_pending: int = int(game.call("get_prestige_reward"))
		var stars_before: int = int(game.get("total_stars_earned"))
		var mult_now: float = float(game.call("get_prestige_multiplier"))
		var reached_s: int = int(game.get("max_stage_unlocked"))

		generations_report.append({
			"gen": gen_num,
			"reached_stage": reached_s,
			"hours": gen_minutes / 60.0,
			"stars_total": stars_before + stars_pending,
			"prestige_mult": mult_now,
		})

		if gen_num < GENERATIONS_TARGET_STAGES.size():
			if bool(game.call("can_prestige")):
				game.call("do_prestige")
			else:
				completed_all = false
				break

	top_gaps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["gap_min"]) > float(b["gap_min"])
	)
	if top_gaps.size() > 8:
		top_gaps.resize(8)

	return {
		"generations": generations_report,
		"stage_total_minutes": stage_total_minutes,
		"last_gen_stage_minutes": last_gen_stage_minutes,
		"first_helper_min": first_helper_min,
		"longest_gap_min": longest_gap_min,
		"longest_gap_gen": longest_gap_gen,
		"longest_gap_stage": longest_gap_stage,
		"longest_gap_item": longest_gap_item,
		"longest_gap_cost": longest_gap_cost,
		"top_gaps": top_gaps,
		"total_hours": total_minutes / 60.0,
		"completed_all": completed_all,
	}


func _get_stage_final_pad_id(game: Node, stage_num: int) -> String:
	var pads: Array = game.call("get_stage_pads", stage_num)
	for p in pads:
		if p is Dictionary and bool((p as Dictionary).get("is_final_pad", false)):
			return str((p as Dictionary).get("id", ""))
	if not pads.is_empty() and pads[pads.size() - 1] is Dictionary:
		return str((pads[pads.size() - 1] as Dictionary).get("id", ""))
	return ""


func _pick_next_purchase(game: Node, cur_stage: int, stage_final_pad: String) -> Dictionary:
	var candidates: Array[Dictionary] = []

	# 1. Stage pads (including final pad when soft gate is met)
	var stage_pads: Array = game.call("get_stage_pads", cur_stage)
	for p_var in stage_pads:
		if not (p_var is Dictionary):
			continue
		var p: Dictionary = p_var
		var pid: String = str(p.get("id", ""))
		if pid.is_empty() or bool(game.call("is_pad_completed", pid)):
			continue
		if not bool(game.call("is_pad_soft_gate_met", pid)):
			continue
		var p_cost: BigNumberScript = game.call("pad_cost_bn", pid)
		# Prioritize final pad immediately once soft gate is met & affordable (or cheapest)
		candidates.append({
			"kind": "pad",
			"id": pid,
			"label": "pad:" + pid,
			"cost_bn": p_cost,
			"is_final_pad": (pid == stage_final_pad),
		})

	# If final pad is already unlocked and affordable right now, take it!
	var cash_bn: BigNumberScript = game.get("cash_bn")
	for c in candidates:
		if bool(c.get("is_final_pad", false)) and cash_bn.gte(c["cost_bn"]):
			return c

	# 2. Sub-upgrades
	var sub_cfg: Dictionary = game.get("_sub_upgrades_cfg")
	for sid_var in sub_cfg.keys():
		var sid: String = str(sid_var)
		if bool(game.call("is_sub_upgrade_completed", sid)):
			continue
		if not bool(game.call("is_sub_upgrade_unlocked", sid)):
			continue
		var scost: BigNumberScript = game.call("sub_upgrade_cost_bn", sid)
		candidates.append({
			"kind": "sub_upgrade",
			"id": sid,
			"label": "sub:" + sid,
			"cost_bn": scost,
		})

	# 3. Upgrades (player track + specialty)
	var up_cfg: Dictionary = game.get("_upgrades_cfg")
	for uid_var in up_cfg.keys():
		var uid: String = str(uid_var)
		if not bool(game.call("is_upgrade_unlocked_for_level", uid)):
			continue
		if not bool(game.call("is_upgrade_requirements_met", uid)):
			continue
		if bool(game.call("is_upgrade_maxed", uid)):
			continue
		var ucost: BigNumberScript = game.call("upgrade_cost_bn", uid)
		candidates.append({
			"kind": "upgrade",
			"id": uid,
			"label": "up:" + uid,
			"cost_bn": ucost,
		})

	# 4. Stations (3 axes)
	var st_cfg_all: Dictionary = game.get("_stations_cfg")
	for st_var in st_cfg_all.keys():
		var st_id: String = str(st_var)
		if not bool(game.call("is_station_unlocked_for_level", st_id)):
			continue
		if not bool(game.call("is_station_unlocked", st_id)):
			continue
		var axes: Dictionary = (st_cfg_all[st_var] as Dictionary).get("axes", {})
		for ax_var in axes.keys():
			var ax: String = str(ax_var)
			if bool(game.call("is_station_upgrade_maxed", st_id, ax)):
				continue
			var st_cost: BigNumberScript = game.call("station_upgrade_cost_bn", st_id, ax)
			candidates.append({
				"kind": "station",
				"id": st_id,
				"axis": ax,
				"label": "st:%s:%s" % [st_id, ax],
				"cost_bn": st_cost,
			})

	# 5. Helpers
	var h_cfg_all: Dictionary = game.get("_helpers_cfg")
	for hid_var in h_cfg_all.keys():
		var hid: String = str(hid_var)
		if not bool(game.call("is_helper_unlocked_for_level", hid)):
			continue
		if bool(game.call("is_helper_maxed", hid)):
			continue
		var hcost: BigNumberScript = game.call("helper_upgrade_cost_bn", hid)
		candidates.append({
			"kind": "helper",
			"id": hid,
			"label": "helper:" + hid,
			"cost_bn": hcost,
		})

	# 6. Per-machine conveyor upgrades
	var conv_ids: Array = game.call("get_conveyor_upgrade_ids")
	for cid_var in conv_ids:
		var cid: String = str(cid_var)
		if bool(game.call("is_conveyor_unlocked", cid)):
			continue
		if not bool(game.call("is_conveyor_unlocked_for_level", cid)):
			continue
		if not bool(game.call("is_conveyor_requirements_met", cid)):
			continue
		var ccost: BigNumberScript = game.call("conveyor_upgrade_cost_bn", cid)
		candidates.append({
			"kind": "conveyor_upgrade",
			"id": cid,
			"label": "conv:" + cid,
			"cost_bn": ccost,
		})

	if candidates.is_empty():
		return {}

	# Pick the cheapest candidate
	var best: Dictionary = candidates[0]
	for c in candidates:
		if (c["cost_bn"] as BigNumberScript).lt(best["cost_bn"] as BigNumberScript):
			best = c
	return best


func _execute_purchase(game: Node, cand: Dictionary) -> bool:
	var kind: String = str(cand["kind"])
	var id: String = str(cand["id"])
	match kind:
		"pad":
			var cost_bn: BigNumberScript = cand["cost_bn"]
			if not bool(game.call("try_spend_bn", cost_bn)):
				return false
			game.call("complete_pad", id)
			return true
		"sub_upgrade":
			return bool(game.call("buy_sub_upgrade", id))
		"upgrade":
			return bool(game.call("buy_upgrade", id))
		"station":
			return bool(game.call("buy_station_upgrade", id, str(cand["axis"])))
		"helper":
			return bool(game.call("buy_helper_upgrade", id))
		"conveyor_upgrade":
			return bool(game.call("buy_conveyor_upgrade", id))
	return false


func _estimate_income_per_sec_bn(game: Node) -> BigNumberScript:
	var cur_stage: int = int(game.call("get_stage_number"))
	var mc_lvl: int = int(game.call("upgrade_level", "more_customers"))
	var spawn_interval: float = maxf(0.32, 2.2 * pow(0.76, float(mc_lvl - 1)))
	var stools: int = 3 if cur_stage <= 3 else (6 if cur_stage <= 5 else 9)

	var tables_spd: int = int(game.call("station_level", "tables", "speed"))
	var cleaner_spd_mult: float = float(game.call("get_cleaner_speed_mult"))
	var eat_dur: float = maxf(0.9, 2.5 * pow(0.94, float(tables_spd - 1)) * cleaner_spd_mult)

	var counter_spd: int = int(game.call("station_level", "counter", "speed"))
	var cashier_srv_mult: float = float(game.call("get_cashier_serve_mult"))
	var serve_dur: float = maxf(0.06, 0.16 * pow(0.94, float(counter_spd - 1)) * cashier_srv_mult)

	var cust_rate: float = minf(1.0 / spawn_interval, float(stools) / maxf(0.6, eat_dur + serve_dur * 2.0))

	var tables_cap: int = int(game.call("station_level", "tables", "capacity"))
	var max_q: int = mini(4, 3 + int((tables_cap - 1) / 2))
	var avg_qty: float = 0.5 * float(1 + max_q)

	var bakery_int: float = maxf(0.15, float(game.get("bakery_interval")))
	var assembly_t: float = maxf(0.10, float(game.get("assembly_time")))
	var prod_rate: float = minf(1.0 / bakery_int, 1.0 / assembly_t)

	var extra_kinds: Array[String] = ["potato", "egg", "pickles", "platter"]
	var unlocked_items: Array[String] = ["sandwich"]
	var extra_rate: float = 0.0
	for k in extra_kinds:
		if bool(game.call("is_station_unlocked", k)):
			unlocked_items.append(k)
			var spd_lvl: int = int(game.call("station_level", k, "speed"))
			extra_rate += 0.25 + 0.04 * float(spd_lvl - 1)

	var p_speed: float = float(game.get("player_speed"))
	var p_cap: int = int(game.get("carry_capacity"))
	var p_pow: float = float(game.get("tool_power"))
	var player_rate: float = 0.65 * (p_speed / 4.2) * (1.0 + 0.025 * float(p_cap - 10)) * (1.0 + 0.20 * (p_pow - 1.0))

	var conv_belts_bought: int = 0
	for cid_var in game.call("get_conveyor_upgrade_ids"):
		if bool(game.call("is_conveyor_unlocked", str(cid_var))):
			conv_belts_bought += 1

	var helper_rate: float = (
		0.25 * float(game.call("helper_level", "cook"))
		+ 0.22 * float(game.call("helper_level", "shop_boy"))
		+ 0.22 * float(game.call("helper_level", "server"))
		+ 0.28 * float(game.call("helper_level", "conveyor"))
		+ 0.08 * float(conv_belts_bought)
		+ 0.18 * float(game.call("helper_level", "waiter"))
		+ 0.20 * float(game.call("helper_level", "fryer_chef"))
		+ 0.20 * float(game.call("helper_level", "cashier"))
	)

	var items_per_sec: float = minf(cust_rate * avg_qty, minf(prod_rate + extra_rate, player_rate + helper_rate))
	items_per_sec = maxf(0.25, items_per_sec)

	# Average item price across unlocked orderable items
	var avg_price_bn := BigNumberScript.zero()
	for item_k in unlocked_items:
		avg_price_bn = avg_price_bn.add(game.call("get_item_price_bn", item_k))
	avg_price_bn = avg_price_bn.mul_float(1.0 / float(unlocked_items.size()))

	var tables_qual: int = int(game.call("station_level", "tables", "quality"))
	var table_mult: float = 1.0 + 0.06 * float(tables_qual - 1) + 0.05 * float(tables_cap - 1)
	var tip_mult: float = float(game.call("get_cleaner_tip_mult"))
	# VIP average (~10% VIP at 2.5x = 1.15) + Rush Hour average (25s at 2x per 205s = 1.12)
	var env_mult: float = 1.15 * 1.12 * table_mult * tip_mult

	var total_ips_bn: BigNumberScript = avg_price_bn.mul_float(items_per_sec * env_mult)

	# Delivery rider contribution (Stage 6+)
	var del_lvl: int = int(game.call("helper_level", "delivery_rider"))
	if del_lvl > 0 and bool(game.call("is_station_unlocked", "delivery")):
		var del_qual: int = int(game.call("station_level", "delivery", "quality"))
		var del_cap: int = int(game.call("station_level", "delivery", "capacity"))
		var del_batch: float = float(1 + int((del_cap - 1) / 2))
		var del_mult: float = 1.35 * (1.0 + 0.08 * float(del_qual - 1))
		var del_rate: float = (0.12 + 0.03 * float(del_lvl - 1)) * del_batch
		var sandwich_bn: BigNumberScript = game.call("get_item_price_bn", "sandwich")
		total_ips_bn = total_ips_bn.add(sandwich_bn.mul_float(del_rate * del_mult))

	# Branch manager passive income from earlier branches (Stages 7+)
	var max_s: int = int(game.get("max_stage_unlocked"))
	var prestige_mult: float = float(game.call("get_prestige_multiplier"))
	for b_s in range(7, cur_stage):
		if b_s > max_s:
			continue
		var mgr_lvl: int = int(game.call("helper_level", "branch_manager_%d" % b_s))
		if mgr_lvl <= 0:
			continue
		var scfg: Dictionary = game.call("get_stage_config", b_s)
		var k_rate: float = float(scfg.get("income_rate_k", 2.4))
		var pmult: float = float(game.call("get_stage_price_mult", b_s))
		var b_ips: float = k_rate * pmult * 0.35 * (1.0 + 0.25 * float(mgr_lvl - 1)) * prestige_mult
		total_ips_bn = total_ips_bn.add(BigNumberScript.from_float(b_ips))

	return total_ips_bn
