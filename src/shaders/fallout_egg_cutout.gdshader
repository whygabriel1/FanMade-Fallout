shader_type canvas_item;
// Efecto "gEgg" auténtico de Fallout 1/2 (fallout2-ce/src/object.cc L262).
// Recorta un óvalo translúcido alrededor del jugador cuando camina detrás de muros o techos.

uniform vec2 player_world_pos = vec2(-99999.0, -99999.0);
uniform vec2 egg_offset = vec2(0.0, -48.0);
uniform vec2 egg_radius = vec2(74.0, 58.0);
uniform float egg_strength : hint_range(0.0, 1.0) = 0.0;
uniform float edge_softness : hint_range(0.05, 0.9) = 0.42;
uniform float min_alpha : hint_range(0.0, 0.5) = 0.06;
uniform bool is_roof = false;
uniform float wall_depth_bias = 4.0;

varying vec2 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tex = COLOR;
	if (egg_strength <= 0.001 || tex.a <= 0.01) {
		COLOR = tex;
	} else {
		// No recortar muros cuya base está detrás (al norte) de los pies del jugador.
		bool behind_player = false;
		if (!is_roof) {
			float px_to_bottom = (1.0 - UV.y) / max(TEXTURE_PIXEL_SIZE.y, 0.0001);
			// Ajuste medio de la pendiente ±0.45 en tiles 160px (~36px desde la esquina baja)
			float wall_base_y = v_world_pos.y + px_to_bottom - 36.0;
			behind_player = (wall_base_y <= player_world_pos.y + wall_depth_bias);
		}
		if (behind_player) {
			COLOR = tex;
		} else {
			vec2 center = player_world_pos + egg_offset;
			vec2 d = (v_world_pos - center) / max(egg_radius, vec2(1.0));
			float dist = length(d);

			// Transición ovalada suave con micro-dithering 2x2 estilo Interplay 1998
			float mask = smoothstep(1.0 - edge_softness, 1.0, dist);
			ivec2 p = ivec2(mod(FRAGCOORD.xy, 2.0));
			float bayer = (p.x == 0 && p.y == 0) ? 0.0 : ((p.x == 1 && p.y == 1) ? 0.25 : ((p.x == 1) ? 0.5 : 0.75));
			float dither_mask = clamp(mask + (bayer - 0.375) * 0.14, 0.0, 1.0);

			float target_a = mix(min_alpha, 1.0, dither_mask);
			tex.a *= mix(1.0, target_a, egg_strength);
			COLOR = tex;
		}
	}
}

