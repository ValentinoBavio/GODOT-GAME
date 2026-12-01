extends StaticBody3D

@onready var colision: CollisionShape3D = $CollisionShape3D
@onready var indicador: Node3D = $Indicador

var tiempo: float = 0.0

func _process(delta: float) -> void:
	# La flecha sube y baja para llamar la atención
	tiempo += delta
	indicador.position.y = 2.6 + sin(tiempo * 3.0) * 0.2

func recolectar_dorada() -> void:
	remove_from_group("doradas")
	colision.set_deferred("disabled", true)
	queue_free()
