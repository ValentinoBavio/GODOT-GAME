class_name Jugador
extends CharacterBody3D

signal partida_iniciada
signal combo_cambiado(nuevo_combo: int)
signal combo_roto
signal derrota
signal dorada_recolectada

# Arranque
@export var velocidad_inicial_minima: float = 6.0
@export var velocidad_inicial_maxima: float = 14.0   # ~70% del techo base, para que arrancar perfecto no sea ya el máximo
@export var velocidad_minima: float = 0.1            # por debajo de esto, perdés

# Techo de velocidad: una base más algo por cada punto de combo
@export var velocidad_maxima_base: float = 20.0
@export var techo_por_combo: float = 0.3

# Empujón: cada empujón te acerca una fracción de lo que falta hasta el techo
@export_range(0.0, 1.0, 0.01) var fraccion_impulso: float = 0.3
@export var boost_por_persona: float = 0.01          # se suma a la fracción por cada punto de combo
@export_range(0.0, 1.0, 0.01) var fraccion_maxima: float = 0.9   # tope de la fracción, por seguridad

@export var friccion: float = 3.0
@export var factor_freno_fallo: float = 0.5

# Formación del grupo detrás del jugador
@export var columnas_grupo: int = 3
@export var distancia_grupo: float = 1.5     # qué tan atrás empieza la primera fila
@export var separacion_grupo: float = 1.2    # espacio entre personas

var velocidad_actual: float = 0.0
var combo: int = 0
var jugando: bool = false
var saltar_frame: bool = false
var seguidores: Array[Node3D] = []
var esfera_area: SphereShape3D

@onready var area_recoleccion: Area3D = $AreaRecoleccion
@onready var forma_area: CollisionShape3D = $AreaRecoleccion/CollisionShape3D

func _ready() -> void:
	# Copia propia de la forma del área: así el radio mejorado no queda para la próxima partida
	esfera_area = forma_area.shape.duplicate() as SphereShape3D
	forma_area.shape = esfera_area

func iniciar(potencia: float) -> void:
	velocidad_actual = lerpf(velocidad_inicial_minima, velocidad_inicial_maxima, potencia)
	jugando = true
	saltar_frame = true
	partida_iniciada.emit()

func _physics_process(delta: float) -> void:
	if not jugando:
		return

	if saltar_frame:
		saltar_frame = false
		return

	if Input.is_action_just_pressed("empujar"):
		empujar()

	velocidad_actual = min(velocidad_actual, techo_velocidad())
	velocidad_actual = move_toward(velocidad_actual, 0.0, friccion * delta)

	if velocidad_actual <= velocidad_minima:
		perder()
		return

	velocity = Vector3(velocidad_actual, 0.0, 0.0)
	move_and_slide()

# La velocidad máxima de este momento: base + lo que sumó el combo
func techo_velocidad() -> float:
	return velocidad_maxima_base + techo_por_combo * combo

func empujar() -> void:
	var recolectados: int = 0
	var hay_dorada: bool = false

	for cuerpo in area_recoleccion.get_overlapping_bodies():
		if cuerpo.is_in_group("doradas"):
			cuerpo.recolectar_dorada()
			hay_dorada = true
		elif cuerpo.is_in_group("personas"):
			cuerpo.recolectar(self, posicion_slot(seguidores.size()))
			seguidores.append(cuerpo)
			recolectados += 1

	if recolectados > 0:
		acertar(recolectados)
	elif not hay_dorada:
		fallar()   # agarrar solo a la dorada no cuenta como fallo

	if hay_dorada:
		dorada_recolectada.emit()

func acertar(recolectados: int) -> void:
	sumar_combo(recolectados)   # primero se suma, así el techo y la fracción ya cuentan el combo nuevo
	var techo: float = techo_velocidad()
	var fraccion: float = minf(fraccion_impulso + boost_por_persona * combo, fraccion_maxima)
	velocidad_actual += (techo - velocidad_actual) * fraccion

func sumar_combo(cantidad: int) -> void:
	combo += cantidad
	combo_cambiado.emit(combo)

func fallar() -> void:
	velocidad_actual *= factor_freno_fallo
	if combo > 0:
		combo = 0
		combo_roto.emit()
		for seguidor in seguidores:
			seguidor.soltar()
		seguidores.clear()

# Un único lugar donde se aplican las mejoras
func aplicar_mejora(mejora: Mejora) -> void:
	match mejora.tipo:
		Mejora.Tipo.VELOCIDAD_MAXIMA:
			velocidad_maxima_base += mejora.valor
		Mejora.Tipo.RADIO_RECOLECCION:
			esfera_area.radius += mejora.valor
		Mejora.Tipo.BOOST_POR_PERSONA:
			boost_por_persona += mejora.valor
		Mejora.Tipo.COMBO_EXTRA:
			sumar_combo(int(mejora.valor))

# Lugar del seguidor número "indice" detrás del jugador, en una grilla
func posicion_slot(indice: int) -> Vector3:
	var fila: int = floori(indice / float(columnas_grupo))
	var columna: int = indice % columnas_grupo
	var x: float = -(distancia_grupo + fila * separacion_grupo)
	var z: float = (columna - (columnas_grupo - 1) / 2.0) * separacion_grupo
	return Vector3(x, 0.0, z)

func perder() -> void:
	jugando = false
	velocidad_actual = 0.0
	velocity = Vector3.ZERO
	derrota.emit()
