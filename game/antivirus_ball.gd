class_name AntivirusBall
extends CharacterBody2D

signal block_hit(block: MalwareBlock)

var direction := Vector2(0.6, -0.8)
var speed: float = 300.0
var active := true
var idle_time: float = 0.0
var trail: Array[Vector2] = []

func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5
	shape.shape = circle
	add_child(shape)

func _physics_process(delta: float) -> void:
	if not active:
		return
	idle_time += delta
	if idle_time > 12.0:
		# Break repeating orbits when no malware has been hit for a while.
		direction = direction.rotated(0.17).normalized()
		idle_time = 0
	var motion := direction * speed * delta
	var hit_this_tick := {}
	for bounce in 12:
		if motion.length_squared() < 0.000001:
			break
		var collision := move_and_collide(motion)
		if collision == null:
			break
		var normal := collision.get_normal()
		direction = direction.bounce(normal).normalized()
		motion = collision.get_remainder().bounce(normal)
		var body := collision.get_collider()
		if body is MalwareBlock and not body.dead and not hit_this_tick.has(body.get_instance_id()):
			hit_this_tick[body.get_instance_id()] = true
			idle_time = 0
			block_hit.emit(body)
	trail.push_front(position)
	if trail.size() > 8:
		trail.pop_back()
	queue_redraw()

func _draw() -> void:
	for i in trail.size():
		draw_circle(trail[i] - position, 3.0 * (1.0 - float(i) / 8.0), Color(0.27, 0.94, 0.88, 0.25 * (1.0 - float(i) / 8.0)))
	draw_circle(Vector2.ZERO, 8, Color(0.3, 1, 0.85, 0.12))
	draw_circle(Vector2.ZERO, 5, Color("a5fff0"))
	draw_circle(Vector2(-1, -1), 2, Color.WHITE)
