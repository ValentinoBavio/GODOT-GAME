extends CanvasLayer

@export var jugador: Jugador
@export var velocidad_conteo: float = 20.0   # cuántos números por segundo sube el contador
@export var subida_tono_por_combo: float = 0.03   # cuánto sube el tono por cada punto de combo
@export var tono_maximo: float = 2.0              # tope, para que no suene agudísimo
@export var generador: GeneradorNiveles

# Movimiento del cartel de zona
@export var rotacion_cartel: float = 5.0      # grados máximos de giro a cada lado
@export var variacion_escala: float = 0.15    # 0.15 = oscila entre 85% y 115% del tamaño
@export var velocidad_cartel: float = 3.0     # qué tan rápido se mueve

var combo_objetivo: int = 0       # el valor real del combo
var combo_mostrado: float = 0.0   # el valor que se va viendo, que persigue al real
var ultimo_entero: int = 0
var tween_zona: Tween
var tiempo_zona: float = 0.0
var tween_desbloqueo: Tween

@onready var label_desbloqueo: Label = get_node_or_null("LabelDesbloqueo")
@onready var label_velocidad: Label = $HUD/LabelVelocidad
@onready var label_combo: Label = $HUD/LabelCombo
@onready var pantalla_derrota: Control = $PantallaDerrota
@onready var label_derrota: Label = $PantallaDerrota/LabelDerrota
@onready var boton_reintentar: Button = $PantallaDerrota/BotonReintentar
@onready var hud: Control = $HUD
@onready var sonido_combo: AudioStreamPlayer = $SonidoCombo
@onready var sonido_combo_roto: AudioStreamPlayer = $SonidoComboRoto
@onready var label_zona: Label = $LabelZona

func _ready() -> void:
	pantalla_derrota.hide()
	hud.hide()
	label_zona.hide()
	label_zona.modulate.a = 0.0
	if label_desbloqueo != null:
		label_desbloqueo.hide()
		label_desbloqueo.modulate.a = 0.0
	generador.zona_cambiada.connect(_on_zona_cambiada)
	jugador.partida_iniciada.connect(hud.show)
	jugador.mejora_desbloqueada.connect(_on_mejora_desbloqueada)
	label_combo.text = "COMBO: 0"

	jugador.combo_cambiado.connect(_on_combo_cambiado)
	jugador.combo_roto.connect(_on_combo_roto)
	jugador.derrota.connect(_on_derrota)
	boton_reintentar.pressed.connect(_on_reintentar_pressed)
	
	

func _on_mejora_desbloqueada(mejora: Mejora) -> void:
	if label_desbloqueo == null:
		return

	label_desbloqueo.text = "¡DESBLOQUEASTE!   -%s-" % mejora.nombre
	label_desbloqueo.add_theme_color_override("font_color", mejora.color_rareza())
	label_desbloqueo.modulate.a = 0.0
	label_desbloqueo.show()

	if tween_desbloqueo:
		tween_desbloqueo.kill()

	tween_desbloqueo = create_tween()
	tween_desbloqueo.tween_property(label_desbloqueo, "modulate:a", 1.0, 0.3)
	tween_desbloqueo.tween_interval(2.5)
	tween_desbloqueo.tween_property(label_desbloqueo, "modulate:a", 0.0, 0.6)
	tween_desbloqueo.tween_callback(label_desbloqueo.hide)
	
	


func _process(delta: float) -> void:
	label_velocidad.text = "KM/H: %.1f" % jugador.velocidad_actual

	# El número mostrado se acerca de a poco al valor real
	combo_mostrado = move_toward(combo_mostrado, float(combo_objetivo), velocidad_conteo * delta)

	# Solo actualizamos el texto cuando el entero cambia
	var entero: int = roundi(combo_mostrado)
	if entero != ultimo_entero:
		_sonar_combo(entero)   # suena al subir y al bajar: el tono sigue al número
		ultimo_entero = entero
		label_combo.text = "COMBO: %d" % entero
		_pulso()

	# Cartel de zona: gira un poco y "respira" (más chico / más grande)
	if label_zona.visible:
		tiempo_zona += delta
		label_zona.pivot_offset = label_zona.size / 2.0   # gira y escala desde el centro
		label_zona.rotation_degrees = sin(tiempo_zona * velocidad_cartel) * rotacion_cartel
		var factor_escala: float = 1.0 + sin(tiempo_zona * velocidad_cartel * 1.7) * variacion_escala
		label_zona.scale = Vector2(factor_escala, factor_escala)

func _on_zona_cambiada(zona: Zona) -> void:
	if not jugador.jugando:
		return   # en el menú no se muestra nada

	label_zona.text = "ENTRANDO A %s" % zona.nombre
	label_zona.modulate.a = 0.0
	label_zona.show()
	tiempo_zona = 0.0

	if tween_zona:
		tween_zona.kill()

	tween_zona = create_tween()
	tween_zona.tween_property(label_zona, "modulate:a", 1.0, 0.4)   # aparece
	tween_zona.tween_interval(2.0)                                  # se queda 2 segundos
	tween_zona.tween_property(label_zona, "modulate:a", 0.0, 0.8)   # se desvanece
	tween_zona.tween_callback(label_zona.hide)                      # y se oculta del todo

func _sonar_combo(valor: int) -> void:
	sonido_combo.pitch_scale = minf(1.0 + valor * subida_tono_por_combo, tono_maximo)
	sonido_combo.play()

func _on_combo_cambiado(nuevo_combo: int) -> void:
	combo_objetivo = nuevo_combo   # no tocamos el texto: _process lo va subiendo

func _on_combo_roto() -> void:
	sonido_combo_roto.play()
	combo_objetivo = 0
	combo_mostrado = 0.0
	ultimo_entero = 0   # así el salto a 0 no dispara el tic del contador
	label_combo.text = "COMBO: 0"
	_pulso()
	label_combo.modulate = Color.RED
	create_tween().tween_property(label_combo, "modulate", Color.WHITE, 0.5)

func _pulso() -> void:
	label_combo.pivot_offset = label_combo.size / 2.0
	label_combo.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(label_combo, "scale", Vector2.ONE, 0.15)

func _on_derrota() -> void:
	label_derrota.text = "¡Aún te queda mucho por explorar!\nRecorriste %d km" % int(jugador.global_position.x)
	pantalla_derrota.show()

func _on_reintentar_pressed() -> void:
	get_tree().reload_current_scene()
