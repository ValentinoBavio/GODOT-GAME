// ─────────────────────────────────────────────────────────────────────────────
// CORSO · Shading de personaje: color + manchas + rayado (crosshatch), TODO EN UNO
// ─────────────────────────────────────────────────────────────────────────────
// Reemplaza al material tradicional de cada pieza del personaje (cabeza, torso,
// instrumento...). Antes eran tres capas de geometría (base, media y exterior);
// ahora es un solo pase sobre la misma malla, en este orden:
//
//   1. COLOR   el albedo / textura del material original, sombreado en bandas
//              (o liso, según "plano").
//   2. MANCHAS (opcional) manchas de ruido que mutan, mezcladas sobre el color
//              con modos tipo programa de dibujo. Es la vieja "capa media".
//   3. RAYADO  trazos de tinta según la OSCURIDAD de cada punto (0 a 1):
//                0.0  de cara a la luz           → sin trazo
//                0.5  el borde entre luz y sombra
//                1.0  el punto opuesto a la luz  → lo más cargado
//              Es la vieja "capa exterior".
//
// La luz es la REAL de la escena (luces en tiempo real, con sus sombras).
// Sin ninguna luz encima, la pieza queda en su oscuridad máxima.
//
// Los trazos están anclados al centro de cada pieza en pantalla: se ven como
// dibujados sobre papel, pero acompañan a la pieza cuando se mueve.
//
// Cómo se usa: NO hace falta asignarlo a mano. El autoload EstiloGrafico lo pone
// solo en todo lo que esté en el grupo "personajes" (copiando el color y la
// textura del material que vino del .glb). Si igual querés usarlo a mano:
// Nuevo ShaderMaterial → Shader = este archivo → cargá la textura en
// "Albedo Texture".
//
// Además marca los píxeles del personaje en el stencil (valor 1), así el
// CrosshatchEntorno no le dibuja encima el rayado de los rincones.
// ─────────────────────────────────────────────────────────────────────────────
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, ambient_light_disabled;
// Marca al personaje para que el rayado de entorno (post-proceso) lo saltee.
// Si cambiás este 1, cambiá también STENCIL_PERSONAJES en crosshatch_entorno.gd.
stencil_mode write, compare_always, 1;

group_uniforms Color;
// Estos cuatro los copia solo el EstiloGrafico desde el material original.
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 uv1_scale = vec3(1.0);
uniform vec3 uv1_offset = vec3(0.0);
uniform bool use_vertex_color = false;

group_uniforms Sombreado_del_color;
// 0 = el color se sombrea con la luz (en bandas); 1 = color liso, sin sombreado
// (todo el volumen lo dibuja el rayado).
uniform float plano : hint_range(0.0, 1.0) = 0.4;
// Escalones de luz entre la sombra y la luz plena. 1 = dos tonos (luz/sombra).
uniform int bandas : hint_range(1, 6) = 2;
// Dureza del borde entre escalones. 0 = corte duro; 0.1 = suave.
uniform float suavidad_borde : hint_range(0.0, 0.2) = 0.02;
// Color que se multiplica por el albedo en la parte en sombra.
uniform vec4 color_sombra : source_color = vec4(0.55, 0.55, 0.72, 1.0);
// Cuánta luz hace falta para llegar al color pleno. Más alto = se ilumina más fácil.
uniform float brillo_luz : hint_range(0.1, 4.0) = 1.3;

group_uniforms Manchas;
// Prende las manchas de ruido (la vieja capa media). Apagadas no cuestan nada.
uniform bool manchas_activas = false;
// Cómo se combinan las manchas con el color de la pieza:
//   Normal      = se apoyan encima.
//   Multiplicar = oscurecen (usar con color oscuro = tinta aguada).
//   Trama       = aclaran (como "screen": blanco sobre color = brillo).
//   Superponer  = suben el contraste (overlay).
//   Luz suave   = como superponer pero más sutil.
uniform int modo_mezcla_manchas : hint_enum("Normal", "Multiplicar", "Trama", "Superponer", "Luz suave") = 0;
uniform vec4 color_manchas : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Opacidad de las manchas. Es POR PIEZA: se puede cambiar por código en cada
// malla con  malla.set_instance_shader_parameter("opacidad_manchas", 0.5).
instance uniform float opacidad_manchas : hint_range(0.0, 1.0) = 0.8;
// Cantidad de manchas por metro (más alto = manchas más chicas).
uniform float escala_manchas : hint_range(0.1, 20.0) = 3.6;
// Cuánta superficie queda cubierta.
uniform float cobertura_manchas : hint_range(0.0, 1.0) = 0.42;
// Borde de las manchas: 0 = recortado (duro); más alto = difuso.
uniform float suavidad_manchas : hint_range(0.0, 1.0) = 0.0;
// Irregularidad del contorno: 0 = manchas redondeadas; 1 = contorno muy quebrado.
uniform float detalle_manchas : hint_range(0.0, 1.0) = 0.25;
// Contraste del recorte: 0 = como está; 1 = bordes más tajantes.
uniform float contraste_manchas : hint_range(0.0, 1.0) = 0.0;
// Grano fino tipo papel sobre las manchas. 0 = liso; 1 = muy granulado.
uniform float grano_manchas : hint_range(0.0, 1.0) = 0.0;
// Tamaño del grano (más alto = grano más fino).
uniform float escala_grano_manchas : hint_range(10.0, 300.0) = 120.0;
// "Cuadros por segundo" de la animación de las manchas: avanza a saltos, como un
// dibujo animado a mano. 0 = fluido.
uniform float cuadros_por_segundo_manchas : hint_range(0.0, 24.0) = 0.0;
// Deriva del ruido, en metros por segundo.
uniform vec3 desplazamiento_manchas = vec3(0.04, 0.07, 0.03);
// Qué tan rápido cambian de forma las manchas.
uniform float velocidad_mutacion_manchas : hint_range(0.0, 3.0) = 0.4;
// Cuánto se deforman al mutar.
uniform float deformacion_manchas : hint_range(0.0, 3.0) = 1.3;
// Ancho de un aro (del color de las manchas, borde duro) en la silueta. 0 = sin aro.
uniform float aro_de_silueta : hint_range(0.0, 1.0) = 0.0;

group_uniforms Tinta;
uniform vec4 color_tinta : source_color = vec4(0.06, 0.06, 0.08, 1.0);
uniform float opacidad : hint_range(0.0, 1.0) = 0.92;

group_uniforms Luz;
// Sube o baja cuánta luz "siente" el lado iluminado (para el rayado).
uniform float sensibilidad_luz : hint_range(0.05, 8.0) = 1.0;
// Luz de base que se resta a la oscuridad en todos lados.
uniform float luz_minima : hint_range(0.0, 1.0) = 0.0;
// Suaviza el paso de luz a sombra en piezas de caras planas (cubos, triángulos):
// 0 = cada cara tiene una sola luz (corte duro en las aristas);
// 1 = la pieza se ilumina como si fuera una esfera (degradado continuo).
uniform float redondeo_de_luz : hint_range(0.0, 1.0) = 0.65;
// Oscuridad de una sombra proyectada sobre una cara que mira a la luz.
uniform float oscuridad_de_sombra_proyectada : hint_range(0.0, 1.0) = 0.6;

group_uniforms Bandas_de_oscuridad;
// A partir de qué oscuridad (0–1) aparece cada rayado.
uniform float inicio_rayado_1 : hint_range(0.0, 1.0) = 0.3;
uniform float inicio_rayado_2 : hint_range(0.0, 1.0) = 0.55;
uniform float inicio_rayado_3 : hint_range(0.0, 1.0) = 0.8;
// Qué tan gradual es la aparición de cada rayado (0 = bandas bien marcadas).
uniform float suavidad_de_bandas : hint_range(0.0, 0.5) = 0.1;
// Curva del degradado: menos de 1 = oscurece antes; más de 1 = reserva lo cargado para el final.
uniform float curva_de_oscuridad : hint_range(0.2, 4.0) = 1.0;

group_uniforms Grosor;
// Grosor de las líneas donde empieza el rayado (fracción del espacio entre líneas).
uniform float grosor : hint_range(0.02, 0.9) = 0.14;
// Grosor de las líneas en el punto más oscuro.
uniform float grosor_en_lo_mas_oscuro : hint_range(0.02, 0.95) = 0.5;
// Cómo crece el grosor entre uno y otro: 1 = parejo; más de 1 = engrosa recién al final.
uniform float curva_de_grosor : hint_range(0.2, 4.0) = 1.4;

group_uniforms Trazo;
uniform float lineas_por_metro : hint_range(2.0, 120.0) = 30.0;
uniform float angulo_grados : hint_range(-90.0, 90.0) = 40.0;
// Ondulación de las líneas, como dibujadas a mano.
uniform float temblor : hint_range(0.0, 2.0) = 0.6;
// Variación del grosor a lo largo de cada línea, como la presión de un lápiz.
uniform float presion_irregular : hint_range(0.0, 1.0) = 0.6;
// Cuánto se cortan las líneas en trazos sueltos al aparecer.
uniform float trazo_cortado : hint_range(0.0, 1.0) = 0.6;

group_uniforms Vibracion;
// El dibujo "se redibuja" varias veces por segundo, como una animación a mano. 0 = quieto.
uniform float redibujos_por_segundo : hint_range(0.0, 24.0) = 5.0;
uniform float vibracion : hint_range(0.0, 1.0) = 0.25;
group_uniforms;

varying vec3 v_origen;       // Centro de la pieza, en espacio de cámara.
varying vec3 v_posicion;     // Posición en la pieza, en metros (para las manchas).
varying vec3 v_normal_luz;   // Normal usada para la luz (mezcla de la cara y la "redondeada").
varying vec3 v_franja;       // Por rayado: distancia al centro de la línea (0 = centro, 1 = entre líneas).
varying vec3 v_borde;        // Por rayado: ancho del suavizado (antialias).
varying vec3 v_azar;         // Por rayado: número al azar de cada trazo (para cortarlos).
varying vec3 v_presion;      // Por rayado: "presión del lápiz" en ese punto (0–1).
varying vec3 v_color;        // Color de la pieza en ese punto (albedo × textura).
varying float v_mancha;      // Cuánto cubren las manchas ese punto (0–1).
varying vec3 v_sin_luz;      // Color final si ninguna luz toca el punto (va en EMISSION).

// ─── Ruido ──────────────────────────────────────────────────────────────────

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

float azar3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(azar3(i), azar3(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(azar3(i + vec3(0.0, 1.0, 0.0)), azar3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(azar3(i + vec3(0.0, 0.0, 1.0)), azar3(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(azar3(i + vec3(0.0, 1.0, 1.0)), azar3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

// Manchas grandes, con detalle fino encima según "detalle_manchas".
float ruido_fractal(vec3 p) {
	float fino = ruido3(p * 2.03 + 11.5) * 0.67 + ruido3(p * 4.01 + 27.1) * 0.33;
	return mix(ruido3(p), fino, detalle_manchas * 0.6);
}

// ─── Manchas ────────────────────────────────────────────────────────────────

// Mezcla el color de la mancha (m) con el de abajo (b) según el modo elegido.
vec3 mezclar(vec3 b, vec3 m) {
	if (modo_mezcla_manchas == 1) {           // Multiplicar
		return b * m;
	} else if (modo_mezcla_manchas == 2) {    // Trama (screen)
		return 1.0 - (1.0 - b) * (1.0 - m);
	} else if (modo_mezcla_manchas == 3) {    // Superponer (overlay)
		return mix(2.0 * b * m, 1.0 - 2.0 * (1.0 - b) * (1.0 - m), step(0.5, b));
	} else if (modo_mezcla_manchas == 4) {    // Luz suave (soft light, fórmula Pegtop)
		return (1.0 - 2.0 * m) * b * b + 2.0 * m * b;
	}
	return m;                                  // Normal
}

// Cobertura de las manchas (0–1) en este punto. Solo se llama desde fragment().
float calcular_manchas(vec3 normal, vec3 vista, float reloj) {
	float tiempo = cuadros_por_segundo_manchas > 0.0
			? floor(reloj * cuadros_por_segundo_manchas) / cuadros_por_segundo_manchas
			: reloj;
	vec3 p = v_posicion * escala_manchas + desplazamiento_manchas * escala_manchas * tiempo;
	// Mutación: un segundo ruido, que cambia con el tiempo, deforma al primero.
	float t = tiempo * velocidad_mutacion_manchas;
	vec3 torsion = vec3(
		ruido3(p * 0.6 + vec3(t, 0.0, 13.0)),
		ruido3(p * 0.6 + vec3(7.0, t, 0.0)),
		ruido3(p * 0.6 + vec3(0.0, 29.0, t))) - 0.5;
	float n = ruido_fractal(p + torsion * deformacion_manchas);

	// Recorte duro: el borde solo se suaviza lo que mide un píxel (para que no se vea dentado).
	float limite = mix(0.78, 0.22, cobertura_manchas);
	float medio_borde = max(suavidad_manchas * 0.25, fwidth(n) * 0.75);
	float mancha = smoothstep(limite - medio_borde, limite + medio_borde, n);
	mancha = clamp((mancha - 0.5) * (1.0 + contraste_manchas * 4.0) + 0.5, 0.0, 1.0);

	// Grano tipo papel (también salta con los cuadros).
	if (grano_manchas > 0.0) {
		float semilla_grano = floor(tiempo * max(cuadros_por_segundo_manchas, 8.0));
		float g = azar3(floor(v_posicion * escala_grano_manchas) + semilla_grano);
		mancha *= 1.0 - grano_manchas * (1.0 - g);
	}

	float canto = 1.0 - clamp(dot(normal, vista), 0.0, 1.0);
	float aro = aro_de_silueta > 0.0
			? smoothstep(-fwidth(canto), fwidth(canto), canto - (1.0 - aro_de_silueta)) : 0.0;
	return max(mancha, aro) * opacidad_manchas * color_manchas.a;
}

// ─── Rayado ─────────────────────────────────────────────────────────────────

// Prepara un rayado: devuelve (distancia a la línea, suavizado, azar del trazo, presión).
vec4 preparar_rayado(vec2 uv, float angulo, float frecuencia, float semilla, float salto) {
	vec2 a_lo_largo = vec2(cos(angulo), sin(angulo));
	vec2 a_traves = vec2(-a_lo_largo.y, a_lo_largo.x);
	float largo = dot(uv, a_lo_largo);
	float u = dot(uv, a_traves) * frecuencia;
	// Ondulación: la línea no es perfectamente recta.
	u += (ruido(uv * 2.3 + semilla + salto * 7.0) - 0.5) * temblor * 1.6;
	u += (ruido(uv * 9.0 + semilla * 1.3 + salto * 11.0) - 0.5) * temblor * 0.5;
	float linea = floor(u);
	float franja = abs(fract(u) - 0.5) * 2.0;
	float trazo = ruido(vec2(largo * 3.1 + salto * 5.0, linea * 13.7 + semilla));
	float presion = ruido(vec2(largo * 7.0 + salto * 9.0, linea * 5.1 + semilla));
	return vec4(franja, fwidth(u) * 2.0, trazo, presion);
}

// Tinta (0–1) de un rayado.
//   presencia: cuánto corresponde que aparezca este rayado (0–1).
//   ancho: grosor de línea que toca según la oscuridad.
float tinta_de_rayado(float franja, float borde, float trazo, float presion, float presencia, float ancho) {
	if (presencia <= 0.001) {
		return 0.0;
	}
	ancho *= mix(1.0, 0.35 + presion * 1.1, presion_irregular);
	float linea = 1.0 - smoothstep(ancho - borde, ancho + borde, franja);
	// De lejos las líneas son más finas que un píxel: se pasa a un gris parejo (sin moiré).
	linea = mix(linea, clamp(ancho, 0.0, 1.0), smoothstep(0.9, 2.2, borde));
	// Trazos cortados: con poca presencia solo se dibujan algunos tramos.
	float limite = mix(1.25, presencia * 1.25, trazo_cortado);
	float visible = 1.0 - smoothstep(limite - 0.18, limite, trazo);
	return linea * visible * smoothstep(0.0, 0.2, presencia);
}

float presencia_de_banda(float inicio, float oscuridad) {
	return smoothstep(inicio - suavidad_de_bandas - 0.001, inicio + suavidad_de_bandas + 0.001, oscuridad);
}

// Tinta total para una oscuridad dada (0 = plena luz, 1 = punto más oscuro).
float tinta_total(float oscuridad) {
	oscuridad = pow(clamp(oscuridad, 0.0, 1.0), curva_de_oscuridad);
	// El grosor crece desde donde empieza el primer rayado hasta el punto más oscuro.
	float avance = clamp((oscuridad - inicio_rayado_1) / max(1.0 - inicio_rayado_1, 0.001), 0.0, 1.0);
	float ancho = mix(grosor, grosor_en_lo_mas_oscuro, pow(avance, curva_de_grosor));
	float t1 = tinta_de_rayado(v_franja.x, v_borde.x, v_azar.x, v_presion.x, presencia_de_banda(inicio_rayado_1, oscuridad), ancho);
	float t2 = tinta_de_rayado(v_franja.y, v_borde.y, v_azar.y, v_presion.y, presencia_de_banda(inicio_rayado_2, oscuridad), ancho);
	float t3 = tinta_de_rayado(v_franja.z, v_borde.z, v_azar.z, v_presion.z, presencia_de_banda(inicio_rayado_3, oscuridad), ancho);
	return 1.0 - (1.0 - t1) * (1.0 - t2) * (1.0 - t3);
}

// ─── Composición ────────────────────────────────────────────────────────────

// Escalón de luz (0–1) para el color, a partir de la luz recibida (0–1).
float cuantizar(float l) {
	float n = float(max(bandas, 1));
	float x = clamp(l, 0.0, 1.0) * n;
	float w = clamp(suavidad_borde * n * 2.0, 0.001, 0.49);
	float nivel = floor(x) + smoothstep(0.5 - w, 0.5 + w, fract(x));
	return clamp(nivel / n, 0.0, 1.0);
}

// Color final de la pieza:
//   luz_color: luz recibida, para las bandas del color (0–1).
//   oscuridad: para el rayado (0 = plena luz, 1 = punto más oscuro).
vec3 componer(float luz_color, float oscuridad) {
	// 1. Color sombreado en bandas (o liso, según "plano").
	vec3 sombra = v_color * color_sombra.rgb;
	vec3 c = mix(mix(sombra, v_color, cuantizar(luz_color)), v_color, plano);
	// 2. Manchas encima del color.
	if (manchas_activas) {
		c = mix(c, mezclar(c, color_manchas.rgb), clamp(v_mancha, 0.0, 1.0));
	}
	// 3. Tinta del rayado encima de todo.
	float a = tinta_total(oscuridad) * opacidad * color_tinta.a;
	return mix(c, color_tinta.rgb, a);
}

void vertex() {
	UV = UV * uv1_scale.xy + uv1_offset.xy;
	v_origen = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// La escala del nodo se compensa: las manchas miden lo mismo en cualquier figura.
	v_posicion = VERTEX * length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	vec4 col = albedo_color * texture(albedo_texture, UV);
	if (use_vertex_color) {
		col *= COLOR;
	}
	v_color = col.rgb;

	v_mancha = 0.0;
	if (manchas_activas) {
		v_mancha = calcular_manchas(NORMAL, VIEW, TIME);
	}

	// Posición del píxel proyectada al plano de la pieza, en metros desde su centro.
	vec2 uv = VERTEX.xy * (v_origen.z / VERTEX.z) - v_origen.xy;

	// "Redibujo": cada tanto el trazo cambia apenas, como en una animación hecha a mano.
	float salto = 0.0;
	if (redibujos_por_segundo > 0.0) {
		salto = azar(vec2(floor(TIME * redibujos_por_segundo), 3.7)) * vibracion;
	}

	float angulo = radians(angulo_grados);
	vec4 r1 = preparar_rayado(uv, angulo, lineas_por_metro, 0.0, salto);
	vec4 r2 = preparar_rayado(uv, angulo + radians(88.0), lineas_por_metro * 0.92, 41.0, salto);
	vec4 r3 = preparar_rayado(uv, angulo + radians(37.0), lineas_por_metro * 1.55, 97.0, salto);
	v_franja = vec3(r1.x, r2.x, r3.x);
	v_borde = vec3(r1.y, r2.y, r3.y);
	v_azar = vec3(r1.z, r2.z, r3.z);
	v_presion = vec3(r1.w, r2.w, r3.w);

	// Normal para la luz: la de la cara, mezclada con la que tendría una esfera
	// centrada en la pieza. Eso hace que el degradado cruce las caras planas.
	vec3 desde_el_centro = VERTEX - v_origen;
	vec3 redonda = length(desde_el_centro) > 0.0001 ? normalize(desde_el_centro) : NORMAL;
	v_normal_luz = normalize(mix(NORMAL, redonda, redondeo_de_luz));

	// Todo el color sale de EMISSION + SPECULAR_LIGHT (que arma light()).
	// ALBEDO queda en negro: así DIFFUSE_LIGHT sirve para acumular la luz de cada lámpara.
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	// Valor por defecto: si ninguna luz toca la pieza, oscuridad máxima.
	v_sin_luz = componer(0.0, 1.0 - luz_minima);
	EMISSION = v_sin_luz;
}

void light() {
	// Esta función corre UNA VEZ POR LUZ que toca la pieza (sol, Omni, Spot, Area).
	// Qué tan de frente (+1) o de espaldas (-1) está este punto respecto de la luz.
	float frente = dot(v_normal_luz, LIGHT);
	// Potencia de la luz (LIGHT_COLOR ya viene multiplicado por PI).
	float fuerza = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b));

	// Cuánta luz recibe el lado iluminado. Las luces de área iluminan más parejo.
	float recibido = max(frente, 0.0) * fuerza;
	if (LIGHT_IS_AREA) {
		recibido = fuerza;
	}

	// Se acumula entre lámparas (ALBEDO es negro: no se ve):
	//   .r = luz recibida en el lado iluminado, ya con sombra y distancia (suma de todas);
	//   .g = qué tan lejos del punto opuesto a la luz está (la lámpara más favorable);
	//   .b = cuánta de esa luz llegaría sin la sombra proyectada.
	DIFFUSE_LIGHT.r += recibido * ATTENUATION;
	DIFFUSE_LIGHT.g = max(DIFFUSE_LIGHT.g, clamp(frente + 1.0, 0.0, 1.0) * clamp(fuerza, 0.0, 1.0));
	DIFFUSE_LIGHT.b += recibido;

	// Lado iluminado: 0 (de cara a la luz) a 0.5 (borde). Lado en sombra: 0.5 a 1 (punto opuesto).
	float luz = clamp(DIFFUSE_LIGHT.r * sensibilidad_luz, 0.0, 1.0);
	float oscuridad = 1.0 - 0.5 * DIFFUSE_LIGHT.g - 0.5 * luz;
	// Sombra proyectada sobre una cara que mira a la luz: al menos esta oscuridad.
	float sin_sombra = clamp(DIFFUSE_LIGHT.b * sensibilidad_luz, 0.0, 1.0);
	float tapada = clamp((sin_sombra - luz) / max(sin_sombra, 0.001), 0.0, 1.0) * step(0.02, sin_sombra);
	oscuridad = max(oscuridad, oscuridad_de_sombra_proyectada * tapada);

	// Luz para las bandas del color: una luz de energía 1, de frente, da el color pleno.
	float luz_color = clamp(DIFFUSE_LIGHT.r * brillo_luz / PI, 0.0, 1.0);

	// Se recalcula todo con lo acumulado hasta ahora; la última lámpara deja el
	// resultado final. Se resta lo que ya puso EMISSION (el caso "sin luz").
	SPECULAR_LIGHT = componer(luz_color, oscuridad - luz_minima) - v_sin_luz;
}
