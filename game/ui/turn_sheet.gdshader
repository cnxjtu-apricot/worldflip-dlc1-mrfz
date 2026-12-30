shader_type canvas_item;
render_mode unshaded;
uniform float progress : hint_range(0.0,1.0) = 0.0;
uniform bool reverse = false;
void fragment() {
	vec2 pt = UV;
	if (reverse) pt.x = 1.0 - pt.x;
	float t = progress;
	float front = 1.14 - 1.42*t + 0.23*(0.5-pt.y);
	float x = pt.x-front;
	float radius = 0.11*sin(t*3.14159265);
	vec4 ink = texture(TEXTURE,UV);
	if (x < -radius) {
		COLOR = ink;
	} else if (x < 0.0) {
		float arc = (x+radius)/max(radius,0.0001);
		float light = 0.77 + 0.23*sin(3.14159265*arc);
		COLOR = vec4(mix(ink.rgb,vec3(1.0,0.917,0.761),0.95)*light,ink.a);
	} else {
		COLOR = vec4(0.12,0.064,0.03,0.42*max(0.0,1.0-x/0.12));
	}
}
