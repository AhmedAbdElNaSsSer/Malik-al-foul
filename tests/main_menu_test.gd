extends SceneTree
## Headless verification of the main menu overlay, the HUD ☰ pause modal,
## the new-game confirmation, the sound toggle and Stage 1 arrival text.

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, desc: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS | " if ok else "FAIL | ", desc)


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _find(root_node: Node, node_name: String) -> Node:
	return root_node.find_child(node_name, true, false)


func _run() -> void:
	if FileAccess.file_exists("user://save.json") or FileAccess.file_exists("user://settings.json"):
		printerr("Existing user data: run the main menu test with a fresh user data directory.")
		quit(2)
		return

	var game := root.get_node("Game")
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(4)

	var hud: Node = main.get_node("UI")
	var menu: CanvasLayer = main.get_node("MainMenu")
	var menu_root: Control = menu.get_node("Root")
	var cont_btn: Button = _find(menu_root, "ContinueButton")
	var cont_pill: Control = _find(menu_root, "ContinueStageBadge")
	var cont_label: Label = _find(menu_root, "ContinueStageLabel")
	var new_btn: Button = _find(menu_root, "NewGameButton")
	var sound_btn: Button = _find(menu_root, "SoundButton")
	var gear_btn: Button = _find(menu_root, "SettingsButton")
	var wallet_lbl: Label = _find(menu_root, "CashLabel")
	var stage_badge: Control = _find(menu_root, "StageBadge")
	var title_lbl: Label = _find(menu_root, "TitleLabel")
	var confirm: Control = _find(menu_root, "ConfirmDialog")
	var settings: Control = _find(menu_root, "SettingsModal")
	var confirm_ok: Button = _find(confirm, "ConfirmButton")
	var confirm_cancel: Button = _find(confirm, "CancelButton")

	# --- Fresh boot: no save yet ---
	_check(menu.call("is_open"), "main menu opens at boot")
	_check(not hud.get_node("Root").visible, "HUD hidden behind main menu")
	_check(title_lbl != null and title_lbl.text.replace("\n", " ") == "ملك الفول" and title_lbl.text_direction == Control.TEXT_DIRECTION_RTL, "Arabic RTL title «ملك الفول»")
	_check(_find(menu_root, "SubtitleLabel") != null and (_find(menu_root, "SubtitleLabel") as Label).text == "فول وطعمية", "ribbon subtitle «فول وطعمية»")
	_check(_find(menu_root, "CoinPill") != null and _find(menu_root, "GemPill") != null, "top bar coin and gem counters")
	_check(_find(menu_root, "ShopButton") != null and _find(menu_root, "AchievementsButton") != null, "bottom bar shop and achievements buttons")
	_check(cont_btn != null and cont_btn.disabled, "continue disabled without a save")
	_check(cont_pill != null and not cont_pill.visible, "stage badge hidden without a save")
	_check(stage_badge != null and not stage_badge.visible, "top stage pill hidden without a save")
	_check(wallet_lbl != null and wallet_lbl.text == "0", "top bar cash in Latin digits")
	_check(new_btn != null and not new_btn.disabled, "new game button ready")
	_check(gear_btn != null and sound_btn != null, "settings and sound buttons in top bar")
	_check(menu_root.mouse_filter == Control.MOUSE_FILTER_STOP, "menu blocks input behind it")
	var stage1_text: String = str(game.get_stage_config(1).get("arrival_text", ""))
	_check(not stage1_text.is_empty() and stage1_text.length() > 12, "Stage 1 has an arrival_text line")

	# Settings / info modal
	gear_btn.pressed.emit()
	await _wait_frames(2)
	_check(settings != null and settings.visible, "settings modal opens from top bar")
	var ok_btn: Button = _find(settings, "SettingsOkButton")
	ok_btn.pressed.emit()
	await _wait_frames(2)
	_check(not settings.visible, "settings modal closes")

	# Sound toggle from the top bar (persisted to user://settings.json)
	var muted_before: bool = AudioServer.is_bus_mute(AudioServer.get_bus_index("Master"))
	sound_btn.pressed.emit()
	await _wait_frames(1)
	_check(not game.sound_enabled and AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")) != muted_before, "sound button mutes the master bus")
	_check(FileAccess.file_exists("user://settings.json"), "sound preference persisted outside the save")
	var sound_icon: Control = _find(sound_btn, "SpeakerIcon")
	_check(sound_icon != null and sound_icon.muted, "speaker icon reflects muted state")
	var settings_sound_lbl: Label = _find(_find(settings, "SettingsSoundButton"), "Label")
	_check(settings_sound_lbl != null and settings_sound_lbl.text == "الصوت: مقفول", "settings modal shows the muted label")
	sound_btn.pressed.emit()
	await _wait_frames(1)
	_check(game.sound_enabled and AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")) == muted_before, "sound button unmutes again")
	_check(sound_icon != null and not sound_icon.muted and settings_sound_lbl.text == "الصوت: مفتوح", "speaker icon and settings label follow unmute")

	# New game with no save: starts immediately, no confirmation
	new_btn.pressed.emit()
	await _wait_frames(3)
	_check(not menu.call("is_open"), "new game closes the main menu")
	_check(hud.get_node("Root").visible, "HUD returns after new game")
	_check(not confirm.visible, "no reset confirmation without a save")
	_check(game.current_stage == 1 and game.cash == 0, "new game starts at Stage 1 with zero cash")
	_check(FileAccess.file_exists("user://save.json"), "new game writes a fresh save")
	_check(hud._arrival.visible and hud._arrival_text.text == stage1_text, "Stage 1 arrival line shows on new game")
	_check(hud._arrival_text.text_direction == Control.TEXT_DIRECTION_RTL, "arrival line is RTL")
	await _wait_frames(30)
	_check(menu.call("is_open") == false and hud.get_node("Root").visible, "gameplay stays live after new game")

	# --- HUD ☰ button and pause/menu modal ---
	var menu_button: Button = hud.get_node_or_null("Root/MenuButton") as Button
	_check(menu_button != null and menu_button.position.x < 120.0 and menu_button.position.y < 120.0, "☰ button in the HUD top corner")
	var stage_tag: Control = hud.get_node("Root/StageTag")
	_check(stage_tag.offset_left >= 150.0, "stage tag shifted beside the ☰ button")
	_check(hud.get_node("Root/SideMenu/SideBtn_upgrades") != null and hud.get_node("Root/Wallet") != null and hud._stage_progress != null, "existing HUD widgets intact")

	menu_button.pressed.emit()
	await _wait_frames(2)
	var pause_menu: Control = hud.call("get_pause_menu")
	_check(pause_menu != null and pause_menu.visible, "☰ opens the pause modal")
	_check(paused, "pause modal pauses the tree")
	var resume_btn: Button = _find(pause_menu, "ResumeButton")
	var main_menu_btn: Button = _find(pause_menu, "MainMenuButton")
	var pause_new_btn: Button = _find(pause_menu, "PauseNewGameButton")
	var pause_sound_btn: Button = _find(pause_menu, "PauseSoundButton")
	_check(resume_btn != null and resume_btn.text == "متابعة اللعب", "pause modal has «متابعة اللعب»")
	_check(main_menu_btn != null and main_menu_btn.text == "القائمة الرئيسية", "pause modal has «القائمة الرئيسية»")
	_check(pause_new_btn != null and pause_new_btn.text == "لعبة جديدة", "pause modal has «لعبة جديدة»")
	_check(pause_sound_btn != null, "pause modal has a sound toggle")
	pause_sound_btn.pressed.emit()
	await _wait_frames(1)
	_check(not game.sound_enabled, "pause sound toggle mutes")
	pause_sound_btn.pressed.emit()
	await _wait_frames(1)
	_check(game.sound_enabled, "pause sound toggle unmutes")

	resume_btn.pressed.emit()
	await _wait_frames(2)
	_check(not pause_menu.visible and not paused, "resume unpauses and closes the modal")

	# Drawers still work; opening the pause modal closes them first
	var upgrades_btn: Button = hud.get_node("Root/SideMenu/SideBtn_upgrades") as Button
	upgrades_btn.pressed.emit()
	await _wait_frames(2)
	var drawer: Control = hud.call("get_upgrades_drawer")
	_check(drawer.visible, "upgrades drawer still opens")
	menu_button.pressed.emit()
	await _wait_frames(2)
	_check(pause_menu.visible and not drawer.visible, "opening pause closes open drawers")
	_check(hud._stage_progress.visible, "stage progress bar remains")

	# Pause -> new game: confirmation required, cancel keeps progress
	game.add_cash(321)
	await _wait_frames(1)
	pause_new_btn.pressed.emit()
	await _wait_frames(2)
	var pause_confirm: Control = _find(pause_menu, "ConfirmDialog")
	_check(pause_confirm != null and pause_confirm.visible, "new game from pause asks for confirmation")
	_check(paused, "confirmation stays over the paused game")
	var p_cancel: Button = _find(pause_confirm, "CancelButton")
	p_cancel.pressed.emit()
	await _wait_frames(2)
	_check(not pause_confirm.visible and pause_menu.visible, "cancel closes confirmation and keeps pause modal")
	_check(game.cash == 321 and pause_menu.visible, "cancel keeps current progress")
	pause_new_btn.pressed.emit()
	await _wait_frames(2)
	var p_confirm: Button = _find(pause_confirm, "ConfirmButton")
	p_confirm.pressed.emit()
	await _wait_frames(3)
	_check(not pause_menu.visible and not paused, "confirm closes pause modal and unpauses")
	_check(game.current_stage == 1 and game.cash == 0, "confirm resets progress to Stage 1")
	_check(hud._arrival.visible and hud._arrival_text.text == stage1_text, "Stage 1 arrival line shows after in-game new game")
	_check(FileAccess.file_exists("user://save.json"), "fresh save written after reset")

	# Pause -> main menu -> continue keeps progress
	game.add_cash(777)
	await _wait_frames(1)
	menu_button.pressed.emit()
	await _wait_frames(2)
	main_menu_btn.pressed.emit()
	await _wait_frames(3)
	_check(not pause_menu.visible and not paused, "main menu from pause unpauses")
	_check(menu.call("is_open") and not hud.get_node("Root").visible, "main menu overlay covers the HUD")
	_check(cont_btn != null and not cont_btn.disabled, "continue enabled after saving")
	_check(cont_label.text.begins_with("المرحلة 1") and cont_label.text.contains("عربية الفول") and cont_pill.visible, "continue shows saved stage badge with Latin digit")
	_check(wallet_lbl.text == "777", "top bar shows current cash")
	_check(FileAccess.file_exists("user://save.json"), "leaving to main menu saved the game")
	cont_btn.pressed.emit()
	await _wait_frames(2)
	_check(not menu.call("is_open") and hud.get_node("Root").visible, "continue returns to the game")
	_check(game.cash == 777 and not paused, "continue keeps progress")

	# --- Existing save compatibility (legacy save without new keys) ---
	var menu_button2: Button = hud.get_node("Root/MenuButton") as Button
	menu_button2.pressed.emit()
	await _wait_frames(2)
	main_menu_btn.pressed.emit()
	await _wait_frames(2)
	var legacy := {
		"cash": 1234, "current_stage": 4, "max_stage_unlocked": 4,
		"upgrade_levels": {"capacity": 3}, "completed_pads": {"stage_1_transform": true},
	}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	game.load_game()
	menu.call("open_menu")
	await _wait_frames(3)
	_check(game.current_stage == 4 and game.cash == 1234, "legacy save loads unchanged")
	_check(not cont_btn.disabled and cont_label.text.begins_with("المرحلة 4"), "continue badge shows saved stage 4")
	_check(stage_badge.visible, "top stage pill visible with a save")
	_check(wallet_lbl.text == "1,234", "cash formatted with Latin digits")
	cont_btn.pressed.emit()
	await _wait_frames(2)
	_check(not menu.call("is_open") and game.current_stage == 4 and game.cash == 1234, "continue resumes the legacy save")

	# Main menu new game with an existing save asks first
	menu_button2.pressed.emit()
	await _wait_frames(2)
	main_menu_btn.pressed.emit()
	await _wait_frames(2)
	new_btn.pressed.emit()
	await _wait_frames(2)
	_check(confirm.visible, "new game with a save shows reset confirmation")
	confirm_cancel.pressed.emit()
	await _wait_frames(2)
	_check(not confirm.visible and game.current_stage == 4 and FileAccess.file_exists("user://save.json"), "cancel keeps the existing save")
	new_btn.pressed.emit()
	await _wait_frames(2)
	confirm_ok.pressed.emit()
	await _wait_frames(3)
	_check(not confirm.visible and not menu.call("is_open"), "confirm closes dialog and menu")
	_check(game.current_stage == 1 and game.cash == 0 and hud.get_node("Root").visible, "confirm resets to Stage 1")
	_check(hud._arrival.visible and hud._arrival_text.text == stage1_text, "reset shows the Stage 1 arrival line")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	_check(saved is Dictionary and int((saved as Dictionary).get("current_stage", 0)) == 1, "reset save file holds Stage 1")

	# Bottom bar shortcuts open the HUD drawers
	menu.call("open_menu")
	await _wait_frames(2)
	var shop_btn: Button = _find(menu_root, "ShopButton")
	var ach_btn: Button = _find(menu_root, "AchievementsButton")
	shop_btn.pressed.emit()
	await _wait_frames(2)
	_check(not menu.call("is_open") and hud.get_node("Root").visible, "shop shortcut returns to the HUD")
	var upgrades_drawer: Control = hud.call("get_upgrades_drawer")
	_check(upgrades_drawer != null and upgrades_drawer.visible, "shop shortcut opens the upgrades drawer")
	upgrades_drawer.call("close_drawer")
	await _wait_frames(1)
	menu.call("open_menu")
	await _wait_frames(2)
	ach_btn.pressed.emit()
	await _wait_frames(2)
	var goals_drawer: Control = hud.call("get_daily_goals_drawer")
	_check(not menu.call("is_open") and goals_drawer != null and goals_drawer.visible, "achievements shortcut opens the missions drawer")
	goals_drawer.call("close_drawer")

	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	if FileAccess.file_exists("user://settings.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.json"))
	print("MAIN_MENU_TEST_SUMMARY passed=%d failed=%d total=%d" % [passed, failed, passed + failed])
	quit(0 if failed == 0 else 1)
