extends SceneTree

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	_run.call_deferred()
	create_timer(90).timeout.connect(func(): quit(1))

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func _run() -> void:
	var campaign := load("res://levels/campaign.tres") as CampaignData
	check(campaign != null and campaign.validation_error().is_empty(), "Three demo levels validate")
	check(BlockData.health_text(1000000) == "1M" and BlockData.health_text(1500) == "1.5k", "Large HP labels fit inside blocks")
	var level: LevelData = campaign.levels[0]
	var invalid := LevelData.new()
	check(not invalid.validation_error().is_empty(), "Empty levels rejected")
	var block := BlockData.new()
	block.cell = Vector2i(9, 13)
	invalid.blocks.append(block)
	check(not invalid.validation_error().is_empty(), "Spawn cells rejected")
	block.cell = Vector2i(30, 2)
	check(not invalid.validation_error().is_empty(), "Out-of-bounds cells rejected")
	block.cell = Vector2i(0, 0)
	invalid.blocks.append(block.copy())
	check(not invalid.validation_error().is_empty(), "Duplicate cells rejected")
	invalid.blocks.pop_back()
	block.reward = 0
	check(not invalid.validation_error().is_empty(), "Invalid rewards rejected")

	var state := CampaignProgress.new()
	state.start_level(level)
	check(state.damage() == 1 and state.speed() == 300 and state.ball_count() == 1, "Initial stats")
	check(state.cost("damage") == 10 and state.cost("speed") == 15 and state.cost("balls") == 50, "Initial costs")
	check(not state.buy("balls"), "Cannot buy without coins")
	check(state.hit(0, 1, level), "Lethal hit destroys")
	var coins := state.coins
	check(not state.hit(0, 1, level) and state.coins == coins, "Repeated damage cannot pay twice")
	state.coins = 1000000000
	check(state.buy("damage") and state.damage() == 2 and state.cost("damage") == 15, "Damage upgrade and exponential price")
	for i in 10:
		check(state.buy("speed"), "Speed purchase %d" % i)
	check(state.speed() == 600 and state.cost("speed") == -1 and not state.buy("speed"), "Speed cap")
	for i in 19:
		check(state.buy("balls"), "Ball purchase %d" % i)
	check(state.ball_count() == 20 and not state.buy("balls"), "Ball cap")
	var saved := state.snapshot(campaign)
	var restored := CampaignProgress.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(saved)), campaign).is_empty(), "JSON restore")
	check(restored.remaining == state.remaining and restored.coins == state.coins and restored.upgrades == state.upgrades, "Restored values match")
	var bad := saved.duplicate(true)
	bad.remaining["0"] = 999999
	check(not restored.restore(bad, campaign).is_empty(), "Corrupt HP rejected")
	bad = saved.duplicate(true)
	bad.upgrades.balls = 20
	check(not restored.restore(bad, campaign).is_empty(), "Corrupt upgrade rejected")
	bad = saved.duplicate(true)
	bad.phase = 0.5
	check(not restored.restore(bad, campaign).is_empty(), "Fractional phase rejected")
	bad = saved.duplicate(true)
	bad.layout = "old campaign"
	check(not restored.restore(bad, campaign).is_empty(), "Changed campaign rejected")
	check(state.save_to(campaign, "user://self_check.json") == OK, "Save to temporary file and rename")
	check(state.save_to(campaign, "user://self_check.json") == OK, "Atomic replacement of existing save")
	check(restored.restore(JSON.parse_string(FileAccess.get_file_as_string("user://self_check.json")), campaign).is_empty(), "Disk save restores")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://self_check.json"))
	state = CampaignProgress.new()
	state.start_level(level)
	state.advance(campaign)
	check(state.phase == 0, "Cannot advance with blocks alive")
	for phase in campaign.levels.size():
		for key in state.remaining.keys():
			state.hit(int(key), 1000000, campaign.levels[phase])
		state.advance(campaign)
		check(state.phase == phase + 1, "Advance after clearing phase")
	check(state.phase == 3 and state.remaining.is_empty(), "Campaign completes without looping")
	var tough := CampaignProgress.new()
	tough.start_level(campaign.levels[1])
	check(not tough.hit(0, 1, campaign.levels[1]) and tough.remaining["0"] == 2 and tough.coins == 0, "Nonlethal damage changes HP only")

	await _check_editor()
	await _check_physics()
	print("SELF CHECK: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _check_editor() -> void:
	var panel = load("res://addons/level_editor/editor_panel.gd").new()
	root.add_child(panel)
	await process_frame
	var canvas = panel.canvas
	_mouse(canvas, Vector2(60, 60), MOUSE_BUTTON_LEFT, true)
	_mouse(canvas, Vector2(60, 60), MOUSE_BUTTON_LEFT, false)
	check(panel.level.blocks.size() == 1 and panel._dirty(), "Paint marks dirty")
	panel.history.undo()
	check(panel.level.blocks.is_empty() and not panel._dirty(), "Undo stroke restores empty level")
	panel.history.redo()
	check(panel.level.blocks.size() == 1, "Redo stroke")
	_mouse(canvas, Vector2(360, 320), MOUSE_BUTTON_LEFT, true)
	_mouse(canvas, Vector2(360, 320), MOUSE_BUTTON_LEFT, false)
	check(panel.level.blocks.size() == 1, "Painter blocks reserved spawn region")
	_mouse(canvas, Vector2(60, 60), MOUSE_BUTTON_RIGHT, true)
	_mouse(canvas, Vector2(60, 60), MOUSE_BUTTON_RIGHT, false)
	check(panel.level.blocks.is_empty(), "Right click erases")
	panel.history.undo()
	canvas.select_mode = true
	_mouse(canvas, Vector2(60, 60), MOUSE_BUTTON_LEFT, true)
	panel.health.value = 7
	check(panel.level.blocks[0].health == 7, "Selection edits HP")
	panel.history.undo()
	check(panel.level.blocks[0].health == 1, "Undo properties")
	panel.history.redo()
	panel._save("res://.godot/editor/self_check_level.tres")
	check(not panel._dirty(), "Save clears dirty flag")
	var reopened := load("res://.godot/editor/self_check_level.tres") as LevelData
	check(reopened != null and reopened.blocks[0].health == 7, "Saved editor resource reopens")
	var copy := panel.level.duplicate(true) as LevelData
	copy.blocks[0].health = 19
	check(panel.level.blocks[0].health == 7, "Duplicated level owns its block data")
	panel.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://.godot/editor/self_check_level.tres"))

func _mouse(canvas: Control, point: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	canvas._gui_input(event)

func _check_physics() -> void:
	var arena := MalwareArena.new()
	root.add_child(arena)
	var block := MalwareBlock.new()
	block.position = Vector2(400, 180)
	block.health = 100000
	arena.add_child(block)
	var impacts := [0]
	var balls: Array[AntivirusBall] = []
	for i in 20:
		var ball := AntivirusBall.new()
		ball.position = Vector2(350 + (i % 4) * 30, 290 + (i / 4) * 8)
		ball.speed = 600
		ball.direction = Vector2.from_angle(-2.3 + i * 2.399963)
		ball.block_hit.connect(func(_body): impacts[0] += 1)
		arena.add_child(ball)
		balls.append(ball)
	var escaped := false
	for frame in 1800:
		await physics_frame
		for ball in balls:
			if ball.position.x < 4 or ball.position.x > 796 or ball.position.y < 4 or ball.position.y > 356:
				escaped = true
	check(not escaped, "20 balls at max speed remain inside closed arena")
	check(impacts[0] > 5, "Physics reports block impacts")
	for ball in balls:
		check(is_equal_approx(ball.direction.length(), 1.0), "Direction stays normalized")
	arena.queue_free()
	await process_frame
	await _check_corners_and_corridor()

func _check_corners_and_corridor() -> void:
	var arena := MalwareArena.new()
	root.add_child(arena)
	var corner := AntivirusBall.new()
	corner.position = Vector2(790, 350)
	corner.direction = Vector2.ONE.normalized()
	corner.speed = 600
	arena.add_child(corner)
	for frame in 12:
		await physics_frame
	check(corner.direction.x < 0 and corner.direction.y < 0, "Corner reflects both velocity components")
	check(Rect2(5, 5, 790, 350).has_point(corner.position), "Corner does not tunnel")
	corner.queue_free()
	for x in [100, 124]:
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.position = Vector2(x, 180)
		var shape := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = Vector2(2, 360)
		shape.shape = rectangle
		wall.add_child(shape)
		arena.add_child(wall)
	var ball := AntivirusBall.new()
	ball.position = Vector2(112, 180)
	ball.direction = Vector2(0.95, 0.31).normalized()
	ball.speed = 600
	arena.add_child(ball)
	var escaped := false
	for frame in 360:
		await physics_frame
		if ball.position.x < 105.8 or ball.position.x > 118.2:
			escaped = true
	check(not escaped, "Narrow corridor retains ball at maximum speed")
	arena.queue_free()
	await process_frame
