vec3 camp_night(vec3 color) {
	float light = dot(color, vec3(0.2126, 0.7152, 0.0722));
	vec3 cool = mix(vec3(light), color, 0.77) * vec3(0.53, 0.65, 0.85);
	return mix(cool, color * vec3(0.93, 0.97, 1.02), 0.56 * smoothstep(0.52, 0.95, light));
}
