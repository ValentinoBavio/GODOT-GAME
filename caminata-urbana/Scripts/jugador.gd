class_name Jugador
extends CharacterBody3D

signal grupo_cambiado(nuevo_grupo: int)
signal derrota

@export var velocidad_inicial: float = 6.0
@export var velocidad_minima: float = 0.1    # por debajo de esto, perdés
@export var impulso: float = 8.0
@export var friccion: float = 3.0
@export var velocidad_maxima: float = 25.0
@export var boost_por_persona: float = 0.1

var velocidad_actual: float = 0.0
var grupo: int = 1
var vivo: bool = true

@onready var area_recoleccion: Area3D = $AreaRecoleccion

func _ready() -> void:
	velocidad_actual = velocidad_inicial

func _physics_process(delta: float) -> void:
	if not vivo:
		return

	if Input.is_action_just_pressed("empujar"):
		empujar()

	velocidad_actual = min(velocidad_actual, velocidad_maxima)
	velocidad_actual = move_toward(velocidad_actual, 0.0, friccion * delta)

	if velocidad_actual <= velocidad_minima:
		perder()
		return

	velocity = Vector3(velocidad_actual, 0.0, 0.0)
	move_and_slide()

func empujar() -> void:
	var recolectados: int = 0
	for cuerpo in area_recoleccion.get_overlapping_bodies():
		if cuerpo.is_in_group("personas"):
			cuerpo.recolectar()
			recolectados += 1

	var boost: float = 0.0
	if recolectados > 0:
		grupo += recolectados
		grupo_cambiado.emit(grupo)
		boost = impulso * boost_por_persona * grupo

	velocidad_actual += impulso + boost

func perder() -> void:
	vivo = false
	velocidad_actual = 0.0
	velocity = Vector3.ZERO
	derrota.emit()
