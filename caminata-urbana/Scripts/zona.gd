class_name Zona
extends Resource

@export var nombre: String = ""
@export var escena_tramo: PackedScene
@export var personas_iniciales: float = 12.0   # personas por tramo al entrar a la zona
@export var caida_por_tramo: float = 0.6       # cuántas menos por cada tramo que avanzás dentro de la zona
