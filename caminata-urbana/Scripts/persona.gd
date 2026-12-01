extends StaticBody3D

@onready var colision: CollisionShape3D = $CollisionShape3D

# Se une al grupo del jugador. posicion_local es relativa al jugador.
func recolectar(destino: Node3D, posicion_local: Vector3) -> void:
	remove_from_group("personas")                 # que el área no la recolecte de nuevo
	colision.set_deferred("disabled", true)       # "deferred" = se aplica al final del frame de física
	reparent(destino)                             # pasa a ser hija del jugador

	var tween: Tween = create_tween()
	tween.tween_property(self, "position", posicion_local, 0.25) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Se va del grupo cuando se rompe el combo
func soltar() -> void:
	var tween: Tween = create_tween()
	# Casi cero (no cero exacto): la física no soporta escala 0 en un cuerpo
	tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.3)
	tween.tween_callback(queue_free)
