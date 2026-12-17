extends SceneTree

## Headless App Lifecycle verification suite for "ملك الفول".
## Tests auto-pause/save on PAUSED / FOCUS_OUT, resume/offline earnings on
## RESUMED / FOCUS_IN, WM_CLOSE_REQUEST save, WM_GO_BACK_REQUEST drawer/pause
## handling, joystick release, main menu isolation, and backward-compatible saves.
## Run:
##   godot --headless --path . --script tests/lifecycle_test.gd

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const SAVE_PATH := "user://save.json"
const SAVE_BAK_PATH := "user://save.bak.json"
const SETTINGS_PATH := "user://settings.json"
const BigNumberScript := preload("res://scripts/core/big_number.gd")

var _main: Node = null
var _game: Node = null
var _hud: CanvasLayer = null
var _lifecycle: Node = null
var _joystick: Control = null
var _main_menu: Control = null
var _pause_sheet: Control = null
var _credits: Control = null
var _offline_modal: Control = null
var _upgrades_drawer: Control = null

var _passed: int = 0
var _failed: int = 0
var _total: int = 0

var _offline_signal_count: int = 0
var _last_offline_signal_amount: int = 0
var _last_offline_signal_elapsed: int = 0


func _initialize() -> void:
	_run_suite()


func _check(label: String, ok: bool, detail: String = "") -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS | %s%s" % [label, (" (" + detail + ")") if not detail.is_empty() else ""])
	else:
		_failed += 1
		print("FAIL | %s%s" % [label, (" -> " + detail) if not detail.is_empty() else ""])


func _on_offline_ready(amount: int, elapsed_sec: int) -> void:
	_offline_signal_count += 1
	_last_offline_signal_amount = amount
	_last_offline_signal_elapsed = elapsed_sec


func _reset_offline_signal_spy() -> void:
	_offline_signal_count = 0
	_last_offline_signal_amount = 0
	_last_offline_signal_elapsed = 0


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _remove_user_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _canvas_to_event_pos(canvas_pos: Vector2) -> Vector2:
	return root.get_screen_transform() * canvas_pos


func _control_center_canvas(ctrl: Control) -> Vector2:
	return ctrl.get_global_transform_with_canvas() * (ctrl.size * 0.5)


func _send_touch(index: int, canvas_pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = _canvas_to_event_pos(canvas_pos)
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _send_drag(index: int, canvas_pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = _canvas_to_event_pos(canvas_pos)
	Input.parse_input_event(ev)


func _tap_control(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	await process_frame
	var pos := _control_center_canvas(ctrl)
	_send_touch(0, pos, true)
	await _wait_frames(2)
	_send_touch(0, pos, false)
	await _wait_frames(3)


func _start_joystick_drag() -> void:
	var start_pos := Vector2(320.0, 1280.0)
	var drag_pos := Vector2(410.0, 1280.0)
	_send_touch(0, start_pos, true)
	await process_frame
	_send_drag(0, drag_pos)
	await _wait_frames(2)


func _read_save_dict() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var raw: String = f.get_as_text()
	f = null
	var parsed: Variant = JSON.parse_string(raw)
	return parsed if parsed is Dictionary else {}


func _write_save_dict(d: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.flush()
		f = null


func _run_suite() -> void:
	await process_frame
	_game = root.get_node_or_null("Game")
	if _game == null:
		_check("Game autoload ready", false, "Missing /root/Game")
		_finish()
		return

	_game.connect("offline_earnings_ready", _on_offline_ready)

	# 1. Project setting quit_on_go_back is false
	var quit_on_back: Variant = ProjectSettings.get_setting("application/config/quit_on_go_back", true)
	_check(
		"Project setting application/config/quit_on_go_back is false",
		quit_on_back is bool and not bool(quit_on_back),
		"value=%s" % str(quit_on_back)
	)

	# Clean slate and boot main scene with main menu visible first
	_remove_user_file(SAVE_PATH)
	_remove_user_file(SAVE_BAK_PATH)
	_remove_user_file(SETTINGS_PATH)
	_game.call("set_skip_main_menu", false)
	_game.call("reset_save")

	var packed := load(MAIN_SCENE_PATH) as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	await _wait_frames(6)

	_hud = _main.get_node_or_null("UI") as CanvasLayer
	_lifecycle = _main.get_node_or_null("AppLifecycle")
	_joystick = _hud.get_node_or_null("Root/Joystick") as Control if _hud != null else null
	if _hud != null:
		_main_menu = _hud.call("get_main_menu") as Control
		_pause_sheet = _hud.call("get_pause_sheet") as Control
		_credits = _hud.call("get_credits_overlay") as Control
		_offline_modal = _hud.call("get_offline_modal") as Control
		_upgrades_drawer = _hud.call("get_upgrades_drawer") as Control

	# 2. AppLifecycle exists on Main with PROCESS_MODE_ALWAYS (not an autoload)
	var is_autoload := root.get_node_or_null("AppLifecycle") != null
	_check(
		"AppLifecycle node attached to Main with PROCESS_MODE_ALWAYS (not autoload)",
		_lifecycle != null and _lifecycle.process_mode == Node.PROCESS_MODE_ALWAYS and not is_autoload,
		"node=%s mode=%d autoload=%s" % [str(_lifecycle != null), _lifecycle.process_mode if _lifecycle != null else -1, str(is_autoload)]
	)

	# 3. Main menu isolation: PAUSED/FOCUS_OUT/RESUMED/FOCUS_IN/CLOSE/BACK do not save, pause-sheet, or award offline
	_reset_offline_signal_spy()
	var mm_writes0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_game.call("debug_set_background_start_unix", int(Time.get_unix_time_from_system()) - 600)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_frames(3)
	var mm_writes1: int = int(_game.call("get_save_write_count"))
	_check(
		"Main menu ignores leave/return/close/back lifecycle side effects (no save, no pause sheet, no offline award)",
		_main_menu.visible and not _pause_sheet.visible and mm_writes1 == mm_writes0 and _offline_signal_count == 0 and int(_game.call("get_pending_offline_cash")) == 0 and not bool(_game.call("is_app_backgrounded")),
		"mm=%s ps=%s writes=%d->%d sig=%d pending=%d" % [
			str(_main_menu.visible), str(_pause_sheet.visible), mm_writes0, mm_writes1, _offline_signal_count, int(_game.call("get_pending_offline_cash"))
		]
	)

	# Enter active gameplay via New Game and hire a helper so offline earnings can be computed
	var new_btn: Button = _main_menu.call("get_new_game_button") as Button
	await _tap_control(new_btn)
	await _wait_frames(5)
	_game.call("debug_jump_to_stage", 3, 50000)
	_game.call("buy_helper_upgrade", "cook")
	_game.call("save_game") # ensure clean non-dirty state before testing immediate save
	await _wait_frames(3)

	# 4. Resume/Focus-In without prior background start does nothing
	_reset_offline_signal_spy()
	var w_nobg0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _wait_frames(2)
	var w_nobg1: int = int(_game.call("get_save_write_count"))
	_check(
		"RESUMED / FOCUS_IN without recorded background start does nothing",
		not paused and not _pause_sheet.visible and w_nobg1 == w_nobg0 and _offline_signal_count == 0 and int(_game.call("get_pending_offline_cash")) == 0,
		"paused=%s ps=%s writes=%d->%d sig=%d" % [str(paused), str(_pause_sheet.visible), w_nobg0, w_nobg1, _offline_signal_count]
	)

	# 5. NOTIFICATION_APPLICATION_PAUSED: immediate save (even when not dirty), pauses tree, opens pause sheet, releases joystick
	await _start_joystick_drag()
	var joy_vec_before_pause: Vector2 = _joystick.call("get_vector")
	var dirty_before_pause: bool = bool(_game.call("is_save_dirty"))
	var w_pause0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait_frames(3)
	var w_pause1: int = int(_game.call("get_save_write_count"))
	var joy_vec_after_pause: Vector2 = _joystick.call("get_vector")
	var joy_idx_after_pause: int = int(_joystick.call("get_tracked_touch_index"))
	_check(
		"NOTIFICATION_APPLICATION_PAUSED saves immediately (even clean), pauses tree, opens PauseSheet, releases joystick",
		not dirty_before_pause and w_pause1 == w_pause0 + 1 and paused and _pause_sheet.visible and joy_vec_before_pause.length() > 0.1 and joy_vec_after_pause == Vector2.ZERO and joy_idx_after_pause == -1 and bool(_game.call("is_app_backgrounded")),
		"dirty=%s writes=%d->%d paused=%s ps=%s vec=%s->%s idx=%d" % [
			str(dirty_before_pause), w_pause0, w_pause1, str(paused), str(_pause_sheet.visible), str(joy_vec_before_pause), str(joy_vec_after_pause), joy_idx_after_pause
		]
	)

	# 6. Returning after < 60 s keeps game paused on PauseSheet, awards NO offline earnings, and "كمّل اللعب" resumes
	_reset_offline_signal_spy()
	var now_short: int = int(Time.get_unix_time_from_system())
	_game.call("debug_set_background_start_unix", now_short - 30)
	var w_short0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait_frames(3)
	var w_short1: int = int(_game.call("get_save_write_count"))
	var still_paused_short: bool = paused and _pause_sheet.visible
	var no_short_award: bool = _offline_signal_count == 0 and int(_game.call("get_pending_offline_cash")) == 0 and not _offline_modal.visible and w_short1 == w_short0
	var resume_btn: Button = _pause_sheet.call("get_resume_button") as Button
	await _tap_control(resume_btn)
	await _wait_frames(3)
	_check(
		"RESUMED after <60s awards nothing, stays paused on PauseSheet, and 'كمّل اللعب' resumes",
		still_paused_short and no_short_award and not paused and not _pause_sheet.visible,
		"stayed_paused=%s no_award=%s resumed=%s" % [str(still_paused_short), str(no_short_award), str(not paused and not _pause_sheet.visible)]
	)

	# 7. NOTIFICATION_APPLICATION_FOCUS_OUT (direct notification on lifecycle + joystick): immediate save, pauses, opens PauseSheet, releases joystick
	await _start_joystick_drag()
	var joy_vec_before_focus: Vector2 = _joystick.call("get_vector")
	var w_focus0: int = int(_game.call("get_save_write_count"))
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait_frames(3)
	var w_focus1: int = int(_game.call("get_save_write_count"))
	var joy_vec_after_focus: Vector2 = _joystick.call("get_vector")
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _wait_frames(2)
	var stayed_paused_focus_in: bool = paused and _pause_sheet.visible
	await _tap_control(resume_btn)
	await _wait_frames(3)
	# Also verify DragJoystick itself resets on NOTIFICATION_APPLICATION_FOCUS_OUT directly
	await _start_joystick_drag()
	var joy_direct_before: Vector2 = _joystick.call("get_vector")
	_joystick.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var joy_direct_after: Vector2 = _joystick.call("get_vector")
	_check(
		"NOTIFICATION_APPLICATION_FOCUS_OUT saves immediately, pauses, opens PauseSheet, releases joystick; FOCUS_IN stays paused",
		w_focus1 == w_focus0 + 1 and joy_vec_before_focus.length() > 0.1 and joy_vec_after_focus == Vector2.ZERO and stayed_paused_focus_in and not paused and joy_direct_before.length() > 0.1 and joy_direct_after == Vector2.ZERO,
		"writes=%d->%d vec=%s->%s direct=%s->%s stayed=%s" % [
			w_focus0, w_focus1, str(joy_vec_before_focus), str(joy_vec_after_focus), str(joy_direct_before), str(joy_direct_after), str(stayed_paused_focus_in)
		]
	)

	# 8. PAUSED + FOCUS_OUT then RESUMED + FOCUS_IN for a >=60s gap:
	#    - background timestamp NOT overwritten and NOT double-saved
	#    - offline earnings computed ONCE
	#    - offline_modal shown and survives resume button
	#    - following cold load_game() does NOT count the same gap again
	_reset_offline_signal_spy()
	var w_dup0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait_frames(2)
	var w_dup_after_paused: int = int(_game.call("get_save_write_count"))
	var fake_bg_ts: int = int(Time.get_unix_time_from_system()) - 300
	_game.call("debug_set_background_start_unix", fake_bg_ts)
	# Also backdate save.json to fake_bg_ts to verify resume refreshes last_save_unix_time
	var disk_save := _read_save_dict()
	disk_save["last_save_unix_time"] = fake_bg_ts
	_write_save_dict(disk_save)

	# Second leave notification (FOCUS_OUT right after PAUSED) must NOT overwrite bg timestamp or double-save
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait_frames(2)
	var w_dup_after_focus: int = int(_game.call("get_save_write_count"))
	var bg_ts_preserved: bool = int(_game.call("get_background_start_unix")) == fake_bg_ts

	var expected_300_bn: BigNumberScript = _game.call("_calculate_offline_earnings_bn", 300)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _wait_frames(4)

	var pending_after_resume_bn: BigNumberScript = _game.call("get_pending_offline_cash_bn")
	var pending_elapsed_after_resume: int = int(_game.call("get_pending_offline_elapsed"))
	var saved_after_resume := _read_save_dict()
	var saved_ts_fresh: bool = abs(int(saved_after_resume.get("last_save_unix_time", 0)) - int(Time.get_unix_time_from_system())) <= 5
	var pause_kept_with_offline: bool = paused and _pause_sheet.visible and _offline_modal.visible
	_check(
		"PAUSED+FOCUS_OUT then RESUMED+FOCUS_IN (>=60s) awards offline earnings ONCE, preserves bg timestamp, refreshes save timestamp",
		w_dup_after_paused == w_dup0 + 1 and w_dup_after_focus == w_dup_after_paused and bg_ts_preserved and _offline_signal_count == 1 and pending_after_resume_bn.eq(expected_300_bn) and pending_elapsed_after_resume >= 300 and saved_ts_fresh and pause_kept_with_offline,
		"writes=%d->%d->%d bg_kept=%s sig=%d pending=%s expected=%s ts_fresh=%s ps_off=%s" % [
			w_dup0, w_dup_after_paused, w_dup_after_focus, str(bg_ts_preserved), _offline_signal_count,
			pending_after_resume_bn.to_save_string(), expected_300_bn.to_save_string(), str(saved_ts_fresh), str(pause_kept_with_offline)
		]
	)

	# Tap "كمّل اللعب": PauseSheet closes, tree unpauses, OfflineModal remains visible to claim
	await _tap_control(resume_btn)
	await _wait_frames(3)
	var offline_visible_after_unpause: bool = not paused and not _pause_sheet.visible and _offline_modal.visible

	# Now simulate a cold load_game() right after the resume award -> must NOT award the same 300s gap again!
	_reset_offline_signal_spy()
	_game.call("load_game", false)
	await _wait_frames(4)
	var no_cold_re_award: bool = _offline_signal_count == 0 and int(_game.call("get_pending_offline_cash")) == 0 and not _offline_modal.visible
	_check(
		"After resume award, 'كمّل اللعب' reveals OfflineModal and a cold load_game() does NOT count the same gap again",
		offline_visible_after_unpause and no_cold_re_award,
		"vis_after_unpause=%s cold_sig=%d cold_pending=%d" % [str(offline_visible_after_unpause), _offline_signal_count, int(_game.call("get_pending_offline_cash"))]
	)

	# 9. Pending offline earnings accumulate across multiple gaps and respect offline cap
	_reset_offline_signal_spy()
	var cap_sec: int = int(_game.call("_get_offline_cap_seconds"))
	# Gap 1: 1800 s
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.call("debug_set_background_start_unix", int(Time.get_unix_time_from_system()) - 1800)
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait_frames(2)
	var after_g1_bn: BigNumberScript = _game.call("get_pending_offline_cash_bn")
	var after_g1_sec: int = int(_game.call("get_pending_offline_elapsed"))

	# Gap 2 (unclaimed): another 1200 s -> should ADD (not replace)
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.call("debug_set_background_start_unix", int(Time.get_unix_time_from_system()) - 1200)
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait_frames(2)
	var after_g2_bn: BigNumberScript = _game.call("get_pending_offline_cash_bn")
	var after_g2_sec: int = int(_game.call("get_pending_offline_elapsed"))
	var expected_g2_add: BigNumberScript = _game.call("_calculate_offline_earnings_bn", 1200)
	var additive_ok: bool = after_g2_bn.eq(after_g1_bn.add(expected_g2_add)) and after_g2_sec == after_g1_sec + 1200

	# Gap 3 (unclaimed): exceeds cap -> elapsed clamped to cap_sec
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.call("debug_set_background_start_unix", int(Time.get_unix_time_from_system()) - (cap_sec + 3600))
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait_frames(2)
	var after_g3_bn: BigNumberScript = _game.call("get_pending_offline_cash_bn")
	var after_g3_sec: int = int(_game.call("get_pending_offline_elapsed"))

	# Gap 4 (already at cap): no further cash added, no extra signal emitted
	var sig_before_g4: int = _offline_signal_count
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.call("debug_set_background_start_unix", int(Time.get_unix_time_from_system()) - 600)
	_lifecycle.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait_frames(2)
	var after_g4_bn: BigNumberScript = _game.call("get_pending_offline_cash_bn")
	var capped_ok: bool = after_g3_sec == cap_sec and after_g4_bn.eq(after_g3_bn) and _offline_signal_count == sig_before_g4
	_check(
		"Pending offline earnings accumulate additively across background gaps and strictly respect cap",
		additive_ok and capped_ok,
		"add_ok=%s g1=%d g2=%d g3=%d cap=%d sig_g4=%d->%d" % [
			str(additive_ok), after_g1_sec, after_g2_sec, after_g3_sec, cap_sec, sig_before_g4, _offline_signal_count
		]
	)
	_game.call("claim_offline_earnings", false)
	await _tap_control(resume_btn)
	await _wait_frames(3)
	if _offline_modal.visible:
		_offline_modal.call("close_drawer")
		await _wait_frames(2)

	# 10. NOTIFICATION_WM_CLOSE_REQUEST saves immediately (even when not dirty)
	_game.call("save_game")
	var dirty_before_close: bool = bool(_game.call("is_save_dirty"))
	var w_close0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _wait_frames(2)
	var w_close1: int = int(_game.call("get_save_write_count"))
	_check(
		"NOTIFICATION_WM_CLOSE_REQUEST writes save immediately (even when not dirty)",
		not dirty_before_close and w_close1 == w_close0 + 1,
		"dirty=%s writes=%d->%d" % [str(dirty_before_close), w_close0, w_close1]
	)

	# 11. WM_GO_BACK_REQUEST: closes open drawer first, then opens PauseSheet + saves, then credits-only, then resumes
	_hud.call("open_upgrades_drawer", "")
	await _wait_frames(3)
	var drawer_opened: bool = _upgrades_drawer != null and _upgrades_drawer.visible
	var w_back_drawer0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_frames(3)
	var drawer_closed_first: bool = not _upgrades_drawer.visible and not _pause_sheet.visible and not paused and int(_game.call("get_save_write_count")) == w_back_drawer0

	# Second Back (no drawer open): saves immediately + opens PauseSheet + stays open through propagate_notification!
	var w_back_pause0: int = int(_game.call("get_save_write_count"))
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_frames(3)
	var w_back_pause1: int = int(_game.call("get_save_write_count"))
	var back_opened_pause: bool = _pause_sheet.visible and paused and w_back_pause1 == w_back_pause0 + 1

	# Back while Credits is open over PauseSheet closes Credits only, keeping PauseSheet paused
	_hud.call("open_credits")
	await _wait_frames(2)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_frames(2)
	var back_closed_credits_only: bool = not _credits.visible and _pause_sheet.visible and paused

	# Back while PauseSheet is open resumes gameplay
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_frames(3)
	var back_resumed: bool = not _pause_sheet.visible and not paused
	_check(
		"WM_GO_BACK_REQUEST closes drawer first, then saves & opens PauseSheet, closes Credits alone, then resumes",
		drawer_opened and drawer_closed_first and back_opened_pause and back_closed_credits_only and back_resumed,
		"drawer=%s->%s pause=%s(w=%d->%d) cred=%s resume=%s" % [
			str(drawer_opened), str(drawer_closed_first), str(back_opened_pause), w_back_pause0, w_back_pause1, str(back_closed_credits_only), str(back_resumed)
		]
	)

	# 12. Backward compatibility: old save without any new fields loads cleanly and SAVE_VERSION == 2
	var old_save := {
		"save_version": 2,
		"progress_started": true,
		"cash": "4200",
		"lifetime_earnings": "9000",
		"current_stage": 2,
		"max_stage_unlocked": 2,
		"upgrade_levels": {"capacity": 2},
		"station_levels": {},
		"helper_levels": {},
		"unlocked_stations": {},
		"completed_pads": {},
		"pad_paid": {},
		"last_save_unix_time": int(Time.get_unix_time_from_system()),
	}
	_write_save_dict(old_save)
	var old_loaded: bool = bool(_game.call("load_game", false))
	await _wait_frames(2)
	var save_ver: int = int(_game.get("SAVE_VERSION"))
	_check(
		"Old save without any new fields loads cleanly and SAVE_VERSION stays 2",
		old_loaded and save_ver == 2 and int(_game.call("get_stage_number")) == 2 and (_game.get("cash_bn") as BigNumberScript).to_int() == 4200,
		"loaded=%s ver=%d stage=%d cash=%d" % [str(old_loaded), save_ver, int(_game.call("get_stage_number")), (_game.get("cash_bn") as BigNumberScript).to_int()]
	)

	# Cleanup test files
	_remove_user_file(SAVE_PATH)
	_remove_user_file(SAVE_BAK_PATH)
	_remove_user_file(SETTINGS_PATH)

	_finish()


func _finish() -> void:
	print("LIFECYCLE_TEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, _total])
	quit(0 if _failed == 0 else 1)
