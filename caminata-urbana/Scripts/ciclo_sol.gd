## CORSO · Ciclo del sol (OPCIONAL)
## Pegale este script a tu DirectionalLight3D y el sol va a girar solo:
## amanece, mediodía, atardece y se hace de noche. El cielo (cielo_toon)
## cambia de colores automáticamente según la altura del sol.
## Si no lo usás, el cielo queda en el momento del día que tenga la luz.
@tool
extends DirectionalLight3D

## Prendido = el sol se mueve (también en el editor, para ver cómo queda).
@export var activo := false
## Cuántos segundos dura un día completo (día + noche).
@export var duracion_dia_segundos := 120.0
## Hora actual: 0 = medianoche, 0.25 = amanecer, 0.5 = mediodía, 0.75 = atardecer.
@export_range(0.0, 1.0) var hora := 0.35:
	set(v):
		hora = v
		_aplicar()
## Hacia dónde sale el sol (en grados, giro horizontal).
@export_range(-180.0, 180.0) var orientacion := -30.0:
	set(v):
		orientacion = v
		_aplicar()
## Qué tan alto llega el sol al mediodía (en grados).
@export_range(10.0, 90.0) var altura_maxima := 60.0:
	set(v):
		altura_maxima = v
		_aplicar()
## Baja la intensidad de la luz de noche.
@export var apagar_de_noche := true
@export var energia_dia := 1.0


func _ready() -> void:
	_aplicar()


func _process(delta: float) -> void:
	if activo and duracion_dia_segundos > 0.0:
		hora = fmod(hora + delta / duracion_dia_segundos, 1.0)


func _aplicar() -> void:
	if not is_inside_tree():
		return
	# Altura del sol: -90 a medianoche, +altura_maxima al mediodía.
	var altura := sin((hora - 0.25) * TAU)  # -1..1
	var elevacion := altura * (altura_maxima if altura > 0.0 else 90.0)
	# La luz apunta HACIA abajo, así que se rota al revés de la elevación.
	rotation_degrees = Vector3(-elevacion, orientacion + (hora - 0.5) * 180.0, 0.0)
	if apagar_de_noche:
		light_energy = energia_dia * clampf(altura * 4.0 + 0.3, 0.01, 1.0)  # nunca 0: si no, el cielo pierde al sol
