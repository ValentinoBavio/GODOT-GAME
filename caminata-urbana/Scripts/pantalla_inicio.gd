class_name PantallaInicio
extends CanvasLayer
## ╔═══════════════════════════════════════════════════════════════════════════╗
## ║  PANTALLA DE INICIO · se muestra UNA sola vez al abrir el juego            ║
## ╠═══════════════════════════════════════════════════════════════════════════╣
## ║  Va ENCIMA de la escena del juego (no es otra escena): así la música que   ║
## ║  ya está sonando (MusicaAdaptativa, pista Base) sigue sin cortes cuando    ║
## ║  tocás Jugar.                                                              ║
## ║                                                                            ║
## ║  Mientras se ve, el juego queda en pausa. Al tocar Jugar (o Enter) la      ║
## ║  pantalla se desvanece, se saca la pausa y el juego sigue normal.          ║
## ║                                                                            ║
## ║  Se anota en Engine que ya se vio: si perdés y la escena se recarga, la    ║
## ║  pantalla se borra sola al toque. Solo vuelve si cerrás y abrís el juego.  ║
## ║                                                                            ║
## ║  USO: agregá un nodo CanvasLayer a la escena principal y ponele este       ║
## ║  script. Nada más: el fondo y el botón se arman solos.                     ║
## ╚═══════════════════════════════════════════════════════════════════════════╝

## Se emite al tocar Jugar (por si otro script quiere enterarse).
signal jugar_presionado

const MARCA_YA_VISTA: StringName = &"corso_inicio_ya_visto"
const TAMANO_DISENO: Vector2 = Vector2(1920, 1080)   # Tamaño de la imagen original.

@export_group("Imágenes")
@export var textura_fondo: Texture2D = preload("res://arte/Imagenes/fondo_inicio.png")
@export var textura_boton: Texture2D = preload("res://arte/Imagenes/boton_jugar.png")
## Dónde va la esquina de arriba a la izquierda del botón (en píxeles de la imagen de 1920×1080).
@export var posicion_boton: Vector2 = Vector2(414, 529)

@export_group("Efectos")
## Cuánto crece el botón al pasar el mouse.
@export_range(1.0, 1.5, 0.01) var escala_hover: float = 1.08
## Cuánto se achica al hacer clic.
@export_range(0.7, 1.0, 0.01) var escala_click: float = 0.94
## Cuánto se ilumina al pasar el mouse.
@export_range(1.0, 1.5, 0.01) var brillo_hover: float = 1.1
## Cuánto tarda la pantalla en desvanecerse al tocar Jugar.
@export_range(0.0, 3.0, 0.05, "suffix:s") var duracion_salida: float = 0.6
## El botón se mece un poquito para invitar a tocarlo.
@export var balanceo: bool = true

@export_group("Juego")
## Pausa el juego mientras se ve la pantalla (para que no arranque por detrás).
@export var pausar_juego: bool = true
## Mientras se ve la pantalla, la música suena limpia (sin el efecto de radio vieja).
@export var musica_limpia_en_menu: bool = true

var _raiz: Control
var _lienzo: Control      # 1920×1080, se escala para llenar la ventana.
var _boton: TextureButton
var _musica: MusicaAdaptativa = null
var _radio_original: bool = true
var _saliendo: bool = false
var _tween_boton: Tween
var _tween_balanceo: Tween


func _ready() -> void:
	# Ya se tocó Jugar antes en esta sesión (por ejemplo, se recargó la escena al perder).
	if Engine.has_meta(MARCA_YA_VISTA):
		queue_free()
		return

	layer = 100   # Por encima del HUD y de todo lo demás.
	process_mode = Node.PROCESS_MODE_ALWAYS   # Funciona aunque el juego esté en pausa.
	_armar_interfaz()

	if pausar_juego:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if musica_limpia_en_menu:
		_musica = _buscar_musica(get_tree().root)
		if _musica != null:
			_radio_original = _musica.usar_radio
			_musica.usar_radio = false

	get_viewport().size_changed.connect(_ajustar_tamano)
	_ajustar_tamano()
	if balanceo:
		_empezar_balanceo()


func _unhandled_input(evento: InputEvent) -> void:
	# Mientras se ve la pantalla, ninguna tecla le llega al juego.
	if _saliendo:
		return
	if evento.is_action_pressed(&"ui_accept"):
		_al_tocar_jugar()
	if evento is InputEventKey or evento is InputEventMouseButton:
		get_viewport().set_input_as_handled()


# ─── Armado ──────────────────────────────────────────────────────────────────

func _armar_interfaz() -> void:
	# Raíz que ocupa toda la ventana y no deja pasar clics al juego.
	_raiz = Control.new()
	_raiz.name = "Raiz"
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)

	# Color de fondo de la imagen, por si la ventana tiene otra proporción.
	var relleno := ColorRect.new()
	relleno.color = Color8(253, 249, 199)
	relleno.set_anchors_preset(Control.PRESET_FULL_RECT)
	relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(relleno)

	# Lienzo del tamaño de la imagen original; después se escala entero.
	_lienzo = Control.new()
	_lienzo.name = "Lienzo"
	_lienzo.size = TAMANO_DISENO
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_lienzo)

	var fondo := TextureRect.new()
	fondo.texture = textura_fondo
	fondo.size = TAMANO_DISENO
	fondo.stretch_mode = TextureRect.STRETCH_SCALE
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.add_child(fondo)

	_boton = TextureButton.new()
	_boton.name = "BotonJugar"
	_boton.texture_normal = textura_boton
	_boton.position = posicion_boton
	_boton.size = textura_boton.get_size()
	_boton.pivot_offset = _boton.size / 2.0   # Crece desde el centro.
	_boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_boton.focus_mode = Control.FOCUS_NONE
	# Solo cuenta el clic sobre el dibujo, no en las esquinas transparentes.
	var mascara := BitMap.new()
	mascara.create_from_image_alpha(textura_boton.get_image(), 0.1)
	_boton.texture_click_mask = mascara
	_lienzo.add_child(_boton)

	_boton.mouse_entered.connect(_al_entrar_mouse)
	_boton.mouse_exited.connect(_al_salir_mouse)
	_boton.button_down.connect(_al_apretar)
	_boton.pressed.connect(_al_tocar_jugar)


## Escala el lienzo para que la imagen tape toda la ventana, centrada.
func _ajustar_tamano() -> void:
	var ventana: Vector2 = get_viewport().get_visible_rect().size
	var escala: float = maxf(ventana.x / TAMANO_DISENO.x, ventana.y / TAMANO_DISENO.y)
	_lienzo.scale = Vector2(escala, escala)
	_lienzo.position = (ventana - TAMANO_DISENO * escala) / 2.0


func _buscar_musica(nodo: Node) -> MusicaAdaptativa:
	if nodo is MusicaAdaptativa:
		return nodo as MusicaAdaptativa
	for hijo: Node in nodo.get_children():
		var encontrado: MusicaAdaptativa = _buscar_musica(hijo)
		if encontrado != null:
			return encontrado
	return null


# ─── Efectos del botón ───────────────────────────────────────────────────────

func _animar_boton(escala: float, brillo: float, duracion: float) -> void:
	if _tween_boton != null:
		_tween_boton.kill()
	_tween_boton = create_tween().set_parallel(true)
	_tween_boton.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_boton.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_boton.tween_property(_boton, "scale", Vector2(escala, escala), duracion)
	_tween_boton.tween_property(_boton, "modulate", Color(brillo, brillo, brillo), duracion)


func _al_entrar_mouse() -> void:
	if not _saliendo:
		_animar_boton(escala_hover, brillo_hover, 0.18)


func _al_salir_mouse() -> void:
	if not _saliendo:
		_animar_boton(1.0, 1.0, 0.18)


func _al_apretar() -> void:
	if not _saliendo:
		_animar_boton(escala_click, brillo_hover, 0.08)


func _empezar_balanceo() -> void:
	_tween_balanceo = create_tween().set_loops()
	_tween_balanceo.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_balanceo.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_balanceo.tween_property(_boton, "rotation_degrees", 1.5, 0.9)
	_tween_balanceo.tween_property(_boton, "rotation_degrees", -1.5, 0.9)


# ─── Jugar ───────────────────────────────────────────────────────────────────

func _al_tocar_jugar() -> void:
	if _saliendo:
		return
	_saliendo = true
	Engine.set_meta(MARCA_YA_VISTA, true)   # Nunca más en esta sesión.
	jugar_presionado.emit()
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton.disabled = true
	if _tween_balanceo != null:
		_tween_balanceo.kill()

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	# Rebote del botón y después se desvanece toda la pantalla.
	tween.tween_property(_boton, "scale", Vector2(escala_hover * 1.05, escala_hover * 1.05), 0.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_raiz, "modulate:a", 0.0, duracion_salida) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_terminar)


func _terminar() -> void:
	if pausar_juego:
		get_tree().paused = false
	if _musica != null and is_instance_valid(_musica):
		_musica.usar_radio = _radio_original
	queue_free()
