extends CanvasLayer

enum Estado { INICIO, INVENTARIO, AJUSTES, JUGANDO }

@export var jugador: Jugador
@export var escena_tarjeta: PackedScene       # tarjeta_inventario.tscn
@export var velocidad_medidor: float = 0.7   # barridos de 0 a 1 por segundo
@export var curva_medidor: float = 2.5       # 1 = lineal, más alto = más "ease in"

var estado: Estado = Estado.INICIO
var tiempo: float = 0.0
var valor_medidor: float = 0.0

@onready var panel_principal: Control = $PanelPrincipal
@onready var barra: ProgressBar = $PanelPrincipal/BarraPotencia
@onready var label_record: Label = get_node_or_null("PanelPrincipal/LabelRecord")
@onready var panel_inventario: Control = $PanelInventario
@onready var panel_ajustes: Control = $PanelAjustes
@onready var grilla: GridContainer = $PanelInventario/Contenido/Scroll/Grilla
@onready var slider_musica: HSlider = $PanelAjustes/Contenido/SliderMusica
@onready var slider_sfx: HSlider = $PanelAjustes/Contenido/SliderSfx
@onready var boton_reiniciar: Button = $PanelAjustes/Contenido/BotonReiniciar
@onready var dialogo_reinicio: ConfirmationDialog = $DialogoReinicio
@onready var sonido_boton: AudioStreamPlayer = $SonidoBoton


func _ready() -> void:
	$PanelPrincipal/Botones/BotonInventario.pressed.connect(func(): _cambiar_estado(Estado.INVENTARIO))
	$PanelPrincipal/Botones/BotonAjustes.pressed.connect(func(): _cambiar_estado(Estado.AJUSTES))
	$PanelInventario/Contenido/BotonVolverInventario.pressed.connect(func(): _cambiar_estado(Estado.INICIO))
	$PanelAjustes/Contenido/BotonVolverAjustes.pressed.connect(func(): _cambiar_estado(Estado.INICIO))

	# Volúmenes: de 0 a 1, arrancan con lo que estaba guardado
	for slider in [slider_musica, slider_sfx]:
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
	slider_musica.value = Progreso.volumen_musica
	slider_sfx.value = Progreso.volumen_sfx
	slider_musica.value_changed.connect(Progreso.set_volumen_musica)
	slider_sfx.value_changed.connect(Progreso.set_volumen_sfx)

	# Reiniciar progreso: pide confirmación antes de borrar
	dialogo_reinicio.title = "Reiniciar progreso"
	dialogo_reinicio.dialog_text = "Se borra todo: mejoras desbloqueadas, récord de metros y mejoras permanentes.\n¿Querés reiniciar el progreso?"
	dialogo_reinicio.ok_button_text = "Reiniciar"
	dialogo_reinicio.cancel_button_text = "Cancelar"
	boton_reiniciar.pressed.connect(func(): dialogo_reinicio.popup_centered())
	dialogo_reinicio.confirmed.connect(_on_reinicio_confirmado)

	_cambiar_estado(Estado.INICIO)
	
	# Sonido al presionar botones
	for boton in find_children("*", "Button", true, false):
		boton.pressed.connect(_reproducir_sonido_boton)


func _reproducir_sonido_boton() -> void:
	sonido_boton.play()
	
	
func _process(delta: float) -> void:
	if estado != Estado.INICIO:
		return
	tiempo += delta
	var t: float = pingpong(tiempo * velocidad_medidor, 1.0)   # sube y baja linealmente entre 0 y 1
	valor_medidor = ease(t, curva_medidor) * 100.0             # lo deformamos con la curva
	barra.value = valor_medidor

func _unhandled_input(event: InputEvent) -> void:
	if estado == Estado.INICIO and event.is_action_pressed("empujar"):
		_iniciar_partida()
	elif estado != Estado.INICIO and estado != Estado.JUGANDO and event.is_action_pressed("ui_cancel"):
		_cambiar_estado(Estado.INICIO)   # Esc vuelve al menú principal

func _iniciar_partida() -> void:
	_cambiar_estado(Estado.JUGANDO)
	jugador.iniciar(valor_medidor / 100.0)

func _cambiar_estado(nuevo: Estado) -> void:
	var anterior: Estado = estado
	estado = nuevo
	panel_principal.visible = (estado == Estado.INICIO)
	panel_inventario.visible = (estado == Estado.INVENTARIO)
	panel_ajustes.visible = (estado == Estado.AJUSTES)
	visible = (estado != Estado.JUGANDO)   # al jugar se oculta todo el menú

	# Al salir de ajustes se guardan los volúmenes
	if anterior == Estado.AJUSTES and nuevo != Estado.AJUSTES:
		Progreso.guardar()

	if estado == Estado.INVENTARIO:
		_actualizar_inventario()
	if estado == Estado.INICIO:
		_actualizar_record()

func _actualizar_record() -> void:
	if label_record != null:
		label_record.text = "RÉCORD: %d km" % Progreso.record_metros

# Arma una tarjeta por cada mejora que existe; las no descubiertas quedan bloqueadas
func _actualizar_inventario() -> void:
	for hijo in grilla.get_children():
		grilla.remove_child(hijo)
		hijo.queue_free()

	for mejora in Progreso.todas():
		var tarjeta: TarjetaInventario = escena_tarjeta.instantiate()
		grilla.add_child(tarjeta)
		tarjeta.mostrar(mejora, Progreso.esta_descubierta(mejora))

func _on_reinicio_confirmado() -> void:
	Progreso.reiniciar()
	_actualizar_record()
