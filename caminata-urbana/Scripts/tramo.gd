class_name Tramo
extends Segmento

const LARGO: float = 60.0

func generar_personas(escenas: Array[PackedScene], ancho_calle: float) -> void:
	for escena in escenas:
		var persona: Node3D = escena.instantiate()
		add_child(persona)
		persona.position = Vector3(
			randf_range(1.0, LARGO - 1.0),
			1.0,
			randf_range(-ancho_calle / 2.0, ancho_calle / 2.0)
		)
