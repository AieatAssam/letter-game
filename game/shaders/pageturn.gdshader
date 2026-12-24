shader_type canvas_item;
// the old page curls over to the left on a cylinder
uniform float p : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.0;
uniform float r = 0.11;
vec3 backside(vec2 uv, sampler2D t) { vec3 c = texture(t, clamp(uv, vec2(0.0), vec2(1.0))).rgb; return mix(vec3(0.985, 0.95, 0.875), c, 0.10); }
void fragment() {
	vec2 q = vec2(UV.x * aspect, UV.y);
	float W = aspect;
	float slant = (UV.y - 0.5) * 0.22 * sin(p * PI);
	float xf = mix(W + 0.02, -PI * r - W * 0.12, p) + slant;
	float d = q.x - xf;
	vec4 o = vec4(0.0);
	if (d > r) {
		o = vec4(0.12, 0.05, 0.08, 0.42 * exp(-(d - r) * 11.0) * smoothstep(0.0, 0.08, p) * smoothstep(1.0, .86, p));
	} else {
		float th = d > 0.0 ? asin(d / r) : 0.0;
		float ub = d > 0.0 ? xf + (PI - th) * r : xf + PI * r - d;
		float uf = d > 0.0 ? xf + th * r : q.x;
		if (ub <= W && ub >= 0.0) {
			vec3 c = backside(vec2(ub / W, UV.y), TEXTURE);
			float sh = d > 0.0 ? mix(0.72, 1.02, sqrt(1.0 - d / r)) : mix(1.0, .90, smoothstep(-0.25, 0.0, -abs(d)));
			o = vec4(c * sh, 1.0);
		} else if (uf <= W) {
			vec3 c = texture(TEXTURE, vec2(uf / W, UV.y)).rgb;
			float edge = xf + PI * r - W;   // how far the turned page reaches
			float under = d <= 0.0 ? exp(-max(0.0, (xf + PI * r - W) - q.x + 0.0) * 9.0) : 1.0;
			o = vec4(c * (d > 0.0 ? mix(1.0, 0.7, d / r) : 1.0 - .28 * under * step(0.0, edge)), 1.0);
		}
	}
	COLOR = o;
}
