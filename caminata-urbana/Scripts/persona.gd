extends StaticBody3D

# Cómo sigue al jugador cuando se une al grupo
@export var rigidez_min: float = 5.0          # qué tan pegado sigue su lugar (más alto = más pegado)
@export var rigidez_max: float = 9.0          # cada persona elige una al azar entre estos dos valores
@export var desorden: float = 0.5             # cuánto se aleja cada una de su lugar exacto en el grupo
@export var amplitud_vaiven: float = 0.3      # cuánto se mueve de un lado a otro mientras sigue
@export var rebote: float = 0.12              # altura de los saltitos al correr (0 = sin rebote)
@export var correccion_rotacion: float = 0.0  # grados extra si el modelo no mira para el mismo lado que el del jugador

@onready var colision: CollisionShape3D = $CollisionShape3D

var jugador: Jugador = null
var siguiendo: bool = false
var offset_slot: Vector3 = Vector3.ZERO     # el lugar que le toca en el grupo
var offset_propio: Vector3 = Vector3.ZERO   # su desorden personal, fijo
var rigidez: float = 7.0
var fase: float = 0.0                       # para que cada una se mueva distinto
var fase_paso: float = 0.0
var tiempo_unida: float = 0.0

func _ready() -> void:
	# Al aparecer en la calle mira para cualquier lado
	rotation.y = randf() * TAU

# Se une al grupo del jugador. slot es su lugar relativo al jugador.
func recolectar(destino: Jugador, slot: Vector3) -> void:
	remove_from_group("personas")                 # que el área no la recolecte de nuevo
	colision.set_deferred("disabled", true)       # "deferred" = se aplica al final del frame de física

	reparent(destino)   # queda como hija del jugador: así no se borra con los tramos...
	var pos_mundo: Vector3 = global_position
	top_level = true    # ...pero se mueve por su cuenta, en coordenadas del mundo
	global_position = pos_mundo

	jugador = destino
	offset_slot = slot
	offset_propio = Vector3(randf_range(-desorden, desorden), 0.0, randf_range(-desorden, desorden))
	rigidez = randf_range(rigidez_min, rigidez_max)
	fase = randf() * TAU
	siguiendo = true

func _physics_process(delta: float) -> void:
	if not siguiendo:
		return

	tiempo_unida += delta

	# Lugar que le toca, con su desorden propio y un vaivén lento para que nunca se vea fija
	var vaiven: Vector3 = Vector3(
		sin(tiempo_unida * 1.3 + fase),
		0.0,
		cos(tiempo_unida * 1.7 + fase * 1.5)
	) * amplitud_vaiven
	var objetivo: Vector3 = jugador.global_position + offset_slot + offset_propio + vaiven

	# Al principio corre más rápido para engancharse al grupo, después se relaja
	var impulso_union: float = lerpf(2.5, 1.0, clampf(tiempo_unida / 0.5, 0.0, 1.0))
	var factor: float = 1.0 - exp(-rigidez * impulso_union * delta)

	var pos: Vector3 = global_position
	pos.x = lerpf(pos.x, objetivo.x, factor)
	pos.z = lerpf(pos.z, objetivo.z, factor)

	# Saltitos al correr: más rápidos cuanto más rápido va el jugador
	fase_paso += delta * (4.0 + jugador.velocidad_actual * 0.35)
	pos.y = jugador.global_position.y + absf(sin(fase_paso + fase)) * rebote
	global_position = pos

	# Mira hacia donde mira el jugador
	var giro: float = jugador.global_rotation.y + deg_to_rad(correccion_rotacion)
	rotation.y = lerp_angle(rotation.y, giro, 1.0 - exp(-8.0 * delta))

# Se va del grupo cuando se rompe el combo
func soltar() -> void:
	siguiendo = false
	var tween: Tween = create_tween()
	# Casi cero (no cero exacto): la física no soporta escala 0 en un cuerpo
	tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.3)
	tween.tween_callback(queue_free)
