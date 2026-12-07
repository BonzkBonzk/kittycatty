shader_type canvas_item;
// Coat colours for every cat picture, without redrawing (fat / medium / thin and colour variants share the art).
// The art has three paints: cream fur fill, the orange rope outline (with lighter / darker beads), and pink inner ears.
// Each pixel is split into "how much outline" (t) and "how much pink" (p); the outline keeps its bead
// light/dark pattern relative to its average colour, so the rope texture survives a recolour.
uniform bool enabled = false;
uniform vec3 fill_col : source_color = vec3(0.992, 0.941, 0.862);   // the art's own cream
uniform vec3 line_col : source_color = vec3(0.749, 0.384, 0.110);   // the art's own average outline
uniform vec3 ear_col : source_color = vec3(0.961, 0.702, 0.765);    // the art's own inner ear

const vec3 ART_FILL = vec3(0.992, 0.941, 0.862);
const vec3 ART_LINE = vec3(0.749, 0.384, 0.110);
const vec3 ART_EAR = vec3(0.961, 0.702, 0.765);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (enabled) {
		float t = clamp(((c.r - c.b) - 0.16) / 0.45, 0.0, 1.0);
		float p = smoothstep(0.0, 0.08, c.b - c.g + 0.02) * (1.0 - t);
		float lum = dot(c.rgb, vec3(0.3, 0.55, 0.15));
		float line_lum = dot(ART_LINE, vec3(0.3, 0.55, 0.15));
		vec3 line = line_col * clamp(lum / line_lum, 0.4, 1.8);
		vec3 base = mix(fill_col * (lum / dot(ART_FILL, vec3(0.3, 0.55, 0.15))), line, t);
		c.rgb = mix(base, ear_col * (lum / dot(ART_EAR, vec3(0.3, 0.55, 0.15))), p);
	}
	COLOR = c * COLOR;
}
