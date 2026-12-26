shader_type sky;
// Unity's "RenderFX/Skybox": six pictures round the camera. The level's Z is
// mirrored from Unity's, so the front picture (Unity +Z) is towards -Z here.
// The sun goes across it (TimeOfDay); the one painted on the upper picture is
// covered with the clouds beside it.

uniform sampler2D front : source_color, repeat_disable, filter_linear;
uniform sampler2D back : source_color, repeat_disable, filter_linear;
uniform sampler2D left : source_color, repeat_disable, filter_linear;
uniform sampler2D right : source_color, repeat_disable, filter_linear;
uniform sampler2D up : source_color, repeat_disable, filter_linear;
uniform sampler2D down : source_color, repeat_disable, filter_linear;

uniform vec3 sun = vec3(0.0, 1.0, 0.0); // where it is
uniform vec3 sun_color = vec3(1.0);

const float SUN_SIZE = 0.045; // radians from its middle to its edge
const vec2 PAINTED_SUN = vec2(0.474, 0.583); // on the upper picture

// `p`: right and up on the picture, -1 to 1.
vec3 look(sampler2D face, vec2 p) {
	return textureLod(face, vec2(p.x, -p.y) * 0.5 + 0.5, 0.0).rgb;
}

vec3 look_up(vec2 p) {
	float off = distance(vec2(p.x, -p.y) * 0.5 + 0.5, PAINTED_SUN);
	return mix(look(up, p + vec2(0.0, -0.24)), look(up, p), smoothstep(0.035, 0.06, off));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 a = abs(d);
	if (a.y >= a.x && a.y >= a.z) {
		COLOR = d.y > 0.0 ? look_up(vec2(d.x, d.z) / a.y) : look(down, vec2(d.x, -d.z) / a.y);
	} else if (a.x >= a.z) {
		COLOR = d.x > 0.0 ? look(left, vec2(d.z, d.y) / a.x) : look(right, vec2(-d.z, d.y) / a.x);
	} else {
		COLOR = d.z < 0.0 ? look(front, vec2(d.x, d.y) / a.z) : look(back, vec2(-d.x, d.y) / a.z);
	}
	float off = acos(clamp(dot(d, sun), -1.0, 1.0));
	float disc = 1.0 - smoothstep(SUN_SIZE * 0.7, SUN_SIZE, off);
	float glow = 0.5 * exp(-off * 25.0) + 0.25 * exp(-off * 5.0) * smoothstep(-0.3, 0.1, sun.y);
	float above = smoothstep(-0.01, 0.01, d.y);
	COLOR = mix(COLOR, sun_color, disc * above) + sun_color * glow * above;
}
