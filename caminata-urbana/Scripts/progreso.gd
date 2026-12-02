extends Node

const RUTA_GUARDADO: String = "user://progreso.cfg"
const CATALOGO: CatalogoMejoras = preload("res://SO Mejoras/catalogo.tres")

var descubiertas: Dictionary = {}   # id -> true: mejoras elegidas alguna vez
var permanentes: Dictionary = {}    # id -> cuántas veces se consiguió (las que se aplican en cada partida)

func _ready() -> void:
	_validar_catalogo()
	cargar()

# Todas las mejoras que existen
func todas() -> Array[Mejora]:
	return CATALOGO.mejoras

func esta_descubierta(mejora: Mejora) -> bool:
	return descubiertas.has(mejora.id)

# Las que pueden aparecer cuando se recoge a la persona dorada
func candidatas(repetir_permanentes: bool) -> Array[Mejora]:
	var lista: Array[Mejora] = []
	for mejora in CATALOGO.mejoras:
		var ya_la_tenes: bool = mejora.permanente and permanentes.has(mejora.id)
		if ya_la_tenes and not repetir_permanentes:
			continue
		lista.append(mejora)
	return lista

# Lo llama la pantalla de elección cuando el jugador elige una mejora
func registrar_eleccion(mejora: Mejora) -> void:
	descubiertas[mejora.id] = true
	if mejora.permanente:
		permanentes[mejora.id] = int(permanentes.get(mejora.id, 0)) + 1
	guardar()

# Las mejoras permanentes que hay que aplicar al empezar una partida (repetidas si se consiguieron varias veces)
func permanentes_a_aplicar() -> Array[Mejora]:
	var lista: Array[Mejora] = []
	for mejora in CATALOGO.mejoras:
		for i in int(permanentes.get(mejora.id, 0)):
			lista.append(mejora)
	return lista

func guardar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progreso", "descubiertas", descubiertas.keys())
	cfg.set_value("progreso", "permanentes", permanentes)
	cfg.save(RUTA_GUARDADO)

func cargar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) != OK:
		return   # primera vez: todavía no hay nada guardado
	for id in cfg.get_value("progreso", "descubiertas", []):
		descubiertas[id] = true
	permanentes = cfg.get_value("progreso", "permanentes", {})

# Borra todo el progreso (útil para probar)
func reiniciar() -> void:
	descubiertas.clear()
	permanentes.clear()
	guardar()

# Avisa si hay mejoras sin id o con el id repetido
func _validar_catalogo() -> void:
	var vistos: Dictionary = {}
	for mejora in CATALOGO.mejoras:
		if mejora.id.is_empty():
			push_error("Progreso: la mejora '%s' no tiene Id." % mejora.nombre)
		elif vistos.has(mejora.id):
			push_error("Progreso: el Id '%s' está repetido." % mejora.id)
		vistos[mejora.id] = true
