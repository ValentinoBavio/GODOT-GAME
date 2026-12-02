@tool
class_name CrosshatchEntorno
extends MeshInstance3D
## ╔═══════════════════════════════════════════════════════════════════════════╗
## ║  CORSO · CROSSHATCH DE ENTORNO                                             ║
## ╠═══════════════════════════════════════════════════════════════════════════╣
## ║  Rayado de boceto sobre el escenario, en dos lugares:                      ║
## ║                                                                            ║
## ║  1. RINCONES (AO): post-proceso de pantalla completa. Calcula un SSAO real ║
## ║     (proyecta un hemisferio de muestras y las compara contra la            ║
## ║     profundidad de la escena), así la oclusión se concentra en rincones,   ║
## ║     cordones, uniones con el piso y cavidades. Más ocluido = más rayado.   ║
## ║                                                                            ║
## ║  2. SOMBRAS: el rayado de las zonas sin luz (lado en sombra y sombras      ║
## ║     proyectadas del sol). Esto no se puede leer desde un post-proceso, así ║
## ║     que lo dibuja el material cel shading del EstiloGrafico; este nodo le  ║
## ║     manda los MISMOS parámetros de trazo, así los dos rayados combinan.    ║
## ║                                                                            ║
## ║  Los PERSONAJES quedan fuera del rayado de rincones solos: su shader los   ║
## ║  marca en el stencil y este efecto no dibuja sobre esos píxeles.           ║
## ║  (Ya no hace falta máscara ni SubViewport como en el proyecto anterior.)   ║
## ║                                                                            ║
## ║  Mientras este nodo está activo, el EstiloGrafico apaga el SSAO del        ║
## ║  motor (este lo reemplaza).                                                ║
## ║                                                                            ║
## ║  USO: agregá un MeshInstance3D (ideal hijo de la cámara), pegale este      ║
## ║  script (se configura solo) y ajustá en vivo. 'ver_mapa' muestra el AO.    ║
## ║  También aparece como "CrosshatchEntorno" en Agregar nodo.                 ║
## ╚═══════════════════════════════════════════════════════════════════════════╝

@export_group("AO (SSAO)")
## Prende/apaga todo el efecto (rincones y sombras).
@export var activo := true:
	set(v):
		activo = v
		visible = v
		_actualizar_grupo_ssao()
		_empujar_sombras()
## DEBUG: muestra el AO crudo en gris (ocluido = oscuro). Apagá para ver el rayado.
@export var ver_mapa := false:
	set(v): ver_mapa = v; _empujar()
## Radio del hemisferio de muestreo, en metros. Grande = detecta huecos más amplios.
@export_range(0.05, 3.0) var radio := 0.6:
	set(v): radio = v; _empujar()
## Sesgo que evita que una superficie se ocluya a sí misma. Subir si lo plano se raya.
@export_range(0.0, 0.3) var sesgo := 0.03:
	set(v): sesgo = v; _empujar()
## Fuerza del AO: multiplica la oclusión antes de pasarla al rayado.
@export_range(0.0, 4.0) var intensidad := 1.4:
	set(v): intensidad = v; _empujar()
## Muestras del hemisferio. Más = mejor calidad y más costo.
@export_range(4, 64) var muestras := 24:
	set(v): muestras = v; _empujar()

@export_group("Sombras (rayado en los materiales del mundo)")
## Raya también las zonas en sombra (lo dibuja el cel shading del EstiloGrafico).
## Necesita el autoload EstiloGrafico con el cel shading prendido.
@export var rayar_sombras := true:
	set(v): rayar_sombras = v; _empujar_sombras()
## Oscuridad que se le da a una zona en sombra total (0–1). Se compara con las
## mismas "Bandas de oscuridad" que el AO: 0.7 con las bandas por defecto
## = 1.º y 2.º rayado.  0 = sin rayado en las sombras.
@export_range(0.0, 1.0) var fuerza_en_sombras := 0.7:
	set(v): fuerza_en_sombras = v; _empujar_sombras()
## Cuánta luz hace falta para que una cara deje de rayarse. Más alto = solo se
## raya cerca del borde de la sombra; más bajo = el rayado entra en lo iluminado.
@export_range(0.05, 8.0) var sensibilidad_sombras := 2.0:
	set(v): sensibilidad_sombras = v; _empujar_sombras()

@export_group("Rendimiento")
## Con un perfil de calidad del EstiloGrafico (ALTO/MEDIO/BAJO/MINIMO) se usan menos
## muestras (x1 / x0.75 / x0.5 / x0.33). En CUSTOM se usan las que vos pongas.
@export var reducir_muestras_con_perfil := true:
	set(v): reducir_muestras_con_perfil = v; _empujar()

@export_group("Tinta")
@export var color_tinta := Color(0.06, 0.06, 0.08, 1.0):
	set(v): color_tinta = v; _empujar()
@export_range(0.0, 1.0) var opacidad := 0.92:
	set(v): opacidad = v; _empujar()

@export_group("Bandas de oscuridad")
## A partir de qué oscuridad (0–1) aparece cada rayado.
@export_range(0.0, 1.0) var inicio_rayado_1 := 0.2:
	set(v): inicio_rayado_1 = v; _empujar()
@export_range(0.0, 1.0) var inicio_rayado_2 := 0.45:
	set(v): inicio_rayado_2 = v; _empujar()
@export_range(0.0, 1.0) var inicio_rayado_3 := 0.7:
	set(v): inicio_rayado_3 = v; _empujar()
## Qué tan gradual es la aparición de cada rayado (0 = bandas bien marcadas).
@export_range(0.0, 0.5) var suavidad_de_bandas := 0.1:
	set(v): suavidad_de_bandas = v; _empujar()
## Curva: <1 oscurece antes; >1 reserva lo cargado para lo más oscuro.
@export_range(0.2, 4.0) var curva_de_oscuridad := 1.0:
	set(v): curva_de_oscuridad = v; _empujar()

@export_group("Grosor")
@export_range(0.02, 0.9) var grosor := 0.14:
	set(v): grosor = v; _empujar()
@export_range(0.02, 0.95) var grosor_en_lo_mas_oscuro := 0.5:
	set(v): grosor_en_lo_mas_oscuro = v; _empujar()
@export_range(0.2, 4.0) var curva_de_grosor := 1.4:
	set(v): curva_de_grosor = v; _empujar()

@export_group("Trazo")
@export_range(2.0, 120.0) var lineas_por_metro := 30.0:
	set(v): lineas_por_metro = v; _empujar()
@export_range(-90.0, 90.0) var angulo_grados := 40.0:
	set(v): angulo_grados = v; _empujar()
## Ondulación de las líneas, como dibujadas a mano.
@export_range(0.0, 2.0) var temblor := 0.6:
	set(v): temblor = v; _empujar()
## Variación del grosor a lo largo de cada línea (presión del lápiz).
@export_range(0.0, 1.0) var presion_irregular := 0.6:
	set(v): presion_irregular = v; _empujar()
## Cuánto se cortan las líneas en trazos sueltos al aparecer.
@export_range(0.0, 1.0) var trazo_cortado := 0.6:
	set(v): trazo_cortado = v; _empujar()

@export_group("Vibración")
@export_range(0.0, 24.0) var redibujos_por_segundo := 5.0:
	set(v): redibujos_por_segundo = v; _empujar()
@export_range(0.0, 1.0) var vibracion := 0.25:
	set(v): vibracion = v; _empujar()

@export_group("Personajes")
## No dibuja el rayado de rincones sobre los personajes (los que usan
## shading_personaje.gdshader, que los marca en el stencil). Cualquier otro
## shader propio que escriba ese mismo valor de stencil también queda afuera.
@export var excluir_personajes := true:
	set(v):
		excluir_personajes = v
		_poner_codigo_shader()

## Valor de stencil que escribe shading_personaje.gdshader. Si lo cambiás allá, cambialo acá.
const STENCIL_PERSONAJES := 1
## El EstiloGrafico apaga el SSAO del motor si hay algún nodo en este grupo.
const GRUPO_REEMPLAZA_SSAO := &"reemplaza_ssao"
## Multiplicador de muestras según PerfilCalidad (CUSTOM, MINIMO, BAJO, MEDIO, ALTO).
const MULT_PERFIL := [1.0, 0.33, 0.5, 0.75, 1.0]

var _reloj_perfil := 0.0
var _mult_perfil := 1.0


func _ready() -> void:
	_construir()
	_actualizar_grupo_ssao()
	_empujar_sombras.call_deferred()


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	# Al salir de la escena se apaga el rayado de sombras y vuelve el SSAO del motor.
	remove_from_group(GRUPO_REEMPLAZA_SSAO)
	var estilo := _estilo()
	if estilo != null:
		estilo.set_rayado_sombras({"rayado_activo": false})
		if estilo.has_method(&"reaplicar_entorno"):
			estilo.call_deferred(&"reaplicar_entorno")


func _construir() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mesh = q
	custom_aabb = AABB(Vector3(-100000, -100000, -100000), Vector3(200000, 200000, 200000))
	extra_cull_margin = 16384.0
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	gi_mode = GI_MODE_DISABLED
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.render_priority = 5   # después de lo opaco y casi todo lo transparente.
	material_override = m
	_poner_codigo_shader()
	visible = activo
	_empujar()


## Arma el shader con o sin la lectura del stencil (excluir personajes).
func _poner_codigo_shader() -> void:
	var m := material_override as ShaderMaterial
	if m == null or m.shader == null:
		return
	var linea := ""
	if excluir_personajes:
		linea = "stencil_mode read, compare_not_equal, %d;" % STENCIL_PERSONAJES
	m.shader.code = SHADER.replace("{STENCIL}", linea)
	_empujar()


func _actualizar_grupo_ssao() -> void:
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	if activo:
		add_to_group(GRUPO_REEMPLAZA_SSAO)
	else:
		remove_from_group(GRUPO_REEMPLAZA_SSAO)
	var estilo := _estilo()
	if estilo != null and estilo.has_method(&"reaplicar_entorno"):
		estilo.call_deferred(&"reaplicar_entorno")


## Busca el autoload del estilo gráfico por su método, así no importa con qué
## nombre lo agregaste (EstiloGrafico, Estilo, etc.).
func _estilo() -> Node:
	if not is_inside_tree():
		return null
	for nodo in get_tree().root.get_children():
		if nodo.has_method(&"set_rayado_sombras"):
			return nodo
	return null


func _multiplicador_de_perfil() -> float:
	if not reducir_muestras_con_perfil or Engine.is_editor_hint() or not is_inside_tree():
		return 1.0
	var estilo := _estilo()
	if estilo == null or not ("perfil_de_calidad" in estilo):
		return 1.0
	var perfil: int = estilo.perfil_de_calidad
	return MULT_PERFIL[perfil] if perfil >= 0 and perfil < MULT_PERFIL.size() else 1.0


func _process(delta: float) -> void:
	_reloj_perfil += delta
	if _reloj_perfil >= 1.0:
		_reloj_perfil = 0.0
		var mult := _multiplicador_de_perfil()
		if not is_equal_approx(mult, _mult_perfil):
			_mult_perfil = mult
			_empujar()


func _empujar() -> void:
	var m := material_override as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter("ver_mapa", ver_mapa)
	m.set_shader_parameter("ao_radio", radio)
	m.set_shader_parameter("ao_sesgo", sesgo)
	m.set_shader_parameter("ao_intensidad", intensidad)
	m.set_shader_parameter("ao_muestras", clampi(roundi(muestras * _mult_perfil), 4, 64))
	m.set_shader_parameter("color_tinta", color_tinta)
	m.set_shader_parameter("opacidad", opacidad)
	m.set_shader_parameter("inicio_rayado_1", inicio_rayado_1)
	m.set_shader_parameter("inicio_rayado_2", inicio_rayado_2)
	m.set_shader_parameter("inicio_rayado_3", inicio_rayado_3)
	m.set_shader_parameter("suavidad_de_bandas", suavidad_de_bandas)
	m.set_shader_parameter("curva_de_oscuridad", curva_de_oscuridad)
	m.set_shader_parameter("grosor", grosor)
	m.set_shader_parameter("grosor_en_lo_mas_oscuro", grosor_en_lo_mas_oscuro)
	m.set_shader_parameter("curva_de_grosor", curva_de_grosor)
	m.set_shader_parameter("lineas_por_metro", lineas_por_metro)
	m.set_shader_parameter("angulo_grados", angulo_grados)
	m.set_shader_parameter("temblor", temblor)
	m.set_shader_parameter("presion_irregular", presion_irregular)
	m.set_shader_parameter("trazo_cortado", trazo_cortado)
	m.set_shader_parameter("redibujos_por_segundo", redibujos_por_segundo)
	m.set_shader_parameter("vibracion", vibracion)
	_empujar_sombras()


## Manda los parámetros del rayado de sombras al cel shading del EstiloGrafico.
## (Los nombres son los uniforms "rayado_*" de su shader.)
func _empujar_sombras() -> void:
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	var estilo := _estilo()
	if estilo == null:
		return
	estilo.set_rayado_sombras({
		"rayado_activo": activo and rayar_sombras and fuerza_en_sombras > 0.0,
		"rayado_fuerza": fuerza_en_sombras,
		"rayado_sensibilidad": sensibilidad_sombras,
		"rayado_color": color_tinta,
		"rayado_opacidad": opacidad,
		"rayado_inicio_1": inicio_rayado_1,
		"rayado_inicio_2": inicio_rayado_2,
		"rayado_inicio_3": inicio_rayado_3,
		"rayado_suavidad_bandas": suavidad_de_bandas,
		"rayado_curva_oscuridad": curva_de_oscuridad,
		"rayado_grosor": grosor,
		"rayado_grosor_max": grosor_en_lo_mas_oscuro,
		"rayado_curva_grosor": curva_de_grosor,
		"rayado_lineas_por_metro": lineas_por_metro,
		"rayado_angulo": angulo_grados,
		"rayado_temblor": temblor,
		"rayado_presion": presion_irregular,
		"rayado_cortado": trazo_cortado,
		"rayado_redibujos": redibujos_por_segundo,
		"rayado_vibracion": vibracion,
	})


const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled, ambient_light_disabled;
// Saltea los píxeles marcados por los personajes (lo pone el script).
{STENCIL}

uniform sampler2D tex_prof : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool ver_mapa = false;

uniform float ao_radio = 0.6;
uniform float ao_sesgo = 0.03;
uniform float ao_intensidad = 1.4;
uniform int ao_muestras = 24;

uniform vec4 color_tinta : source_color = vec4(0.06, 0.06, 0.08, 1.0);
uniform float opacidad = 0.92;
uniform float inicio_rayado_1 = 0.2;
uniform float inicio_rayado_2 = 0.45;
uniform float inicio_rayado_3 = 0.7;
uniform float suavidad_de_bandas = 0.1;
uniform float curva_de_oscuridad = 1.0;
uniform float grosor = 0.14;
uniform float grosor_en_lo_mas_oscuro = 0.5;
uniform float curva_de_grosor = 1.4;
uniform float lineas_por_metro = 30.0;
uniform float angulo_grados = 40.0;
uniform float temblor = 0.6;
uniform float presion_irregular = 0.6;
uniform float trazo_cortado = 0.6;
uniform float redibujos_por_segundo = 5.0;
uniform float vibracion = 0.25;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float azar(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x),
			mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// --- Rayado: el mismo de shading_personaje y del cel shading del mundo -------
vec4 preparar_rayado(vec2 uv, float angulo, float frecuencia, float semilla, float salto) {
	vec2 a_lo_largo = vec2(cos(angulo), sin(angulo));
	vec2 a_traves = vec2(-a_lo_largo.y, a_lo_largo.x);
	float largo = dot(uv, a_lo_largo);
	float u = dot(uv, a_traves) * frecuencia;
	u += (ruido(uv * 2.3 + semilla + salto * 7.0) - 0.5) * temblor * 1.6;
	u += (ruido(uv * 9.0 + semilla * 1.3 + salto * 11.0) - 0.5) * temblor * 0.5;
	float linea = floor(u);
	float franja = abs(fract(u) - 0.5) * 2.0;
	float trazo = ruido(vec2(largo * 3.1 + salto * 5.0, linea * 13.7 + semilla));
	float presion = ruido(vec2(largo * 7.0 + salto * 9.0, linea * 5.1 + semilla));
	return vec4(franja, fwidth(u) * 2.0, trazo, presion);
}

float tinta_de_rayado(float franja, float borde, float trazo, float presion, float presencia, float ancho) {
	if (presencia <= 0.001) { return 0.0; }
	ancho *= mix(1.0, 0.35 + presion * 1.1, presion_irregular);
	float linea = 1.0 - smoothstep(ancho - borde, ancho + borde, franja);
	linea = mix(linea, clamp(ancho, 0.0, 1.0), smoothstep(0.9, 2.2, borde));
	float limite = mix(1.25, presencia * 1.25, trazo_cortado);
	float visible = 1.0 - smoothstep(limite - 0.18, limite, trazo);
	return linea * visible * smoothstep(0.0, 0.2, presencia);
}

float presencia_de_banda(float inicio, float oscuridad) {
	return smoothstep(inicio - suavidad_de_bandas - 0.001, inicio + suavidad_de_bandas + 0.001, oscuridad);
}

float tinta_total(vec4 r1, vec4 r2, vec4 r3, float oscuridad) {
	oscuridad = pow(clamp(oscuridad, 0.0, 1.0), curva_de_oscuridad);
	float avance = clamp((oscuridad - inicio_rayado_1) / max(1.0 - inicio_rayado_1, 0.001), 0.0, 1.0);
	float ancho = mix(grosor, grosor_en_lo_mas_oscuro, pow(avance, curva_de_grosor));
	float t1 = tinta_de_rayado(r1.x, r1.y, r1.z, r1.w, presencia_de_banda(inicio_rayado_1, oscuridad), ancho);
	float t2 = tinta_de_rayado(r2.x, r2.y, r2.z, r2.w, presencia_de_banda(inicio_rayado_2, oscuridad), ancho);
	float t3 = tinta_de_rayado(r3.x, r3.y, r3.z, r3.w, presencia_de_banda(inicio_rayado_3, oscuridad), ancho);
	return 1.0 - (1.0 - t1) * (1.0 - t2) * (1.0 - t3);
}

// Reconstruye la posición en espacio de vista desde una UV de pantalla.
vec3 reconstruir(vec2 uv, mat4 ip) {
	float d = texture(tex_prof, uv).r;
	vec4 v = ip * vec4(vec3(uv * 2.0 - 1.0, d), 1.0);
	return v.xyz / v.w;
}

// Una muestra del hemisferio (fija por índice, en espacio tangente z+).
vec3 muestra_kernel(int i, int n) {
	float fi = float(i);
	vec3 k = normalize(vec3(azar(vec2(fi, 0.3)) * 2.0 - 1.0,
			azar(vec2(fi, 1.7)) * 2.0 - 1.0,
			azar(vec2(fi, 2.9)) * 0.9 + 0.1));
	float escala = fi / float(n);
	return k * mix(0.1, 1.0, escala * escala);
}

void fragment() {
	float d = texture(tex_prof, SCREEN_UV).r;
	// Cielo (profundidad 0 con Z invertida): nada que rayar.
	if (d <= 0.00001) {
		ALBEDO = color_tinta.rgb;
		ALPHA = 0.0;
	} else {
		mat4 ip = INV_PROJECTION_MATRIX;
		vec2 px = 1.0 / VIEWPORT_SIZE;
		vec3 P = reconstruir(SCREEN_UV, ip);
		// Normal desde la profundidad, eligiendo el vecino más cercano por eje
		// (evita artefactos en las siluetas).
		vec3 Pr = reconstruir(SCREEN_UV + vec2(px.x, 0.0), ip);
		vec3 Pl = reconstruir(SCREEN_UV - vec2(px.x, 0.0), ip);
		vec3 Pu = reconstruir(SCREEN_UV + vec2(0.0, px.y), ip);
		vec3 Pd = reconstruir(SCREEN_UV - vec2(0.0, px.y), ip);
		vec3 dx = P - Pl;
		if (abs(Pr.z - P.z) < abs(P.z - Pl.z)) { dx = Pr - P; }
		vec3 dy = P - Pd;
		if (abs(Pu.z - P.z) < abs(P.z - Pd.z)) { dy = Pu - P; }
		vec3 N = normalize(cross(dx, dy));
		if (dot(N, P) > 0.0) { N = -N; }

		// Marco TBN con rotación al azar por píxel (rompe el bandeo).
		float rot = azar(SCREEN_UV * VIEWPORT_SIZE) * 6.2831853;
		vec3 rvec = vec3(cos(rot), sin(rot), 0.0);
		vec3 tangente = normalize(rvec - N * dot(rvec, N));
		vec3 bitangente = cross(N, tangente);
		mat3 TBN = mat3(tangente, bitangente, N);

		// SSAO: proyecta cada muestra y compara con la profundidad real.
		int n = clamp(ao_muestras, 4, 64);
		float occ = 0.0;
		for (int i = 0; i < n; i++) {
			vec3 sp = P + (TBN * muestra_kernel(i, n)) * ao_radio;
			vec4 off = PROJECTION_MATRIX * vec4(sp, 1.0);
			vec2 suv = (off.xy / off.w) * 0.5 + 0.5;
			if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) { continue; }
			vec3 escena = reconstruir(suv, ip);
			float rango = smoothstep(0.0, 1.0, ao_radio / max(abs(P.z - escena.z), 1e-4));
			if (escena.z >= sp.z + ao_sesgo) { occ += rango; }
		}
		float oscuridad = clamp(occ / float(n) * ao_intensidad, 0.0, 1.0);

		if (ver_mapa) {
			ALBEDO = vec3(1.0 - oscuridad);
			ALPHA = 1.0;
		} else {
			// Líneas ancladas en el MUNDO (triplanar), las mismas que usa el
			// cel shading del mundo en las sombras: los dos rayados coinciden.
			vec3 wp = (INV_VIEW_MATRIX * vec4(P, 1.0)).xyz;
			vec3 wn = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz);
			vec3 an = abs(wn);
			vec2 uv = wp.xy;
			if (an.x >= an.y && an.x >= an.z) { uv = wp.zy; }
			else if (an.y >= an.z) { uv = wp.xz; }

			float salto = 0.0;
			if (redibujos_por_segundo > 0.0) {
				salto = azar(vec2(floor(TIME * redibujos_por_segundo), 3.7)) * vibracion;
			}
			float ang = radians(angulo_grados);
			vec4 r1 = preparar_rayado(uv, ang, lineas_por_metro, 0.0, salto);
			vec4 r2 = preparar_rayado(uv, ang + radians(88.0), lineas_por_metro * 0.92, 41.0, salto);
			vec4 r3 = preparar_rayado(uv, ang + radians(37.0), lineas_por_metro * 1.55, 97.0, salto);

			ALBEDO = color_tinta.rgb;
			ALPHA = tinta_total(r1, r2, r3, oscuridad) * opacidad * color_tinta.a;
		}
	}
}
"""
