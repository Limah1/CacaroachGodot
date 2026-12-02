@tool
extends EditorPlugin

const PanelScript = preload("res://addons/level_editor/editor_panel.gd")
var panel: Control

func _enter_tree() -> void:
	panel = PanelScript.new()
	panel.plugin = self
	get_editor_interface().get_editor_main_screen().add_child(panel)
	_make_visible(false)

func _exit_tree() -> void:
	if is_instance_valid(panel):
		panel.queue_free()

func _has_main_screen() -> bool:
	return true

func _make_visible(visible: bool) -> void:
	if is_instance_valid(panel):
		panel.visible = visible

func _get_plugin_name() -> String:
	return "Editor de Fases"

