class_name Obstaculo
extends Area3D

@export var requeridas: int = 10

var resuelto: bool = false

# Si existe un Label3D llamado "Texto", muestra el número que pide el obstáculo
@onready var texto: Label3D = get_node_or_null("Texto")
@onready var forma: CollisionShape3D = get_node_or_null("CollisionShape3D")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_extender_zona_de_activacion()
	_actualizar_texto()

# La zona que detecta al jugador se estira hacia atrás hasta el inicio del enlace:
# así el cobro empieza apenas se entra al enlace y no recién al llegar al obstáculo.
# (Asume que el Obstaculo es hijo directo de la raíz del enlace, sin rotación ni escala)
func _extender_zona_de_activacion() -> void:
	if forma == null or not (forma.shape is BoxShape3D):
		return

	var caja: BoxShape3D = (forma.shape as BoxShape3D).duplicate() as BoxShape3D
	# Dónde empieza hoy la zona, medido desde el inicio del enlace
	var borde_trasero: float = position.x + forma.position.x - caja.size.x / 2.0
	var extension: float = borde_trasero - 1.0   # que empiece 1 m dentro del enlace
	if extension <= 0.0:
		return

	caja.size.x += extension
	forma.shape = caja
	forma.position.x -= extension / 2.0

# Lo llama el enlace cuando el generador le asigna la cantidad
func configurar(cantidad: int) -> void:
	requeridas = cantidad
	_actualizar_texto()

# Durante el cobro, el número del cartel baja a medida que se paga
func actualizar_restante(restante: int) -> void:
	if texto != null:
		texto.text = str(restante)

func _actualizar_texto() -> void:
	if texto != null:
		texto.text = str(requeridas)

func _on_body_entered(cuerpo: Node3D) -> void:
	if resuelto or not (cuerpo is Jugador):
		return
	resuelto = true

	var jugador: Jugador = cuerpo
	jugador.iniciar_cobro(requeridas, self)   # el jugador maneja la secuencia

# Se llama al terminar de pagar
func romper() -> void:
	set_deferred("monitoring", false)
	var tween: Tween = create_tween()
	# Casi cero (no cero exacto): la física no soporta escala 0
	tween.tween_property(self, "scale", Vector3.ONE * 0.001, 0.25)
	tween.tween_callback(queue_free)
