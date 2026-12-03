// ═════════════════════════════════════════════════════════════════════════════
//  CORSO · Cielo toon dinámico (shader de cielo para Godot 4.x)
//
//  · Degradé celeste saturado (cénit → horizonte con bruma → suelo).
//  · Nubes estilo anime: bordes duros y 3-4 tonos (blanco, lavanda, sombra
//    celeste y brillo amarillo del lado del sol). Se mueven y cambian de forma.
//  · Sol dibujado, que sigue a tu DirectionalLight3D automáticamente.
//  · Ciclo día/atardecer/noche opcional (con estrellas), según la altura del sol.
//
//  No usa texturas: todo se genera con ruido dentro del shader.
//  Se usa en: WorldEnvironment > Environment > Background: Sky > Sky > Sky Material
// ═════════════════════════════════════════════════════════════════════════════
shader_type sky;

// ─── Cielo ───────────────────────────────────────────────────────────────────
group_uniforms Cielo;
/** Color arriba de todo. */
uniform vec3 color_cenit : source_color = vec3(0.10, 0.70, 0.98);
/** Color en el horizonte (la bruma clarita). */
uniform vec3 color_horizonte : source_color = vec3(0.44, 0.78, 1.0);
/** Color debajo del horizonte (lo que se ve si no hay piso). */
uniform vec3 color_suelo : source_color = vec3(0.0, 0.62, 0.99);
/** Qué tan alta llega la bruma del horizonte. */
uniform float altura_bruma : hint_range(0.01, 1.0) = 0.35;
/** Curva del degradé: más alto = el celeste fuerte baja más. */
uniform float curva_degrade : hint_range(0.1, 4.0) = 1.0;

// ─── Nubes ───────────────────────────────────────────────────────────────────
group_uniforms Nubes;
uniform bool nubes_activas = true;
/** Cuánto cielo tapan las nubes. 0 = despejado, 1 = nublado. */
uniform float cobertura : hint_range(0.0, 1.0) = 0.5;
/** Tamaño de las nubes. Más alto = nubes más chicas y numerosas. */
uniform float escala : hint_range(0.1, 8.0) = 3.0;
/** Qué tan recortado es el borde (más alto = más "copos" y bordes irregulares). */
uniform float detalle_borde : hint_range(0.0, 1.0) = 0.55;
/** Qué tan deformadas/estiradas son las formas. */
uniform float deformacion : hint_range(0.0, 2.0) = 0.4;
/** Qué tan nítido es el borde. 0 = durísimo, más alto = más suave. */
uniform float suavidad_borde : hint_range(0.0, 0.05) = 0.002;
/** Dirección del viento (en el plano del cielo). */
uniform vec2 direccion_viento = vec2(1.0, 0.3);
/** Velocidad a la que se desplazan. */
uniform float velocidad : hint_range(0.0, 0.5) = 0.02;
/** Qué tan rápido cambian de forma mientras avanzan. */
uniform float velocidad_cambio : hint_range(0.0, 0.5) = 0.03;
/** Altura del "techo" de nubes: más bajo = se aplastan más contra el horizonte. */
uniform float curvatura : hint_range(0.01, 1.0) = 0.18;
/** Las nubes se desvanecen en la bruma cerca del horizonte. */
uniform float fundido_horizonte : hint_range(0.0, 1.0) = 0.55;

// ─── Colores de nube ─────────────────────────────────────────────────────────
group_uniforms Colores_de_nube;
/** Lado iluminado. */
uniform vec3 nube_luz : source_color = vec3(1.0, 1.0, 1.0);
/** Tono medio (lavanda). */
uniform vec3 nube_media : source_color = vec3(0.93, 0.90, 0.96);
/** Sombra (celeste). */
uniform vec3 nube_sombra : source_color = vec3(0.68, 0.86, 0.98);
/** Brillo cálido en las nubes cercanas al sol. */
uniform vec3 nube_brillo_sol : source_color = vec3(1.0, 0.99, 0.86);
/** Cuánto se nota la sombra. */
uniform float cantidad_sombra : hint_range(0.0, 1.0) = 0.5;
/** Cuánto se nota el lado iluminado. */
uniform float cantidad_luz : hint_range(0.0, 1.0) = 0.5;
/** Qué tan lejos del sol llega el brillo amarillo. */
uniform float alcance_brillo_sol : hint_range(0.0, 1.0) = 0.1;

// ─── Sol ─────────────────────────────────────────────────────────────────────
group_uniforms Sol;
/** Si hay una DirectionalLight3D en la escena, el sol la sigue sola.
	Esta dirección se usa solo si no hay ninguna luz. */
uniform vec3 direccion_sol_manual = vec3(0.3, 0.35, -1.0);
uniform bool dibujar_sol = true;
uniform vec3 color_sol : source_color = vec3(1.0, 0.98, 0.85);
uniform float tamano_sol : hint_range(0.0, 0.3) = 0.025;
/** Halo alrededor del sol (aclara el cielo cerca). */
uniform float halo_sol : hint_range(0.0, 1.0) = 0.12;

// ─── Día / noche ─────────────────────────────────────────────────────────────
group_uniforms Dia_y_noche;
/** Si está activo, los colores cambian según la altura del sol
	(rotá la DirectionalLight3D para que atardezca o anochezca). */
uniform bool ciclo_dia_noche = true;
uniform vec3 noche_cenit : source_color = vec3(0.02, 0.04, 0.16);
uniform vec3 noche_horizonte : source_color = vec3(0.10, 0.14, 0.35);
uniform vec3 color_atardecer : source_color = vec3(1.0, 0.55, 0.35);
uniform vec3 nube_noche : source_color = vec3(0.22, 0.24, 0.45);
uniform float cantidad_estrellas : hint_range(0.0, 1.0) = 0.5;

// ─── Rendimiento ─────────────────────────────────────────────────────────────
group_uniforms Rendimiento;
/** Dibuja las nubes también en los reflejos y la luz ambiente.
	Apagado es más liviano y la luz ambiente queda más pareja. */
uniform bool nubes_en_reflejos = false;
group_uniforms;


// ═══ Ruido ═══════════════════════════════════════════════════════════════════

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Ruido fractal: formas grandes + detalle en el borde.
float fbm(vec2 p, float detalle, int octavas) {
	float v = 0.0;
	float amp = 0.5;
	float peso = 1.0;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < octavas; i++) {
		v += amp * peso * ruido(p);
		p = rot * p * 2.03 + vec2(17.1, 9.3);
		amp *= 0.5;
		if (i >= 1) { peso = detalle; }
	}
	return v;
}

// Densidad de nube en un punto del plano del cielo.
float densidad(vec2 uv, float t, int octavas) {
	vec2 deriva = normalize(direccion_viento + vec2(1e-5)) * velocidad * t;
	// Deformación lenta para que las nubes cambien de forma.
	vec2 q = vec2(
		ruido(uv * 0.6 + vec2(0.0, t * velocidad_cambio)),
		ruido(uv * 0.6 + vec2(5.2, 1.3 - t * velocidad_cambio)));
	return fbm(uv + deriva + q * deformacion, detalle_borde, octavas);
}


// ═══ Cielo ═══════════════════════════════════════════════════════════════════

void sky() {
	vec3 dir = normalize(EYEDIR);

	// Dirección del sol: la DirectionalLight3D si existe; si no, la manual.
	vec3 sol = normalize(direccion_sol_manual);
	vec3 col_luz = vec3(1.0);
	if (LIGHT0_ENABLED) {
		sol = normalize(LIGHT0_DIRECTION);
		col_luz = LIGHT0_COLOR;
	}

	// Momento del día (0 = noche, 1 = día) y cuánto atardecer hay.
	float dia = 1.0;
	float atardecer = 0.0;
	if (ciclo_dia_noche) {
		dia = smoothstep(-0.18, 0.15, sol.y);
		atardecer = smoothstep(-0.25, 0.0, sol.y) * (1.0 - smoothstep(0.02, 0.35, sol.y));
	}

	float cerca_sol = max(dot(dir, sol), 0.0);
	// Hacia qué lado del horizonte está el sol (para teñir solo ese lado al atardecer).
	float lado_sol = pow(max(dot(normalize(dir.xz + vec2(1e-5)), normalize(sol.xz + vec2(1e-5))), 0.0), 2.0);

	vec3 cenit = mix(noche_cenit, color_cenit, dia);
	vec3 horizonte = mix(noche_horizonte, color_horizonte, dia);
	horizonte = mix(horizonte, color_atardecer, atardecer * (0.35 + 0.65 * lado_sol));
	vec3 suelo = mix(noche_horizonte * 0.6, color_suelo, dia);

	// ── Degradé ──
	float alto = max(dir.y, 0.0);
	float t_degrade = pow(clamp(alto / altura_bruma, 0.0, 1.0), curva_degrade);
	t_degrade = smoothstep(0.0, 1.0, t_degrade);
	vec3 cielo = mix(horizonte, cenit, t_degrade);
	// Debajo del horizonte.
	cielo = mix(suelo, cielo, smoothstep(-0.04, 0.0, dir.y));

	// ── Halo del sol ──
	cielo += col_luz * color_sol * pow(cerca_sol, 24.0) * halo_sol * (0.15 + 0.85 * dia) * smoothstep(-0.25, 0.0, sol.y);

	// ── Estrellas ──
	if (ciclo_dia_noche && dia < 1.0 && dir.y > 0.0) {
		vec2 celda_uv = dir.xz / (dir.y + 1.0) * 120.0;
		vec2 celda = floor(celda_uv);
		float h = hash12(celda);
		float umbral = 1.0 - 0.06 * cantidad_estrellas;
		if (h > umbral) {
			vec2 centro = vec2(hash12(celda + 3.1), hash12(celda + 7.7)) * 0.6 + 0.2;
			float d_est = length(fract(celda_uv) - centro);
			float brillo = step(d_est, 0.12) * (0.6 + 0.4 * sin(TIME * 3.0 + h * 50.0));
			cielo += vec3(brillo) * (1.0 - dia) * smoothstep(0.0, 0.15, dir.y);
		}
	}

	// ── Disco del sol (duro, estilo toon) ──
	float disco = 0.0;
	if (dibujar_sol && tamano_sol > 0.0) {
		float borde = cos(tamano_sol);
		disco = smoothstep(borde - 0.0004, borde, dot(dir, sol));
	}
	cielo = mix(cielo, color_sol * max(col_luz, vec3(0.6)) * 1.2, disco);

	// ── Nubes ──
	bool hacer_nubes = nubes_activas && dir.y > 0.0;
	if (AT_CUBEMAP_PASS && !nubes_en_reflejos) {
		hacer_nubes = false;
	}
	if (hacer_nubes) {
		// Proyección sobre un "techo" plano: las nubes se achatan hacia el horizonte.
		vec2 uv = dir.xz / (dir.y + curvatura) * escala;
		float t = TIME;

		float d0 = densidad(uv, t, 5);
		float umbral = mix(0.78, 0.30, cobertura);
		float forma = smoothstep(umbral - suavidad_borde, umbral + suavidad_borde, d0);

		if (forma > 0.0) {
			// Comparamos con la densidad un poco más hacia el sol:
			// si hacia el sol hay menos nube, este borde mira al sol (iluminado).
			// Para la luz usamos una versión "suave" de la nube (sin el detalle fino),
			// así las zonas de luz y sombra quedan como manchas grandes y limpias.
			vec2 hacia_sol = normalize(sol.xz + vec2(1e-5)) * 0.2;
			float d_suave = densidad(uv, t, 2);
			float d_sol = densidad(uv + hacia_sol, t, 2);
			float d_contra = densidad(uv - hacia_sol, t, 2);
			float grosor = d_suave - umbral + 0.08;

			float ilum = (d_suave - d_sol) * 10.0;                     // >0: borde que mira al sol
			float somb = (d_suave - d_contra) * 10.0 + grosor * 2.0;   // >0: lado opuesto / panza gruesa

			// Bandas duras (toon).
			float banda_luz = step(1.0 - cantidad_luz, ilum + 0.5);
			float banda_sombra = step(1.0 - cantidad_sombra, somb - ilum * 0.5) * (1.0 - banda_luz);

			// Las nubes cercanas al sol se ponen amarillas.
			float calidez = smoothstep(1.0 - alcance_brillo_sol, 1.0, cerca_sol);
			vec3 luz = mix(nube_luz, nube_brillo_sol, calidez);

			vec3 c = nube_media;
			c = mix(c, luz, banda_luz);
			c = mix(c, nube_sombra, banda_sombra);

			// Día / atardecer / noche.
			c = mix(nube_noche, c, dia);
			c = mix(c, c * mix(vec3(1.0), color_atardecer * 1.3, 0.8), atardecer * (0.4 + 0.6 * lado_sol) * banda_luz);
			c = mix(c, c * 0.85 + color_atardecer * 0.25, atardecer * (1.0 - banda_luz) * 0.6);

			// Cerca del horizonte se funden en la bruma.
			float fundido = smoothstep(0.0, 0.25, dir.y);
			c = mix(horizonte, c, mix(1.0, fundido, fundido_horizonte));
			float alfa = forma * smoothstep(0.0, 0.03, dir.y);

			cielo = mix(cielo, c, alfa);
		}
	}

	COLOR = cielo;
}
