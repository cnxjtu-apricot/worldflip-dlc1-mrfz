shader_type canvas_item;
render_mode unshaded;

// Screen-space signed distances to the four jambs. The room has its own
// perspective camera. Only the opening follows the slope of the truck.
uniform vec3 planes[4];
uniform vec2 centre;
uniform float magnification;
uniform float reveal;
uniform float penumbra;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float gap = 1e5;
	for (int i=0; i<4; i++) {
		gap = min(gap, dot(planes[i],vec3(p,1.0)));
	}
	vec2 room = (UV-centre) / magnification + vec2(0.5);
	vec3 light = texture(TEXTURE,room).rgb;
	float rim = smoothstep(0.0,penumbra,gap);
	float edge = smoothstep(-0.6,0.16*penumbra,gap);
	COLOR = vec4(light*mix(vec3(0.35,0.31,0.29),vec3(1.0),rim), edge*reveal);
}
