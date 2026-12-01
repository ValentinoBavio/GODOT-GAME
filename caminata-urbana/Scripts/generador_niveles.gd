class_name GeneradorNiveles
extends Node3D

signal zona_cambiada(zona: Zona)

@export var jugador: Jugador
@export var escena_persona: PackedScene
@export var escena_dorada: PackedScene
@export var cada_cuantas_dorada: int = 100   # 1 dorada cada N personas generadas
@export var zonas: Array[Zona] = []
@export var distancia_zona: float = 1200.0   # cada cuántos metros cambia de barrio
@export var tramos_adelante: int = 4
@export var tramos_atras: int = 1

var tramos: Array[Tramo] = []
var indice_siguiente: int = 0
var tramos_por_zona: int = 20
var largo_zona: float = 1200.0
var zona_jugador: int = 0
var personas_generadas: int = 0

func _ready() -> void:
	if zonas.is_empty():
		push_error("GeneradorNiveles: asigná al menos una Zona en el Inspector.")
		set_process(false)
		return

	# La zona se mide en tramos enteros, así el cambio de tramo y el texto coinciden
	tramos_por_zona = max(1, roundi(distancia_zona / Tramo.LARGO))
	largo_zona = tramos_por_zona * Tramo.LARGO

	# Al empezar la partida se anuncia el primer barrio
	jugador.partida_iniciada.connect(func(): zona_cambiada.emit(_zona_de(0)))

func _process(_delta: float) -> void:
	var indice_jugador: int = int(jugador.global_position.x / Tramo.LARGO)

	while indice_siguiente <= indice_jugador + tramos_adelante:
		_crear_tramo()

	while tramos.size() > 0 and tramos[0].indice < indice_jugador - tramos_atras:
		tramos.pop_front().queue_free()

	# ¿El jugador cruzó a otro barrio? (solo mientras se juega)
	if jugador.jugando:
		var nueva_zona: int = maxi(floori(jugador.global_position.x / largo_zona), 0)
		if nueva_zona != zona_jugador:
			zona_jugador = nueva_zona
			zona_cambiada.emit(_zona_de(nueva_zona))

func _crear_tramo() -> void:
	var indice_zona: int = floori(indice_siguiente / float(tramos_por_zona))
	var indice_en_zona: int = indice_siguiente % tramos_por_zona
	var zona: Zona = _zona_de(indice_zona)

	var tramo: Tramo = zona.escena_tramo.instantiate()
	tramo.indice = indice_siguiente
	tramo.position.x = indice_siguiente * Tramo.LARGO
	add_child(tramo)

	var cantidad: int = _personas_para(zona, indice_en_zona)
	tramo.generar_personas(_escenas_para_tramo(cantidad))

	tramos.append(tramo)
	indice_siguiente += 1

# Las zonas se repiten en ciclo cuando se terminan
func _zona_de(indice_zona: int) -> Zona:
	return zonas[indice_zona % zonas.size()]

# La densidad arranca de nuevo en cada zona (por eso usa indice_en_zona)
func _personas_para(zona: Zona, indice_en_zona: int) -> int:
	var base: float = max(zona.personas_iniciales - indice_en_zona * zona.caida_por_tramo, 1.0)
	return max(1, randi_range(int(base * 0.7), int(base * 1.3)))

# Arma la lista de escenas del tramo: cada N-ésima persona generada es la dorada
func _escenas_para_tramo(cantidad: int) -> Array[PackedScene]:
	var escenas: Array[PackedScene] = []
	for i in cantidad:
		personas_generadas += 1
		if escena_dorada != null and personas_generadas % cada_cuantas_dorada == 0:
			escenas.append(escena_dorada)
		else:
			escenas.append(escena_persona)
	return escenas
