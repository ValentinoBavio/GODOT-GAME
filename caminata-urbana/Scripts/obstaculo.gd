class_name Obstaculo
extends Area3D

@export var requeridas: int = 10

var resuelto: bool = false

# Si existe un Label3D llamado "Texto", muestra el número que pide el obstáculo
@onready var texto: Label3D = get_node_or_null("Texto")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_actualizar_texto()

# Lo llama el enlace cuando el generador le asigna la cantidad
func configurar(cantidad: int) -> void:
	requeridas = cantidad
	_actualizar_texto()

func _actualizar_texto() -> void:
	if texto != null:
		texto.text = str(requeridas)

func _on_body_entered(cuerpo: Node3D) -> void:
	if resuelto or not (cuerpo is Jugador):
		return
	resuelto = true

	var jugador: Jugador = cuerpo
	if jugador.combo >= requeridas:
		jugador.pasar_obstaculo(requeridas)
		_romper()
	else:
		jugador.chocar()

func _romper() -> void:
	set_deferred("monitoring", false)
	var tween: Tween = create_tween()
	# Casi cero (no cero exacto): la física no soporta escala 0
	tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.25)
	tween.tween_callback(queue_free)
