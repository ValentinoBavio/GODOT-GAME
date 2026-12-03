class_name MusicaAdaptativa
extends Node
## ╔═══════════════════════════════════════════════════════════════════════════╗
## ║  MÚSICA ADAPTATIVA · más gente siguiéndote y más rápido → más capas        ║
## ╠═══════════════════════════════════════════════════════════════════════════╣
## ║  Las pistas (Base + Capa1, Capa2…) suenan TODAS a la vez, sincronizadas y  ║
## ║  en loop. Lo único que cambia es el volumen de cada capa: entran con un    ║
## ║  fade-in hasta quedar al MISMO nivel que la base (0 dB) y salen con un     ║
## ║  fade-out cuando baja la intensidad.                                       ║
## ║                                                                            ║
## ║  CÓMO SE DECIDE:                                                           ║
## ║   1. Cada 0,2 s se mide la INTENSIDAD (0 a 100) según qué tan rápido vas:  ║
## ║        velocidad real entre velocidad_sin_intensidad y _para_maximo        ║
## ║      (opcional: sumarle la gente con peso_gente, que arranca en 0).        ║
## ║      Se suaviza.                                                           ║
## ║   2. Con N capas, la capa k entra al llegar a:                             ║
## ║        intensidad_para_maximo × (k / N) ^ curva_de_capas                   ║
## ║   3. Las capas son una PILA: entran en orden y salen en orden inverso,     ║
## ║      escalonadas.                                                          ║
## ║   4. Si se rompe el combo (se va toda la fila) las capas caen RÁPIDO.      ║
## ║                                                                            ║
## ║  RADIO VIEJA: con el juego en pausa o el jugador QUIETO (antes de arrancar,║
## ║  después de perder) la música pierde graves y brillo                       ║
## ║  (filtros en el bus). Al volver, los graves regresan de a poco, como       ║
## ║  salir de abajo del agua. Detecta get_tree().paused solo; si tu menú no    ║
## ║  pausa el árbol, llamá a set_pausa(true / false) desde el menú.            ║
## ║                                                                            ║
## ║  USO: agregá este nodo a la escena principal y poné los archivos en la     ║
## ║  carpeta indicada (Base.mp3, Capa1.mp3, Capa2.mp3…).                       ║
## ║  Debug: F2 (solo al correr desde el editor / builds debug).                ║
## ╚═══════════════════════════════════════════════════════════════════════════╝

## Cuántas capas hay encendidas (sin contar la base) cambió.
signal capas_cambiadas(activas: int, total: int)

const EXTENSIONES: PackedStringArray = ["wav", "ogg", "mp3", "qoa"]
const SILENCIO_DB: float = -80.0
const NOMBRE_FILTRO: String = "RadioVieja"

@export_group("Pistas")
## Carpeta con las pistas. "Base" primero y después Capa1, Capa2… (por el número).
## Se ignora si completás "pistas_manuales".
@export_dir var carpeta: String = "res://arte/Musica"
## Alternativa a la carpeta: arrastrá las pistas acá EN ORDEN (la primera es la base).
@export var pistas_manuales: Array[AudioStream] = []

@export_group("Salida")
## Bus de audio de la música. Si no existe, se crea (y se manda al Master).
@export var nombre_del_bus: StringName = &"Musica"
## Volumen del bus. Muchas pistas sumadas pasan de 0 dB: este margen lo evita.
@export_range(-30.0, 6.0, 0.1, "suffix:dB") var volumen_db: float = -3.5:
	set(v):
		volumen_db = v
		_aplicar_volumen()
## Si el bus se crea solo, le pone un limitador como red de seguridad.
@export var usar_limitador: bool = true

@export_group("Intensidad")
## Cuánto pesa la velocidad. Por defecto la música depende SOLO de la velocidad.
@export_range(0.0, 1.0, 0.05) var peso_velocidad: float = 1.0
## Opcional: cuánto pesa la gente en la fila (0 = no cuenta).
@export_range(0.0, 1.0, 0.05) var peso_gente: float = 0.0
## Combo (gente en la fila) para que la parte "gente" llegue al 100%.
@export_range(1, 500, 1) var personas_para_maximo: int = 30
## Velocidad que cuenta como 0%. El Jugador arranca entre 6 y 14.
@export var velocidad_sin_intensidad: float = 6.0
## Velocidad que cuenta como 100%. El techo es 20 + 0,3 por persona en la fila
## (con 30 personas, 29). Mirá tu velocidad real en el debug (F2).
@export var velocidad_para_maximo: float = 24.0

@export_group("Escalada")
## Intensidad con la que suenan TODAS las capas.
@export_range(1.0, 100.0, 0.5) var intensidad_para_maximo: float = 90.0
## 1 = umbrales parejos. Más de 1: las primeras capas entran rápido y las
## últimas cuestan mucho. Menos de 1: al revés.
@export_range(0.3, 4.0, 0.05) var curva_de_capas: float = 1.2
## Margen (en puntos) para que una capa no prenda y apague todo el tiempo.
@export_range(0.0, 20.0, 0.5) var histeresis: float = 3.0
## Qué tan lento sigue la música a la medición (segundos). Más alto = más calmo.
@export_range(0.1, 10.0, 0.1, "suffix:s") var suavizado_medicion: float = 1.5

@export_group("Fades")
## Fade-in de la base al arrancar.
@export_range(0.0, 20.0, 0.1, "suffix:s") var fade_in_base: float = 2.0
## Cuánto tarda una capa en llegar a su volumen completo al entrar.
@export_range(0.1, 30.0, 0.1, "suffix:s") var fade_in_capa: float = 3.0
## Cuánto tarda una capa en irse del todo al salir.
@export_range(0.1, 30.0, 0.1, "suffix:s") var fade_out_capa: float = 3.0
## Si hay varias capas por entrar, segundos entre una y la siguiente.
@export_range(0.0, 20.0, 0.1, "suffix:s") var escalonado_entrada: float = 1.5
## Si hay varias capas por salir, segundos entre una y la siguiente.
@export_range(0.0, 20.0, 0.1, "suffix:s") var escalonado_salida: float = 1.0

@export_group("Combo roto")
## Al romperse el combo, fade-out de las capas (más corto = caída más brusca).
@export_range(0.05, 10.0, 0.05, "suffix:s") var fade_out_combo_roto: float = 0.8
## Al romperse el combo, segundos entre capa y capa que se va.
@export_range(0.0, 5.0, 0.05, "suffix:s") var escalonado_combo_roto: float = 0.15
## Cuánto dura el modo "caída rápida" después de romperse el combo.
@export_range(0.1, 10.0, 0.1, "suffix:s") var duracion_caida: float = 2.0

@export_group("Radio vieja (pausa)")
## Activa el efecto de radio al pausar.
@export var usar_radio: bool = true
## También suena a radio cuando el jugador no se mueve: antes de arrancar,
## después de perder, o si se frena del todo.
@export var radio_con_jugador_quieto: bool = true
## Por debajo de esta velocidad se considera que el jugador está quieto.
## (Durante el cobro del enlace no se activa: ahí la velocidad no baja.)
@export_range(0.0, 5.0, 0.05) var velocidad_quieto: float = 0.5
## Corte de graves en pausa: todo lo que está por DEBAJO de esto se va.
## Más alto = suena más finito.
@export_range(100.0, 3000.0, 10.0, "suffix:Hz") var radio_corte_graves: float = 900.0
## Corte de agudos en pausa: todo lo que está por ENCIMA de esto se va.
## Una radio vieja no tiene brillo; más bajo = más "lata".
@export_range(1500.0, 20000.0, 50.0, "suffix:Hz") var radio_corte_agudos: float = 4000.0
## Cuánto baja el volumen de la música en pausa.
@export_range(-24.0, 0.0, 0.5, "suffix:dB") var radio_volumen_db: float = -4.0
## Cuánto tarda en sonar a radio al pausar (rápido, se nota al toque).
@export_range(0.0, 5.0, 0.05, "suffix:s") var radio_entrada: float = 0.25
## Cuánto tardan en volver los graves al despausar (el "salir del agua").
@export_range(0.0, 10.0, 0.05, "suffix:s") var radio_salida: float = 1.5

@export_group("Prueba")
## Ignora al jugador y usa la intensidad de abajo (para escuchar la escalada).
@export var usar_intensidad_manual: bool = false
@export_range(0.0, 100.0, 0.5) var intensidad_manual: float = 0.0

@export_group("Debug")
## Arranca con la info en pantalla (si no, se prende con la tecla).
@export var debug_al_iniciar: bool = false
## Tecla que muestra u oculta la info. Solo funciona en builds de debug.
@export var tecla_debug: Key = KEY_F2

var mostrar_debug: bool = false

var _pistas: Array[AudioStream] = []   # El 0 es la base.
var _nombres: PackedStringArray = PackedStringArray()
var _sync: AudioStreamSynchronized
var _reproductor: AudioStreamPlayer
var _progreso: PackedFloat32Array = PackedFloat32Array()   # 0–1 de cada pista.
var _db_aplicado: PackedFloat32Array = PackedFloat32Array()
var _activas: int = 0
var _reloj: float = 0.0
var _ultimo_cambio: float = -1000.0
var _intensidad_cruda: float = 0.0
var _intensidad: float = 0.0           # Ya suavizada.
var _tiempo_medicion: float = 0.0
var _tiempo_busqueda: float = 0.0
var _caida_restante: float = 0.0       # > 0 = modo caída rápida (combo roto).
var _jugador: Jugador = null
var _personas: int = 0                 # Combo del jugador (gente en la fila).
var _velocidad: float = 0.0            # Velocidad real con la que avanza.
var _pausa_manual: bool = false        # La que se pide con set_pausa().
var _radio: float = 0.0                # 0 = música normal, 1 = radio vieja.
var _pasa_altos: AudioEffectHighPassFilter = null   # Saca los graves.
var _pasa_bajos: AudioEffectLowPassFilter = null    # Saca los agudos.
var _indice_bus: int = -1
var _etiqueta: Label = null
var _capa_debug: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # La música sigue con el juego en pausa.
	mostrar_debug = debug_al_iniciar
	_cargar_pistas()
	if _pistas.is_empty():
		push_warning("MusicaAdaptativa: no encontré pistas en '%s'." % carpeta)
		set_process(false)
		return
	for p: AudioStream in _pistas:
		_poner_en_loop(p)
	_preparar_bus()
	_construir_reproductor()
	_crear_debug()


func _process(delta: float) -> void:
	_reloj += delta
	_caida_restante = maxf(_caida_restante - delta, 0.0)
	_avanzar_radio(delta)
	_medir(delta)
	_decidir_capas()
	_avanzar_fades(delta)
	_actualizar_debug()


func _unhandled_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if OS.is_debug_build() and tecla != null and tecla.pressed and not tecla.echo \
			and tecla.keycode == tecla_debug:
		mostrar_debug = not mostrar_debug


# ─── API pública ─────────────────────────────────────────────────────────────

## Intensidad actual (ya suavizada), de 0 a 100.
func get_intensidad() -> float:
	return _intensidad


func get_capas_activas() -> int:
	return _activas


## Capas en total, sin contar la base.
func get_total_capas() -> int:
	return maxi(_pistas.size() - 1, 0)


## Intensidad con la que entra la capa k (1 = la primera después de la base).
func get_umbral_de_capa(k: int) -> float:
	var n: int = get_total_capas()
	if n <= 0:
		return 0.0
	return intensidad_para_maximo * pow(float(k) / float(n), curva_de_capas)


## Para menús que NO pausan el árbol: set_pausa(true) al abrir, set_pausa(false) al cerrar.
func set_pausa(en_pausa: bool) -> void:
	_pausa_manual = en_pausa


# ─── Jugador y señales ───────────────────────────────────────────────────────

## Busca al Jugador en todo el árbol (por su class_name) y se conecta a sus señales.
func _buscar_jugador() -> void:
	_jugador = _buscar_en(get_tree().root)
	if _jugador == null:
		return
	_jugador.combo_roto.connect(_al_romperse_combo)
	_jugador.derrota.connect(_al_perder)
	_jugador.partida_iniciada.connect(_al_iniciar_partida)


func _buscar_en(nodo: Node) -> Jugador:
	if nodo is Jugador:
		return nodo as Jugador
	for hijo: Node in nodo.get_children():
		var encontrado: Jugador = _buscar_en(hijo)
		if encontrado != null:
			return encontrado
	return null


## Se fue toda la fila: las capas caen rápido.
func _al_romperse_combo() -> void:
	_caida_restante = duracion_caida
	_tiempo_medicion = 0.0   # Medir ya, sin esperar los 0,2 s.


## Al perder se van todas las capas rápido; queda la base.
func _al_perder() -> void:
	_caida_restante = duracion_caida
	_tiempo_medicion = 0.0


func _al_iniciar_partida() -> void:
	_caida_restante = 0.0


# ─── Medición de la intensidad ───────────────────────────────────────────────

func _medir(delta: float) -> void:
	_tiempo_medicion -= delta
	if _tiempo_medicion <= 0.0:
		_tiempo_medicion = 0.2
		_intensidad_cruda = intensidad_manual if usar_intensidad_manual else _medir_intensidad()
	if _caida_restante > 0.0 and _intensidad_cruda < _intensidad:
		_intensidad = _intensidad_cruda   # En la caída no se suaviza: baja de golpe.
		return
	var alfa: float = 1.0 - exp(-delta / maxf(suavizado_medicion, 0.01))
	_intensidad = lerpf(_intensidad, _intensidad_cruda, alfa)


## Mezcla gente y velocidad, cada una de 0 a 1, según los pesos. Devuelve 0–100.
func _medir_intensidad() -> float:
	if _jugador == null or not is_instance_valid(_jugador):
		_jugador = null
		_tiempo_busqueda -= 0.2
		if _tiempo_busqueda > 0.0:
			return 0.0
		_tiempo_busqueda = 1.0   # Buscar una vez por segundo, no todos los frames.
		_buscar_jugador()
		if _jugador == null:
			return 0.0
	# Se lee directo del Jugador: así cuentan aciertos, golpes, cobros y fallos.
	_personas = _jugador.combo
	# Velocidad real: durante el cobro del enlace avanza más lento (escala_cobro).
	_velocidad = _jugador.velocidad_actual * _jugador.escala_cobro
	# Antes de arrancar y después de perder solo suena la base.
	if not _jugador.jugando:
		return 0.0
	var parte_gente: float = clampf(float(_personas) / float(personas_para_maximo), 0.0, 1.0)
	var parte_velocidad: float = 0.0
	if velocidad_para_maximo > velocidad_sin_intensidad:
		parte_velocidad = clampf(inverse_lerp(velocidad_sin_intensidad, velocidad_para_maximo,
				_velocidad), 0.0, 1.0)
	var suma_pesos: float = peso_gente + peso_velocidad
	if suma_pesos <= 0.0:
		return 0.0
	return (parte_gente * peso_gente + parte_velocidad * peso_velocidad) / suma_pesos * 100.0


# ─── Decisión de capas y fades ───────────────────────────────────────────────

## Cuántas capas corresponde tener encendidas con la intensidad actual.
func _capas_deseadas() -> int:
	var deseadas: int = 0
	for k in range(1, get_total_capas() + 1):
		var umbral: float = get_umbral_de_capa(k)
		if k <= _activas:
			umbral -= histeresis
		if _intensidad >= umbral:
			deseadas = k
		else:
			break
	return deseadas


## Enciende o apaga UNA capa por vez, respetando el escalonado.
func _decidir_capas() -> void:
	var deseadas: int = _capas_deseadas()
	var espera_salida: float = escalonado_combo_roto if _caida_restante > 0.0 else escalonado_salida
	if deseadas > _activas and _reloj - _ultimo_cambio >= escalonado_entrada:
		_activas += 1
		_ultimo_cambio = _reloj
		capas_cambiadas.emit(_activas, get_total_capas())
	elif deseadas < _activas and _reloj - _ultimo_cambio >= espera_salida:
		_activas -= 1
		_ultimo_cambio = _reloj
		capas_cambiadas.emit(_activas, get_total_capas())


func _avanzar_fades(delta: float) -> void:
	var salida: float = fade_out_combo_roto if _caida_restante > 0.0 else fade_out_capa
	for i in _pistas.size():
		var meta: float = 1.0 if i <= _activas else 0.0   # La base (0) siempre suena.
		var duracion: float
		if i == 0:
			duracion = fade_in_base
		elif meta > _progreso[i]:
			duracion = fade_in_capa
		else:
			duracion = salida
		_progreso[i] = move_toward(_progreso[i], meta, delta / maxf(duracion, 0.001))
		# smoothstep suaviza el arranque y la llegada. En 1.0 el volumen es 0 dB.
		var ganancia: float = smoothstep(0.0, 1.0, _progreso[i])
		var db: float = linear_to_db(ganancia) if ganancia > 0.0003 else SILENCIO_DB
		if absf(db - _db_aplicado[i]) > 0.01:
			_db_aplicado[i] = db
			_sync.set_sync_stream_volume(i, db)


# ─── Carga de pistas ─────────────────────────────────────────────────────────

func _cargar_pistas() -> void:
	_pistas.clear()
	_nombres = PackedStringArray()
	if not pistas_manuales.is_empty():
		for p: AudioStream in pistas_manuales:
			if p != null:
				_pistas.append(p)
				_nombres.append(p.resource_path.get_file())
		return
	# En el juego exportado los archivos aparecen como ".import" o ".remap": se limpian.
	var limpios: Dictionary = {}
	for archivo: String in DirAccess.get_files_at(carpeta):
		var nombre: String = archivo
		for sufijo: String in [".import", ".remap"]:
			if nombre.ends_with(sufijo):
				nombre = nombre.trim_suffix(sufijo)
		if nombre.get_extension().to_lower() in EXTENSIONES:
			limpios[nombre] = true
	var lista: Array = limpios.keys()
	lista.sort_custom(_comparar_nombres)
	for nombre: String in lista:
		var recurso := load(carpeta.path_join(nombre)) as AudioStream
		if recurso != null:
			_pistas.append(recurso)
			_nombres.append(nombre)
	if not _nombres.is_empty() and not _nombres[0].to_lower().begins_with("base"):
		push_warning("MusicaAdaptativa: no hay un archivo 'Base'; '%s' hace de base." % _nombres[0])


## "Base" primero; después por el número del nombre (Capa2 antes que Capa10).
func _comparar_nombres(a: String, b: String) -> bool:
	var base_a: bool = a.to_lower().begins_with("base")
	var base_b: bool = b.to_lower().begins_with("base")
	if base_a != base_b:
		return base_a
	var num_a: int = _numero_de(a)
	var num_b: int = _numero_de(b)
	if num_a != num_b:
		return num_a < num_b
	return a.naturalnocasecmp_to(b) < 0


func _numero_de(nombre: String) -> int:
	var re := RegEx.new()
	re.compile("(\\d+)")
	var encontrados: Array[RegExMatch] = re.search_all(nombre.get_basename())
	if encontrados.is_empty():
		return 1000000
	return int(encontrados[encontrados.size() - 1].get_string())


# ─── Loop continuo ───────────────────────────────────────────────────────────

## Pone la pista en loop de la primera a la última muestra (no toca el audio).
func _poner_en_loop(pista: AudioStream) -> void:
	if pista is AudioStreamWAV:
		var wav := pista as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = _cantidad_de_muestras(wav)
	elif pista is AudioStreamOggVorbis:
		(pista as AudioStreamOggVorbis).loop = true
	elif pista is AudioStreamMP3:
		(pista as AudioStreamMP3).loop = true


func _cantidad_de_muestras(wav: AudioStreamWAV) -> int:
	var canales: int = 2 if wav.stereo else 1
	match wav.format:
		AudioStreamWAV.FORMAT_8_BITS:
			return wav.data.size() / canales
		AudioStreamWAV.FORMAT_16_BITS:
			return wav.data.size() / (2 * canales)
		_:
			return roundi(wav.get_length() * wav.mix_rate)


# ─── Bus y reproducción ──────────────────────────────────────────────────────

func _preparar_bus() -> void:
	var indice: int = AudioServer.get_bus_index(nombre_del_bus)
	if indice == -1:
		AudioServer.add_bus()
		indice = AudioServer.bus_count - 1
		AudioServer.set_bus_name(indice, nombre_del_bus)
		AudioServer.set_bus_send(indice, &"Master")
		if usar_limitador:
			var limitador := AudioEffectLimiter.new()
			limitador.ceiling_db = -1.0
			AudioServer.add_bus_effect(indice, limitador)
	_indice_bus = indice
	_agregar_filtros_radio()
	_aplicar_volumen()


func _aplicar_volumen() -> void:
	if not is_inside_tree():
		return
	var indice: int = AudioServer.get_bus_index(nombre_del_bus)
	if indice != -1:
		# En pausa se le resta un poco de volumen (radio_volumen_db), de a poco.
		AudioServer.set_bus_volume_db(indice, volumen_db + radio_volumen_db * _radio)


## Un solo stream que contiene a todas las pistas: nunca se desfasan entre sí.
func _construir_reproductor() -> void:
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = _pistas.size()
	_progreso.resize(_pistas.size())
	_db_aplicado.resize(_pistas.size())
	for i in _pistas.size():
		_sync.set_sync_stream(i, _pistas[i])
		_sync.set_sync_stream_volume(i, SILENCIO_DB)
		_progreso[i] = 0.0
		_db_aplicado[i] = SILENCIO_DB
	_reproductor = AudioStreamPlayer.new()
	_reproductor.name = "Reproductor"
	_reproductor.stream = _sync
	_reproductor.bus = nombre_del_bus
	_reproductor.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_reproductor)
	_reproductor.play()


# ─── Radio vieja ─────────────────────────────────────────────────────────────

## Agrega los dos filtros al bus de música (al principio, antes del limitador).
## Arrancan apagados: no colorean el sonido hasta que se pausa.
func _agregar_filtros_radio() -> void:
	# Los buses sobreviven al reiniciar la escena: se borran los filtros que
	# haya dejado una partida anterior, así no se apilan.
	for i in range(AudioServer.get_bus_effect_count(_indice_bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(_indice_bus, i).resource_name == NOMBRE_FILTRO:
			AudioServer.remove_bus_effect(_indice_bus, i)
	_pasa_bajos = AudioEffectLowPassFilter.new()
	_pasa_bajos.resource_name = NOMBRE_FILTRO
	_pasa_bajos.cutoff_hz = 20000.0
	_pasa_bajos.resonance = 0.6
	AudioServer.add_bus_effect(_indice_bus, _pasa_bajos, 0)
	_pasa_altos = AudioEffectHighPassFilter.new()
	_pasa_altos.resource_name = NOMBRE_FILTRO
	_pasa_altos.cutoff_hz = 20.0
	_pasa_altos.resonance = 0.7   # Un poquito de "pico" en el corte: suena más a parlante chico.
	_pasa_altos.db = AudioEffectFilter.FILTER_24DB   # Corte bien marcado.
	AudioServer.add_bus_effect(_indice_bus, _pasa_altos, 0)
	_encender_filtros(false)


func _encender_filtros(encender: bool) -> void:
	for i in AudioServer.get_bus_effect_count(_indice_bus):
		var efecto: AudioEffect = AudioServer.get_bus_effect(_indice_bus, i)
		if efecto == _pasa_altos or efecto == _pasa_bajos:
			AudioServer.set_bus_effect_enabled(_indice_bus, i, encender)


## ¿Hay que sonar como radio ahora?
func _quiere_radio() -> bool:
	if not usar_radio:
		return false
	if get_tree().paused or _pausa_manual:
		return true
	if radio_con_jugador_quieto and _jugador != null and is_instance_valid(_jugador):
		# velocidad_actual (sin escala_cobro): en el cobro se congela, no baja.
		return not _jugador.jugando or _jugador.velocidad_actual < velocidad_quieto
	return false


## Mueve _radio de 0 a 1 (o al revés) y lleva los filtros a ese punto.
func _avanzar_radio(delta: float) -> void:
	if _pasa_altos == null:
		return
	var meta: float = 1.0 if _quiere_radio() else 0.0
	if is_equal_approx(_radio, meta):
		return
	var duracion: float = radio_entrada if meta > _radio else radio_salida
	var anterior: float = _radio
	_radio = move_toward(_radio, meta, delta / maxf(duracion, 0.001))
	if anterior == 0.0:
		_encender_filtros(true)
	# El oído escucha las frecuencias en escala "logarítmica": por eso se mezcla
	# con log/exp; si no, los graves volverían todos de golpe al final.
	var t: float = smoothstep(0.0, 1.0, _radio)
	_pasa_altos.cutoff_hz = exp(lerpf(log(20.0), log(radio_corte_graves), t))
	_pasa_bajos.cutoff_hz = exp(lerpf(log(20000.0), log(radio_corte_agudos), t))
	_aplicar_volumen()
	if _radio == 0.0:
		_encender_filtros(false)   # Ya volvió del todo: los filtros se apagan.


# ─── Debug ───────────────────────────────────────────────────────────────────

func _crear_debug() -> void:
	_capa_debug = CanvasLayer.new()
	_capa_debug.layer = 30
	add_child(_capa_debug)
	_etiqueta = Label.new()
	_etiqueta.position = Vector2(16, 120)
	_etiqueta.add_theme_font_size_override("font_size", 13)
	_etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	_etiqueta.add_theme_constant_override("outline_size", 4)
	_capa_debug.add_child(_etiqueta)


func _actualizar_debug() -> void:
	if _etiqueta == null:
		return
	var ver: bool = mostrar_debug and OS.is_debug_build()
	_capa_debug.visible = ver
	if not ver:
		return
	var texto: String = "MÚSICA · intensidad %.1f (cruda %.1f) · capas %d/%d\n" % [
			_intensidad, _intensidad_cruda, _activas, get_total_capas()]
	texto += "gente %d/%d · velocidad %.1f (%.1f → %.1f)%s\n" % [
			_personas, personas_para_maximo, _velocidad, velocidad_sin_intensidad, velocidad_para_maximo,
			"  · CAÍDA" if _caida_restante > 0.0 else ""]
	if _radio > 0.0:
		texto += "RADIO %d%% · graves desde %d Hz · agudos hasta %d Hz\n" % [
				roundi(_radio * 100.0), roundi(_pasa_altos.cutoff_hz), roundi(_pasa_bajos.cutoff_hz)]
	if _jugador == null:
		texto += "(no encontré al Jugador todavía)\n"
	for i in _pistas.size():
		var barra: String = "█".repeat(roundi(smoothstep(0.0, 1.0, _progreso[i]) * 12.0))
		var umbral: String = "base" if i == 0 else "entra a %.1f" % get_umbral_de_capa(i)
		texto += "%-10s %-12s %5.1f dB  %s\n" % [_nombres[i].get_basename(), barra, _db_aplicado[i], umbral]
	_etiqueta.text = texto
