class_name ObstaculoCalle
extends Area3D

@export var radio: float = 1.0                  # tamaño aproximado (mitad del ancho); tiene que coincidir con el obstáculo real
@export var factor_velocidad: float = 0.5       # al chocar conservás esta fracción de la velocidad
@export var personas_perdidas: int = 3          # cuántas personas del grupo perdés al chocar
@export var desaparece_al_chocar: bool = true

var golpeado: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(cuerpo: Node3D) -> void:
	if golpeado or not (cuerpo is Jugador):
		return
	golpeado = true   # se golpea una sola vez, aunque quede en pie

	var jugador: Jugador = cuerpo
	jugador.golpear(factor_velocidad, personas_perdidas)

	if desaparece_al_chocar:
		set_deferred("monitoring", false)
		var tween: Tween = create_tween()
		# Casi cero (no cero exacto): la física no soporta escala 0
		tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.2)
		tween.tween_callback(queue_free)
