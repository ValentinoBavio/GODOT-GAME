class_name Mejora
extends Resource

enum Tipo { VELOCIDAD_MAXIMA, RADIO_RECOLECCION, BOOST_POR_PERSONA, COMBO_EXTRA }

@export var id: String = ""                 # identificador único y fijo (ej: "vel_maxima"); es lo que se guarda en el archivo
@export var nombre: String = "Mejora"
@export_multiline var descripcion: String = ""
@export var icono: Texture2D
@export var tipo: Tipo = Tipo.VELOCIDAD_MAXIMA
@export var valor: float = 1.0
@export var permanente: bool = true         # true = se guarda para todas las partidas; false = solo dura una run
