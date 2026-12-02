class_name Tramo
extends Segmento

const LARGO: float = 60.0
const RADIO_JUGADOR: float = 0.5          # lo que ocupa el jugador de costado
const MARGEN_PERSONA_OBSTACULO: float = 0.8   # espacio libre entre una persona y un obstáculo

# Lo que ocupan los obstáculos de este tramo, para no poner gente encima.
# Cada elemento guarda: x = posición X, y = posición Z, z = radio
var ocupados: Array[Vector3] = []

# Pone "cantidad" obstáculos dentro del rango que el jugador puede recorrer,
# separados al menos "separacion" metros entre sí
func generar_obstaculos(escenas: Array[PackedScene], cantidad: int, rango: float, separacion: float) -> void:
	if escenas.is_empty() or cantidad <= 0:
		return

	# Los bordes del tramo quedan libres (la mitad de la separación),
	# así dos tramos seguidos tampoco juntan obstáculos
	var margen: float = separacion * 0.5
	var posiciones_x: Array[float] = []

	for i in cantidad:
		var x: float = _x_libre(posiciones_x, margen, separacion)
		if x < 0.0:
			break   # no queda lugar con esa separación
		posiciones_x.append(x)

		var obstaculo: ObstaculoCalle = escenas.pick_random().instantiate()
		add_child(obstaculo)

		var z: float = randf_range(-rango, rango)
		obstaculo.position = Vector3(x, 0.0, z)
		ocupados.append(Vector3(x, z, obstaculo.radio))

		if rango - obstaculo.radio - RADIO_JUGADOR < 0.5:
			push_warning("Tramo: un obstáculo es demasiado ancho para esta calle, puede ser imposible esquivarlo.")

# Busca una posición X que respete la separación con los obstáculos ya puestos
func _x_libre(usadas: Array[float], margen: float, separacion: float) -> float:
	if LARGO - margen * 2.0 <= 0.0:
		return -1.0
	for intento in 20:
		var x: float = randf_range(margen, LARGO - margen)
		var libre: bool = true
		for otra in usadas:
			if absf(x - otra) < separacion:
				libre = false
				break
		if libre:
			return x
	return -1.0

func generar_personas(escenas: Array[PackedScene], ancho_calle: float) -> void:
	for escena in escenas:
		var persona: Node3D = escena.instantiate()
		add_child(persona)
		persona.position = _posicion_para_persona(ancho_calle)

# Sortea una posición y, si cae encima de un obstáculo, vuelve a probar (hasta 10 veces)
func _posicion_para_persona(ancho_calle: float) -> Vector3:
	var pos: Vector3 = Vector3.ZERO
	for intento in 10:
		pos = Vector3(
			randf_range(1.0, LARGO - 1.0),
			1.0,
			randf_range(-ancho_calle / 2.0, ancho_calle / 2.0)
		)
		if not _pisa_obstaculo(pos):
			break
	return pos

func _pisa_obstaculo(pos: Vector3) -> bool:
	for o in ocupados:
		if Vector2(pos.x - o.x, pos.z - o.y).length() < o.z + MARGEN_PERSONA_OBSTACULO:
			return true
	return false
