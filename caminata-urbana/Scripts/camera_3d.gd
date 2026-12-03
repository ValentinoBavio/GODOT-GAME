extends Camera3D

@export var posicion_cerca: Vector3 = Vector3(-1.5, 5.1, 5.0)    # velocidad 0
@export var posicion_lejos: Vector3 = Vector3(-6.6, 7.5, 6.0)    # velocidad de referencia
@export var fov_cerca: float = 75.0
@export var fov_lejos: float = 90.0
@export var velocidad_referencia: float = 30.0   # velocidad a la que llega al máximo alejamiento
@export_range(0.0, 1.0, 0.05) var seguimiento_lateral: float = 0.4   # 0 = no sigue, 1 = sigue todo
@export var suavizado: float = 3.0

# Cobro del obstáculo del enlace: la cámara se aleja un poco
@export var desplazamiento_cobro: Vector3 = Vector3(-3.0, 1.5, 3.0)   # cuánto se aleja
@export var fov_cobro: float = 6.0       # grados extra de FOV durante el cobro
@export var velocidad_cobro: float = 2.5 # qué tan rápido se aleja y vuelve

# Golpe al recolectar
@export var fov_por_persona: float = 1.5      # grados extra de FOV por persona recolectada
@export var fov_golpe_maximo: float = 8.0     # tope del golpe
@export var fov_golpe_fallo: float = -3.0     # al fallar el FOV se cierra un poco (tropiezo)
@export var temblor_por_persona: float = 0.04 # desplazamiento por persona recolectada
@export var temblor_maximo: float = 0.25
@export var recuperacion_golpe: float = 12.0  # qué tan rápido vuelve a la normalidad

@onready var jugador: Jugador = get_parent()

var fov_suave: float = 75.0   # el FOV de base (zoom por velocidad), ya suavizado
var fov_extra: float = 0.0    # el golpe, que se suma encima
var temblor: float = 0.0
var peso_cobro: float = 0.0   # 0 = cámara normal, 1 = alejada por el cobro

func _ready() -> void:
	fov_suave = fov
	jugador.recoleccion.connect(_on_recoleccion)

func _process(delta: float) -> void:
	var t: float = clampf(jugador.velocidad_actual / velocidad_referencia, 0.0, 1.0)
	var factor: float = 1.0 - exp(-suavizado * delta)

	# Alejamiento por el cobro: sube mientras se cobra y baja al terminar
	peso_cobro = move_toward(peso_cobro, 1.0 if jugador.cobrando else 0.0, velocidad_cobro * delta)
	var alejamiento: float = smoothstep(0.0, 1.0, peso_cobro)

	var objetivo_pos: Vector3 = posicion_cerca.lerp(posicion_lejos, t) + desplazamiento_cobro * alejamiento
	position.x = lerpf(position.x, objetivo_pos.x, factor)
	position.y = lerpf(position.y, objetivo_pos.y, factor)

	# En Z trabajamos en coordenadas del mundo: la cámara acompaña solo una parte del movimiento lateral
	var objetivo_z: float = objetivo_pos.z + jugador.global_position.z * seguimiento_lateral
	global_position.z = lerpf(global_position.z, objetivo_z, factor)

	# El FOV de base se suaviza como siempre...
	var fov_objetivo: float = lerpf(fov_cerca, fov_lejos, t) + fov_cobro * alejamiento
	fov_suave = lerpf(fov_suave, fov_objetivo, factor)

	# ...y el golpe se suma encima, sin suavizar, y se apaga rápido
	var recuperacion: float = 1.0 - exp(-recuperacion_golpe * delta)
	fov_extra = lerpf(fov_extra, 0.0, recuperacion)
	temblor = lerpf(temblor, 0.0, recuperacion)

	fov = fov_suave + fov_extra
	h_offset = randf_range(-temblor, temblor)
	v_offset = randf_range(-temblor, temblor)

func _on_recoleccion(exito: bool, cantidad: int) -> void:
	if exito:
		# Más gente recolectada, golpe más fuerte (con tope)
		fov_extra = minf(fov_extra + cantidad * fov_por_persona, fov_golpe_maximo)
		temblor = minf(temblor + cantidad * temblor_por_persona, temblor_maximo)
	else:
		fov_extra = fov_golpe_fallo
