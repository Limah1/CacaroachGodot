extends Node

const EXPRESSOES: Array[StringName] = [&"neutral", &"hit", &"angry", &"stunned"]
@onready var taverna := $Duelo/Taverna

func _enter_tree() -> void:
	$Duelo.campanha.arquivo = "user://bandido_teste_%d.cfg" % Time.get_ticks_usec()

func _ready() -> void:
	await $Duelo._quadro()
	$Duelo._desafiar(0)
	taverna.set_process(false)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		if args.size() > 1 and StringName(args[1]) in EXPRESSOES:
			taverna.rival.set_expression(StringName(args[1]))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var erro := get_viewport().get_texture().get_image().save_png(args[0])
		get_tree().quit(erro)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			taverna.reiniciar()
			taverna.rival.set_expression(EXPRESSOES[event.keycode - KEY_1])
		elif event.keycode == KEY_SPACE:
			taverna.reiniciar()
			taverna.reagir(0.85, false, 0, false)
			taverna.reacao.chain().tween_callback(taverna.rival.set_expression.bind(&"neutral"))
