extends Node

const RUTA_GUARDADO: String = "user://progreso.cfg"
const CATALOGO: CatalogoMejoras = preload("res://SO Mejoras/catalogo.tres")

# --- Progreso: esto se borra con "Reiniciar progreso" ---
var descubiertas: Dictionary = {}          # id -> true: mejoras desbloqueadas
var permanentes: Dictionary = {}           # id -> cuántas veces se consiguió (se aplican en cada partida)
var record_metros: int = 0

# --- Solo de la partida actual (no se guarda) ---
var otorgadas_en_partida: Dictionary = {}  # mejoras por distancia ya otorgadas en esta partida

# --- Ajustes: esto NO se borra al reiniciar el progreso ---
var volumen_musica: float = 1.0
var volumen_sfx: float = 1.0

func _ready() -> void:
	_validar_catalogo()
	cargar()
	aplicar_volumenes()

# Al cerrar la ventana se guarda todo
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()

# ---------- Catálogo ----------

# Todas las mejoras que existen
func todas() -> Array[Mejora]:
	return CATALOGO.mejoras

func esta_descubierta(mejora: Mejora) -> bool:
	return descubiertas.has(mejora.id)

# ---------- Persona especial ----------

# Las que pueden aparecer cuando se recoge a la persona dorada
func candidatas(repetir_permanentes: bool) -> Array[Mejora]:
	var lista: Array[Mejora] = []
	for mejora in CATALOGO.mejoras:
		if mejora.desbloqueo != Mejora.Desbloqueo.PERSONA_ESPECIAL:
			continue   # las de distancia no salen de la persona especial
		var ya_la_tenes: bool = mejora.permanente and permanentes.has(mejora.id)
		if ya_la_tenes and not repetir_permanentes:
			continue
		lista.append(mejora)
	return lista

# Elige hasta "cantidad" mejoras distintas: primero se sortea la rareza según sus pesos
# y después una mejora al azar de esa rareza
func sortear(candidatas_disponibles: Array[Mejora], cantidad: int) -> Array[Mejora]:
	var disponibles: Array = candidatas_disponibles.duplicate()
	var elegidas: Array[Mejora] = []

	while elegidas.size() < cantidad and not disponibles.is_empty():
		# Peso de cada rareza que todavía tiene mejoras disponibles
		var pesos: Dictionary = {}
		var total: float = 0.0
		for mejora in disponibles:
			if not pesos.has(mejora.rareza):
				pesos[mejora.rareza] = CATALOGO.peso_de(mejora.rareza)
				total += pesos[mejora.rareza]

		# Se sortea la rareza...
		var rareza_elegida: int = -1
		if total > 0.0:
			var tirada: float = randf() * total
			for rareza in pesos:
				tirada -= pesos[rareza]
				if tirada <= 0.0:
					rareza_elegida = rareza
					break

		# ...y después una mejora al azar de esa rareza
		var posibles: Array = []
		for mejora in disponibles:
			if rareza_elegida == -1 or mejora.rareza == rareza_elegida:
				posibles.append(mejora)

		var elegida: Mejora = posibles.pick_random()
		elegidas.append(elegida)
		disponibles.erase(elegida)

	return elegidas

# Lo llama la pantalla de elección cuando el jugador elige una mejora
func registrar_eleccion(mejora: Mejora) -> void:
	descubiertas[mejora.id] = true
	if mejora.permanente:
		permanentes[mejora.id] = int(permanentes.get(mejora.id, 0)) + 1
	guardar()

# ---------- Distancia ----------

# Se llama al empezar cada partida
func iniciar_partida() -> void:
	otorgadas_en_partida.clear()

func registrar_distancia(metros: int) -> void:
	if metros > record_metros:
		record_metros = metros

# Devuelve las mejoras por distancia que se consiguen al llegar a "metros" en esta partida
func mejoras_por_distancia(metros: int) -> Array[Mejora]:
	var nuevas: Array[Mejora] = []
	for mejora in CATALOGO.mejoras:
		if mejora.desbloqueo != Mejora.Desbloqueo.DISTANCIA:
			continue
		if metros < mejora.metros_requeridos or otorgadas_en_partida.has(mejora.id):
			continue
		if mejora.permanente and permanentes.has(mejora.id):
			continue   # una permanente que ya tenés se aplica al empezar la partida

		otorgadas_en_partida[mejora.id] = true
		descubiertas[mejora.id] = true
		if mejora.permanente:
			permanentes[mejora.id] = 1
		nuevas.append(mejora)

	if not nuevas.is_empty():
		guardar()
	return nuevas

# ---------- Al empezar la partida ----------

# Las mejoras permanentes que hay que aplicar al empezar una partida (repetidas si se consiguieron varias veces)
func permanentes_a_aplicar() -> Array[Mejora]:
	var lista: Array[Mejora] = []
	for mejora in CATALOGO.mejoras:
		for i in int(permanentes.get(mejora.id, 0)):
			lista.append(mejora)
	return lista

# ---------- Volumen ----------

func set_volumen_musica(valor: float) -> void:
	volumen_musica = clampf(valor, 0.0, 1.0)
	_aplicar_bus("Musica", volumen_musica)

func set_volumen_sfx(valor: float) -> void:
	volumen_sfx = clampf(valor, 0.0, 1.0)
	_aplicar_bus("SFX", volumen_sfx)

func aplicar_volumenes() -> void:
	_aplicar_bus("Musica", volumen_musica)
	_aplicar_bus("SFX", volumen_sfx)

func _aplicar_bus(nombre: String, valor: float) -> void:
	var indice: int = AudioServer.get_bus_index(nombre)
	if indice < 0:
		return   # el bus todavía no existe
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(valor, 0.0001)))
	AudioServer.set_bus_mute(indice, valor <= 0.001)

# ---------- Guardado ----------

func guardar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progreso", "descubiertas", descubiertas.keys())
	cfg.set_value("progreso", "permanentes", permanentes)
	cfg.set_value("progreso", "record_metros", record_metros)
	cfg.set_value("ajustes", "volumen_musica", volumen_musica)
	cfg.set_value("ajustes", "volumen_sfx", volumen_sfx)
	cfg.save(RUTA_GUARDADO)

func cargar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) != OK:
		return   # primera vez: todavía no hay nada guardado
	for id in cfg.get_value("progreso", "descubiertas", []):
		descubiertas[id] = true
	permanentes = cfg.get_value("progreso", "permanentes", {})
	record_metros = int(cfg.get_value("progreso", "record_metros", 0))
	volumen_musica = float(cfg.get_value("ajustes", "volumen_musica", 1.0))
	volumen_sfx = float(cfg.get_value("ajustes", "volumen_sfx", 1.0))

# Borra todo el progreso (desbloqueos, mejoras permanentes y récord). Los volúmenes se conservan.
func reiniciar() -> void:
	descubiertas.clear()
	permanentes.clear()
	otorgadas_en_partida.clear()
	record_metros = 0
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
