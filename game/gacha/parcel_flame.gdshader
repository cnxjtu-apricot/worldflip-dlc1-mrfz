shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform int tier = 4;

float lattice(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(lattice(i),lattice(i+vec2(1.0,0.0)),f.x),
			mix(lattice(i+vec2(0.0,1.0)),lattice(i+vec2(1.0)),f.x),f.y);
}

void fragment() {
	float visible = COLOR.a;
	// Pixel-sized clusters make the flame compatible with the painted fabric.
	vec2 st = floor(UV*vec2(448.0,128.0))/vec2(448.0,128.0);
	float side = smoothstep(0.0,0.065,st.x)*(1.0-smoothstep(0.88,1.0,st.x));
	float h = 1.0-st.y;
	float v = st.x*10.3+sin(h*6.0+clock*2.6)*h*0.64;
	float broad = noise2(vec2(v,h*3.7-clock*1.8));
	float curl = noise2(vec2(2.4*v+broad*2.7,h*5.8-clock*2.7));
	float mist = clamp((0.35+0.41*broad+0.33*curl-h)*2.2,0.0,1.0);
	float core = 1.0-smoothstep(0.00,0.98,h+0.25*broad);
	vec3 tint;
	float alpha;
	if (tier == 6) {
		float density = 0.12+0.50*broad+0.39*curl-h;
		float body = smoothstep(-0.045,0.035,density);
		tint = mix(vec3(0.95,0.21,0.035),vec3(1.00,0.59,0.09),smoothstep(0.03,0.32,density));
		tint = mix(tint,vec3(1.0,0.90,0.49),smoothstep(0.32,0.66,density));
		alpha = max(mist*0.22,body*(0.79+0.2*core));
	} else {
		vec3 outer = tier == 4 ? vec3(0.49,0.21,0.77) : vec3(0.98,0.50,0.06);
		vec3 inner = tier == 4 ? vec3(0.90,0.74,1.0) : vec3(1.0,0.88,0.55);
		tint = mix(outer,inner,core);
		alpha = mist*(0.20+0.60*core);
	}
	COLOR = vec4(tint, alpha*visible*side);
}
