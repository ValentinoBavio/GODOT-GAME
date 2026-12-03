class_name Mejora
extends Resource

enum Tipo { VELOCIDAD_MAXIMA, RADIO_RECOLECCION, BOOST_POR_PERSONA, COMBO_EXTRA }
enum Rareza { ESPECIAL, EPICO, LEGENDARIO }
enum Desbloqueo { PERSONA_ESPECIAL, DISTANCIA }

@export var id: String = ""                 # identificador único y fijo (ej: "vel_maxima")
@export var nombre: String = "Mejora"
@export_multiline var descripcion: String = ""
@export var icono: Texture2D
@export var tipo: Tipo = Tipo.VELOCIDAD_MAXIMA
@export var valor: float = 1.0
@export var permanente: bool = true         # true = se guarda para todas las partidas; false = solo dura una run
@export var rareza: Rareza = Rareza.ESPECIAL
@export var desbloqueo: Desbloqueo = Desbloqueo.PERSONA_ESPECIAL
@export var metros_requeridos: int = 1000   # solo se usa si el desbloqueo es por DISTANCIA

func color_rareza() -> Color:
	match rareza:
		Rareza.EPICO:
			return Color(0.70, 0.40, 1.00)   # violeta
		Rareza.LEGENDARIO:
			return Color(1.00, 0.60, 0.10)   # naranja
		_:
			return Color(0.30, 0.60, 1.00)   # azul

func nombre_rareza() -> String:
	match rareza:
		Rareza.EPICO:
			return "ÉPICO"
		Rareza.LEGENDARIO:
			return "LEGENDARIO"
		_:
			return "ESPECIAL"

# Cómo se consigue (se muestra en las tarjetas bloqueadas del inventario)
func texto_desbloqueo() -> String:
	if desbloqueo == Desbloqueo.DISTANCIA:
		return "Se desbloquea al llegar a %d m" % metros_requeridos
	return "Se consigue con una persona especial"
