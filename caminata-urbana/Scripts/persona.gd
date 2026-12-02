extends StaticBody3D

# Modelos: se elige uno al azar de esta carpeta al aparecer
const CARPETA_CIVILES := "res://arte/modelos/Civiles/"

# Colores aleatorios (los materiales se buscan por nombre: Cabeza, Pelo, Manos, Torso)
const TONOS_PIEL: Array[Color] = [
	Color("#f6dfcf"), Color("#efcdb4"), Color("#e3b897"), Color("#d4a27f"),
	Color("#c08a64"), Color("#a8704c"), Color("#8d5a3b"), Color("#6f432a"),
	Color("#56321f"), Color("#3f2418"),
]
const TONOS_PELO_NATURAL: Array[Color] = [
	Color("#1b1512"), Color("#2e211a"), Color("#4a3426"), Color("#6b4a32"),
	Color("#8f6a45"), Color("#c49a5f"), Color("#e2c48a"), Color("#9c3f22"),
	Color("#b8b2a8"), Color("#e8e4dc"),
]

# Cómo sigue al jugador cuando se une al grupo
@export var rigidez_min: float = 5.0          # qué tan pegado sigue su lugar (más alto = más pegado)
@export var rigidez_max: float = 9.0          # cada persona elige una al azar entre estos dos valores
@export var desorden: float = 0.5             # cuánto se aleja cada una de su lugar exacto en el grupo
@export var amplitud_vaiven: float = 0.3      # cuánto se mueve de un lado a otro mientras sigue
@export var rebote: float = 0.12              # altura de los saltitos al correr (0 = sin rebote)
@export var correccion_rotacion: float = 0.0  # grados extra si el modelo no mira para el mismo lado que el del jugador

# Animación
@export var velocidad_anim_quieta: float = 0.0       # en la calle (0 = congelada; 1 = camina en el lugar)
@export var velocidad_anim_por_unidad: float = 0.08  # cuánto se acelera la animación por unidad de velocidad del jugador

# Colores
@export_range(0.0, 1.0) var chance_pelo_fantasia: float = 0.15  # pelos teñidos (rosa, azul, verde...)
@export_range(0.0, 1.0) var saturacion_torso: float = 0.7
@export_range(0.0, 1.0) var luminosidad_torso: float = 0.6

@onready var colision: CollisionShape3D = $CollisionShape3D

static var _modelos: Array[PackedScene] = []   # se cargan una sola vez para todas las personas

var anim: AnimationPlayer = null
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
	_poner_modelo_al_azar()


# Borra el modelo de vista previa y pone uno al azar de la carpeta
func _poner_modelo_al_azar() -> void:
	if _modelos.is_empty():
		for archivo in ResourceLoader.list_directory(CARPETA_CIVILES):
			if archivo.ends_with(".glb"):
				_modelos.append(load(CARPETA_CIVILES + archivo))
	if _modelos.is_empty():
		push_warning("Persona: no encontré modelos en " + CARPETA_CIVILES)
		return

	for hijo in get_children():
		if hijo != colision:
			hijo.queue_free()

	var modelo: Node3D = _modelos.pick_random().instantiate()
	add_child(modelo)
	_colorear(modelo)

	anim = modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and not anim.get_animation_list().is_empty():
		var nombre: StringName = anim.get_animation_list()[0]
		anim.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		anim.play(nombre)
		anim.seek(randf() * anim.current_animation_length, true)  # que no caminen todos sincronizados
		anim.speed_scale = velocidad_anim_quieta


# Piel de una paleta humana real, pelo natural (o teñido a veces), torso de cualquier color
func _colorear(modelo: Node) -> void:
	var piel: Color = TONOS_PIEL.pick_random()
	piel = piel.lightened(randf_range(0.0, 0.04)) if randf() < 0.5 else piel.darkened(randf_range(0.0, 0.04))
	var pelo: Color
	if randf() < chance_pelo_fantasia:
		pelo = Color.from_ok_hsl(randf(), 0.8, 0.55)
	else:
		pelo = TONOS_PELO_NATURAL.pick_random()
	var torso: Color = Color.from_ok_hsl(randf(), saturacion_torso, luminosidad_torso)

	var colores := {"cabeza": piel, "manos": piel, "pelo": pelo, "torso": torso}
	for nodo in modelo.find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		if malla.mesh == null:
			continue
		for i in malla.mesh.get_surface_count():
			var mat: Material = malla.mesh.surface_get_material(i)
			if mat == null:
				continue
			var clave := mat.resource_name.to_lower()
			for nombre in colores:
				if nombre in clave:
					var copia: Material = mat.duplicate()
					if copia is BaseMaterial3D:
						(copia as BaseMaterial3D).albedo_color = colores[nombre]
					elif copia is ShaderMaterial:
						(copia as ShaderMaterial).set_shader_parameter("color", colores[nombre])
					malla.set_surface_override_material(i, copia)
					break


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

	# La animación camina más rápido cuanto más rápido va el jugador
	if anim:
		anim.speed_scale = 1.0 + jugador.velocidad_actual * velocidad_anim_por_unidad


# Se va del grupo cuando se rompe el combo
func soltar() -> void:
	siguiendo = false
	var tween: Tween = create_tween()
	# Casi cero (no cero exacto): la física no soporta escala 0 en un cuerpo
	tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.3)
	tween.tween_callback(queue_free)
