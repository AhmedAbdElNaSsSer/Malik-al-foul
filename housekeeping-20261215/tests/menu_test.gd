extends SceneTree

## Comprehensive Main Menu, Pause Sheet, Reset Confirm, Offline Earnings Timing,
## Corrupt Save Backup, Settings, and Credits verification suite for "ملك الفول".
## Uses simulated InputEventScreenTouch for button presses.
## Run:
##   D:\tools\godot\Godot_v4.8-stable_win64_console.exe --path D:\game --resolution 540x960 --script D:\game\tests\menu_test.gd

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const SAVE_PATH := "user://save.json"
const SAVE_BAK_PATH := "user://save.bak.json"
const SETTINGS_PATH := "user://settings.json"
const BigNumberScript := preload("res://scripts/core/big_number.gd")

var _main: Node = null
var _game: Node = null
var _hud: CanvasLayer = null
var _player: Node3D = null
var _loop: Node = null
var _helpers: Node = null
var _main_menu: Control = null
var _pause_sheet: Control = null
var _credits: Control = null
var _offline_modal: Control = null

var _passed: int = 0
var _failed: int = 0
var _total: int = 0


func _initialize() -> void:
	_run_suite()


func _check(label: String, ok: bool, detail: String = "") -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS [%d] %s%s" % [_total, label, (" (" + detail + ")") if not detail.is_empty() else ""])
	else:
		_failed += 1
		print("FAIL [%d] %s%s" % [_total, label, (" -> " + detail) if not detail.is_empty() else ""])


func _has_non_latin_digits(txt: String) -> bool:
	for i in range(txt.length()):
		var c: int = txt.unicode_at(i)
		if (c >= 0x0660 and c <= 0x0669) or (c >= 0x06F0 and c <= 0x06F9):
			return true
	return false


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


func _tap_canvas_pos(canvas_pos: Vector2) -> void:
	await process_frame
	_send_touch(0, canvas_pos, true)
	await process_frame
	await process_frame
	_send_touch(0, canvas_pos, false)
	await process_frame
	await process_frame
	await process_frame


func _tap_control(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	await process_frame
	var pos := _control_center_canvas(ctrl)
	await _tap_canvas_pos(pos)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _remove_user_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _collect_visible_labels(node: Node, out: Array[Label]) -> void:
	if node is Control and not (node as Control).visible:
		return
	if node is Label:
		out.append(node as Label)
	for child in node.get_children():
		_collect_visible_labels(child, out)


func _check_latin_digits_in(node: Node) -> bool:
	var labels: Array[Label] = []
	_collect_visible_labels(node, labels)
	for lbl in labels:
		if _has_non_latin_digits(lbl.text):
			return false
	return true


func _run_suite() -> void:
	await process_frame
	_game = root.get_node_or_null("Game")
	if _game == null:
		_check("Game autoload ready", false, "Missing /root/Game")
		_finish()
		return

	# Clean slate: remove save.json, save.bak.json, settings.json
	_remove_user_file(SAVE_PATH)
	_remove_user_file(SAVE_BAK_PATH)
	_remove_user_file(SETTINGS_PATH)
	_game.call("set_skip_main_menu", false)
	_game.call("set_sound_enabled", true)
	_game.call("set_music_enabled", true)
	_game.call("reset_save")

	# Boot main.tscn normally (WITHOUT skipping menu)
	var packed := load(MAIN_SCENE_PATH) as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	await _wait_frames(8)

	_hud = _main.get_node_or_null("UI") as CanvasLayer
	_player = _main.get_node_or_null("Player") as Node3D
	_loop = _main.get_node_or_null("Loop")
	_helpers = _main.get_node_or_null("Helpers")
	if _hud != null:
		_main_menu = _hud.call("get_main_menu") as Control
		_pause_sheet = _hud.call("get_pause_sheet") as Control
		_credits = _hud.call("get_credits_overlay") as Control
		_offline_modal = _hud.call("get_offline_modal") as Control

	var hud_root: Control = _hud.get_node_or_null("Root") as Control if _hud != null else null

	# 1. Main menu shown at launch with current game title, gameplay paused, HUD hidden
	var title_lbl: Label = _main_menu.find_child("GameTitleLabel", true, false) as Label if _main_menu != null else null
	_check(
		"Main menu shown at launch with game title & gameplay paused",
		_main_menu != null and _main_menu.visible and paused and hud_root != null and not hud_root.visible and title_lbl != null and title_lbl.text == "ملك الفول",
		"menu_vis=%s paused=%s hud_vis=%s title=%s" % [
			str(_main_menu != null and _main_menu.visible),
			str(paused),
			str(hud_root != null and hud_root.visible),
			title_lbl.text if title_lbl != null else "null",
		]
	)

	# 2. No save -> "كمل" hidden, "لعبة جديدة" visible
	var cont_btn: Button = _main_menu.call("get_continue_button") as Button
	var new_btn: Button = _main_menu.call("get_new_game_button") as Button
	_check(
		"No save: Continue ('كمل') hidden and New Game ('لعبة جديدة') shown",
		cont_btn != null and not cont_btn.visible and new_btn != null and new_btn.visible,
		"cont_vis=%s new_vis=%s" % [str(cont_btn.visible), str(new_btn.visible)]
	)

	# 3. Empty save treated as no save
	var f_empty := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f_empty.store_string("   \n  ")
	f_empty = null
	_main_menu.call("refresh_save_state")
	_check(
		"Empty save file treated as no save ('كمل' hidden)",
		not cont_btn.visible and not bool(_game.call("has_valid_save")),
		"cont_vis=%s" % str(cont_btn.visible)
	)

	# 4. Corrupt save backed up to save.bak.json and treated as no save
	_remove_user_file(SAVE_BAK_PATH)
	var corrupt_payload := "{not valid json!! corrupt_save_test"
	var f_bad := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f_bad.store_string(corrupt_payload)
	f_bad = null
	_main_menu.call("refresh_save_state")
	var bak_exists := FileAccess.file_exists(SAVE_BAK_PATH)
	var bak_text := ""
	if bak_exists:
		var f_bak := FileAccess.open(SAVE_BAK_PATH, FileAccess.READ)
		bak_text = f_bak.get_as_text() if f_bak != null else ""
	_check(
		"Corrupt save backed up to save.bak.json & treated as no save",
		not cont_btn.visible and bak_exists and bak_text == corrupt_payload,
		"cont_vis=%s bak_exists=%s match=%s" % [str(cont_btn.visible), str(bak_exists), str(bak_text == corrupt_payload)]
	)
	_remove_user_file(SAVE_PATH)
	_main_menu.call("refresh_save_state")

	# 5. Credits opens from Main Menu and closes via Back button (simulated touch)
	var mm_credits_btn: Button = _main_menu.call("get_credits_button") as Button
	await _tap_control(mm_credits_btn)
	var cred_open: bool = _credits != null and _credits.visible
	var cred_text: String = str(_credits.call("get_credits_text")) if _credits != null else ""
	var cred_has_content: bool = cred_text.contains("ملك الفول") or FileAccess.file_exists("res://assets/CREDITS.txt")
	var cred_latin_ok: bool = _check_latin_digits_in(_credits)
	var cred_back_btn: Button = _credits.call("get_back_button") as Button
	await _tap_control(cred_back_btn)
	var cred_closed: bool = not _credits.visible
	_check(
		"Credits opens from Main Menu, shows content, and closes via Back",
		cred_open and cred_has_content and cred_latin_ok and cred_closed and _main_menu.visible,
		"open=%s content=%s closed=%s menu_vis=%s" % [str(cred_open), str(cred_has_content), str(cred_closed), str(_main_menu.visible)]
	)

	# 6. New Game with NO save starts directly (no confirm dialog) and writes a fresh save
	await _tap_control(new_btn)
	await _wait_frames(5)
	_check(
		"New Game with no save starts directly into Stage 1 gameplay & writes fresh save",
		not _main_menu.visible and not bool(_main_menu.call("is_confirm_dialog_visible")) and not paused and hud_root.visible and int(_game.call("get_stage_number")) == 1 and bool(_game.call("has_valid_save")),
		"menu_vis=%s paused=%s hud_vis=%s stage=%d has_save=%s" % [
			str(_main_menu.visible), str(paused), str(hud_root.visible),
			int(_game.call("get_stage_number")), str(_game.call("has_valid_save"))
		]
	)

	# 7. HUD ☰ MenuButton exists (and no settings gear in HUD), opens Pause Sheet & freezes gameplay
	var menu_btn: Button = _hud.call("get_menu_button") as Button
	var has_gear_in_hud: bool = (
		hud_root.find_child("*Gear*", true, false) != null
		or hud_root.find_child("*Settings*", true, false) != null
	)
	_check(
		"HUD has ☰ MenuButton replacing any settings gear",
		menu_btn != null and menu_btn.is_visible_in_tree() and not has_gear_in_hud,
		"menu_btn=%s gear=%s" % [str(menu_btn != null and menu_btn.is_visible_in_tree()), str(has_gear_in_hud)]
	)

	# Start rush hour + spawn customer + conveyor activity so we can verify pause truly freezes timers/entities
	_game.call("debug_jump_to_stage", 3, 50000)
	_game.call("buy_helper_upgrade", "cook")
	_game.call("buy_helper_upgrade", "conveyor")
	_game.call("trigger_rush_hour", 25.0)
	await _wait_frames(20)

	# Tap ☰ MenuButton
	await _tap_control(menu_btn)
	await _wait_frames(4)
	var pause_opened: bool = _pause_sheet != null and _pause_sheet.visible and paused
	var rush_t0: float = float(_game.get("_rush_remaining"))
	var cm: Node = _loop.call("get_customer_manager")
	var waiting0: Array = cm.call("get_waiting_customers") if cm != null and cm.has_method("get_waiting_customers") else []
	var cust_pos0: Vector3 = (waiting0[0] as Node3D).global_position if waiting0.size() > 0 else Vector3.ZERO
	await _wait_frames(25)
	var rush_t1: float = float(_game.get("_rush_remaining"))
	var cust_pos1: Vector3 = (waiting0[0] as Node3D).global_position if waiting0.size() > 0 and is_instance_valid(waiting0[0]) else Vector3.ZERO
	var timers_frozen: bool = absf(rush_t1 - rush_t0) < 0.0001 and cust_pos0.distance_to(cust_pos1) < 0.0001
	var pause_latin_ok: bool = _check_latin_digits_in(_pause_sheet)
	_check(
		"Tapping ☰ opens Pause Sheet and freezes gameplay timers & entities",
		pause_opened and timers_frozen and pause_latin_ok,
		"open=%s paused=%s rush=%.4f->%.4f latin=%s" % [str(pause_opened), str(paused), rush_t0, rush_t1, str(pause_latin_ok)]
	)

	# 8. Pause Sheet settings toggles (Sound & Music) & Credits from Pause Sheet
	var snd_btn: Button = _pause_sheet.call("get_sound_button") as Button
	var mus_btn: Button = _pause_sheet.call("get_music_button") as Button
	await _tap_control(snd_btn)
	await _tap_control(mus_btn)
	var toggled_off: bool = (not bool(_game.call("is_sound_enabled"))) and (not bool(_game.call("is_music_enabled")))
	var pause_cred_btn: Button = _pause_sheet.call("get_credits_button") as Button
	await _tap_control(pause_cred_btn)
	var p_cred_open: bool = _credits.visible
	await _tap_control(_credits.call("get_back_button") as Button)
	var p_cred_back: bool = (not _credits.visible) and _pause_sheet.visible and paused
	_check(
		"Pause Sheet toggles Sound/Music & opens/closes Credits while staying paused",
		toggled_off and p_cred_open and p_cred_back,
		"toggled_off=%s cred_open=%s back_to_pause=%s" % [str(toggled_off), str(p_cred_open), str(p_cred_back)]
	)

	# 9. Resume ("كمّل اللعب") closes Pause Sheet and resumes gameplay
	var resume_btn: Button = _pause_sheet.call("get_resume_button") as Button
	await _tap_control(resume_btn)
	await _wait_frames(15)
	var rush_t2: float = float(_game.get("_rush_remaining"))
	_check(
		"Resume ('كمّل اللعب') closes Pause Sheet and unpauses gameplay",
		not _pause_sheet.visible and not paused and rush_t2 < rush_t1,
		"sheet_vis=%s paused=%s rush=%.4f->%.4f" % [str(_pause_sheet.visible), str(paused), rush_t1, rush_t2]
	)

	# 10. Mutate state (Stage 4, custom cash, custom name, upgrade, helper, cooked food, player stack),
	#     then tap ☰ -> "القائمة الرئيسية" -> autosaves and shows Main Menu with "كمل" visible!
	_game.call("debug_jump_to_stage", 4, 123456)
	_game.call("buy_upgrade", "capacity")
	_game.call("buy_helper_upgrade", "tea_boy")
	_game.call("set_player_name", "المعلم تامر")
	var cooking: Node = _loop.call("get_cooking")
	if cooking != null:
		cooking.call("deposit_bread_from_helper", 4)
		cooking.call("deposit_taameya_from_helper", 4)
	if _player != null and _player.has_method("try_add_item"):
		_player.call("try_add_item", "bread")
		_player.call("try_add_item", "bread")

	var expected_cash_str: String = (_game.get("cash_bn") as BigNumberScript).to_save_string()
	var expected_cap_lvl: int = int(_game.call("upgrade_level", "capacity"))
	var writes_before: int = int(_game.call("get_save_write_count"))

	await _tap_control(menu_btn)
	await _wait_frames(4)
	var ret_mm_btn: Button = _pause_sheet.call("get_main_menu_button") as Button
	await _tap_control(ret_mm_btn)
	await _wait_frames(6)

	var writes_after: int = int(_game.call("get_save_write_count"))
	var mm_latin_ok: bool = _check_latin_digits_in(_main_menu)
	_check(
		"Return to Main Menu ('القائمة الرئيسية') autosaves and shows 'كمل'",
		_main_menu.visible and paused and cont_btn.visible and writes_after > writes_before and mm_latin_ok,
		"menu_vis=%s paused=%s cont_vis=%s writes=%d->%d latin=%s" % [
			str(_main_menu.visible), str(paused), str(cont_btn.visible), writes_before, writes_after, str(mm_latin_ok)
		]
	)

	# 11. Offline earnings popup does NOT appear over Main Menu, DOES appear after pressing "كمل"
	# Backdate last_save_unix_time in save.json by 3600 seconds
	var f_read := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var save_dict: Dictionary = JSON.parse_string(f_read.get_as_text())
	f_read = null
	save_dict["last_save_unix_time"] = int(Time.get_unix_time_from_system()) - 3600
	var f_mod := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f_mod.store_string(JSON.stringify(save_dict))
	f_mod = null

	# Scramble in-memory state to prove Continue truly loads from disk
	_game.set("cash_bn", BigNumberScript.from_int(7))
	_game.set("current_stage", 1)
	_game.set("player_name", "WRONG_MEM")
	_main_menu.call("refresh_save_state")
	await _wait_frames(5)
	var offline_hidden_on_menu: bool = (_offline_modal == null or not _offline_modal.visible)

	# Press "كمل" (Continue)
	await _tap_control(cont_btn)
	await _wait_frames(8)
	var restored_ok: bool = (
		not _main_menu.visible
		and not paused
		and int(_game.call("get_stage_number")) == 4
		and (_game.get("cash_bn") as BigNumberScript).to_save_string() == expected_cash_str
		and int(_game.call("upgrade_level", "capacity")) == expected_cap_lvl
		and int(_game.call("helper_level", "tea_boy")) >= 1
		and str(_game.get("player_name")) == "المعلم تامر"
	)
	var offline_shown_after_continue: bool = _offline_modal != null and _offline_modal.visible
	_check(
		"Continue ('كمل') restores saved state & shows offline popup AFTER menu (never over menu)",
		offline_hidden_on_menu and restored_ok and offline_shown_after_continue,
		"hidden_on_menu=%s restored=%s offline_after=%s stage=%d name=%s" % [
			str(offline_hidden_on_menu), str(restored_ok), str(offline_shown_after_continue),
			int(_game.call("get_stage_number")), str(_game.get("player_name"))
		]
	)
	if _offline_modal != null and _offline_modal.visible:
		_offline_modal.call("close_drawer")
		await _wait_frames(3)

	# 12. Return to Main Menu -> New Game with valid save shows Confirm Dialog ("متأكد؟ هتبدأ من الأول")
	await _tap_control(menu_btn)
	await _wait_frames(4)
	await _tap_control(ret_mm_btn)
	await _wait_frames(5)
	await _tap_control(new_btn)
	await _wait_frames(4)
	var confirm_vis: bool = bool(_main_menu.call("is_confirm_dialog_visible"))
	var prompt_lbl: Label = _main_menu.call("get_confirm_prompt_label") as Label
	var prompt_ok: bool = prompt_lbl != null and prompt_lbl.text.contains("متأكد؟ هتبدأ من الأول")
	var confirm_latin_ok: bool = _check_latin_digits_in(_main_menu)
	_check(
		"New Game with existing save shows confirm dialog with 'متأكد؟ هتبدأ من الأول'",
		confirm_vis and prompt_ok and confirm_latin_ok,
		"vis=%s text=%s latin=%s" % [str(confirm_vis), prompt_lbl.text if prompt_lbl != null else "null", str(confirm_latin_ok)]
	)

	# 13. Cancel button keeps save intact
	var cancel_btn: Button = _main_menu.call("get_confirm_cancel_button") as Button
	await _tap_control(cancel_btn)
	await _wait_frames(4)
	var info_after_cancel: Dictionary = _game.call("inspect_save_file")
	_check(
		"Confirm dialog Cancel keeps existing save intact",
		not bool(_main_menu.call("is_confirm_dialog_visible")) and _main_menu.visible and bool(info_after_cancel.get("valid", false)) and int(info_after_cancel.get("stage", 0)) == 4,
		"dialog_vis=%s save_stage=%d" % [str(_main_menu.call("is_confirm_dialog_visible")), int(info_after_cancel.get("stage", 0))]
	)

	# 14. Tap outside confirm dialog cancels and keeps save intact
	await _tap_control(new_btn)
	await _wait_frames(4)
	await _tap_canvas_pos(Vector2(20.0, 20.0))
	await _wait_frames(4)
	var info_after_tapout: Dictionary = _game.call("inspect_save_file")
	_check(
		"Tapping outside confirm dialog cancels & keeps existing save",
		not bool(_main_menu.call("is_confirm_dialog_visible")) and _main_menu.visible and int(info_after_tapout.get("stage", 0)) == 4,
		"dialog_vis=%s save_stage=%d" % [str(_main_menu.call("is_confirm_dialog_visible")), int(info_after_tapout.get("stage", 0))]
	)

	# 15. Confirm New Game fully resets save + runtime state to Stage 1, keeps settings, writes fresh save
	await _tap_control(new_btn)
	await _wait_frames(4)
	var confirm_ok_btn: Button = _main_menu.call("get_confirm_ok_button") as Button
	await _tap_control(confirm_ok_btn)
	await _wait_frames(6)

	var fresh_info: Dictionary = _game.call("inspect_save_file")
	var stack_cnt: int = int(_player.call("get_stack_count", "")) if _player != null and _player.has_method("get_stack_count") else -1
	var ck_bread: int = int(cooking.get("_bread_buffer")) if cooking != null else -1
	var ck_taameya: int = int(cooking.get("_taameya_buffer")) if cooking != null else -1
	var settings_kept: bool = (not bool(_game.call("is_sound_enabled"))) and (not bool(_game.call("is_music_enabled")))
	var fully_reset: bool = (
		not _main_menu.visible
		and not paused
		and hud_root.visible
		and int(_game.call("get_stage_number")) == 1
		and int(_game.get("max_stage_unlocked")) == 1
		and (_game.get("cash_bn") as BigNumberScript).is_zero()
		and int(_game.call("upgrade_level", "capacity")) == 1
		and int(_game.call("helper_level", "cook")) == 0
		and int(_game.call("helper_level", "tea_boy")) == 0
		and str(_game.get("player_name")) == "المعلم"
		and stack_cnt == 0
		and ck_bread == 0
		and ck_taameya == 0
		and bool(fresh_info.get("valid", false))
		and int(fresh_info.get("stage", 0)) == 1
		and str(fresh_info.get("cash_text", "")) == "0"
		and settings_kept
	)
	_check(
		"Confirm New Game fully resets save + runtime state to Stage 1 & writes fresh save",
		fully_reset,
		"stage=%d cash=%s cap=%d cook=%d name=%s stack=%d bread=%d fresh_valid=%s settings_kept=%s" % [
			int(_game.call("get_stage_number")),
			(_game.get("cash_bn") as BigNumberScript).format(),
			int(_game.call("upgrade_level", "capacity")),
			int(_game.call("helper_level", "cook")),
			str(_game.get("player_name")),
			stack_cnt,
			ck_bread,
			str(fresh_info.get("valid", false)),
			str(settings_kept),
		]
	)

	# Restore default settings and clean up test artifacts
	_game.call("set_sound_enabled", true)
	_game.call("set_music_enabled", true)
	_remove_user_file(SAVE_PATH)
	_remove_user_file(SAVE_BAK_PATH)
	_remove_user_file(SETTINGS_PATH)

	_finish()


func _finish() -> void:
	print("MENU_TEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, _total])
	quit(0 if _failed == 0 else 1)
