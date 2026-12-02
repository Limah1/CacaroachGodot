class_name MalwareArena
extends Node2D

func _ready() -> void:
	for rect in [Rect2(-12, -12, 824, 12), Rect2(-12, 360, 824, 12), Rect2(-12, 0, 12, 360), Rect2(800, 0, 12, 360)]:
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		wall.position = rect.get_center()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		wall.add_child(shape)
		add_child(wall)

func _draw() -> void:
	draw_rect(Rect2(Vector2(-2, -2), LevelData.SIZE + Vector2(4, 4)), Color("2e6374"))
	draw_rect(Rect2(Vector2.ZERO, LevelData.SIZE), Color("0b1e35"))
	for x in range(0, 801, 40):
		draw_line(Vector2(x, 0), Vector2(x, 360), Color(0.18, 0.4, 0.5, 0.13))
	for y in range(0, 361, 24):
		draw_line(Vector2(0, y), Vector2(800, y), Color(0.18, 0.4, 0.5, 0.13))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(344, 340), "ANTIVIRUS / ONLINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("3e767e"))
