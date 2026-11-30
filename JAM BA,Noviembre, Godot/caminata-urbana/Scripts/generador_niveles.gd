extends Node3D

@export var jugador: Node3D
@export var escena_tramo: PackedScene
@export var escena_persona: PackedScene
@export var tramos_adelante: int = 4   # cuántos tramos mantener por delante
@export var tramos_atras: int = 1      # cuántos conservar por detrás

var tramos: Array[Tramo] = []
var indice_siguiente: int = 0

func _process(_delta: float) -> void:
	var indice_jugador: int = int(jugador.global_position.x / Tramo.LARGO)

	# Crear tramos nuevos hasta tener los que corresponden por delante
	while indice_siguiente <= indice_jugador + tramos_adelante:
		_crear_tramo()

	# Borrar tramos que quedaron muy atrás
	while tramos.size() > 0 and tramos[0].indice < indice_jugador - tramos_atras:
		tramos.pop_front().queue_free()

func _crear_tramo() -> void:
	var tramo: Tramo = escena_tramo.instantiate()
	tramo.indice = indice_siguiente
	tramo.position.x = indice_siguiente * Tramo.LARGO
	add_child(tramo)
	tramo.generar_personas(escena_persona, _personas_para(indice_siguiente))
	tramos.append(tramo)
	indice_siguiente += 1

func _personas_para(indice: int) -> int:
	# Cuanto más lejos, menos gente: arranca en 12 y baja 0.6 por tramo, mínimo 1
	var base: float = max(12.0 - indice * 0.6, 1.0)
	return max(1, randi_range(int(base * 0.7), int(base * 1.3)))
