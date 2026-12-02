@tool
extends SceneTree

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	_run.call_deferred()
	create_timer(45).timeout.connect(func(): quit(1))

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func _run() -> void:
	if not Engine.is_editor_hint():
		push_error("Run editor_check.gd with --editor")
		quit(1)
		return
	for frame in 90:
		await process_frame
	var panel: Control
	for child in EditorInterface.get_editor_main_screen().get_children():
		if child.get_script() == load("res://addons/level_editor/editor_panel.gd"):
			panel = child
	check(panel != null, "Enabled plugin provides editor main screen")
	if panel == null:
		quit(1)
		return
	EditorInterface.set_main_screen_editor("Editor de Fases")
	panel.file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	panel._file_selected("res://levels/02_rede_infectada.tres")
	check(panel.level.blocks.size() == 20 and not panel._dirty(), "Real editor opens native level")
	for frame in 8:
		await process_frame
	panel.title_edit.text = "Teste de alterações"
	panel._commit_title()
	check(panel._dirty(), "Name change marks unsaved edits")
	panel._request_switch(panel._new_level)
	check(panel.discard_dialog.visible and panel.level.blocks.size() == 20, "Unsaved edits block level switch")
	panel.discard_dialog.hide()
	check(panel.level.title == "Teste de alterações", "Cancel retains edits")
	panel.history.undo()
	check(not panel._dirty(), "Undo title restores saved state")
	panel._save_dialog(true)
	check(panel.file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE and panel.save_as_copy, "Duplicate opens Save As")
	panel.file_dialog.hide()
	panel.file_dialog.canceled.emit()
	check(not panel.save_as_copy, "Cancel duplicate restores normal saving")
	panel.save_as_copy = true
	panel._save("res://.godot/editor/editor_check_level.tres")
	check(panel.current_path == "res://.godot/editor/editor_check_level.tres", "Duplicate saves as new native level")
	var original := load("res://levels/02_rede_infectada.tres") as LevelData
	check(original.title == "Rede infectada", "Duplicate leaves original untouched")
	panel._new_level()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://.godot/editor/editor_check_level.tres"))
	while EditorInterface.get_resource_filesystem().is_scanning():
		await process_frame
	print("EDITOR CHECK: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
