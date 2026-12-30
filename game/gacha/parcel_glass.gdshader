shader_type canvas_item;
render_mode unshaded;

uniform float side = 1.0;
uniform float time_sec = 0.0;
uniform vec4 rim_color : source_color = vec4(0.57, 0.83, 0.97, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float edge = 1.0 - smoothstep(0.982, 1.0, radius);
	// The two moulded hemispheres lock along the slightly bowed vertical seam.
	float seam = p.x + 0.12 * (1.0 - p.y * p.y);
	float half_mask = smoothstep(-0.012, 0.012, side * seam);
	float depth = sqrt(max(0.0, 1.0 - dot(p, p)));
	vec3 n = vec3(p, depth);
	float fresnel = pow(1.0 - depth, 2.15);
	float rolled_edge = smoothstep(0.927, 0.945, radius) * (1.0 - smoothstep(0.960, 0.975, radius));
	float gasket = (1.0 - smoothstep(0.003, 0.018, abs(seam))) * smoothstep(0.42, 0.88, radius);
	vec3 lamp = normalize(vec3(-0.58 + 0.04 * sin(time_sec * 2.1), -0.94, 0.74));
	float glint = pow(max(dot(n, lamp), 0.0), 47.0);
	vec2 lamp_uv = vec2((p.x + 0.54 + 0.13 * p.y) / 0.105, (p.y + 0.39) / 0.30);
	vec2 rim_uv = vec2((p.x - 0.64) / 0.043, (p.y - 0.16) / 0.22);
	float reflection = exp(-dot(lamp_uv, lamp_uv));
	float lower_reflection = exp(-dot(rim_uv, rim_uv));
	float specular = clamp(glint + reflection * 0.84 + lower_reflection * 0.56, 0.0, 1.0);
	float opacity = clamp(0.065 + fresnel * 0.69 + rolled_edge * 0.23 + gasket * 0.5 + specular, 0.0, 0.96);
	vec3 glass = mix(rim_color.rgb * 0.76, vec3(0.96, 0.985, 0.985), specular + rolled_edge * 0.18);
	COLOR = vec4(glass, COLOR.a * opacity * edge * half_mask);
}
