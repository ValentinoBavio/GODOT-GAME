extends Camera3D

@export var posicion_cerca: Vector3 = Vector3(-1.5, 5.1, 5.0)    # velocidad 0
@export var posicion_lejos: Vector3 = Vector3(-6.6, 7.5, 6.0)   # velocidad máxima
@export var fov_cerca: float = 75.0     # FOV con velocidad 0
@export var fov_lejos: float = 90.0     # FOV a velocidad máxima
@export var suavizado: float = 3.0

@onready var jugador: Jugador = get_parent()

func _process(delta: float) -> void:
	# 0.0 cuando está quieto y 1.0 a velocidad máxima
	var t: float = clampf(jugador.velocidad_actual / jugador.velocidad_maxima, 0.0, 1.0)

	# Un mismo factor de suavizado para ambos, independiente de los FPS
	var factor: float = 1.0 - exp(-suavizado * delta)

	var objetivo_pos: Vector3 = posicion_cerca.lerp(posicion_lejos, t)
	position = position.lerp(objetivo_pos, factor)

	var objetivo_fov: float = lerpf(fov_cerca, fov_lejos, t)
	fov = lerpf(fov, objetivo_fov, factor)
