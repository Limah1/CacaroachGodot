extends Node3D

@onready var player: AnimationPlayer = $Raccoon/AnimationPlayer
@onready var salute: Button = $Interface/Controls/Salute
@onready var jump: Button = $Interface/Controls/Jump


func _play_clip(clip: StringName) -> void:
	if player.is_playing():
		return
	salute.disabled = true
	jump.disabled = true
	player.play(clip)
	await player.animation_finished
	salute.disabled = false
	jump.disabled = false
