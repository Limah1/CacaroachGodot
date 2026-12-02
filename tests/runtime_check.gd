extends SceneTree

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	_run.call_deferred()
	create_timer(60.0).timeout.connect(func():
		push_error("Runtime check timed out")
		quit(1)
	)

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func _run() -> void:
	var test_path := "res://.godot/editor/malware_test.tres"
	var existed := FileAccess.file_exists(test_path)
	var previous := FileAccess.get_file_as_bytes(test_path) if existed else PackedByteArray()
	var save_before := FileAccess.get_file_as_bytes(CampaignProgress.SAVE_PATH) if FileAccess.file_exists(CampaignProgress.SAVE_PATH) else PackedByteArray()
	var level := load("res://levels/02_rede_infectada.tres") as LevelData
	check(ResourceSaver.save(level, test_path) == OK, "Prepare isolated test level")
	var game = load("res://tools/test_level.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	check(game.preview and not game.save_blocked, "Test level starts with isolated progress")
	check(game.blocks.size() == 20 and game.balls.size() == 1, "Main scene spawns level and initial ball")
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = size
		for i in 8:
			await process_frame
		check(game.viewport.size == Vector2i(800, 360), "Logical arena resolution is preserved")
		check(is_equal_approx(game.arena_container.size.x / game.arena_container.size.y, 800.0 / 360.0), "Arena aspect ratio preserved")
		check(game.upgrade_buttons.damage.get_global_rect().end.x <= game.size.x, "Upgrades remain on screen")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/game-%dx%d.png" % [size.x, size.y])
	game.progress.coins = 1000000000
	game._buy("damage")
	check(game.progress.damage() == 2, "Main UI purchases damage")
	for i in 10:
		game._buy("speed")
	for i in 19:
		game._buy("balls")
	check(game.balls.size() == 20 and game.balls[0].speed == 600, "Upgrades update active balls immediately")
	var block: MalwareBlock = game.blocks[0]
	game._hit(block)
	check(block.health == 1, "Main scene applies nonlethal damage")
	game._hit(block)
	var coins: int = game.progress.coins
	game._hit(block)
	check(block.dead and game.progress.coins == coins and not game.blocks.has(0), "Destroyed block pays only once")
	for key in game.blocks.keys():
		var target: MalwareBlock = game.blocks[key]
		while not target.dead:
			game._hit(target)
	await process_frame
	await process_frame
	check(game.progress.phase == 1 and game.completion.visible and game.balls.is_empty(), "Last level shows completion and stops balls")
	game._restart()
	check(game.progress.phase == 0 and game.progress.coins == 0 and game.balls.size() == 1, "Restart clears progress")
	game.campaign = load("res://levels/campaign.tres")
	game.progress = CampaignProgress.new()
	game.progress.start_level(game.campaign.levels[0])
	game._load_phase()
	for phase in 3:
		for key in game.blocks.keys():
			var target: MalwareBlock = game.blocks[key]
			while not target.dead:
				game._hit(target)
		await process_frame
		await process_frame
		check(game.progress.phase == phase + 1, "Main scene advances campaign phase %d" % phase)
	check(game.completion.visible and game.progress.destroyed == 76, "Full campaign completes with correct statistics")
	game._save()
	var save_after := FileAccess.get_file_as_bytes(CampaignProgress.SAVE_PATH) if FileAccess.file_exists(CampaignProgress.SAVE_PATH) else PackedByteArray()
	check(save_before == save_after, "Test and restart never touch campaign save")
	game.queue_free()
	await process_frame
	if existed:
		var file := FileAccess.open(test_path, FileAccess.WRITE)
		file.store_buffer(previous)
		file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("RUNTIME CHECK: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
