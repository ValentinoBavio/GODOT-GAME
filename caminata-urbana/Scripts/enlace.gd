class_name Enlace
extends Segmento

const LARGO: float = Tramo.LARGO   # mide lo mismo que un tramo

@onready var obstaculo: Obstaculo = $Obstaculo

# El generador le dice cuántas personas pide el obstáculo
func configurar(personas_requeridas: int) -> void:
	obstaculo.configurar(personas_requeridas)
