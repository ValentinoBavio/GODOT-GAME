class_name Jugador
extends CharacterBody3D

signal partida_iniciada
signal combo_cambiado(nuevo_combo: int)
signal combo_roto
signal derrota
signal dorada_recolectada
signal recoleccion(exito: bool, cantidad: int)   # cada vez que se aprieta Espacio con efecto
signal mejora_desbloqueada(mejora: Mejora)       # mejora conseguida por distancia

# Arranque
@export var velocidad_inicial_minima: float = 6.0
@export var velocidad_inicial_maxima: float = 14.0   # ~70% del techo base
@export var velocidad_minima: float = 0.1            # por debajo de esto, perdés

# Techo de velocidad: una base más algo por cada punto de combo
@export var velocidad_maxima_base: float = 20.0
@export var techo_por_combo: float = 0.3
@export var suavizado_techo: float = 15.0   # cuánto baja por segundo la velocidad si el techo se achica

# Empujón: cada empujón te acerca una fracción de lo que falta hasta el techo
@export_range(0.0, 1.0, 0.01) var fraccion_impulso: float = 0.3
@export var boost_por_persona: float = 0.01          # se suma a la fracción por cada punto de combo
@export_range(0.0, 1.0, 0.01) var fraccion_maxima: float = 0.9

@export var friccion: float = 3.0
@export var factor_freno_fallo: float = 0.5
@export var cooldown_fallo: float = 2.5     # segundos sin poder usar Espacio después de fallar
@export var perder_personas_al_equivocarse: bool = true   # si está apagado, fallar la captura no suelta a tu gente

# Cobro del obstáculo del enlace
@export var factor_velocidad_cobro: float = 0.15   # a qué fracción de la velocidad avanza durante el cobro (0 = se detiene)
@export var suavizado_cobro: float = 4.0           # qué tan rápido se frena y se recupera
@export var intervalo_cobro: float = 0.09          # segundos entre una persona y la siguiente
@export var duracion_maxima_cobro: float = 2.5     # tope del conteo: si el costo es grande, va más rápido
@export var boost_post_cobro: float = 6.0          # velocidad extra al pasar el enlace pagando la cuota
@export var gracia_post_cobro: float = 2.5         # segundos después de pasar sin fricción ni recorte del techo
@export var pitch_cobro_inicio: float = 1.5   # pitch de la primera persona que perdés
@export var pitch_cobro_fin: float = 0.35     # pitch de la última (más bajo = caída más drástica)
@export_range(0.2, 2.0, 0.05) var curva_pitch_cobro: float = 0.5   # <1 cae rápido al principio, 1 = parejo

# Choque con obstáculos de la calle (conos, etc.)
@export_range(0.0, 1.0, 0.01) var factor_golpe_extra: float = 0.6   # se multiplica encima del factor del obstáculo (más bajo = frena más; 1 = como antes)
@export var perdida_fija_golpe: float = 2.0                           # además, resta esta velocidad fija en cada choque (0 = nada)

# Feedback de la recolección
@export var color_onda_acierto: Color = Color(0.25, 0.55, 1.0)   # azul
@export var color_onda_fallo: Color = Color(1.0, 0.25, 0.25)     # rojo
@export var altura_suelo_onda: float = 0.05                      # a qué altura del mundo se dibuja la onda

# Movimiento lateral
@export var rango_lateral: float = 3.5          # hasta dónde puede ir hacia cada lado
@export var velocidad_lateral: float = 7.0
@export var aceleracion_lateral: float = 60.0   # qué tan rápido arranca y frena de costado
@export var invertir_lateral: bool = false      # activalo si A y D te quedan al revés en pantalla

# Formación del grupo detrás del jugador
@export var columnas_grupo: int = 3
@export var distancia_grupo: float = 1.5     # qué tan atrás empieza la primera fila
@export var separacion_grupo: float = 1.2    # espacio entre personas

# Aro que muestra el alcance real de la recolección
@export var mostrar_indicador_area: bool = true
@export var color_indicador_area: Color = Color(0.6, 0.8, 1.0, 0.4)

# Animación del músico (igual que los civiles: más rápido cuanto más rápido vas)
@export var velocidad_anim_quieto: float = 0.0       # antes de arrancar (0 = congelado)
@export var velocidad_anim_por_unidad: float = 0.08  # cuánto se acelera por unidad de velocidad

@onready var sonido_choque: AudioStreamPlayer = get_node_or_null("SonidoChoque")


var indicador_area: IndicadorArea
var velocidad_actual: float = 0.0
var velocidad_z: float = 0.0
var combo: int = 0
var jugando: bool = false
var saltar_frame: bool = false
var cooldown_restante: float = 0.0
var seguidores: Array[Node3D] = []
var esfera_area: SphereShape3D
var x_inicio: float = 0.0
var ultimo_metro: int = -1
var cobrando: bool = false      # true mientras se paga el obstáculo del enlace
var gracia_restante: float = 0.0   # tiempo de gracia después de pasar un enlace
var escala_cobro: float = 1.0   # 1 = velocidad normal; baja durante el cobro

@onready var area_recoleccion: Area3D = $AreaRecoleccion
@onready var forma_area: CollisionShape3D = $AreaRecoleccion/CollisionShape3D
# Si estos nodos no existen todavía, el juego sigue funcionando, solo que sin sonido o sin animación
@onready var sonido_acierto: AudioStreamPlayer = get_node_or_null("SonidoAcierto")
@onready var sonido_fallo: AudioStreamPlayer = get_node_or_null("SonidoFallo")
@onready var anim: AnimationPlayer = get_node_or_null("Corso/AnimationPlayer")

func _ready() -> void:
	# Copia propia de la forma del área: así el radio mejorado no queda para la próxima partida
	esfera_area = forma_area.shape.duplicate() as SphereShape3D
	forma_area.shape = esfera_area
	# Aro permanente que marca el alcance de la recolección (un poco más abajo que la onda, para que no se pisen)
	if mostrar_indicador_area:
		indicador_area = IndicadorArea.new()
		forma_area.add_child(indicador_area)
		indicador_area.configurar(color_indicador_area)
		indicador_area.position = Vector3(0.0, altura_suelo_onda - 0.02 - forma_area.global_position.y, 0.0)
		indicador_area.actualizar_radio(esfera_area.radius)

	# Animación en loop, quieta hasta que arranca la partida
	if anim and not anim.get_animation_list().is_empty():
		var nombre: StringName = anim.get_animation_list()[0]
		anim.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		anim.play(nombre)
		anim.speed_scale = velocidad_anim_quieto

func iniciar(potencia: float) -> void:
	Progreso.iniciar_partida()
	x_inicio = global_position.x

	# Las mejoras permanentes que ya conseguiste se aplican al empezar cada partida
	for mejora in Progreso.permanentes_a_aplicar():
		aplicar_mejora(mejora)

	velocidad_actual = lerpf(velocidad_inicial_minima, velocidad_inicial_maxima, potencia)
	jugando = true
	saltar_frame = true
	partida_iniciada.emit()

func _physics_process(delta: float) -> void:
	if not jugando:
		return

	if saltar_frame:
		saltar_frame = false
		return

	cooldown_restante = maxf(cooldown_restante - delta, 0.0)

	# Mientras se cobra el obstáculo no se puede recolectar
	if Input.is_action_just_pressed("empujar") and cooldown_restante <= 0.0 and not cobrando:
		empujar()

	# Durante el cobro la velocidad se congela (no baja por fricción), así que no se puede perder
	gracia_restante = maxf(gracia_restante - delta, 0.0)
	if not cobrando and gracia_restante <= 0.0:
		# Si el techo bajó (por ejemplo al pagar un obstáculo), la velocidad baja de a poco y no de golpe
		velocidad_actual = move_toward(velocidad_actual, minf(velocidad_actual, techo_velocidad()), suavizado_techo * delta)
		# Fricción: la velocidad baja sola con el tiempo
		velocidad_actual = move_toward(velocidad_actual, 0.0, friccion * delta)

		if velocidad_actual <= velocidad_minima:
			perder()
			return

	# Se avanza más despacio mientras se cobra, y se vuelve al ritmo normal después
	escala_cobro = move_toward(escala_cobro, factor_velocidad_cobro if cobrando else 1.0, suavizado_cobro * delta)

	# Movimiento lateral: A y D, con un poco de aceleración
	var direccion: float = Input.get_axis("mover_izquierda", "mover_derecha")
	if invertir_lateral:
		direccion = -direccion
	velocidad_z = move_toward(velocidad_z, direccion * velocidad_lateral, aceleracion_lateral * delta)

	velocity = Vector3(velocidad_actual * escala_cobro, 0.0, velocidad_z)
	move_and_slide()

	# Límite lateral: si se pasa del rango, vuelve al borde y deja de empujar
	var limite: float = rango_lateral_actual()
	var z: float = clampf(global_position.z, -limite, limite)
	if z != global_position.z:
		global_position.z = z
		velocidad_z = 0.0

	_revisar_distancia()

	# La animación camina más rápido cuanto más rápido avanza
	if anim:
		anim.speed_scale = 1.0 + velocidad_actual * escala_cobro * velocidad_anim_por_unidad

# La velocidad máxima de este momento: base + lo que sumó el combo
func techo_velocidad() -> float:
	return velocidad_maxima_base + techo_por_combo * combo

# Un único lugar que decide el rango lateral en este momento
func rango_lateral_actual() -> float:
	return rango_lateral

# Metros recorridos desde que empezó la partida
func distancia_recorrida() -> float:
	return maxf(global_position.x - x_inicio, 0.0)

# Una vez por metro: actualiza el récord y otorga las mejoras por distancia que correspondan
func _revisar_distancia() -> void:
	var metros: int = int(distancia_recorrida())
	if metros == ultimo_metro:
		return
	ultimo_metro = metros

	Progreso.registrar_distancia(metros)
	for mejora in Progreso.mejoras_por_distancia(metros):
		aplicar_mejora(mejora)
		mejora_desbloqueada.emit(mejora)

func empujar() -> void:
	var recolectados: int = 0
	var hay_dorada: bool = false

	for cuerpo in area_recoleccion.get_overlapping_bodies():
		if cuerpo.is_in_group("doradas"):
			cuerpo.recolectar_dorada()
			hay_dorada = true
		elif cuerpo.is_in_group("personas"):
			cuerpo.recolectar(self, posicion_slot(seguidores.size()))
			seguidores.append(cuerpo)
			recolectados += 1

	if recolectados > 0:
		acertar(recolectados)
	elif not hay_dorada:
		fallar()   # agarrar solo a la dorada no cuenta como fallo

	# Feedback: la dorada también cuenta como acierto
	var exito: bool = recolectados > 0 or hay_dorada
	var cantidad: int = recolectados + (1 if hay_dorada else 0)
	_feedback_recoleccion(exito, cantidad)
	recoleccion.emit(exito, cantidad)

	if hay_dorada:
		dorada_recolectada.emit()

# Onda en el piso (azul o roja, del tamaño real del área) y sonido
func _feedback_recoleccion(exito: bool, cantidad: int) -> void:
	var onda: Onda = Onda.new()
	forma_area.add_child(onda)   # hija del área: la sigue mientras se expande
	onda.position = Vector3(0.0, altura_suelo_onda - forma_area.global_position.y, 0.0)
	onda.lanzar(esfera_area.radius, color_onda_acierto if exito else color_onda_fallo)

	if exito:
		if sonido_acierto != null:
			# Más personas, más agudo (con tope)
			sonido_acierto.pitch_scale = minf(1.0 + 0.06 * (cantidad - 1), 1.5)
			sonido_acierto.play()
	elif sonido_fallo != null:
		sonido_fallo.play()

func acertar(recolectados: int) -> void:
	sumar_combo(recolectados)   # primero se suma, así el techo y la fracción ya cuentan el combo nuevo
	var techo: float = techo_velocidad()
	var fraccion: float = minf(fraccion_impulso + boost_por_persona * combo, fraccion_maxima)
	# maxf: si la velocidad está por encima del techo, acertar no la baja
	velocidad_actual += maxf(techo - velocidad_actual, 0.0) * fraccion

func sumar_combo(cantidad: int) -> void:
	combo += cantidad
	combo_cambiado.emit(combo)

func fallar() -> void:
	cooldown_restante = cooldown_fallo
	velocidad_actual *= factor_freno_fallo

	if perder_personas_al_equivocarse:
		perder_personas(5)

# Un único lugar donde se aplican las mejoras
func aplicar_mejora(mejora: Mejora) -> void:
	match mejora.tipo:
		Mejora.Tipo.VELOCIDAD_MAXIMA:
			velocidad_maxima_base += mejora.valor
		Mejora.Tipo.RADIO_RECOLECCION:
			esfera_area.radius += mejora.valor
			if indicador_area != null:
				indicador_area.actualizar_radio(esfera_area.radius)
		Mejora.Tipo.BOOST_POR_PERSONA:
			boost_por_persona += mejora.valor
		Mejora.Tipo.COMBO_EXTRA:
			sumar_combo(int(mejora.valor))

# Cobro del obstáculo del enlace: se descuentan las personas de a una, mientras el jugador
# avanza despacio. Si alcanzan, el obstáculo se rompe; si no, se pierde.
# (El obstáculo se recibe como Node para no depender de su clase)
func iniciar_cobro(requeridas: int, obstaculo: Node) -> void:
	if cobrando:
		return
	cobrando = true

	# Una persona cada "intervalo", pero sin pasarse del tiempo máximo
	var intervalo: float = minf(intervalo_cobro, duracion_maxima_cobro / maxf(requeridas, 1))

	# Pausa corta para que se note el zoom de la cámara antes de empezar a contar
	await get_tree().create_timer(0.35).timeout

	var pagadas: int = 0
	while pagadas < requeridas and combo > 0:
		perder_personas(1)   # baja el combo, suelta una persona y avisa a la UI
		pagadas += 1
		obstaculo.actualizar_restante(requeridas - pagadas)
		# Sonido de "perder gente": arranca agudo y va bajando
		# (curva < 1 = cae fuerte al principio; además el pitch se desliza entre persona y persona)
		if sonido_acierto != null:
			var t0: float = float(pagadas - 1) / maxf(requeridas, 1)
			var t1: float = float(pagadas) / maxf(requeridas, 1)
			var p0: float = lerpf(pitch_cobro_inicio, pitch_cobro_fin, pow(t0, curva_pitch_cobro))
			var p1: float = lerpf(pitch_cobro_inicio, pitch_cobro_fin, pow(t1, curva_pitch_cobro))
			sonido_acierto.pitch_scale = p0
			sonido_acierto.play()
			var tw_pitch: Tween = create_tween()
			tw_pitch.tween_property(sonido_acierto, "pitch_scale", p1, intervalo)
		await get_tree().create_timer(intervalo).timeout

	var exito: bool = pagadas >= requeridas

	# Pausa final con el número ya descontado
	await get_tree().create_timer(0.3).timeout

	cobrando = false
	if exito:
		# Boost post cobro: más velocidad y unos segundos sin frenar para llegar a la zona siguiente
		velocidad_actual += boost_post_cobro
		gracia_restante = gracia_post_cobro
		obstaculo.romper()
	else:
		chocar()

# No alcanzaron las personas: frena en seco, y como la velocidad llega a 0, se pierde
func chocar() -> void:
	velocidad_actual = 0.0
	velocidad_z = 0.0
	velocity = Vector3.ZERO

	if sonido_choque != null:
		sonido_choque.play()

# Chocó con un obstáculo de la calle: pierde velocidad y algunas personas del grupo
func golpear(factor_velocidad: float, personas_perdidas: int) -> void:
	velocidad_actual *= factor_velocidad * factor_golpe_extra
	velocidad_actual = maxf(velocidad_actual - perdida_fija_golpe, 0.0)
	perder_personas(personas_perdidas)

	if sonido_choque != null:
		sonido_choque.play()

# Se van las últimas personas que se unieron (las de atrás del grupo)
func perder_personas(cantidad: int) -> void:
	var cantidad_real: int = mini(cantidad, combo)
	if cantidad_real <= 0:
		return

	combo -= cantidad_real
	var a_soltar: int = mini(cantidad_real, seguidores.size())
	for i in a_soltar:
		var seguidor: Node3D = seguidores.pop_back()
		seguidor.soltar()

	combo_cambiado.emit(combo)

# Lugar del seguidor número "indice" detrás del jugador, en una grilla
func posicion_slot(indice: int) -> Vector3:
	var fila: int = floori(indice / float(columnas_grupo))
	var columna: int = indice % columnas_grupo
	var x: float = -(distancia_grupo + fila * separacion_grupo)
	var z: float = (columna - (columnas_grupo - 1) / 2.0) * separacion_grupo
	return Vector3(x, 0.0, z)

func perder() -> void:
	Progreso.guardar()   # guarda el récord de metros
	jugando = false
	velocidad_actual = 0.0
	velocidad_z = 0.0
	velocity = Vector3.ZERO
	if anim:
		anim.speed_scale = 0.0
	derrota.emit()
