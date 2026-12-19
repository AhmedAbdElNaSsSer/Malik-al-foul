extends SceneTree
## Run headless with --fixed-fps 60 in a fresh user data directory.
## The real pad completion code writes a save. Never overwrite a player's file.

const Layouts := preload("res://scripts/world/stage_layouts.gd")
var passed := 0
var failed := 0
var player: CharacterBody3D
var loop: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS | " if ok else "FAIL | ", description)


func _wait_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _phone_point(cam: Camera3D, pos: Vector3) -> Vector2:
	# The orthographic camera keeps height. Compare against the 478x1024 reference
	# even when the headless viewport has a wider aspect ratio.
	var size := root.get_visible_rect().size
	return (cam.unproject_position(pos) - size * 0.5) * (1024.0 / size.y) + Vector2(239, 512)


func _visit(point: Vector3, zone: String, frames: int) -> void:
	_check(not player.test_move(player.global_transform, point - player.global_position), zone + " walkable path")
	player.global_position = point
	player.velocity = Vector3.ZERO
	await _wait_frames(frames)
	_check(player.global_position.distance_to(point) < 0.08, zone + " clear of collision")
	_check(loop.get_active_zone_id() == zone, zone + " active")


func _run() -> void:
	if FileAccess.file_exists("user://save.json"):
		printerr("Existing save: run the Hara test with a fresh user data directory.")
		quit(2)
		return
	var game := root.get_node("Game")
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	player = main.get_node("Player")
	loop = main.get_node("Loop")
	var layout := Layouts.get_layout(1)
	var customers: Node = loop.get_customer_manager()
	var cart: Node = loop.get_cooking()
	var pads: Array = get_first_node_in_group("pad_manager").get_pads()
	_check(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_PORTRAIT, "fixed portrait, no sensor")
	await _wait_frames(2)
	var cam := root.get_camera_3d()
	var first: Node3D = customers.get_customers()[0]
	_check(_phone_point(cam, first.global_position).distance_to(Vector2(51, 740)) < 10, "entry at bottom-left curb")
	await _wait_frames(88)
	_check(_phone_point(cam, first.global_position).distance_to(Vector2(166, 656)) < 25, "walk up the inward lane")
	await _wait_frames(90)
	_check(player.global_position.is_equal_approx(layout.player_spawn), "player spawn")
	_check(customers.get_active_customer_count() == 3, "three customers in service")
	_check(customers.get_total_stool_count() == 0 and layout.tables.is_empty(), "queue only, no eat stools")
	_check(pads.all(func(p): return not p.visible and not p.monitoring), "no ground upgrade pads in Stage 1")
	_check(cam.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(cam.size, 22.6), "orthographic framing")
	var front: Node = customers.get_front_customer()
	_check(front != null, "front customer waiting")
	if front != null:
		_check(_phone_point(cam, front.global_position).distance_to(Vector2(267, 590)) < 12, "front at arrow tip by the cart")
		var face := atan2(layout.cart_pos.x - front.global_position.x, layout.cart_pos.z - front.global_position.z)
		_check(absf(wrapf(front.rotation.y - face, -PI, PI)) < 0.45, "front customer faces the cart")
	await _visit(loop.get_bakery().get_standing_spot(), "bakery", 110)
	var last := _phone_point(cam, first.global_position)
	for follower in customers.get_customers().slice(1):
		var point := _phone_point(cam, follower.global_position)
		_check(point.x < last.x and point.y > last.y, "queue extends down-left away from the fryer")
		last = point
	_check(player.get_stack_count("bread") > 0, "pickup at bakery counter")
	var aisle := Vector3(-3.24, 0, 0.83)
	_check(not player.test_move(player.global_transform, aisle - player.global_position), "exit bakery past cart wheel")
	player.global_position = aisle
	await _visit(cart.get_bread_dropoff_spot(), "bread_dropoff", 110)
	_check(cart.get_bread_buffer() > 0, "bread delivered")
	await _visit(loop.get_taameya().get_standing_spot(), "taameya_fryer", 80)
	_check(player.get_stack_count("taameya") > 0, "pickup at frying pan")
	await _visit(cart.get_assembly_spot(), "cart_assembly", 160)
	_check(cart.get_output_count() > 0, "cart assembles sandwiches")
	# Collect on the outer side of the tray's pickup zone. Its center now
	# overlaps service and would start the buyer's exit during this wait.
	await _visit(cart.get_output_tray_spot() + Vector3(0, 0, 0.90), "output_tray", 220)
	_check(player.get_stack_count("sandwich") > 0, "tray pickup")
	var exits: Array[Vector2] = []
	front.exited_street.connect(func(buyer): exits.append(_phone_point(cam, buyer.global_position)), CONNECT_ONE_SHOT)
	var serve: Vector3 = customers.get_counter_serve_spot()
	_check(_phone_point(cam, serve).x > _phone_point(cam, front.global_position).x + 28, "serve target clears buyer in portrait")
	var area: PackedVector2Array = layout.counter_serve_area
	for slot in layout.counter_slots:
		var buyer := Vector2(slot.x, slot.z)
		var clearance := INF
		for i in area.size():
			var edge := Geometry2D.get_closest_point_to_segment(buyer, area[i - 1], area[i])
			clearance = minf(clearance, buyer.distance_to(edge))
		_check(not Geometry2D.is_point_in_polygon(buyer, area) and clearance > 0.72, "serve area clears queue slot " + str(slot))
	_check(serve.distance_to(cart.get_assembly_spot().lerp(cart.get_output_tray_spot(), 0.5)) < 0.4, "server at the cart front")
	await _visit(serve, "counter_serve", 100)
	_check(front.get_remaining_qty() == 0, "front order served")
	var outbound := _phone_point(cam, front.global_position)
	_check(outbound.x > 225 and outbound.y > 635, "served customer walks down the outward lane")
	await _wait_frames(260)
	_check(customers.get_front_customer() != front, "queue advances")
	_check(front.get_state_name() != "SITTING_EATING", "served customer does not stop to eat")
	# Money is left on the standing tile in front of the cart. The player is already
	# beside that tile, so it is collected without walking to the old lower sidewalk point.
	var stood: Vector3 = layout.sidewalk_payment
	_check(stood.distance_to(customers.get_counter_spot()) < 0.45, "cash stays on the front tile")
	_check(player.global_position.distance_to(Vector3(stood.x, player.global_position.y, stood.z)) < 1.8, "still beside the standing place")
	await _wait_frames(20)
	_check(game.cash > 0, "payment collected where the customer stood")
	await _wait_frames(180)
	_check(not exits.is_empty() and exits[0].y > 1090, "buyer leaves below the bottom of the screen")
	await _check_cart_front_sales(customers, cart, layout)
	game.add_cash(1000)
	var configs: Array = game.get_stage_pads(1)
	# Standing on former ground pad spots must not charge anything.
	for i in 4:
		var id: String = configs[i].id
		_check(not pads[i].visible and not pads[i].monitoring, "ground pad disabled " + id)
		player.global_position = layout.pad_positions[i]
		await _wait_frames(15)
		_check(not game.is_pad_completed(id) and game.get_pad_paid(id) == 0, "no ground payment on " + id)
	player.global_position = layout.player_spawn
	await _wait_frames(5)

	# Buy Stage 1 upgrades and Stage 1 -> 2 transform from the Upgrades drawer.
	var hud: Node = main.get_node("UI")
	var drawer: Control = hud.call("get_upgrades_drawer")
	_check(drawer != null, "upgrades drawer exists")
	drawer.call("open_drawer", "player")
	await _wait_frames(2)
	var next_btn: Button = drawer.find_child("NextStageButton", true, false) as Button
	_check(next_btn != null and next_btn.visible and next_btn.disabled, "stage transform waits for all three upgrades")
	var before_bakery: int = game.upgrade_level("bakery_speed")
	_check(game.buy_upgrade("bakery_speed") and game.upgrade_level("bakery_speed") == before_bakery + 1, "buy bakery_speed in Upgrades tab")
	_check(game.buy_upgrade("capacity") and game.upgrade_level("capacity") == 2, "buy capacity in Upgrades tab")
	_check(game.buy_upgrade("production_speed") and game.upgrade_level("production_speed") == 2, "buy production_speed in Upgrades tab")
	_check(not next_btn.disabled and hud._stage_progress._bar.value == 3, "regular upgrades fill the Stage 1 gate")
	next_btn.pressed.emit()
	await _wait_frames(2)
	_check(game.current_stage == 2, "transformation via Upgrades tab")
	_check(pads.all(func(p): return not p.visible and not p.monitoring), "no ground upgrade pads in Stage 2")
	var arriving: Node3D = customers.get_customers()[0]
	_check(_phone_point(cam, arriving.global_position).distance_to(Vector2(51, 740)) < 10, "Stage 2 bottom curb entry")
	await _wait_frames(278)
	_check(main.has_node("World/GeneratedArt/Filaments") and is_equal_approx(cart.rotation.y, layout.cart_yaw), "Stage 2 hara and cart orientation")
	_check(is_equal_approx(cam.size, layout.camera_ortho_size), "unchanged hara camera")
	_check(hud.get_node("Root/StageTag/Margin/HBox/StageNumBadge/StageNumLabel").text == "2", "Latin Stage 2 badge")
	_check(hud.get_node("Root/StageTag/Margin/HBox/StageNameLabel").text == "عربية الفول", "Stage 2 cart title")
	var upgrades := hud.get_node("Root/SideMenu/SideBtn_upgrades") as Button
	var branches := hud.get_node("Root/SideMenu/BranchesBtn") as Button
	_check(upgrades.get_theme_stylebox("normal").bg_color == branches.get_theme_stylebox("normal").bg_color, "gold upgrades button")
	var second := cart.get_node_or_null("SecondQidraLid") as MeshInstance3D
	var first_pot := cart.get_node("Qidra") as Node3D
	_check(second != null and second.visible, "second ful pot visible")
	if second != null:
		var gap := first_pot.position - second.position
		_check(gap.x > 1.16 and is_zero_approx(gap.y) and is_zero_approx(gap.z), "pots side by side in one row")
	_check(customers.get_total_stool_count() == 0 and customers.get_active_customer_count() == 3, "Stage 2 standing queue only")
	var stage2 := Layouts.get_layout(2)
	_check(stage2.helper_homes.server == serve and customers.get_counter_serve_spot() == serve and stage2.counter_serve_area == area, "same cart-front server and wide zone")
	_check(customers.get_front_customer() == arriving and arriving.global_position.distance_to(layout.counter_slots[0]) < 0.12, "Stage 2 buyer stands at cart")
	_check(absf(wrapf(arriving.rotation.y - layout.counter_yaw, -PI, PI)) < 0.45, "Stage 2 buyer faces cart")
	var payments: Array[Vector3] = []
	customers.payment_dropped.connect(func(_amount, point): payments.append(point), CONNECT_ONE_SHOT)
	exits.clear()
	arriving.exited_street.connect(func(buyer): exits.append(_phone_point(cam, buyer.global_position)), CONNECT_ONE_SHOT)
	player.add_to_stack("sandwich", arriving.get_remaining_qty())
	player.global_position = Vector3(-0.25, 0, 2.15)
	await _wait_frames(100)
	_check(arriving.get_remaining_qty() == 0, "Stage 2 sale from outer sidewalk")
	_check(payments.size() == 1 and payments[0].is_equal_approx(stood), "Stage 2 payment on standing tile")
	await _wait_frames(460)
	_check(not exits.is_empty() and exits[0].y > 1090, "Stage 2 buyer leaves through bottom")
	cart.deposit_bread_from_helper(1)
	cart.deposit_taameya_from_helper(1)
	_check(cart.get_node("BreadDropoffBoard").visible and cart.get_node("TaameyaPrepBoard").visible, "paired cart shows buffered ingredients")
	await _wait_frames(160)
	_check(cart.get_output_count() > 0 and cart.get_node("OutputTray").visible, "paired cart shows assembled sandwiches")
	cart.take_sandwich_for_helper(cart.get_output_count())
	_check(not cart.get_node("OutputTray").visible, "empty tray clears the countertop")

	game.add_cash(1125)
	drawer.call("open_drawer", "player")
	for id in ["unlock_shop_boy", "unlock_foul_oil", "unlock_server"]:
		_check(game.buy_stage_upgrade(id), "Stage 2 requirement: " + id)
	next_btn.pressed.emit()
	# Keep the queue waiting until the manual ingredient deposit below.
	var shop_boy: Node = get_first_node_in_group("helpers").get_helper("shop_boy")
	_check(shop_boy.is_active(), "shop boy stays hired on entering the small shop")
	shop_boy.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait_frames(2)
	var shop := Layouts.get_layout(3)
	var worker: Node3D = get_first_node_in_group("helpers").get_helper("server")
	var shop_buyer: Node3D = customers.get_customers()[0]
	_check(game.current_stage == 3 and shop.tier == 1 and shop.shop_counter, "Stage 3 small shop on the sidewalk")
	_check(hud._stage_num_label.text == "3" and hud._stage_name_label.text == "المحل الصغير", "small shop badge")
	_check(upgrades.get_theme_stylebox("normal").bg_color == branches.get_theme_stylebox("normal").bg_color, "Stage 3 yellow upgrades button")
	_check(worker.visible and worker.is_active() and game.helper_level("server") == 1, "server included on arrival")
	_check(worker.global_position == shop.helper_homes.server and worker.global_position.x > shop.cart_pos.x, "server inside shop")
	_check(_phone_point(cam, shop_buyer.global_position).distance_to(Vector2(51, 740)) < 10, "Stage 3 bottom curb entry")
	_check(shop.counter_serve_area == area and customers.get_counter_serve_spot() == serve, "unchanged shop service area")
	_check(not second.visible and not first_pot.get_node("QidraBody").visible and shop.cart_pots.size() == 3, "open pots replace cart")
	_check(main.has_node("World/GeneratedArt/Filaments") and is_equal_approx(cam.size, layout.camera_ortho_size), "same hara and camera")
	_check(customers.get_total_stool_count() == 0 and shop.tables.is_empty(), "shop has no dining")
	await _wait_frames(278)
	_check(not hud._arrival.visible and customers.get_front_customer() == shop_buyer, "banner fades during approach")
	_check(customers.get_active_customer_count() == 3 and shop_buyer.global_position.distance_to(layout.counter_slots[0]) < 0.12, "Stage 3 standing queue")
	payments.clear()
	customers.payment_dropped.connect(func(_amount, point): payments.append(point), CONNECT_ONE_SHOT)
	exits.clear()
	shop_buyer.exited_street.connect(func(buyer): exits.append(_phone_point(cam, buyer.global_position)), CONNECT_ONE_SHOT)
	var qty: int = shop_buyer.get_remaining_qty()
	cart.deposit_bread_from_helper(qty)
	cart.deposit_taameya_from_helper(qty)
	await _wait_frames(360)
	_check(payments.size() == 1 and payments[0].is_equal_approx(stood), "included worker serves sandwiches, buyer pays on front tile")
	_check(worker.global_position == shop.helper_homes.server, "worker serves from behind counter")
	await _wait_frames(420)
	_check(not exits.is_empty() and exits[0].y > 1090, "Stage 3 customer exits below screen")
	var next_buyer: Node = customers.get_front_customer()
	if next_buyer != null:
		player.add_to_stack("sandwich", next_buyer.get_remaining_qty())
		player.global_position = serve
		await _wait_frames(100)
	_check(next_buyer != null and next_buyer.get_remaining_qty() == 0, "player can still serve at the shop front")
	_check(player.global_position.distance_to(serve) < 0.08, "shop counter collision clears the service point")
	shop_boy.process_mode = Node.PROCESS_MODE_INHERIT
	await _check_bakery_boy(game, shop)
	game.debug_jump_to_stage(4)
	await _wait_frames(60)
	var indoor_boy: Node3D = get_first_node_in_group("helpers").get_helper("bakery_boy")
	var indoor := Layouts.get_layout(4)
	var art := main.get_node("World/GeneratedArt")
	_check(indoor_boy != null and indoor_boy.is_visible_in_tree() and indoor_boy._oven == indoor.bakery_standing and indoor_boy._shop.z < indoor.cart_pos.z, "runner goes from bread table to staff side of counter")
	_check(cart.rotation.y == 0 and art.has_node("ShopDetails") and art.has_node("Filaments"), "neighborhood shop and warm lighting")
	var view := root.get_visible_rect()
	_check(cam.size >= indoor.camera_ortho_size - 0.01 and view.has_point(cam.unproject_position(Vector3(-5.49, 1, -5))) and view.has_point(cam.unproject_position(Vector3(5.49, 0, 9.85))), "shop camera frames oven and opposite corner")
	_check(indoor.tables.size() == 8 and customers.get_total_stool_count() == 32 and art.has_node("Kilim") and art.has_node("CementRosettes"), "Stage 4 dining hall with live seats and rug")
	_check(not second.visible and not first_pot.get_node("QidraBody").visible and first_pot.global_position.x < cart.global_position.x, "batched service pot replaces the old indoor pot")
	_check(indoor.hearth_pots.size() == 3 and indoor.hearth_pots.all(func(p): return p.x > 0 and p.z < indoor.taameya_pos.z), "three ful pots on back-right hearth")
	_check(indoor.bakery_pos.x < 0 and indoor.bakery_pos.z < indoor.cart_pos.z and not loop.get_bakery().get_node("Visuals/BakeryOven").visible, "single custom oven on back left")
	_check(indoor.extra_stations.size() == 2 and indoor.extra_stations.potato.pos.x > indoor.taameya_pos.x and indoor.extra_stations.egg.pos.z > indoor.taameya_pos.z, "right-hand fryer pair and front egg bay, no sixth room")
	_check(indoor.counter_slots.all(func(p): return p.z > indoor.cart_pos.z) and worker.global_position == indoor.helper_homes.server, "customers in front, server stays behind display")
	_check(indoor.pad_positions.is_empty() and not main.has_node("World/WorldCollision/PartLeft_1"), "no ground pad locations or old partitions")
	_check(art.has_node("FryerTiles") and art.has_node("FryerSplash") and art.has_node("EggFront") and art.has_node("EggSplash"), "Stage 4: terracotta fryer and matching ceramic walls after both unlocks")
	_check(main.has_node("World/WorldCollision/BakeryLeftJamb") and main.has_node("World/WorldCollision/BakeryRightJamb"), "Stage 4: partition with bakery doorway")
	_check(loop.get_active_zone_id() != "station_egg" and not loop.get_extra_station("egg").get_node("FloorRing").is_visible_in_tree(), "Stage 4: arriving at the entrance does not trigger egg pickup")
	var fryer_approach := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.24))
	_check(not player.test_move(fryer_approach, Vector3(4.39, 0, 0)), "open aisle from kitchen to potato fryer")
	var before_pickup: int = player.get_stack_count("taameya")
	await _visit(indoor.taameya_standing, "taameya_fryer", 12)
	var sizzle := loop.get_taameya().get_node("SizzleBatch") as MeshInstance3D
	_check(sizzle.is_visible_in_tree() and sizzle.mesh != null and player.get_stack_count("taameya") > before_pickup, "Stage 4: live patties and pickup at the steel counter")
	_check(player.test_move(player.global_transform, indoor.taameya_pos - player.global_position), "Stage 4: taameya counter blocks entry")
	for kind in ["potato", "egg"]:
		var pickup_spot: Vector3 = indoor.extra_stations[kind].standing
		player.global_position = pickup_spot
		await _wait_frames(4)
		_check(loop.get_active_zone_id() == "station_" + kind and player.global_position.distance_to(pickup_spot) < 0.08, "reachable pickup spot for " + kind)
	player.global_position = indoor.counter_serve_spot
	await _wait_frames(4)
	_check(loop.get_active_zone_id() == "counter_serve", "player can serve from the counter")
	await _check_restaurant(game, customers)
	game.debug_jump_to_stage(1)
	await _wait_frames(60)
	_check((second == null or not second.visible) and first_pot.position == Vector3(0.66, 1.38, -0.07), "return to original single-pot cart")
	_check(upgrades.get_theme_stylebox("normal").bg_color != branches.get_theme_stylebox("normal").bg_color, "original Stage 1 upgrades color restored")
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	print("HARA_SUMMARY passed=%d failed=%d total=%d" % [passed, failed, passed + failed])
	quit(0 if failed == 0 else 1)


func _check_restaurant(game: Node, customers: Node) -> void:
	game.add_cash(20000)
	for id in game.get_transform_requirements("stage_4_transform"):
		if not game.is_stage_upgrade_done(id):
			game.buy_stage_upgrade(id)
	_check(game.buy_stage_transform() and game.current_stage == 5, "Stage 5: normal restaurant arrival")
	var layout := Layouts.get_layout(5)
	var helpers := get_first_node_in_group("helpers")
	var station: Node3D = loop.get_extra_station("pickles")
	var spot: Vector3 = layout.extra_stations.pickles.standing
	await _wait_frames(60)
	_check(not station.is_visible_in_tree() and not loop._zone_ids.has("station_pickles"), "Stage 5: locked pickup absent")
	_check(layout.trash_pos == Vector3(0, 0, -4.84) and layout.pad_positions.is_empty() and customers.get_total_stool_count() == 32, "Stage 5: cupboard, terrace and no pads")
	for id in ["unlock_pickles", "unlock_manager_bakery", "unlock_manager_cart"]:
		_check(game.buy_stage_upgrade(id), "Stage 5 purchase: " + id)
	await _wait_frames(4)
	for role in ["manager_bakery", "manager_cart"]:
		var manager: Node3D = helpers.get_helper(role)
		var home: Vector3 = layout.helper_homes[role]
		_check(manager.is_active() and manager.is_visible_in_tree() and manager.global_position.is_equal_approx(home), "Stage 5: active at home " + role)
		_check(not player.test_move(Transform3D(Basis.IDENTITY, home), Vector3.RIGHT * 0.01), "Stage 5: clear floor for " + role)
	var boy: Node = helpers.get_helper("bakery_boy")
	_check(boy.is_active() and boy._oven == layout.bakery_standing and boy._shop.z < layout.cart_pos.z, "Stage 5: oven to staff counter route")
	var bakery: Node = loop.get_bakery()
	bakery.take_bread_for_helper(bakery.get_bread_count())
	helpers.get_helper("manager_bakery")._apply_manager_boost()
	_check(bakery.get_bread_count() == 1, "Stage 5: bakery manager makes bread")
	while bakery.boost_from_manager():
		pass
	var upper := 0
	var lower := 0
	for loaf in bakery._bread_meshes:
		if loaf.is_visible_in_tree():
			if loaf.position.y > 0.7:
				upper += 1
			else:
				lower += 1
	_check(upper > 0 and lower > 0 and upper + lower == bakery.get_bread_count(), "Stage 5: both decks show live stock")
	var cart: Node = loop.get_cooking()
	cart._taameya_buffer = 0
	helpers.get_helper("manager_cart")._apply_manager_boost()
	_check(cart._taameya_buffer == 1, "Stage 5: cart manager replenishes assembly")
	# Hold the server for a manual sale; the customer still consumes real stock.
	var server: Node = helpers.get_helper("server")
	server.process_mode = Node.PROCESS_MODE_DISABLED
	player.remove_from_stack("", player.get_stack_count(""))
	player.global_position = layout.player_spawn
	var turn := Vector3(player.global_position.x, 0, spot.z)
	_check(not player.test_move(player.global_transform, turn - player.global_position), "Stage 5: aisle from terrace to staff side")
	for step in range(1, 31):
		player.global_position = layout.player_spawn.lerp(turn, step / 30.0)
		await physics_frame
	_check(player.get_stack_count("") == 0, "Stage 5: through aisle does not collect eggs or pickles")
	_check(station.get_standing_spot().is_equal_approx(spot) and layout.counter_slots.all(func(p): return p.distance_to(spot) > 2.0), "Stage 5: pickup behind counter away from queue")
	await _visit(spot, "station_pickles", 6)
	var held: int = player.get_stack_count("pickles")
	_check(held > 0 and player.test_move(player.global_transform, Vector3.BACK), "Stage 5: take torshi without entering counter")
	var buyer: Node = customers._counter_queue[0]
	buyer.start_at_counter(0, layout.counter_slots[0], PI, true, layout.counter_slots[0], "pickles", 1)
	await _visit(layout.counter_serve_spot, "counter_serve", 15)
	_check(buyer.get_remaining_qty() == 0 and player.get_stack_count("pickles") == held - 1, "Stage 5: serve the front pickle order")
	server.process_mode = Node.PROCESS_MODE_INHERIT
	player.add_to_stack("pickles", 1)
	var discarded: int = loop.trash_bin.total_discarded
	await _visit(Vector3(0, 0, -3.9), "trash_bin", 10)
	_check(loop.trash_bin.total_discarded > discarded, "Stage 5: discard between baskets")


func _check_bakery_boy(game: Node, shop: Dictionary) -> void:
	var helpers := get_first_node_in_group("helpers")
	var transfers: Node = helpers.get_helper("conveyor")
	_check(helpers.get_helper("bakery_boy") == null and not transfers.is_active(), "no runner before purchase")
	_check(transfers.find_children("*", "GeometryInstance3D", true, false).is_empty(), "no belt geometry before purchase")
	var bakery: Node = loop.get_bakery()
	var cart: Node = loop.get_cooking()
	cart._bread_buffer = 0
	cart._refresh_all_meshes()
	while bakery.boost_from_manager():
		pass
	var initial: int = bakery.get_bread_count()
	game.add_cash(175)
	_check(game.buy_stage_upgrade("unlock_conveyor"), "buy bakery boy from Stage 3 slot")
	await _wait_frames(2)
	var boy: Node3D = helpers.get_helper("bakery_boy")
	_check(boy != null and boy.is_visible_in_tree(), "boy visible after purchase")
	if boy == null:
		return
	var board := boy.find_child("BreadBoard", true, false) as MeshInstance3D
	var bread := boy.find_child("BaladiBread", true, false) as MultiMeshInstance3D
	var taken: int = initial - bakery.get_bread_count()
	_check(taken == 6 and bakery._bread_meshes.all(func(m): return not m.visible), "full pickup removes six real and visible hara loaves")
	_check(boy.get_carry_count() == taken and bread.multimesh.visible_instance_count == taken, "board displays exactly the full pickup")
	# Envelope the hara worktops, including the tallest loaf on the bakery table.
	var table := AABB(shop.bakery_pos - Vector3(1.68, 0, 0.57), Vector3(3.36, 1.24, 1.14))
	var counter := AABB(shop.cart_pos - Vector3(0.91, 0, 2.40), Vector3(2.70, 1.04, 4.20))
	var delivered := false
	var returned := false
	var clear := true
	var board_clear := true
	var no_arrow := true
	for i in 330:
		var p := boy.global_position
		var bounds := board.global_transform * board.get_aabb()
		board_clear = board_clear and not bounds.intersects(table) and not bounds.intersects(counter)
		clear = clear and p.x > shop.bakery_pos.x + 2.0 and p.z < shop.cart_pos.z - 2.75
		for slot: Vector3 in shop.counter_slots:
			clear = clear and p.distance_to(slot) > 1.0
		no_arrow = no_arrow and not loop.get_node("GuideArrow/ArrowMesh").is_visible_in_tree()
		if board.is_visible_in_tree() and bread.multimesh.visible_instance_count > 0 and p.x > shop.cart_pos.x - 0.6:
			delivered = true
		if delivered and board.is_visible_in_tree() and bread.multimesh.visible_instance_count == 0 and p.x < 0:
			returned = true
		await physics_frame
	_check(delivered and returned and bread.multimesh.visible_instance_count > 0, "loaded to shop, empty back to oven, then reload")
	_check(clear, "runner stays off bread table, shop counter and queue")
	_check(board_clear, "bread board clears both worktops during turns")
	_check(no_arrow, "no green guide arrow during the round trip")
	_check(transfers.is_active() and transfers.find_children("*", "GeometryInstance3D", true, false).is_empty(), "active transfers have no track, rollers or riding items")


func _check_cart_front_sales(customers: Node, cart: Node, layout: Dictionary) -> void:
	# A ready sandwich must win even where a plate is closer than the serve target.
	for point: Vector3 in [cart.get_bread_dropoff_spot(), cart.get_assembly_spot(),
			cart.get_output_tray_spot(), Vector3(1.15, 0, -0.22),
			Vector3(1.15, 0, 2.35), Vector3(-0.25, 0, 2.15)]:
		for frame in 1200:
			if customers.get_front_customer() != null:
				break
			await physics_frame
		var buyer: Node = customers.get_front_customer()
		if buyer == null:
			_check(false, "buyer ready for sale at " + str(point))
			return
		var qty: int = buyer.get_remaining_qty()
		player.add_to_stack("sandwich", 1)
		player.global_position = layout.counter_slots[0]
		await _wait_frames(3)
		_check(buyer.get_remaining_qty() == qty, "no sale inside queue before " + str(point))
		player.global_position = point
		await _wait_frames(3)
		_check(player.global_position.distance_to(point) < 0.08 and buyer.get_remaining_qty() < qty, "sale at " + str(point))
		player.global_position = layout.player_spawn
		await _wait_frames(2)
