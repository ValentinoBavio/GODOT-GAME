class_name Zona
extends Resource

# Cuánto se acerca el jugador al borde de la calle (más o menos su radio)
const MARGEN_JUGADOR: float = 0.5

@export var nombre: String = ""
@export var escena_tramo: PackedScene
@export var personas_iniciales: float = 12.0   # personas por tramo al entrar a la zona
@export var caida_por_tramo: float = 0.6       # cuántas menos por cada tramo que avanzás dentro de la zona
@export var ancho_calle: float = 8.0           # ancho de juego de la calle en esta zona
@export var personas_requeridas: int = 10   # personas que pide el obstáculo al final de esta zona
@export var escenas_obstaculo: Array[PackedScene] = []   # obstáculos de este barrio (vacío = no aparecen)
@export var obstaculos_iniciales: float = 2.0     # promedio de obstáculos por tramo al entrar a la zona
@export var aumento_por_tramo: float = 0.1        # cuántos más por cada tramo que avanzás (negativo = menos)
@export var separacion_obstaculos: float = 16.0   # distancia mínima entre obstáculos, en metros


# Hasta dónde puede ir el jugador hacia cada lado en esta zona
func rango_jugador() -> float:
	return maxf(ancho_calle / 2.0 - MARGEN_JUGADOR, 0.0)
