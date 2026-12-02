extends CanvasLayer

@export var jugador: Jugador
@export var repetir_permanentes: bool = false   # false = una permanente que ya tenés no vuelve a aparecer

var ofrecidas: Array[Mejora] = []
var botones: Array[Button] = []
var eligiendo: bool = false

@onready var contenido: Control = $Contenido
@onready var label_cuenta: Label = $LabelCuenta
@onready var slot_1: Button = $Contenido/Slots/Slot1
@onready var slot_2: Button = $Contenido/Slots/Slot2
@onready var slot_3: Button = $Contenido/Slots/Slot3

func _ready() -> void:
	hide()
	label_cuenta.hide()
	botones = [slot_1, slot_2, slot_3]

	# bind(i) le agrega el número de slot a la función cuando se aprieta el botón
	for i in botones.size():
		botones[i].pressed.connect(_elegir.bind(i))

	jugador.dorada_recolectada.connect(abrir)

func _unhandled_input(event: InputEvent) -> void:
	# También se puede elegir con las teclas 1, 2 y 3
	if eligiendo and event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _elegir(0)
			KEY_2: _elegir(1)
			KEY_3: _elegir(2)

func abrir() -> void:
	var candidatas: Array[Mejora] = Progreso.candidatas(repetir_permanentes)
	if candidatas.is_empty():
		return   # no queda nada para ofrecer

	get_tree().paused = true
	_sortear(candidatas)

	contenido.modulate.a = 0.0
	contenido.show()
	show()

	var tween: Tween = create_tween()
	tween.tween_property(contenido, "modulate:a", 1.0, 0.3)
	await tween.finished
	eligiendo = true   # recién ahora se puede elegir, para evitar clicks por accidente

func _sortear(candidatas: Array[Mejora]) -> void:
	# Mezclar las candidatas y quedarse con las primeras 3 (sin repetir)
	var mezcladas: Array = candidatas.duplicate()
	mezcladas.shuffle()

	ofrecidas.clear()
	for i in mini(botones.size(), mezcladas.size()):
		ofrecidas.append(mezcladas[i])

	for i in botones.size():
		if i < ofrecidas.size():
			var m: Mejora = ofrecidas[i]
			var icono: TextureRect = botones[i].get_node("Caja/Icono")
			var etiqueta_nombre: Label = botones[i].get_node("Caja/LabelNombre")
			var etiqueta_desc: Label = botones[i].get_node("Caja/LabelDescripcion")

			icono.texture = m.icono
			etiqueta_nombre.text = "[%d]  %s" % [i + 1, m.nombre]
			etiqueta_desc.text = m.descripcion
			botones[i].show()
		else:
			botones[i].hide()

func _elegir(indice: int) -> void:
	if not eligiendo or indice >= ofrecidas.size():
		return
	eligiendo = false

	var elegida: Mejora = ofrecidas[indice]
	Progreso.registrar_eleccion(elegida)   # queda desbloqueada (y guardada si es permanente)
	jugador.aplicar_mejora(elegida)        # y se aplica en esta partida
	_cerrar_y_reanudar()

func _cerrar_y_reanudar() -> void:
	# 1. La pantalla se desvanece
	var tween: Tween = create_tween()
	tween.tween_property(contenido, "modulate:a", 0.0, 0.4)
	await tween.finished
	contenido.hide()

	# 2. Cuenta atrás 3, 2, 1
	label_cuenta.show()
	for n in [3, 2, 1]:
		label_cuenta.text = str(n)
		label_cuenta.pivot_offset = label_cuenta.size / 2.0
		label_cuenta.scale = Vector2(1.6, 1.6)
		create_tween().tween_property(label_cuenta, "scale", Vector2.ONE, 0.4)
		await get_tree().create_timer(1.0).timeout

	# 3. El juego sigue por donde estaba
	label_cuenta.hide()
	hide()
	get_tree().paused = false
