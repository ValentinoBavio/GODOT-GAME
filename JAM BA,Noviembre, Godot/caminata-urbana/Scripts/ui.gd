extends CanvasLayer

@export var jugador: Jugador

@onready var label_velocidad: Label = $HUD/LabelVelocidad
@onready var label_grupo: Label = $HUD/LabelGrupo
@onready var pantalla_derrota: Control = $PantallaDerrota
@onready var label_derrota: Label = $PantallaDerrota/LabelDerrota
@onready var boton_reintentar: Button = $PantallaDerrota/BotonReintentar

func _ready() -> void:
	pantalla_derrota.hide()

	# Conectar las señales del jugador a funciones de este script
	jugador.grupo_cambiado.connect(_on_grupo_cambiado)
	jugador.derrota.connect(_on_derrota)
	boton_reintentar.pressed.connect(_on_reintentar_pressed)

	# Mostrar el valor inicial del grupo
	_on_grupo_cambiado(jugador.grupo)

func _process(_delta: float) -> void:
	label_velocidad.text = "Velocidad: %.1f" % jugador.velocidad_actual

func _on_grupo_cambiado(nuevo_grupo: int) -> void:
	label_grupo.text = "Grupo: %d" % nuevo_grupo

func _on_derrota() -> void:
	label_derrota.text = "¡Perdiste!\nLlegaste a %d m" % int(jugador.global_position.x)
	pantalla_derrota.show()

func _on_reintentar_pressed() -> void:
	get_tree().reload_current_scene()
