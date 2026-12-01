class_name Mejora
extends Resource

enum Tipo { VELOCIDAD_MAXIMA, RADIO_RECOLECCION, BOOST_POR_PERSONA, COMBO_EXTRA }

@export var nombre: String = "Mejora"
@export_multiline var descripcion: String = ""
@export var tipo: Tipo = Tipo.VELOCIDAD_MAXIMA
@export var valor: float = 1.0
@export var permanente: bool = false   # a futuro: true = se guarda entre partidas
@export var icono: Texture2D
