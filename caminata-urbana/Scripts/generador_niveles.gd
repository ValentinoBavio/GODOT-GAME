class_name GeneradorNiveles
extends Node3D

signal zona_cambiada(zona: Zona)

@export var jugador: Jugador
@export var escenas_persona: Array[PackedScene] = []
@export var escena_dorada: PackedScene
@export var escena_enlace: PackedScene
@export var cada_cuantas_dorada: int = 100   # 1 dorada cada N personas generadas
@export var zonas: Array[Zona] = []
@export var distancia_zona: float = 1200.0   # largo de cada zona en tramos (sin contar el enlace)
@export var tramos_adelante: int = 4
@export var tramos_atras: int = 1

var segmentos: Array[Segmento] = []
var indice_siguiente: int = 0
var tramos_por_zona: int = 20
var largo_ciclo: int = 21        # los tramos de una zona + 1 enlace
var zona_jugador: int = 0
var personas_generadas: int = 0

func _ready() -> void:
	if zonas.is_empty() or escena_enlace == null or escenas_persona.is_empty():
		push_error("GeneradorNiveles: asigná al menos una Zona, la Escena Enlace y una Escena Persona en el Inspector.")
		set_process(false)
		return
		

	tramos_por_zona = max(1, roundi(distancia_zona / Tramo.LARGO))
	largo_ciclo = tramos_por_zona + 1

	# Al empezar la partida se anuncia el primer barrio
	jugador.partida_iniciada.connect(func(): zona_cambiada.emit(_zona_de(0)))

func _process(_delta: float) -> void:
	var indice_jugador: int = int(jugador.global_position.x / Tramo.LARGO)

	while indice_siguiente <= indice_jugador + tramos_adelante:
		_crear_segmento(indice_siguiente)
		indice_siguiente += 1

	while segmentos.size() > 0 and segmentos[0].indice < indice_jugador - tramos_atras:
		segmentos.pop_front().queue_free()

	# El rango lateral del jugador depende de dónde está
	jugador.rango_lateral = _rango_en(jugador.global_position.x)

	# ¿El jugador llegó a otra zona? (solo mientras se juega)
	if jugador.jugando:
		# La entrada a una zona es el enlace que va justo antes de sus tramos, por eso el +1
		var nueva_zona: int = floori((indice_jugador + 1) / float(largo_ciclo))
		if nueva_zona != zona_jugador:
			zona_jugador = nueva_zona
			zona_cambiada.emit(_zona_de(nueva_zona))

func _crear_segmento(indice: int) -> void:
	var numero_zona: int = floori(indice / float(largo_ciclo))
	var pos_en_ciclo: int = indice % largo_ciclo
	var es_enlace: bool = (pos_en_ciclo == tramos_por_zona)   # el último casillero del ciclo

	var zona: Zona = _zona_de(numero_zona)
	var segmento: Segmento
	if es_enlace:
		segmento = escena_enlace.instantiate()
	else:
		segmento = zona.escena_tramo.instantiate()

	segmento.indice = indice
	segmento.position.x = indice * Tramo.LARGO
	add_child(segmento)
	segmentos.append(segmento)

	
	if es_enlace:
		# El obstáculo pide lo que define la zona que se está dejando
		var enlace: Enlace = segmento as Enlace
		enlace.configurar(zona.personas_requeridas)
	else:
		var tramo: Tramo = segmento as Tramo

		# Primero los obstáculos, así la gente después no aparece encima
		var cantidad_obstaculos: int = _obstaculos_para(zona, pos_en_ciclo)
		tramo.generar_obstaculos(zona.escenas_obstaculo, cantidad_obstaculos, zona.rango_jugador(), zona.separacion_obstaculos)

		var cantidad: int = _personas_para(zona, pos_en_ciclo)
		tramo.generar_personas(_escenas_para_tramo(cantidad), zona.ancho_calle)



func _obstaculos_para(zona: Zona, indice_en_zona: int) -> int:
	var base: float = maxf(zona.obstaculos_iniciales + indice_en_zona * zona.aumento_por_tramo, 0.0)
	var cantidad: int = floori(base)
	if randf() < base - cantidad:   # la parte decimal es la probabilidad de que salga uno más
		cantidad += 1
	return cantidad
	
	
	


# Rango lateral permitido en una posición X.
# Dentro de una zona es constante; sobre el enlace pasa gradualmente del rango
# de la zona que se deja al de la zona que se entra.
func _rango_en(x: float) -> float:
	var posicion: float = maxf(x, 0.0) / Tramo.LARGO   # posición medida en casilleros
	var indice: int = floori(posicion)
	var numero_zona: int = floori(indice / float(largo_ciclo))
	var pos_en_ciclo: int = indice % largo_ciclo

	var rango_actual: float = _zona_de(numero_zona).rango_jugador()
	if pos_en_ciclo < tramos_por_zona:
		return rango_actual

	# Estamos sobre el enlace: avance de 0 a 1 a lo largo de él
	var avance: float = posicion - indice
	var rango_siguiente: float = _zona_de(numero_zona + 1).rango_jugador()
	return lerpf(rango_actual, rango_siguiente, smoothstep(0.0, 1.0, avance))

# Las zonas se repiten en ciclo cuando se terminan
func _zona_de(numero_zona: int) -> Zona:
	return zonas[numero_zona % zonas.size()]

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
			escenas.append(escenas_persona.pick_random())
	return escenas
