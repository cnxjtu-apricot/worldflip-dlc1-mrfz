shader_type canvas_item;
render_mode unshaded;
#include "res://ui/terminal/camp_night.gdshaderinc"

uniform sampler2D plain : source_color, filter_linear, repeat_disable;
uniform sampler2D ceiling : source_color, filter_linear, repeat_disable;
uniform vec2 camera_at = vec2(360.0, 640.0);
uniform float magnification = 1.0;
uniform float roll = 0.0;
uniform float climb = 0.0;
uniform float sky_descent = 0.0;
uniform float travel = 0.0;
uniform bool camped = false;
uniform float road_motion = 0.0;

// Blend the right edge back into the left over a short strip. Tracks keep their
// slope as a tile goes by; mirroring the painting would reverse their direction.
vec4 landscape(vec2 uv, float offset) {
	float x = fract(uv.x - offset) * 0.88;
	vec4 main = texture(plain, vec2(x + 0.12, uv.y));
	vec4 seam = texture(plain, vec2(x - 0.76, uv.y));
	return mix(main, seam, smoothstep(0.76, 0.88, x));
}

// Match only the outermost stones at the tile boundary. The field under the
// wheels freezes on the very last braking frame instead of cross-fading.
vec4 roadway(vec2 uv, float offset) {
	float x = fract(uv.x - offset);
	vec4 surface = texture(plain, vec2(x, uv.y));
	float edge = smoothstep(0.44, 0.5, abs(x - 0.5));
	vec4 opposite = texture(plain, vec2(1.0 - x, uv.y));
	return mix(surface, opposite, edge * 0.5);
}

void fragment() {
	vec2 viewport_size = vec2(720.0, 1280.0);
	vec2 relative = (UV - vec2(0.5)) * viewport_size / magnification;
	float c = cos(roll), s = sin(roll);
	vec2 world = (camera_at + vec2(c * relative.x + s * relative.y,
			-s * relative.x + c * relative.y)) / viewport_size;
	vec2 district_uv = world;
	// Beyond the top edge, the star field replaces the ruins completely.
	district_uv.y = clamp(world.y, 0.0, 1.0);
	vec4 ground;
	if (camped) {
		// The distant arches are one solid vista. The camera's closer driving
		// crop leaves enough space for a slow pan without exposing a seam.
		float pan = road_motion * (0.037 - 0.034 * sin(travel * 1.5707963));
		ground = texture(plain, district_uv + vec2(pan, 0.0));
		if (travel != 0.0 && world.y > 0.467) {
			vec4 paving = roadway(district_uv, travel);
			vec4 foreground = roadway(district_uv, travel * 1.35);
			paving = mix(paving, foreground, smoothstep(0.707, 0.805, world.y));
			ground = mix(ground, paving, smoothstep(0.467, 0.526, world.y));
		}
	} else {
		vec4 horizon = landscape(district_uv, travel * 0.035);
		vec4 paving = landscape(district_uv, travel);
		ground = mix(horizon, paving, smoothstep(0.455, 0.52, world.y));
	}
	// Above the mountains a second painting extends the scene upward. At the
	// apex the window is identical to the initial WF pinboard background.
	vec2 cloud_uv = vec2(0.24, 0.025) + UV * vec2(0.53, 0.54);
	cloud_uv = mix(vec2(0.295, 0.08) + UV * vec2(0.53, 0.44), cloud_uv, climb);
	cloud_uv.y += sky_descent;
	float clouds = max((1.0-smoothstep(0.0,0.20,world.y)) * smoothstep(0.0,0.25,climb),
			1.0-smoothstep(-0.025,0.015,world.y));
	ground.rgb = camp_night(ground.rgb);
	COLOR = mix(ground, texture(ceiling, cloud_uv), clouds);
}
