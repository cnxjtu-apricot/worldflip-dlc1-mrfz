shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform bool leather = false;
uniform bool cushion = false;
uniform float weight = 0.;
uniform float press = 0.;
uniform vec2 base;
uniform vec2 feet[2];
uniform vec2 heels;

float shade(vec2 d, vec2 radius) {
	vec2 u = d/radius;
	return exp(-dot(u,u));
}

void fragment() {
	vec2 p = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
	float alpha = 0.;
	if (cushion) {
		float edge = 1.-smoothstep(.425,.5,length(UV-.5));
		alpha = .63*weight*edge*shade(p-base,vec2(.127,.134));
	} else if (leather) {
		vec2 left = p - vec2(1.133,-.338);
		vec2 right = p - vec2(1.289,-.489);
		alpha = weight * (.50*shade(left,vec2(.074,.071))+.50*shade(right,vec2(.085,.067))
			+.22*shade(p-vec2(1.231,-.423),vec2(.152,.186)));
		vec2 mark = p-vec2(1.351,-.417);
		alpha += press*.54*shade(vec2(.88*mark.x+.48*mark.y,-.48*mark.x+.88*mark.y),vec2(.083,.046));
	} else {
		alpha = .53*shade(p-base,vec2(.224,.212));
		alpha += .18*shade(p-base-vec2(-.093,.12),vec2(.3,.335));
		alpha += .18*smoothstep(1.29,1.74,p.x);
		for (int i=0; i<2; i++) {
			float h = clamp(heels[i],0.,.25);
			alpha += .49*shade(p-feet[i],vec2(.097,.135)+h*.49)*(1.-h*2.55);
		}
	}
	ALBEDO = vec3(.045,.022,.017);
	ALPHA = min(.78,alpha);
}
