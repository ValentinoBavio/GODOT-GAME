extends Node
## ═════════════════════════════════════════════════════════════════════════════
##  ESTILO GRÁFICO  ·  cel shading + personajes + calidad/rendimiento  (CORSO)
## ═════════════════════════════════════════════════════════════════════════════
##
## Un solo archivo para el look de todo el juego. Funciona solo; los otros dos
## archivos del estilo son opcionales y se enganchan solos:
##   · shading_personaje.gdshader → el shading con crosshatch de los personajes.
##   · crosshatch_entorno.gd      → el rayado de rincones (AO) y de sombras.
##
## INSTALACIÓN (30 segundos)
##   1. Copiá este archivo y shading_personaje.gdshader a la MISMA carpeta
##      (ej: res://shaders/).
##   2. Project > Project Settings > Globals > Autoload: elegí este archivo y poné
##      el nombre  EstiloGrafico  → Add.
##   3. Poné la raíz de cada personaje en el grupo  "personajes".
##   4. Corré el juego. Listo: no hay que tocar materiales.
##
## QUÉ HACE (todo desde el Inspector del autoload, en vivo con la vista Remoto)
##   A. CEL SHADING — convierte los materiales de TODA la escena (los
##      StandardMaterial3D / ORMMaterial3D) a un shader que corta la luz en
##      bandas sólidas, estilo dibujo: color de sombra, bandas, brillo
##      especular, rim light, sombras duras. Funciona con modelos nuevos que se
##      agreguen en juego. No modifica tus materiales guardados: los cambios se
##      hacen en memoria y se revierten al apagar el efecto.
##      Si hay un CrosshatchEntorno en la escena, este shader también dibuja el
##      rayado en las zonas en sombra (con los parámetros de trazo de ese nodo).
##   C. PERSONAJES — todo lo que cuelga de un nodo del grupo "personajes" recibe
##      shading_personaje.gdshader en vez del cel shading: el mismo color y
##      textura del material original, con el crosshatch según la luz y
##      (opcional) las manchas, en un solo material. Opcional: aislar luces para
##      que a los personajes los ilumine solo una "luz clave".
##   B. CALIDAD Y RENDIMIENTO — perfiles (Mínimo/Bajo/Medio/Alto), perfil
##      automático según la placa de video, resolución dinámica, escalado
##      (FSR/bilineal), antialiasing, SSAO, LODs, sombras y límite de FPS.
##
## EXCLUIR COSAS DEL CEL SHADING
##   Poné cualquier nodo (o su raíz) en el grupo  "sin_cel_shading"  y no se
##   toca (ni sus hijos). Los ShaderMaterial propios tampoco se tocan.
##
## OPCIONAL: ZONA DE DETALLE ALREDEDOR DEL JUGADOR
##   Si hay un nodo en el grupo "player" (cambiable abajo), los LODs se apagan
##   cerca de él. Si no hay, se usa la cámara activa.
##
## TECLAS DE PRUEBA (solo en ejecuciones de depuración, NO en el juego exportado)
##   F3  guarda los ajustes      F4  prende/apaga el cel shading
##   F5  modo "solo color" (sin luces ni sombras, para revisar texturas)
##   Cambiables o desactivables (KEY_NONE) más abajo.
##
## GUARDAR LO QUE AJUSTES
##   Tocás sliders en la vista Remoto mientras jugás → apretás F3 → se guarda en
##   res://estilo_grafico_ajustes.cfg (si corrés desde el editor), así VIAJA con
##   el juego. Para que entre al exportar: Export > Resources > "Filters to export
##   non-resource files" → agregá  *.cfg
##   (En un juego exportado, F3 guarda en la carpeta de datos del usuario.)
##
## Todo se puede cambiar por código en vivo:  EstiloGrafico.bandas = 2
## ═════════════════════════════════════════════════════════════════════════════


# =============================================================================
#  A · CEL SHADING DEL MUNDO
# =============================================================================

@export_group("A · Cel shading — activación")
## Arranca el cel shading del mundo al iniciar el juego.
@export var activar_al_iniciar := true
## Si está activo, las teclas de prueba (F3/F4/F5) solo funcionan en ejecuciones de
## depuración (desde el editor o una exportación "debug"). En el juego final no existen.
@export var teclas_solo_en_depuracion := true
## Tecla para prender/apagar el cel shading del mundo y comparar.  KEY_NONE lo desactiva.
@export var tecla_alternar: Key = KEY_F4
## MODO SOLO COLOR: muestra solo el color/textura de cada material, sin luces ni
## sombras. Útil para revisar texturas.  false = cel shading normal.
@export var solo_albedo := false:
	set(v):
		solo_albedo = v
		_actualizar_materiales()
## Tecla del modo solo color.  KEY_NONE lo desactiva.
@export var tecla_solo_albedo: Key = KEY_F5
## GUARDAR AJUSTES: guarda todos los valores actuales en un archivo. Al arrancar
## el juego se cargan solos. Sirve para fijar lo que ajustaste en el modo Remoto.
##   Flujo: jugás → tocás sliders en Remoto → clic en la ventana del juego →
##   apretás esta tecla (F3) → quedan guardados para la próxima.  KEY_NONE lo desactiva.
@export var tecla_guardar: Key = KEY_F3
## Si está activo, al arrancar carga los ajustes guardados (si existen).
@export var cargar_ajustes_al_iniciar := true
## Borra el archivo de ajustes guardados y vuelve a los valores del script.
## (Es un botón: tildalo y se ejecuta; se destilda solo.)
@export var restablecer_ajustes := false:
	set(v):
		if v:
			_borrar_ajustes()
		restablecer_ajustes = false
## Grupos de nodos que quedan FUERA del cel shading (ellos y todo lo que cuelga de
## ellos conservan sus materiales). Agregá los grupos que quieras.
@export var grupos_sin_cel_shading: Array[StringName] = [&"sin_cel_shading"]:
	set(v):
		grupos_sin_cel_shading = v
		if activo:
			refrescar()

@export_group("C · Personajes")
## Grupo que marca a los personajes. Poné la RAÍZ de cada personaje (músico,
## vecino, etc.) en este grupo: todas sus piezas reciben el shading de personaje.
@export var grupo_personajes: StringName = &"personajes":
	set(v):
		grupo_personajes = v
		if activo:
			refrescar()
## Material de personaje con TUS valores (un ShaderMaterial con
## shading_personaje.gdshader). Cada material original recibe una copia con su
## propio color y textura. Vacío = se busca "shading_personaje.tres" al lado de
## este script; si no está, se arma con "shading_personaje.gdshader" (valores
## por defecto del shader).
@export var material_personaje: ShaderMaterial:
	set(v):
		material_personaje = v
		if _mostrando_plantilla:
			return
		_plantilla_pj = null
		if activo:
			refrescar()
## En ejecuciones de depuración, lo que cambies en el material de personaje (por
## ejemplo desde la vista Remoto) se copia en vivo a todos los personajes.
@export var sincronizar_personajes_en_vivo := true

@export_group("C · Personajes — aislamiento de luces")
## Con muchas luces, cada personaje recibe luz desde todos lados y el crosshatch
## se "lava" (nunca hay un lado en sombra). Activado: a los personajes los
## iluminan SOLO las luces del grupo "luces_crosshatch" (agregá tu luz clave a
## ese grupo desde el panel Nodo → Grupos). Las demás siguen iluminando el
## escenario. Si NINGUNA luz está en ese grupo, no hace nada.
## Ojo: mueve a los personajes a la "Capa personajes" (la cámara tiene que verla).
@export var aislar_luces_de_personajes := false:
	set(v):
		aislar_luces_de_personajes = v
		if activo:
			refrescar()
## Capa de render reservada para los personajes cuando se aíslan las luces.
@export_range(1, 20) var capa_personajes := 20:
	set(v):
		capa_personajes = v
		if activo and aislar_luces_de_personajes:
			refrescar()

@export_group("A · Cel shading — sombra (lo que NO recibe luz)")
## COLOR de las zonas en sombra (se multiplica por la textura). Un gris azulado
## o violeta da el look clásico; un gris cálido lo acerca a un boceto sobre papel.
@export var color_sombra := Color(0.75, 0.75, 0.9):
	set(v):
		color_sombra = v
		_actualizar_materiales()
## QUÉ TAN CLARA es la sombra.  0 = negro total.  0.3 = oscura.  0.6 = suave.
@export_range(0.0, 1.0) var brillo_sombra := 0.0:
	set(v):
		brillo_sombra = v
		_actualizar_materiales()

@export_group("A · Cel shading — luz (lo que SÍ recibe luz)")
## MULTIPLICADOR de todas las lámparas.  1 = su potencia del Inspector.
## Subilo si todo se ve oscuro; bajalo si se ve muy iluminado.
@export_range(0.0, 3.0) var brillo_luz := 1.0:
	set(v):
		brillo_luz = v
		_actualizar_materiales()
## TECHO de luz: nada se ilumina más que esto (evita zonas quemadas).
##   1 = normal.  1.5 = permite luces fuertes.
@export_range(0.2, 3.0) var brillo_maximo := 1.2:
	set(v):
		brillo_maximo = v
		_actualizar_materiales()
## CANTIDAD DE ESCALONES de luz entre la sombra y el techo.
##   2 = muy cartoon.  4 = cel shading clásico.  8 = casi como la luz original.
@export_range(1, 8) var bandas := 4:
	set(v):
		bandas = v
		_actualizar_materiales()
## DUREZA del borde entre escalones.
##   0 = corte duro (puede serruchar).  0.02 = duro sin serrucho.  0.1 = suave.
@export_range(0.0, 0.2) var suavidad_borde := 0.02:
	set(v):
		suavidad_borde = v
		_actualizar_materiales()
## FIDELIDAD a la imagen original.
##   0 = cel shading puro.  0.2 = con algo de la luz ambiente original.
##   1 = iluminación normal de Godot (sin cel shading).
@export_range(0.0, 1.0) var fidelidad := 0.0:
	set(v):
		fidelidad = v
		_actualizar_materiales()
## LUZ REBOTADA (GI) que entra en las SOMBRAS, aparte de la Fidelidad.
##   0 = sombras cel puras (negras).  0.3 = las sombras se llenan con el color
##   rebotado de la GI/ambiente, pero el sol directo sigue 100% duro.
## Necesita una fuente de GI prendida: SDFGI o SSIL (grupo C), o luz ambiente.
@export_range(0.0, 1.0) var luz_rebotada := 0.0:
	set(v):
		luz_rebotada = v
		_actualizar_materiales()

@export_group("A · Cel shading — brillo especular")
## INTENSIDAD de la mancha blanca de brillo.  0 = sin brillo. Solo brillan los
## materiales que eran brillantes en el original (Roughness bajo).
@export_range(0.0, 2.0) var intensidad_brillo := 0.0:
	set(v):
		intensidad_brillo = v
		_actualizar_materiales()
## TAMAÑO del brillo.  0.2 = puntito.  0.4 = medio.  0.7 = grande.
@export_range(0.0, 1.0) var tamano_brillo := 0.2:
	set(v):
		tamano_brillo = v
		_actualizar_materiales()

@export_group("A · Cel shading — rim light (contorno iluminado)")
## INTENSIDAD del rim (luz en el borde, del lado iluminado).  0 = apagado.
@export_range(0.0, 2.0) var intensidad_rim := 0.6:
	set(v):
		intensidad_rim = v
		_actualizar_materiales()
## GROSOR del rim.  0.1 = fino.  0.4 = grueso.
@export_range(0.0, 1.0) var grosor_rim := 0.1:
	set(v):
		grosor_rim = v
		_actualizar_materiales()

@export_group("A · Cel shading — sombras proyectadas")
## QUÉ TAN NEGRAS son las sombras que proyectan los objetos.
##   1 = negras.  0.5 = oscuras.  0 = igual que la sombra normal.
@export_range(0.0, 1.0) var oscuridad_sombras_proyectadas := 1.0:
	set(v):
		oscuridad_sombras_proyectadas = v
		_actualizar_materiales()
## Vuelve duras (sin desenfoque) las sombras proyectadas de todas las luces.
@export var sombras_duras := true:
	set(v):
		sombras_duras = v
		if activo:
			refrescar()
## Enciende sombras en TODAS las luces (Omni, Spot, Area), no solo en el sol.
## Si el juego se pone lento con muchas luces, ponelo en false.
@export var sombras_en_todas_las_luces := true:
	set(v):
		sombras_en_todas_las_luces = v
		if activo:
			refrescar()
## DISTANCIA (m desde la cámara) a la que Omni/Spot/Area dejan de proyectar
## sombra (se apaga con un fundido; la luz sigue iluminando).
##   15 = solo cercanas (rápido).  30 = recomendado.  0 = sin límite.
@export_range(0.0, 200.0) var distancia_sombras_luces := 80.0:
	set(v):
		distancia_sombras_luces = v
		if activo:
			refrescar()
## ESTABILIZA los bordes de sombra para que no tiemblen al mover la cámara.
@export var estabilizar_bordes := true:
	set(v):
		estabilizar_bordes = v
		if activo:
			refrescar()


# =============================================================================
#  B · CALIDAD Y RENDIMIENTO
# =============================================================================

@export_group("B · Perfil de calidad")
enum PerfilCalidad {
	CUSTOM, ## TUS valores. Al arrancar son los que dejaste en este script y se guardan con F3.
	MINIMO, ## Compus muy flojas: sin antialiasing, sombras chicas, 30 FPS.
	BAJO,   ## Gráficos integrados: escala reducida, sin SSAO.
	MEDIO,  ## Equilibrado.
	ALTO,   ## Compus con placa dedicada.
}
## PERFIL de rendimiento. Arranca en CUSTOM: no se toca NADA de lo que ajustaste.
## Los otros perfiles aplican de una vez escala, antialiasing, sombras, SSAO, LOD y
## FPS (NO tocan el aspecto artístico: colores, rayado, bandas, manchas).
##   · Al elegir un perfil, tus valores de Custom quedan guardados en memoria.
##   · Al volver a elegir CUSTOM, se restauran.
##   · Si tocás A MANO cualquier valor de rendimiento estando en un perfil, pasás
##     solo a CUSTOM (con ese perfil + tu cambio como punto de partida).
##   · F3 guarda el Custom en el archivo de ajustes.
@export var perfil_de_calidad: PerfilCalidad = PerfilCalidad.CUSTOM:
	set(v):
		var antes := perfil_de_calidad
		perfil_de_calidad = v
		if _cargando_ajustes or v == antes:
			return
		if v == PerfilCalidad.CUSTOM:
			if not _toque_en_curso:
				_restaurar_custom()
		else:
			if antes == PerfilCalidad.CUSTOM:
				_custom = _capturar_rendimiento()
			_aplicar_perfil(v)
## Si está activo, en el PRIMER arranque (sin ajustes guardados) elige el perfil
## según la placa de video: dedicada = ALTO, integrada = BAJO, por software =
## MINIMO, desconocida = MEDIO. Viene APAGADO para no tocar tus valores; conviene
## prenderlo antes de exportar el juego, así cada jugador arranca con lo que le
## conviene a su compu.
@export var perfil_automatico_en_primer_arranque := false

@export_group("B · Resolución dinámica (se adapta sola a la compu)")
## Si el juego va más lento que el objetivo, baja de a poco la escala de render;
## si sobra margen, la sube. "Escala de render" (más abajo) es el MÁXIMO y
## "Escala mínima" el piso. No toca nada del aspecto: solo cuántos píxeles se dibujan.
## Viene APAGADA (no toca tus valores). Los perfiles MINIMO a ALTO la prenden.
@export var resolucion_dinamica := false:
	set(v):
		resolucion_dinamica = v
		_escala_actual = escala_render
		_toque_manual()
## La escala más baja a la que puede llegar (0.5 = un cuarto de los píxeles).
@export_range(0.25, 1.0, 0.05) var escala_minima := 0.5:
	set(v): escala_minima = v; _toque_manual()
## FPS que se quiere sostener.  0 = usar el límite de FPS (o 60 si no hay límite).
@export_range(0, 144) var fps_objetivo := 0
## Si ya está en la escala mínima y aun así no alcanza, baja un perfil entero
## (ALTO → MEDIO → BAJO → MINIMO). Nunca sube de perfil por su cuenta.
## Solo actúa estando en un perfil (en CUSTOM no cambia nada).
@export var bajar_de_perfil_si_no_alcanza := true

@export_group("B · Efectos que el cel shading tapa")
## Reflejos en pantalla (SSR). El toon no tiene reflejos: no aporta nada.
@export var reflejos_ssr := false:
	set(v): reflejos_ssr = v; _aplicar_calidad()
## Iluminación indirecta en pantalla (SSIL). Las bandas del toon la tapan. Cara.
@export var luz_indirecta_ssil := false:
	set(v): luz_indirecta_ssil = v; _aplicar_calidad()
## Iluminación global (SDFGI). El efecto más caro. Con cel shading casi no se nota.
@export var iluminacion_global_sdfgi := false:
	set(v): iluminacion_global_sdfgi = v; _aplicar_calidad()
## Niebla volumétrica (rayos de luz en el aire). Cara.
@export var niebla_volumetrica := false:
	set(v): niebla_volumetrica = v; _aplicar_calidad()
## Niebla común (oscurece lo lejano). Muy barata.
##   true = respeta lo que tenga cada escena.  false = la apaga en todas.
@export var permitir_niebla_comun := true:
	set(v): permitir_niebla_comun = v; _aplicar_calidad()
## Glow (resplandor alrededor de lo brillante). Puede lavar los colores.
@export var glow := false:
	set(v): glow = v; _aplicar_calidad()

@export_group("B · SSAO (oscurecer rincones y uniones)")
@export var ssao := true:
	set(v): ssao = v; _toque_manual()
## INTENSIDAD de la oscuridad en los rincones.  1 = suave.  2 = normal.  4 = fuerte.
@export_range(0.0, 8.0) var ssao_intensidad := 2.0:
	set(v): ssao_intensidad = v; _aplicar_calidad()
## RADIO: qué tan lejos del rincón llega la sombra (m).  0.5 = fino.  2 = ancho.
@export_range(0.1, 4.0) var ssao_radio := 1.0:
	set(v): ssao_radio = v; _aplicar_calidad()
## CUÁNTO AFECTA A LA LUZ DIRECTA. Con toon casi toda la imagen es luz directa,
## así que si el SSAO "no se ve", subí esto.
##   0 = solo en la luz ambiente.  0.5 = recomendado con toon.  1 = en todo.
@export_range(0.0, 1.0) var ssao_afecta_luz_directa := 0.5:
	set(v): ssao_afecta_luz_directa = v; _aplicar_calidad()
## CALIDAD del SSAO.  0 = muy baja ... 4 = ultra.  1 o 2 = recomendado.
@export_range(0, 4) var ssao_calidad := 1:
	set(v): ssao_calidad = v; _toque_manual()
## Calcula el SSAO a media resolución. Ahorra mucho y casi no se nota.
@export var ssao_media_resolucion := true:
	set(v): ssao_media_resolucion = v; _toque_manual()

@export_group("B · Escalado de resolución (lo que más performance da)")
enum Escalado {
	BILINEAR,  ## Simple y barato. A escala baja se ve borroso.
	FSR1,      ## Reescalado nítido de AMD. SOLO Forward+ (en otro renderer cae a bilinear).
	FSR2,      ## Mejor calidad. Solo Forward+.
}
## ★ ESCALA DE RENDER ★: a qué fracción de la resolución se dibuja el 3D.
## La interfaz (textos, HUD) siempre se ve nítida.
##   1 = completa.  0.75 = recomendado.  0.5 = máxima performance.
@export_range(0.25, 1.0, 0.05) var escala_render := 0.75:
	set(v):
		escala_render = v
		_escala_actual = v  # Lo que movés a mano se ve al instante.
		_toque_manual()
## MÉTODO de reescalado.
@export var metodo_escalado: Escalado = Escalado.FSR1:
	set(v): metodo_escalado = v; _toque_manual()
## NITIDEZ del FSR.  0 = máxima nitidez.  2 = más suave.
@export_range(0.0, 2.0) var nitidez_fsr := 0.2:
	set(v): nitidez_fsr = v; _aplicar_calidad()

@export_group("B · Antialiasing (bordes sin serrucho)")
enum Antialiasing {
	NINGUNO,   ## Gratis. Bordes serruchados.
	FXAA,      ## Muy barato. Suaviza un poco.
	MSAA_2X,   ## Bordes limpios, ideal para cel shading (recomendado).
	MSAA_4X,   ## Más limpio, más caro.
}
@export var antialiasing: Antialiasing = Antialiasing.MSAA_2X:
	set(v): antialiasing = v; _toque_manual()

@export_group("B · LODs automáticos y texturas")
## AGRESIVIDAD de los LOD automáticos (error en píxeles tolerado antes de
## simplificar un modelo).  1 = calidad máxima.  4 = recomendado.  8+ = agresivo.
@export_range(0.0, 16.0) var agresividad_lod := 4.0:
	set(v): agresividad_lod = v; _toque_manual()
## ★ ZONA DE DETALLE COMPLETO ★ (m alrededor del jugador): adentro, modelo y
## sombras completos; afuera, se usa "agresividad_lod".  0 = desactivado.
@export_range(0.0, 100.0) var radio_detalle_completo := 15.0
## Grupo del nodo "jugador" para la zona de detalle. Si no hay ninguno, se usa la cámara activa.
@export var grupo_jugador: StringName = &"player"
## NITIDEZ DE TEXTURAS (mipmap bias).  0 = normal.  -0.5 = más nítidas.  +0.5 = más suaves.
@export_range(-2.0, 2.0) var nitidez_texturas := 0.0:
	set(v): nitidez_texturas = v; _aplicar_calidad()

@export_group("B · Sombras y FPS")
## RESOLUCIÓN de las sombras del sol.  2048 = barata.  4096 = normal.  8192 = nítida.
@export_enum("1024:1024", "2048:2048", "4096:4096", "8192:8192") var resolucion_sombra_sol := 4096:
	set(v): resolucion_sombra_sol = v; _toque_manual()
## RESOLUCIÓN del espacio de sombras de Omni/Spot/Area.
@export_enum("1024:1024", "2048:2048", "4096:4096", "8192:8192") var resolucion_sombras_luces := 4096:
	set(v): resolucion_sombras_luces = v; _toque_manual()
## LÍMITE DE FPS.  0 = sin límite.  60 = recomendado.
@export var limite_fps := 60:
	set(v): limite_fps = v; _toque_manual()

# =============================================================================
#  A partir de acá no hace falta tocar nada.
# =============================================================================

## Oculta el estado interno (cachés de materiales, shaders, listas de luces) del
## Inspector y del depurador remoto. Esas estructuras son enormes y tienen
## referencias a objetos: si se serializan, revientan el inspector Remoto
## ("Packet too large"). Así, en Remoto solo se ven los sliders y casillas.
func _validate_property(property: Dictionary) -> void:
	if property.name.begins_with("_"):
		property.usage = PROPERTY_USAGE_NONE


var activo := false

# --- Cel shading ---
var _shaders: Dictionary = {}      # variante -> Shader
var _convertidos: Dictionary = {}  # material original -> ShaderMaterial cel
var _propios: Dictionary = {}      # ShaderMaterials creados por este script
var _cel: Dictionary = {}          # Los de cel shading (mundo)
var _cambios: Array = []           # [objeto, método, args, valor original]
var _luces: Dictionary = {}        # Light3D -> valores originales (sombras)
var _avisados: Dictionary = {}
var _mat_defecto := StandardMaterial3D.new()
var _rayado_sombras: Dictionary = {}  # Uniforms "rayado_*" que manda el CrosshatchEntorno

# --- Personajes ---
var _convertidos_pj: Dictionary = {}  # material original -> ShaderMaterial de personaje
var _personajes_mats: Dictionary = {} # ShaderMaterials de personaje creados
var _plantilla_pj: ShaderMaterial = null
var _shader_pj_doble_cara: Shader = null
var _foto_plantilla: Dictionary = {}  # Últimos valores copiados de la plantilla
var _reloj_plantilla := 0.0
var _plantilla_avisada := false
var _mostrando_plantilla := false
var _mascaras_luces: Dictionary = {}  # Light3D -> light_cull_mask original
var _aislamiento_pendiente := false
## Grupo de las luces que SÍ iluminan a los personajes (con el aislamiento activo).
const GRUPO_LUCES_CROSSHATCH := &"luces_crosshatch"
## Parámetros que son de cada material original (no se copian de la plantilla).
const PARAMS_PROPIOS_PJ := ["albedo_color", "albedo_texture", "uv1_scale", "uv1_offset",
		"use_vertex_color"]

# --- Zona de detalle (LOD) ---
var _geometrias: Dictionary = {}
var _cerca: Dictionary = {}
var _reloj_lod := 0.0
const LOD_BIAS_COMPLETO := 1000.0
const INTERVALO_LOD := 0.25

# --- Perfiles y resolución dinámica ---
var _cargando_ajustes := false   # true mientras se leen los ajustes guardados.
var _custom: Dictionary = {}     # Valores de rendimiento del Custom (copia de reserva).
var _toque_en_curso := false     # true cuando CUSTOM se activa por tocar un valor a mano.
var _aplicando_perfil := false   # true mientras un perfil escribe sus valores.
var _escala_actual := 0.75       # Escala que se está usando ahora (<= escala_render).
var _din_tiempo := 0.0
var _din_ms_suave := 0.0         # Tiempo de cuadro suavizado, en ms.
var _din_cuenta_mal := 0.0       # Segundos seguidos yendo más lento que el objetivo.
var _din_cuenta_bien := 0.0      # Segundos seguidos con margen de sobra.
var _din_cuenta_en_minimo := 0.0 # Segundos en la escala mínima sin llegar al objetivo.
var _din_espera_subir := 8.0     # Cuánto esperar antes de subir (crece si subir sale mal).
var _din_ultima_subida := -999.0
var _din_midiendo_gpu := false

const DIN_IGNORAR_PRIMEROS := 4.0   # s: no mide durante la carga inicial.
const DIN_ESPERA_BAJAR := 1.5       # s lentos seguidos antes de bajar un paso.
const DIN_ESPERA_SUBIR_BASE := 8.0  # s con margen antes de subir un paso.
const DIN_ESPERA_SUBIR_MAX := 64.0
const DIN_PASO_BAJAR := 0.1
const DIN_PASO_SUBIR := 0.05
const DIN_TOLERANCIA_LENTO := 1.12  # 12 % más lento que el objetivo = "mal".
const DIN_TOLERANCIA_SOBRA := 1.05
const DIN_MINIMO_PARA_BAJAR_PERFIL := 6.0  # s en la escala mínima sin llegar.



func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	_custom = _capturar_rendimiento()  # Custom "de fábrica": los valores de este script.
	var habia_ajustes := false
	if cargar_ajustes_al_iniciar:
		habia_ajustes = cargar()  # Pone los valores guardados antes de aplicar todo.
	if not habia_ajustes and perfil_automatico_en_primer_arranque:
		var sugerido := _perfil_sugerido()
		print("[EstiloGrafico] Primer arranque: placa '%s' → perfil %s." % [
				RenderingServer.get_video_adapter_name(), PerfilCalidad.keys()[sugerido]])
		perfil_de_calidad = sugerido
	_escala_actual = escala_render
	_aplicar_calidad.call_deferred()
	if activar_al_iniciar:
		activar.call_deferred()


func _process(delta: float) -> void:
	_actualizar_resolucion_dinamica(delta)
	_reloj_lod += delta
	if _reloj_lod >= INTERVALO_LOD:
		_reloj_lod = 0.0
		_actualizar_zona_detalle()
	if sincronizar_personajes_en_vivo and OS.is_debug_build():
		_reloj_plantilla += delta
		if _reloj_plantilla >= 0.5:
			_reloj_plantilla = 0.0
			_sincronizar_plantilla()


func _unhandled_input(event: InputEvent) -> void:
	if teclas_solo_en_depuracion and not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if tecla_alternar != KEY_NONE and event.keycode == tecla_alternar:
			if activo:
				desactivar()
			else:
				activar()
		elif tecla_solo_albedo != KEY_NONE and event.keycode == tecla_solo_albedo:
			solo_albedo = not solo_albedo
		elif tecla_guardar != KEY_NONE and event.keycode == tecla_guardar:
			guardar()


# ═══ Guardar / cargar ajustes ════════════════════════════════════════════════

## Ajustes DEL PROYECTO: se guardan acá al apretar F3 desde el editor, y viajan con
## el juego (en la exportación hay que incluir *.cfg, ver la cabecera).
const ARCHIVO_PROYECTO := "res://estilo_grafico_ajustes.cfg"
## Ajustes del USUARIO (datos de la app): pisan a los del proyecto si existen.
const ARCHIVO_USUARIO := "user://estilo_grafico.cfg"
const SECCION_AJUSTES := "estilo"
const SECCION_CUSTOM := "custom"


## Guarda todos los valores ajustables (los sliders y casillas) en un archivo.
## Desde el editor se guarda en res:// (viaja con el juego); exportado, en user://.
func guardar() -> void:
	var cfg := ConfigFile.new()
	for p in get_property_list():
		if _es_ajuste(p):
			cfg.set_value(SECCION_AJUSTES, p.name, get(p.name))
	# Custom: si estás en CUSTOM, son los valores de ahora; si estás en un perfil,
	# la copia de reserva (lo que tenías antes de elegir el perfil).
	if perfil_de_calidad == PerfilCalidad.CUSTOM:
		_custom = _capturar_rendimiento()
	for clave: String in _custom:
		cfg.set_value(SECCION_CUSTOM, clave, _custom[clave])
	var destino := ARCHIVO_PROYECTO if OS.has_feature("editor") else ARCHIVO_USUARIO
	var err := cfg.save(destino)
	if err == OK:
		print("[EstiloGrafico] Ajustes guardados (perfil actual: %s, Custom incluido) en: %s" % [
				PerfilCalidad.keys()[perfil_de_calidad], ProjectSettings.globalize_path(destino)])
	else:
		push_warning("[EstiloGrafico] No se pudieron guardar los ajustes (error %d)." % err)


## Carga los ajustes guardados (los del proyecto y, encima, los del usuario) y los aplica.
## Devuelve true si el USUARIO tenía ajustes propios (el perfil automático de "primer
## arranque" solo corre en una compu que nunca guardó nada).
func cargar() -> bool:
	_cargando_ajustes = true
	_leer_ajustes(ARCHIVO_PROYECTO)
	var hay_del_usuario := _leer_ajustes(ARCHIVO_USUARIO)
	_cargando_ajustes = false
	return hay_del_usuario


## Lee un archivo de ajustes y aplica sus valores. false si el archivo no existe.
func _leer_ajustes(ruta: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(ruta) != OK:
		return false
	for p in get_property_list():
		if _es_ajuste(p) and cfg.has_section_key(SECCION_AJUSTES, p.name):
			set(p.name, cfg.get_value(SECCION_AJUSTES, p.name))
	if cfg.has_section(SECCION_CUSTOM):
		for clave: String in PROPS_RENDIMIENTO:
			if cfg.has_section_key(SECCION_CUSTOM, clave):
				_custom[clave] = cfg.get_value(SECCION_CUSTOM, clave)
	elif perfil_de_calidad == PerfilCalidad.CUSTOM:
		_custom = _capturar_rendimiento()
	return true


## ¿Esta propiedad es uno de los valores ajustables (y no un botón o estado interno)?
func _es_ajuste(p: Dictionary) -> bool:
	if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
		return false
	if not (p.usage & PROPERTY_USAGE_EDITOR):
		return false
	# Los recursos (como el material de personaje) no van al archivo de ajustes.
	if p.type == TYPE_OBJECT:
		return false
	# No se guardan las teclas ni los "botones", solo valores de aspecto/calidad.
	return p.name not in ["tecla_alternar", "tecla_solo_albedo", "tecla_guardar",
			"restablecer_ajustes", "cargar_ajustes_al_iniciar", "teclas_solo_en_depuracion"]


func _borrar_ajustes() -> void:
	var destino := ARCHIVO_PROYECTO if OS.has_feature("editor") else ARCHIVO_USUARIO
	for ruta in [destino, ARCHIVO_USUARIO]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)
			print("[EstiloGrafico] Ajustes borrados (%s). Al reiniciar se usan los del script." % ruta)


# ═══ Encendido / apagado del cel shading ═════════════════════════════════════

func activar() -> void:
	activo = true
	if sombras_duras:
		var calidad := RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if estabilizar_bordes \
				else RenderingServer.SHADOW_QUALITY_HARD
		RenderingServer.directional_soft_shadow_filter_set_quality(calidad)
		RenderingServer.positional_soft_shadow_filter_set_quality(calidad)
	_procesar_arbol(get_tree().root)
	_pedir_aislamiento()


func desactivar() -> void:
	activo = false
	RenderingServer.directional_soft_shadow_filter_set_quality(
			ProjectSettings.get_setting(DIR_SHADOW_SETTING, RenderingServer.SHADOW_QUALITY_SOFT_LOW))
	RenderingServer.positional_soft_shadow_filter_set_quality(
			ProjectSettings.get_setting(POS_SHADOW_SETTING, RenderingServer.SHADOW_QUALITY_SOFT_LOW))
	for i in range(_cambios.size() - 1, -1, -1):
		var c: Array = _cambios[i]
		if is_instance_valid(c[0]):
			c[0].callv(c[1], c[2] + [c[3]])
	_cambios.clear()
	for luz in _luces:
		if is_instance_valid(luz):
			for prop in _luces[luz]:
				luz.set(prop, _luces[luz][prop])
	_luces.clear()
	for luz in _mascaras_luces:
		if is_instance_valid(luz):
			luz.light_cull_mask = _mascaras_luces[luz]
	_mascaras_luces.clear()
	_convertidos.clear()
	_convertidos_pj.clear()
	_personajes_mats.clear()
	_foto_plantilla.clear()
	_cel.clear()
	_propios.clear()


func refrescar() -> void:
	desactivar()
	activar()


# ═══ Recorrido de la escena ══════════════════════════════════════════════════

func _on_node_added(node: Node) -> void:
	# Calidad: entorno y viewports nuevos.
	if node is WorldEnvironment or node is Camera3D:
		_aplicar_entorno_de.call_deferred(node)
	if node is SubViewport:
		_aplicar_viewport.call_deferred(node)
	if node is GeometryInstance3D:
		_registrar_geometria(node)
	# Cel shading: materiales y luces nuevos.
	if activo:
		_procesar_nodo.call_deferred(node)
		if node is Light3D and aislar_luces_de_personajes:
			_pedir_aislamiento()


func _procesar_arbol(nodo: Node) -> void:
	_procesar_nodo(nodo)
	for hijo in nodo.get_children():
		_procesar_arbol(hijo)


func _procesar_nodo(n: Node) -> void:
	if not is_instance_valid(n):
		return
	if n is Light3D:
		_procesar_luz(n)
		return
	# Lo que esté en un grupo excluido (o cuelgue de él) conserva sus materiales.
	if _esta_excluido(n):
		return
	# Las piezas de un personaje reciben el shading de personaje en vez del cel.
	var pj := _es_personaje(n)
	if pj and aislar_luces_de_personajes and n is VisualInstance3D:
		var vi := n as VisualInstance3D
		var bit := 1 << (capa_personajes - 1)
		if vi.layers != bit:
			_cambios.append([vi, "set", ["layers"], vi.layers])
			vi.layers = bit
	if n is GeometryInstance3D and n.material_override:
		_cambiar(n, "set", ["material_override"], n.material_override, n.material_override, n, pj)
		return
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var override: Material = n.get_surface_override_material(i)
			var origen: Material = override if override else n.mesh.surface_get_material(i)
			if origen == null:
				origen = _mat_defecto
			_cambiar(n, "set_surface_override_material", [i], origen, override, n, pj)
	elif n is MultiMeshInstance3D and n.multimesh:
		_cambiar_mesh(n.multimesh.mesh, n, pj)
	elif n is CSGMesh3D and n.material == null:
		_cambiar_mesh(n.mesh, n, pj)
	elif n is CSGPrimitive3D and n.material:
		_cambiar(n, "set", ["material"], n.material, n.material, n, pj)
	elif n is GridMap and n.mesh_library:
		for id in n.mesh_library.get_item_list():
			_cambiar_mesh(n.mesh_library.get_item_mesh(id), n, pj)


## ¿Este nodo es (o cuelga de) un personaje?
func _es_personaje(n: Node) -> bool:
	if grupo_personajes == &"":
		return false
	var actual: Node = n
	while actual != null:
		if actual.is_in_group(grupo_personajes):
			return true
		actual = actual.get_parent()
	return false


## ¿Este nodo está en un grupo excluido del cel shading, o cuelga de uno?
func _esta_excluido(n: Node) -> bool:
	if grupos_sin_cel_shading.is_empty():
		return false
	var actual: Node = n
	while actual != null:
		for grupo in grupos_sin_cel_shading:
			if actual.is_in_group(grupo):
				return true
		actual = actual.get_parent()
	return false


func _cambiar_mesh(mesh: Mesh, nodo: Node, personaje := false) -> void:
	if mesh is ArrayMesh:
		for i in mesh.get_surface_count():
			var m: Material = mesh.surface_get_material(i)
			_cambiar(mesh, "surface_set_material", [i], m if m else _mat_defecto, m, nodo, personaje)
	elif mesh is PrimitiveMesh:
		var m: Material = mesh.material
		_cambiar(mesh, "set", ["material"], m if m else _mat_defecto, m, nodo, personaje)


func _cambiar(obj: Object, metodo: String, args: Array, a_convertir: Material,
		a_restaurar: Material, nodo: Node, personaje := false) -> void:
	var nuevo := _convertir_personaje(a_convertir, nodo) if personaje else _convertir(a_convertir, nodo)
	if nuevo == null:
		return
	_cambios.append([obj, metodo, args, a_restaurar])
	obj.callv(metodo, args + [nuevo])


func _procesar_luz(luz: Light3D) -> void:
	if not sombras_duras or _luces.has(luz) or luz.has_meta("toon_ignorar_sombra"):
		return
	var es_sol := luz is DirectionalLight3D
	# Las luces de área son suaves por diseño: no se les endurece la sombra
	# (no se les toca el tamaño ni la penumbra); solo se habilita y se le pone
	# fundido de distancia, para que no peleen contra su propia naturaleza.
	var es_area := luz is AreaLight3D
	var prop_tamano := "light_angular_distance" if es_sol else "light_size"
	var originales := {"shadow_enabled": luz.shadow_enabled}
	if not es_area:
		originales["shadow_blur"] = luz.shadow_blur
		originales[prop_tamano] = luz.get(prop_tamano)
	if not es_sol:
		for prop in ["distance_fade_enabled", "distance_fade_begin",
				"distance_fade_shadow", "distance_fade_length"]:
			originales[prop] = luz.get(prop)
	_luces[luz] = originales

	if es_sol or sombras_en_todas_las_luces:
		luz.shadow_enabled = true
	if not es_area:
		luz.shadow_blur = 0.5 if estabilizar_bordes else 0.0
		luz.set(prop_tamano, 0.0)

	if not es_sol and distancia_sombras_luces > 0.0 and luz.shadow_enabled:
		var largo_fundido := maxf(distancia_sombras_luces * 0.2, 2.0)
		var inicio_luz: float = luz.distance_fade_begin if luz.distance_fade_enabled else 4096.0
		luz.distance_fade_enabled = true
		luz.distance_fade_shadow = distancia_sombras_luces
		luz.distance_fade_length = largo_fundido
		luz.distance_fade_begin = maxf(inicio_luz, distancia_sombras_luces + largo_fundido)


# ═══ Conversión de materiales a cel shading ══════════════════════════════════

func _convertir(orig: Material, nodo: Node) -> ShaderMaterial:
	if orig == null or _propios.has(orig):
		return null
	if _convertidos.has(orig):
		return _convertidos[orig]
	if orig is ShaderMaterial:
		if not _avisados.has(orig):
			_avisados[orig] = true
			var ruta := String(nodo.get_path()) if nodo.is_inside_tree() else String(nodo.name)
			push_warning("EstiloGrafico: '%s' usa un ShaderMaterial propio, se deja como está." % ruta)
		return null
	if not (orig is BaseMaterial3D):
		return null
	if orig.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return null

	var m := ShaderMaterial.new()
	m.shader = _obtener_shader(orig)
	m.set_shader_parameter("albedo_color", orig.albedo_color)
	m.set_shader_parameter("albedo_texture", orig.albedo_texture)
	m.set_shader_parameter("uv1_scale", orig.uv1_scale)
	m.set_shader_parameter("uv1_offset", orig.uv1_offset)
	m.set_shader_parameter("use_vertex_color", orig.vertex_color_use_as_albedo)
	m.set_shader_parameter("alpha_scissor", orig.alpha_scissor_threshold)
	m.set_shader_parameter("material_gloss", 1.0 - smoothstep(0.35, 0.75, orig.roughness))
	m.next_pass = orig.next_pass
	m.render_priority = orig.render_priority
	_poner_parametros(m)

	_convertidos[orig] = m
	_propios[m] = true
	_cel[m] = true
	return m


func _obtener_shader(orig: BaseMaterial3D) -> Shader:
	var modos: String = ["cull_back", "cull_front", "cull_disabled"][orig.cull_mode]
	var filtro := "filter_linear_mipmap"
	if orig.texture_filter in [BaseMaterial3D.TEXTURE_FILTER_NEAREST,
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS,
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC]:
		filtro = "filter_nearest_mipmap"
	var alfa := ""
	match orig.transparency:
		BaseMaterial3D.TRANSPARENCY_ALPHA:
			alfa = "ALPHA = col.a;"
		BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
			alfa = "ALPHA = col.a;"
			modos += ", depth_prepass_alpha"
		BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
			alfa = "ALPHA = col.a;\n\tALPHA_SCISSOR_THRESHOLD = alpha_scissor;"

	var clave := modos + "|" + filtro + "|" + alfa
	if not _shaders.has(clave):
		var s := Shader.new()
		s.code = SHADER_BASE.replace("{MODOS}", modos).replace("{FILTRO}", filtro) \
				.replace("{ALFA}", alfa)
		_shaders[clave] = s
	return _shaders[clave]


func _actualizar_materiales() -> void:
	for m in _cel:
		_poner_parametros(m)


func _poner_parametros(m: ShaderMaterial) -> void:
	m.set_shader_parameter("shadow_color", Vector3(color_sombra.r, color_sombra.g, color_sombra.b))
	m.set_shader_parameter("shadow_brightness", brillo_sombra)
	m.set_shader_parameter("light_multiplier", brillo_luz)
	m.set_shader_parameter("light_max", brillo_maximo)
	m.set_shader_parameter("bands", bandas)
	m.set_shader_parameter("edge_softness", suavidad_borde)
	m.set_shader_parameter("fidelity", fidelidad)
	m.set_shader_parameter("rebote", luz_rebotada)
	m.set_shader_parameter("cast_shadow_darkness", oscuridad_sombras_proyectadas)
	m.set_shader_parameter("specular_intensity", intensidad_brillo)
	m.set_shader_parameter("specular_size", tamano_brillo)
	m.set_shader_parameter("rim_intensity", intensidad_rim)
	m.set_shader_parameter("rim_width", grosor_rim)
	m.set_shader_parameter("flat_albedo", solo_albedo)
	for nombre: String in _rayado_sombras:
		m.set_shader_parameter(nombre, _rayado_sombras[nombre])

# ═══ C · Personajes ══════════════════════════════════════════════════════════

## Convierte el material original de una pieza de personaje en una copia del
## material de personaje, con el color y la textura del original.
func _convertir_personaje(orig: Material, nodo: Node) -> ShaderMaterial:
	if orig == null or _propios.has(orig):
		return null
	if _convertidos_pj.has(orig):
		return _convertidos_pj[orig]
	if orig is ShaderMaterial:
		if not _avisados.has(orig):
			_avisados[orig] = true
			var ruta := String(nodo.get_path()) if nodo.is_inside_tree() else String(nodo.name)
			push_warning("EstiloGrafico: el personaje '%s' ya usa un ShaderMaterial, se deja como está." % ruta)
		return null
	if not (orig is BaseMaterial3D):
		return null
	# Ojos/brillos "sin sombreado" exportados así a propósito: se respetan.
	if orig.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return null
	var plantilla := _obtener_plantilla_personaje()
	if plantilla == null:
		return null

	var m := plantilla.duplicate() as ShaderMaterial
	# Piezas de doble cara en Blender (planos, banderines): sin descarte de caras.
	if orig.cull_mode == BaseMaterial3D.CULL_DISABLED:
		m.shader = _shader_doble_cara(plantilla.shader)
	m.set_shader_parameter("albedo_color", orig.albedo_color)
	m.set_shader_parameter("albedo_texture", orig.albedo_texture)
	m.set_shader_parameter("uv1_scale", orig.uv1_scale)
	m.set_shader_parameter("uv1_offset", orig.uv1_offset)
	m.set_shader_parameter("use_vertex_color", orig.vertex_color_use_as_albedo)
	m.render_priority = orig.render_priority

	_convertidos_pj[orig] = m
	_propios[m] = true
	_personajes_mats[m] = true
	return m


## La plantilla: la del Inspector, o shading_personaje.tres / .gdshader al lado de este script.
func _obtener_plantilla_personaje() -> ShaderMaterial:
	if _plantilla_pj != null:
		return _plantilla_pj
	if material_personaje != null and material_personaje.shader != null:
		_plantilla_pj = material_personaje
		return _plantilla_pj
	var carpeta: String = (get_script() as Script).resource_path.get_base_dir()
	var ruta_tres := carpeta.path_join("shading_personaje.tres")
	var ruta_shader := carpeta.path_join("shading_personaje.gdshader")
	if ResourceLoader.exists(ruta_tres):
		var cargado := load(ruta_tres) as ShaderMaterial
		if cargado != null and cargado.shader != null:
			_plantilla_pj = cargado
	if _plantilla_pj == null and ResourceLoader.exists(ruta_shader):
		_plantilla_pj = ShaderMaterial.new()
		_plantilla_pj.shader = load(ruta_shader)
	if _plantilla_pj != null:
		# Se muestra en el Inspector (vista Remoto) para poder ajustarla en vivo.
		_mostrando_plantilla = true
		material_personaje = _plantilla_pj
		_mostrando_plantilla = false
	elif not _plantilla_avisada:
		_plantilla_avisada = true
		push_warning("EstiloGrafico: no encuentro shading_personaje.gdshader en '%s'. Los personajes quedan con su material." % carpeta)
	return _plantilla_pj


## Variante del shader de personaje que dibuja las dos caras.
func _shader_doble_cara(base: Shader) -> Shader:
	if _shader_pj_doble_cara == null:
		_shader_pj_doble_cara = Shader.new()
		_shader_pj_doble_cara.code = base.code.replace("cull_back", "cull_disabled")
	return _shader_pj_doble_cara


## Copia a todos los personajes lo que haya cambiado en la plantilla
## (menos el color y la textura, que son de cada material).
func _sincronizar_plantilla() -> void:
	if _plantilla_pj == null or _plantilla_pj.shader == null or _personajes_mats.is_empty():
		return
	var cambios := {}
	for u in _plantilla_pj.shader.get_shader_uniform_list():
		var nombre: String = u.name
		if nombre in PARAMS_PROPIOS_PJ:
			continue
		var valor: Variant = _plantilla_pj.get_shader_parameter(nombre)
		var antes: Variant = _foto_plantilla.get(nombre)
		if not _foto_plantilla.has(nombre) or typeof(antes) != typeof(valor) or antes != valor:
			_foto_plantilla[nombre] = valor
			cambios[nombre] = valor
	if cambios.is_empty():
		return
	for m in _personajes_mats:
		for nombre: String in cambios:
			(m as ShaderMaterial).set_shader_parameter(nombre, cambios[nombre])


## Lo llama el CrosshatchEntorno: parámetros del rayado en las sombras del mundo
## (uniforms "rayado_*" del cel shading). Se suman a los que ya había.
func set_rayado_sombras(parametros: Dictionary) -> void:
	for nombre: String in parametros:
		_rayado_sombras[nombre] = parametros[nombre]
	for m in _cel:
		for nombre: String in parametros:
			(m as ShaderMaterial).set_shader_parameter(nombre, parametros[nombre])


## Junta varios pedidos (al cargar una escena entran muchas luces) en uno solo.
func _pedir_aislamiento() -> void:
	if _aislamiento_pendiente:
		return
	_aislamiento_pendiente = true
	_aplicar_aislamiento.call_deferred()


## Aislamiento de luces: las luces del grupo "luces_crosshatch" iluminan a los
## personajes; las demás no (se les saca la capa de personajes de su cull mask).
func _aplicar_aislamiento() -> void:
	_aislamiento_pendiente = false
	if not is_inside_tree():
		return
	var bit := 1 << (capa_personajes - 1)
	var hay_marcadas := not get_tree().get_nodes_in_group(GRUPO_LUCES_CROSSHATCH).is_empty()
	var aislar := activo and aislar_luces_de_personajes and hay_marcadas
	if not aislar and _mascaras_luces.is_empty():
		return
	for nodo in get_tree().root.find_children("*", "Light3D", true, false):
		var luz := nodo as Light3D
		if not _mascaras_luces.has(luz):
			_mascaras_luces[luz] = luz.light_cull_mask
		var original: int = _mascaras_luces[luz]
		if not aislar:
			luz.light_cull_mask = original
		elif luz.is_in_group(GRUPO_LUCES_CROSSHATCH):
			luz.light_cull_mask = original | bit
		else:
			luz.light_cull_mask = original & ~bit


# ═══ B · Calidad y rendimiento ═══════════════════════════════════════════════

func _registrar_geometria(g: GeometryInstance3D) -> void:
	if not _geometrias.has(g):
		_geometrias[g] = g.lod_bias


func _actualizar_zona_detalle() -> void:
	var jugador := get_tree().get_first_node_in_group(grupo_jugador) as Node3D
	if jugador == null:
		jugador = get_viewport().get_camera_3d()  # Sin jugador marcado: se usa la cámara.
	var radio2 := radio_detalle_completo * radio_detalle_completo
	var activo_zona := jugador != null and radio_detalle_completo > 0.0
	for g in _geometrias.keys():
		if not is_instance_valid(g):
			_geometrias.erase(g)
			_cerca.erase(g)
			continue
		if not g.is_inside_tree():
			continue
		var dentro: bool = activo_zona and \
				g.global_position.distance_squared_to(jugador.global_position) < radio2
		if dentro and not _cerca.has(g):
			_cerca[g] = true
			g.lod_bias = LOD_BIAS_COMPLETO
		elif not dentro and _cerca.has(g):
			_cerca.erase(g)
			g.lod_bias = _geometrias[g]


func _aplicar_calidad() -> void:
	if not is_inside_tree() or _aplicando_perfil:
		return
	_aplicar_viewport(get_viewport())
	_aplicar_global()
	_recorrer_calidad(get_tree().root)


func _recorrer_calidad(nodo: Node) -> void:
	if nodo is WorldEnvironment or nodo is Camera3D:
		_aplicar_entorno_de(nodo)
	if nodo is SubViewport and not nodo.is_in_group(GRUPO_SIN_AJUSTES_DE_ENTORNO):
		_aplicar_viewport(nodo)
	if nodo is GeometryInstance3D:
		_registrar_geometria(nodo)
	for hijo in nodo.get_children():
		_recorrer_calidad(hijo)


func _aplicar_viewport(vp: Viewport) -> void:
	match metodo_escalado:
		Escalado.BILINEAR: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		Escalado.FSR1: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if _fsr_disponible() \
				else Viewport.SCALING_3D_MODE_BILINEAR
		Escalado.FSR2: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if _fsr_disponible() \
				else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = _escala_efectiva()
	vp.fsr_sharpness = nitidez_fsr

	vp.use_taa = false  # TAA emborrona los bordes duros del estilo.
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	match antialiasing:
		Antialiasing.FXAA: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		Antialiasing.MSAA_2X: vp.msaa_3d = Viewport.MSAA_2X
		Antialiasing.MSAA_4X: vp.msaa_3d = Viewport.MSAA_4X

	vp.mesh_lod_threshold = agresividad_lod
	vp.texture_mipmap_bias = nitidez_texturas
	vp.positional_shadow_atlas_size = resolucion_sombras_luces


# ═══ Perfiles de calidad ═════════════════════════════════════════════════════

## Valores de cada perfil. Solo rendimiento: no tocan colores, rayado ni bandas.
const PERFILES := {
	PerfilCalidad.ALTO: {
		"escala_render": 1.0, "escala_minima": 0.7, "metodo_escalado": Escalado.FSR1,
		"antialiasing": Antialiasing.MSAA_2X, "resolucion_sombra_sol": 4096,
		"resolucion_sombras_luces": 4096, "ssao": true, "ssao_calidad": 1,
		"ssao_media_resolucion": true, "agresividad_lod": 4.0, "limite_fps": 60,
		"resolucion_dinamica": true,
	},
	PerfilCalidad.MEDIO: {
		"escala_render": 0.85, "escala_minima": 0.6, "metodo_escalado": Escalado.FSR1,
		"antialiasing": Antialiasing.MSAA_2X, "resolucion_sombra_sol": 2048,
		"resolucion_sombras_luces": 2048, "ssao": true, "ssao_calidad": 0,
		"ssao_media_resolucion": true, "agresividad_lod": 6.0, "limite_fps": 60,
		"resolucion_dinamica": true,
	},
	PerfilCalidad.BAJO: {
		"escala_render": 0.67, "escala_minima": 0.5, "metodo_escalado": Escalado.FSR1,
		"antialiasing": Antialiasing.FXAA, "resolucion_sombra_sol": 2048,
		"resolucion_sombras_luces": 2048, "ssao": false, "ssao_calidad": 1,
		"ssao_media_resolucion": true, "agresividad_lod": 8.0, "limite_fps": 60,
		"resolucion_dinamica": true,
	},
	PerfilCalidad.MINIMO: {
		"escala_render": 0.55, "escala_minima": 0.4, "metodo_escalado": Escalado.BILINEAR,
		"antialiasing": Antialiasing.NINGUNO, "resolucion_sombra_sol": 1024,
		"resolucion_sombras_luces": 1024, "ssao": false, "ssao_calidad": 0,
		"ssao_media_resolucion": true, "agresividad_lod": 10.0, "limite_fps": 30,
		"resolucion_dinamica": true,
	},
}

## Orden de mejor a peor, para bajar de perfil.
const ORDEN_PERFILES: Array = [
	PerfilCalidad.ALTO, PerfilCalidad.MEDIO, PerfilCalidad.BAJO, PerfilCalidad.MINIMO]


## Escribe los valores del perfil y aplica la calidad UNA sola vez al final.
func _aplicar_perfil(perfil: PerfilCalidad) -> void:
	var datos: Dictionary = PERFILES.get(perfil, {})
	if datos.is_empty():
		return
	_aplicando_perfil = true
	for clave: String in datos:
		set(clave, datos[clave])
	_aplicando_perfil = false
	_escala_actual = escala_render
	_reiniciar_resolucion_dinamica()
	_aplicar_calidad()


## Si el usuario toca a mano un valor de rendimiento, el perfil pasa a CUSTOM
## (con los valores de ahora como punto de partida).
func _toque_manual() -> void:
	if _aplicando_perfil or _cargando_ajustes:
		return
	if perfil_de_calidad != PerfilCalidad.CUSTOM:
		_toque_en_curso = true
		perfil_de_calidad = PerfilCalidad.CUSTOM   # No restaura: el cambio manual manda.
		_toque_en_curso = false
	_aplicar_calidad()


## Los valores de rendimiento que manejan los perfiles (y el Custom).
const PROPS_RENDIMIENTO: Array = ["escala_render", "escala_minima", "metodo_escalado",
		"antialiasing", "resolucion_sombra_sol", "resolucion_sombras_luces", "ssao",
		"ssao_calidad", "ssao_media_resolucion", "agresividad_lod", "limite_fps",
		"resolucion_dinamica"]


## Foto de los valores de rendimiento de ahora.
func _capturar_rendimiento() -> Dictionary:
	var foto := {}
	for clave: String in PROPS_RENDIMIENTO:
		foto[clave] = get(clave)
	return foto


## Vuelve a poner los valores de tu Custom (los de antes de elegir un perfil).
func _restaurar_custom() -> void:
	if _custom.is_empty():
		_aplicar_calidad()
		return
	_aplicando_perfil = true
	for clave: String in _custom:
		set(clave, _custom[clave])
	_aplicando_perfil = false
	_escala_actual = escala_render
	_reiniciar_resolucion_dinamica()
	_aplicar_calidad()


## Perfil inicial según la placa de video.
func _perfil_sugerido() -> PerfilCalidad:
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: return PerfilCalidad.ALTO
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: return PerfilCalidad.BAJO
		RenderingDevice.DEVICE_TYPE_CPU: return PerfilCalidad.MINIMO
	return PerfilCalidad.MEDIO  # Virtual, desconocida o renderer sin datos de placa.


## FSR solo existe en Forward+. En Mobile o Compatibility se usa bilinear.
func _fsr_disponible() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## Baja un perfil entero (nunca sube). Devuelve true si pudo bajar.
func _bajar_un_perfil() -> bool:
	var i: int = ORDEN_PERFILES.find(perfil_de_calidad)
	if i < 0 or i >= ORDEN_PERFILES.size() - 1:
		return false
	var nuevo: PerfilCalidad = ORDEN_PERFILES[i + 1]
	print("[EstiloGrafico] No alcanza ni en la escala mínima: bajo de perfil %s → %s." % [
			PerfilCalidad.keys()[perfil_de_calidad], PerfilCalidad.keys()[nuevo]])
	perfil_de_calidad = nuevo
	return true


# ═══ Resolución dinámica ═════════════════════════════════════════════════════

func _escala_efectiva() -> float:
	if not resolucion_dinamica:
		return escala_render
	return clampf(_escala_actual, minf(escala_minima, escala_render), escala_render)


func _fps_objetivo_real() -> float:
	if fps_objetivo > 0:
		return float(fps_objetivo)
	return float(limite_fps) if limite_fps > 0 else 60.0


func _reiniciar_resolucion_dinamica() -> void:
	_din_ms_suave = 0.0
	_din_cuenta_mal = 0.0
	_din_cuenta_bien = 0.0
	_din_cuenta_en_minimo = 0.0
	_din_espera_subir = DIN_ESPERA_SUBIR_BASE
	_din_ultima_subida = -999.0


## Tiempo de GPU del último cuadro, en ms (0 si el sistema no lo informa).
func _gpu_ms() -> float:
	var rid := get_viewport().get_viewport_rid()
	if not _din_midiendo_gpu:
		RenderingServer.viewport_set_measure_render_time(rid, true)
		_din_midiendo_gpu = true
		return 0.0
	return RenderingServer.viewport_get_measured_render_time_gpu(rid)


## Se llama cada cuadro. "delta" es lo que tardó el cuadro (segundos).
##   - Lento durante DIN_ESPERA_BAJAR s seguidos → baja la escala un paso.
##   - Con margen durante varios segundos → la sube un paso (con espera creciente
##     si subir salió mal, para no oscilar).
##   - Si el tiempo de GPU es bajo, el cuello es la CPU: bajar la resolución no
##     ayuda, así que no se baja.
func _actualizar_resolucion_dinamica(delta: float) -> void:
	if not resolucion_dinamica or _aplicando_perfil:
		return
	_din_tiempo += delta
	# No se mide durante la carga, ni en pausa, ni en cuadros enormes (ventana movida, etc.).
	if _din_tiempo < DIN_IGNORAR_PRIMEROS or delta > 0.25 or get_tree().paused:
		return

	var presupuesto_ms := 1000.0 / _fps_objetivo_real()
	var ms := delta * 1000.0
	_din_ms_suave = ms if _din_ms_suave <= 0.0 else lerpf(_din_ms_suave, ms, 1.0 - exp(-delta / 0.5))
	var gpu_ms := _gpu_ms()

	var lento := _din_ms_suave > presupuesto_ms * DIN_TOLERANCIA_LENTO
	if lento and gpu_ms > 0.0 and gpu_ms < presupuesto_ms * 0.6:
		lento = false  # Cuello de CPU: la resolución no es el problema.
	var sobra := _din_ms_suave <= presupuesto_ms * DIN_TOLERANCIA_SOBRA \
			and (gpu_ms <= 0.0 or gpu_ms < presupuesto_ms * 0.7)

	if lento:
		_din_cuenta_bien = 0.0
		_din_cuenta_mal += delta
		if _din_cuenta_mal >= DIN_ESPERA_BAJAR:
			_din_cuenta_mal = 0.0
			var piso := minf(escala_minima, escala_render)
			if _escala_actual > piso + 0.001:
				# Si volvemos a bajar poco después de haber subido, subir era mucho: esperar más.
				if _din_tiempo - _din_ultima_subida < 12.0:
					_din_espera_subir = minf(_din_espera_subir * 2.0, DIN_ESPERA_SUBIR_MAX)
				_cambiar_escala(maxf(piso, _escala_actual - DIN_PASO_BAJAR), gpu_ms, presupuesto_ms)
			else:
				_din_cuenta_en_minimo += DIN_ESPERA_BAJAR
				if bajar_de_perfil_si_no_alcanza and _din_cuenta_en_minimo >= DIN_MINIMO_PARA_BAJAR_PERFIL:
					_din_cuenta_en_minimo = 0.0
					_bajar_un_perfil()
	elif sobra:
		_din_cuenta_mal = 0.0
		_din_cuenta_en_minimo = 0.0
		_din_cuenta_bien += delta
		if _din_cuenta_bien >= _din_espera_subir and _escala_actual < escala_render - 0.001:
			_din_cuenta_bien = 0.0
			_din_ultima_subida = _din_tiempo
			_cambiar_escala(minf(escala_render, _escala_actual + DIN_PASO_SUBIR), gpu_ms, presupuesto_ms)
	else:
		# Zona intermedia: ni baja ni sube; se enfrían los contadores.
		_din_cuenta_bien = 0.0
		_din_cuenta_mal = maxf(0.0, _din_cuenta_mal - delta)


func _cambiar_escala(nueva: float, gpu_ms: float, presupuesto_ms: float) -> void:
	if OS.is_debug_build():
		print("[EstiloGrafico] Resolución dinámica: %.2f → %.2f  (cuadro %.1f ms, GPU %.1f ms, objetivo %.1f ms)" % [
				_escala_actual, nueva, _din_ms_suave, gpu_ms, presupuesto_ms])
	_escala_actual = nueva
	get_viewport().scaling_3d_scale = nueva


## Si algún efecto tuyo reemplaza al SSAO del motor, llamá a esto al prenderlo o apagarlo.
func reaplicar_entorno() -> void:
	_aplicar_calidad()


## Escala de render que se está usando ahora (útil para un indicador en pantalla).
func get_escala_actual() -> float:
	return _escala_efectiva()


func _aplicar_global() -> void:
	RenderingServer.environment_set_ssao_quality(
			ssao_calidad as RenderingServer.EnvironmentSSAOQuality,
			ssao_media_resolucion, 0.5, 2, 50.0, 300.0)
	RenderingServer.directional_shadow_atlas_set_size(resolucion_sombra_sol, true)
	Engine.max_fps = limite_fps


## Grupo de cámaras/entornos propios de un efecto (ej: una cámara de máscara):
## el Estilo NO les aplica sus ajustes (SSAO, reflejos…) para no gastar de más.
const GRUPO_SIN_AJUSTES_DE_ENTORNO := &"sin_ajustes_de_entorno"
## Grupo que ponen los efectos que REEMPLAZAN al SSAO del motor (si hay uno, el SSAO se apaga).
const GRUPO_REEMPLAZA_SSAO := &"reemplaza_ssao"


func _aplicar_entorno_de(nodo: Node) -> void:
	if not is_instance_valid(nodo) or nodo.is_in_group(GRUPO_SIN_AJUSTES_DE_ENTORNO):
		return
	var env: Environment = nodo.environment
	if env == null:
		return
	env.ssr_enabled = reflejos_ssr
	env.ssil_enabled = luz_indirecta_ssil
	env.sdfgi_enabled = iluminacion_global_sdfgi
	env.volumetric_fog_enabled = niebla_volumetrica
	if not permitir_niebla_comun:
		env.fog_enabled = false
	env.glow_enabled = glow

	env.ssao_enabled = ssao and get_tree().get_nodes_in_group(GRUPO_REEMPLAZA_SSAO).is_empty()
	env.ssao_intensity = ssao_intensidad
	env.ssao_radius = ssao_radio
	env.ssao_light_affect = ssao_afecta_luz_directa


# ═══ Shader del cel shading (del mundo) ══════════════════════════════════════

const DIR_SHADOW_SETTING := "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"
const POS_SHADOW_SETTING := "rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality"

const SHADER_BASE := """
shader_type spatial;
render_mode {MODOS};

// --- Copiados del material original ---
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, {FILTRO}, repeat_enable, hint_default_white;
uniform vec3 uv1_scale = vec3(1.0);
uniform vec3 uv1_offset = vec3(0.0);
uniform bool use_vertex_color = false;
uniform float alpha_scissor = 0.5;

// --- Ajustes de cel shading (vienen del script) ---
uniform vec3 shadow_color = vec3(0.75, 0.75, 0.9);
uniform float shadow_brightness = 0.3;
uniform float light_multiplier = 1.0;
uniform float light_max = 1.2;
uniform int bands = 4;
uniform float edge_softness = 0.02;
uniform float fidelity = 0.2;
uniform float rebote = 0.0;
uniform float cast_shadow_darkness = 1.0;
uniform float material_gloss = 0.0;
uniform float specular_intensity = 0.3;
uniform float specular_size = 0.35;
uniform float rim_intensity = 0.0;
uniform float rim_width = 0.25;
uniform bool flat_albedo = false;

// --- Rayado en las sombras (los manda el CrosshatchEntorno) ---
uniform bool rayado_activo = false;
uniform float rayado_fuerza = 0.7;          // oscuridad de una sombra total
uniform float rayado_sensibilidad = 2.0;    // luz que hace falta para no rayar
uniform vec4 rayado_color : source_color = vec4(0.06, 0.06, 0.08, 1.0);
uniform float rayado_opacidad = 0.92;
uniform float rayado_inicio_1 = 0.2;
uniform float rayado_inicio_2 = 0.45;
uniform float rayado_inicio_3 = 0.7;
uniform float rayado_suavidad_bandas = 0.1;
uniform float rayado_curva_oscuridad = 1.0;
uniform float rayado_grosor = 0.14;
uniform float rayado_grosor_max = 0.5;
uniform float rayado_curva_grosor = 1.4;
uniform float rayado_lineas_por_metro = 30.0;
uniform float rayado_angulo = 40.0;
uniform float rayado_temblor = 0.6;
uniform float rayado_presion = 0.6;
uniform float rayado_cortado = 0.6;
uniform float rayado_redibujos = 5.0;
uniform float rayado_vibracion = 0.25;

varying vec3 v_albedo;
varying vec3 v_emision_base;   // Emisión del cel shading (sombra de relleno).
varying vec3 v_emision_final;  // Emisión real (con la tinta del caso "sin luz").
varying vec3 v_franja;         // Rayado: distancia a la línea, por trama.
varying vec3 v_borde;          // Rayado: antialias, por trama.
varying vec3 v_azar;           // Rayado: azar de cada trazo, por trama.
varying vec3 v_presion;        // Rayado: presión del lápiz, por trama.

// --- Rayado: el mismo de shading_personaje y del CrosshatchEntorno ---
float _azar(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float _ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_azar(i), _azar(i + vec2(1.0, 0.0)), f.x),
			mix(_azar(i + vec2(0.0, 1.0)), _azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 _preparar_rayado(vec2 uv, float angulo, float frecuencia, float semilla, float salto) {
	vec2 a_lo_largo = vec2(cos(angulo), sin(angulo));
	vec2 a_traves = vec2(-a_lo_largo.y, a_lo_largo.x);
	float largo = dot(uv, a_lo_largo);
	float u = dot(uv, a_traves) * frecuencia;
	u += (_ruido(uv * 2.3 + semilla + salto * 7.0) - 0.5) * rayado_temblor * 1.6;
	u += (_ruido(uv * 9.0 + semilla * 1.3 + salto * 11.0) - 0.5) * rayado_temblor * 0.5;
	float linea = floor(u);
	float franja = abs(fract(u) - 0.5) * 2.0;
	float trazo = _ruido(vec2(largo * 3.1 + salto * 5.0, linea * 13.7 + semilla));
	float presion = _ruido(vec2(largo * 7.0 + salto * 9.0, linea * 5.1 + semilla));
	return vec4(franja, fwidth(u) * 2.0, trazo, presion);
}

float _tinta_de_rayado(float franja, float borde, float trazo, float presion, float presencia, float ancho) {
	if (presencia <= 0.001) {
		return 0.0;
	}
	ancho *= mix(1.0, 0.35 + presion * 1.1, rayado_presion);
	float linea = 1.0 - smoothstep(ancho - borde, ancho + borde, franja);
	linea = mix(linea, clamp(ancho, 0.0, 1.0), smoothstep(0.9, 2.2, borde));
	float limite = mix(1.25, presencia * 1.25, rayado_cortado);
	float visible = 1.0 - smoothstep(limite - 0.18, limite, trazo);
	return linea * visible * smoothstep(0.0, 0.2, presencia);
}

float _presencia(float inicio, float oscuridad) {
	return smoothstep(inicio - rayado_suavidad_bandas - 0.001, inicio + rayado_suavidad_bandas + 0.001, oscuridad);
}

// Opacidad de la tinta (0–1) para una oscuridad (0 = plena luz, 1 = lo más oscuro).
float _tinta(float oscuridad) {
	oscuridad = pow(clamp(oscuridad, 0.0, 1.0), rayado_curva_oscuridad);
	float avance = clamp((oscuridad - rayado_inicio_1) / max(1.0 - rayado_inicio_1, 0.001), 0.0, 1.0);
	float ancho = mix(rayado_grosor, rayado_grosor_max, pow(avance, rayado_curva_grosor));
	float t1 = _tinta_de_rayado(v_franja.x, v_borde.x, v_azar.x, v_presion.x, _presencia(rayado_inicio_1, oscuridad), ancho);
	float t2 = _tinta_de_rayado(v_franja.y, v_borde.y, v_azar.y, v_presion.y, _presencia(rayado_inicio_2, oscuridad), ancho);
	float t3 = _tinta_de_rayado(v_franja.z, v_borde.z, v_azar.z, v_presion.z, _presencia(rayado_inicio_3, oscuridad), ancho);
	return (1.0 - (1.0 - t1) * (1.0 - t2) * (1.0 - t3)) * rayado_opacidad * rayado_color.a;
}

// Una trama de líneas en espacio de pantalla. Devuelve 1 sobre la tinta.
float _linea(vec2 p, float ang, float freq, float grosor) {
	float c = dot(p, vec2(cos(ang), sin(ang))) * freq;
	float tri = abs(fract(c) - 0.5) * 2.0; // 0 en el centro de la franja
	return 1.0 - smoothstep(grosor, grosor + 0.12, tri);
}

void vertex() {
	UV = UV * uv1_scale.xy + uv1_offset.xy;
}

void fragment() {
	vec4 col = albedo_color * texture(albedo_texture, UV);
	if (use_vertex_color) {
		col *= COLOR;
	}

	v_albedo = col.rgb;
	// El ALBEDO es lo que la GI y el ambiente iluminan. Con "rebote" la GI entra
	// en las sombras SIN ablandar el sol directo (eso lo controla fidelity aparte).
	ALBEDO = col.rgb * clamp(fidelity + rebote, 0.0, 1.0);
	EMISSION = col.rgb * shadow_color * shadow_brightness * (1.0 - fidelity);
	if (flat_albedo) {
		ALBEDO = vec3(0.0);
		EMISSION = col.rgb;
	}
	v_emision_base = EMISSION;
	if (rayado_activo && !flat_albedo) {
		// Líneas ancladas en el MUNDO (triplanar), igual que el CrosshatchEntorno.
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = abs(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
		vec2 uv_r = wp.xy;
		if (wn.x >= wn.y && wn.x >= wn.z) { uv_r = wp.zy; }
		else if (wn.y >= wn.z) { uv_r = wp.xz; }
		float salto = 0.0;
		if (rayado_redibujos > 0.0) {
			salto = _azar(vec2(floor(TIME * rayado_redibujos), 3.7)) * rayado_vibracion;
		}
		float ang = radians(rayado_angulo);
		vec4 r1 = _preparar_rayado(uv_r, ang, rayado_lineas_por_metro, 0.0, salto);
		vec4 r2 = _preparar_rayado(uv_r, ang + radians(88.0), rayado_lineas_por_metro * 0.92, 41.0, salto);
		vec4 r3 = _preparar_rayado(uv_r, ang + radians(37.0), rayado_lineas_por_metro * 1.55, 97.0, salto);
		v_franja = vec3(r1.x, r2.x, r3.x);
		v_borde = vec3(r1.y, r2.y, r3.y);
		v_azar = vec3(r1.z, r2.z, r3.z);
		v_presion = vec3(r1.w, r2.w, r3.w);
		// Sin ninguna luz encima: sombra total, con su rayado.
		EMISSION = mix(EMISSION, rayado_color.rgb, _tinta(rayado_fuerza));
	}
	v_emision_final = EMISSION;
	{ALFA}
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

float lum(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float quantize(float l) {
	float n = float(max(bands, 1));
	float x = clamp(l * light_multiplier / light_max, 0.0, 1.0) * n;
	float w = clamp(edge_softness * n * 2.0, 0.001, 0.49);
	float lvl = floor(x) + smoothstep(0.5 - w, 0.5 + w, fract(x));
	return lvl / n * light_max;
}

vec3 cel_color(vec3 total, float rim_mask) {
	float l = lum(total);
	vec3 tint = total / max(l, 0.0001);
	vec3 light = tint * quantize(l);
	return (v_albedo * light + light * rim_mask * rim_intensity) * (1.0 - fidelity);
}

// Lo que light() deja en SPECULAR_LIGHT para una luz acumulada "total".
// Sin rayado es el cel shading de siempre. Con rayado, se mezcla con la tinta
// TODO lo que se ve (difuso + cel + emisión) y se resta lo que Godot suma por
// su cuenta (ALBEDO × luz difusa y la EMISSION), así el resultado es exacto.
vec3 color_final(vec3 total, float rim_mask, vec3 albedo) {
	vec3 c = cel_color(total, rim_mask);
	if (rayado_activo) {
		float luz = clamp(lum(total) * light_multiplier * rayado_sensibilidad, 0.0, 1.0);
		float a = _tinta((1.0 - luz) * rayado_fuerza);
		vec3 debajo = albedo * total + c + v_emision_base;
		c = mix(debajo, rayado_color.rgb, a) - albedo * total - v_emision_final;
	}
	return c;
}

void light() {
	// En modo "solo color" no se procesa ninguna luz (Godot 4.7
	// no permite 'return' dentro de light(), así que todo el cuerpo va en este if).
	if (!flat_albedo) {
		vec3 contrib;
		if (LIGHT_IS_AREA) {
			contrib = vec3(LIGHT_AREA_DIFFUSE_MULTIPLIER) * ATTENUATION * LIGHT_COLOR;
		} else {
			contrib = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
		}

		float w = max(edge_softness, 0.0005);
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float rim_mask = smoothstep((1.0 - rim_width) - w, (1.0 - rim_width) + w, rim);

		vec3 before = DIFFUSE_LIGHT;
		vec3 after = before + contrib;
		vec3 highlights = SPECULAR_LIGHT - color_final(before, rim_mask, ALBEDO);

		float half_step = light_max / (2.0 * float(max(bands, 1)));
		float lit_here = smoothstep(half_step - w, half_step + w, lum(contrib) * light_multiplier);
		vec3 h = normalize(VIEW + LIGHT);
		float cut = 1.0 - specular_size * specular_size * 0.5;
		float sw = max(w * 0.25, 0.0005);
		float spec = smoothstep(cut - sw, cut + sw, dot(NORMAL, h));
		vec3 tint_here = LIGHT_COLOR / max(lum(LIGHT_COLOR), 0.0001);
		highlights += spec * lit_here * tint_here * specular_intensity * material_gloss
				* (1.0 - fidelity);

		if (LIGHT_IS_DIRECTIONAL) {
			float facing = smoothstep(0.0, 0.05, dot(NORMAL, LIGHT));
			float blocked = 1.0 - smoothstep(0.5 - w, 0.5 + w, ATTENUATION);
			vec3 shadow_tone = v_albedo * shadow_color * shadow_brightness * (1.0 - fidelity);
			highlights -= shadow_tone * facing * blocked * cast_shadow_darkness;
		}

		DIFFUSE_LIGHT = after;
		SPECULAR_LIGHT = color_final(after, rim_mask, ALBEDO) + highlights;
	}
}
"""
