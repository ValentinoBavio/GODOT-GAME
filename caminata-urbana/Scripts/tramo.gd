class_name Tramo
extends Node3D

const LARGO: float = 20.0
const ANCHO_CALLE: float = 8.0

var indice: int = 0

func generar_personas(escena_persona: PackedScene, cantidad: int) -> void:
	for i in cantidad:
		var persona: Node3D = escena_persona.instantiate()
		add_child(persona)
		persona.position = Vector3(
			randf_range(1.0, LARGO - 1.0),
			1.0,
			randf_range(-ANCHO_CALLE / 2.0, ANCHO_CALLE / 2.0)
		)
