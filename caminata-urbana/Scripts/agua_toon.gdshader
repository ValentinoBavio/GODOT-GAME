// ╔═══════════════════════════════════════════════════════════════════════════╗
// ║  CORSO · AGUA TOON                                                         ║
// ╠═══════════════════════════════════════════════════════════════════════════╣
// ║  Agua de dibujito: celdas azules planas separadas por líneas blancas de    ║
// ║  espuma (estilo "cáusticas" de caricatura, con un Voronoi animado).        ║
// ║  Opcional: espuma donde el agua toca objetos (orillas, postes, personajes) ║
// ║  y olitas suaves en los vértices.                                          ║
// ║                                                                            ║
// ║  - Usa coordenadas del MUNDO: varios charcos/planos de agua seguidos       ║
// ║    empalman solos, sin costuras.                                           ║
// ║  - Es "unshaded": el color es plano, como en el dibujo. El EstiloGrafico   ║
// ║    no toca los ShaderMaterial propios, así que no lo pisa.                 ║
// ║  - Marca sus píxeles en el stencil (valor 1, igual que los personajes),    ║
// ║    así el rayado de rincones del CrosshatchEntorno no le pasa por encima.  ║
// ╚═══════════════════════════════════════════════════════════════════════════╝
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
stencil_mode write, compare_always, 1;

group_uniforms Colores;
/** Color del centro de cada celda. */
uniform vec4 color_agua : source_color = vec4(0.05, 0.22, 0.95, 1.0);
/** Color de la celda pegado a las líneas (un azul un poco más profundo). */
uniform vec4 color_agua_borde : source_color = vec4(0.0, 0.12, 0.78, 1.0);
/** Color de las líneas de espuma y de la espuma de orilla. */
uniform vec4 color_espuma : source_color = vec4(1.0, 1.0, 1.0, 1.0);
/** 1 = agua opaca (como el dibujo). Bajalo para ver el fondo a través. */
uniform float opacidad : hint_range(0.0, 1.0) = 1.0;

group_uniforms Celdas;
/** Tamaño de cada celda, en metros. Más grande = celdas más grandes. */
uniform float tamano_celda : hint_range(0.1, 20.0) = 2.0;
/** Grosor de las líneas blancas (en fracción de celda). */
uniform float ancho_linea : hint_range(0.0, 0.4) = 0.035;
/** Borde difuso de las líneas. 0 = borde duro, más = más suave. */
uniform float suavidad : hint_range(0.0, 0.2) = 0.025;
/** Redondea las esquinas de las celdas (engorda los cruces de líneas). */
uniform float redondeo : hint_range(0.0, 0.5) = 0.1;
/** Cuánto se ondulan las líneas. 0 = rectas. */
uniform float ondulado : hint_range(0.0, 0.5) = 0.12;
/** Ancho de la franja de azul profundo junto a las líneas. */
uniform float ancho_sombra_borde : hint_range(0.0, 0.5) = 0.16;

group_uniforms Movimiento;
/** Velocidad general de la animación. 0 = quieto. */
uniform float velocidad : hint_range(0.0, 3.0) = 0.6;
/** Cuánto se deforman las celdas al animarse (0 = no se deforman). */
uniform float movimiento_celdas : hint_range(0.0, 1.0) = 0.6;
/** Corriente: hacia dónde se desliza el dibujo (X, Z), en celdas por segundo. */
uniform vec2 corriente = vec2(0.03, 0.015);

group_uniforms Orilla;
/** Espuma blanca donde el agua toca objetos. */
uniform bool espuma_orilla = true;
/** Ancho de esa espuma, en metros. */
uniform float ancho_orilla : hint_range(0.0, 3.0) = 0.25;
/** Borde difuso de la espuma de orilla. */
uniform float suavidad_orilla : hint_range(0.0, 0.5) = 0.04;

group_uniforms Olas;
/** Altura de las olitas en metros. Necesita un plano subdividido. 0 = plano. */
uniform float altura_olas : hint_range(0.0, 0.5) = 0.0;
/** Largo de cada olita, en metros. */
uniform float largo_olas : hint_range(0.5, 20.0) = 4.0;
group_uniforms;

uniform sampler2D tex_profundidad : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 pos_mundo;

// ── utilidades ────────────────────────────────────────────────────────────────
vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Mínimo suave: une los bordes de la celda redondeando las esquinas.
float min_suave(float a, float b, float k) {
	if (k <= 0.0) {
		return min(a, b);
	}
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

// Punto "semilla" de una celda, que se mueve en círculos con el tiempo.
vec2 semilla(vec2 celda, float t) {
	vec2 h = hash2(celda);
	return 0.5 + 0.5 * movimiento_celdas * sin(t + 6.2831 * h);
}

// Distancia al borde de celda más cercano (Voronoi de bordes, al estilo IQ).
float distancia_borde(vec2 x, float t) {
	vec2 n = floor(x);
	vec2 f = fract(x);

	// 1) celda más cercana
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + semilla(n + g, t) - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}

	// 2) distancia a los bordes con las vecinas
	md = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + semilla(n + g, t) - f;
			vec2 dif = r - mr;
			if (dot(dif, dif) > 0.00001) {
				float e = dot(0.5 * (mr + r), normalize(dif));
				md = min_suave(md, e, redondeo);
			}
		}
	}
	return md;
}

// ── vértices: olitas opcionales ──────────────────────────────────────────────
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (altura_olas > 0.0) {
		float k = 6.2831 / largo_olas;
		float t = TIME * velocidad * 1.5;
		float ola = sin(p.x * k + t) * 0.6 + sin(p.z * k * 0.8 - t * 1.3) * 0.4;
		VERTEX.y += ola * altura_olas;
		p.y += ola * altura_olas;
	}
	pos_mundo = p;
}

// ── píxeles ───────────────────────────────────────────────────────────────────
void fragment() {
	float t = TIME * velocidad;
	vec2 uv = pos_mundo.xz / tamano_celda + corriente * TIME;

	// líneas onduladas, no rectas
	uv += ondulado * vec2(sin(uv.y * 2.3 + t * 1.7), cos(uv.x * 2.1 + t * 1.3));

	float d = distancia_borde(uv, t);

	float linea = 1.0 - smoothstep(ancho_linea, ancho_linea + suavidad + 0.0001, d);
	float sombra = 1.0 - smoothstep(ancho_linea, ancho_linea + ancho_sombra_borde + 0.0001, d);

	vec3 color = mix(color_agua.rgb, color_agua_borde.rgb, sombra);
	color = mix(color, color_espuma.rgb, linea);

	// espuma donde el agua toca algo
	if (espuma_orilla && ancho_orilla > 0.0) {
		float z = texture(tex_profundidad, SCREEN_UV).r;
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
		float dist_fondo = -v.z / v.w;
		float dist_agua = -VERTEX.z;
		float hondo = dist_fondo - dist_agua;

		// el borde de la espuma "respira" un poco
		float ruido = sin(pos_mundo.x * 3.1 + t * 2.0) * sin(pos_mundo.z * 3.7 - t * 1.6);
		float ancho = ancho_orilla * (1.0 + 0.3 * ruido);
		float orilla = 1.0 - smoothstep(ancho, ancho + suavidad_orilla + 0.0001, hondo);
		color = mix(color, color_espuma.rgb, orilla);
	}

	ALBEDO = color;
	ALPHA = opacidad;
}
