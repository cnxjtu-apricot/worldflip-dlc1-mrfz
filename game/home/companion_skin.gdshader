shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://home/cabin_ink.gdshaderinc"

// Layer order follows companion_paint.gd. Palette values are in sRGB.
uniform mat4 in_head = mat4(1.0);
uniform int layer = 0;
uniform sampler2D iris_coords : filter_nearest, repeat_disable;
varying vec3 board;
varying vec3 room;
varying float window_side;
varying vec2 pupil;

void vertex() {
	// Inverse of portrait.py's drawing board transform. Post-morph local
	// positions keep the paint attached when she bends over the page.
	board = vec3(0.,516.,3.) + (in_head * vec4(VERTEX, 1.)).xyz * vec3(1.,-1.,1.) / .00075;
	pupil = vec2(0.);
	if (layer == 2) {
		pupil = (texelFetch(iris_coords,ivec2(VERTEX_ID,0),0).rg - .5)/.49;
	}
	room = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	window_side = dot(normalize((MODEL_MATRIX*inverse(in_head))[0].xyz), vec3(.86,.44,.25));
}

// The three principal locks follow the taper and split in locks.py. Paint a
// narrow penumbra on the skin only, with an offset from the cabin window.
float fringe(vec2 point) {
	vec2 p = point + vec2(window_side * 4.5,-4.3);
	float t = clamp((p.y-374.) / 108.,0.,1.);
	float centre = 15. - 3.*t - 27.*t*t;
	float width = mix(31.,0.,t) - 2.5*sin(3.14*t);
	float edge = max(abs(p.x-centre)-width, p.y-482.);
	float left = clamp((p.y-364.) / 86.,0.,1.);
	edge = min(edge, max(abs(p.x+35.-16.*left*left)-22.*(1.-left),p.y-450.));
	float right = clamp((p.y-372.)/58.,0.,1.);
	edge = min(edge,max(abs(p.x-67.+3.*right*right)-8.*(1.-right),p.y-430.));
	float ends = 104. - 37.*(1.-smoothstep(343.,433.,p.y));
	edge = min(edge,ends-abs(p.x));
	return (1.-smoothstep(454.,496.,p.y)*smoothstep(36.,70.,abs(p.x)))
		* (.70*(1.-smoothstep(-.9,1.3,edge))+.30*(1.-smoothstep(-2.,6.,edge)));
}

vec3 complexion(vec3 base, vec3 p) {
	float a = abs(p.x);
	float front = smoothstep(60.,108.,p.z);
	// Retain the brow, moving eyelid margins, mouth corners and jaw ink.
	// Break up the uniform peach gradients of the old vertex wash.
	float open_skin = smoothstep(.56,.79,base.g);
	vec3 paint = mix(base,vec3(1.,.908,.831),.57*open_skin);
	float cast = fringe(p.xy)*front;
	paint = mix(paint,vec3(.86,.565,.478),.46*cast);
	// The thin shaded plane narrows down the lower jaw. Use sculpt depth
	// instead of the sharp normal changes at the eyelid and mouth loops.
	float side = 1.-smoothstep(81.,90.,p.z-.05*a+.087*p.x*window_side);
	float chin = smoothstep(544.,558.,p.y);
	float jaw = 1.-smoothstep(110.,121.,p.z);
	paint = mix(paint,vec3(.835,.523,.476),max(side*.38,(jaw*chin)*.16)*open_skin);
	paint += (vec3(.019,.020,.012) * window_side * p.x/93.)*front;
	// Rose at the outer corner and lower lid. Keep the centre of the
	// cheek luminous and the fine hatching on its own animated mesh.
	vec2 cheek = vec2((a-67.)/29.,(p.y-486.+.21*(a-67.))/11.);
	float rose = (1.-smoothstep(.12,1.38,dot(cheek,cheek))) * front;
	paint -= vec3(.0,.034,.033)*rose;
	float eye_u = (a-57.3)/28.;
	float arch = p.y - (437. + 15.*eye_u*eye_u);
	float socket = (1.-smoothstep(14.,33.,abs(arch)))*(1.-smoothstep(.69,1.2,abs(eye_u)));
	paint -= vec3(.006,.036,.028)*socket*front;
	// Asymmetric warm plane and white sliver at the tip of the nose.
	// The small dark line and lip glints are already independent meshes.
	vec2 n = p.xy-vec2(.45,490.);
	float plane = max(-n.x-.45, n.x+.78*abs(n.y+1.)-6.1);
	float glint = max(abs(n.x+2.2)+.45*abs(n.y-1.)-1.65,n.y-3.1);
	float tip = smoothstep(142.,153.,p.z);
	paint = mix(paint,vec3(.959,.691,.582),.58*(1.-smoothstep(-.4,1.,plane))*tip);
	paint = mix(paint,vec3(1.,1.,.977),.94*(1.-smoothstep(-.6,.45,glint))*tip);
	return paint;
}

vec3 locks(vec3 base,vec3 p) {
	// Glints are separate ribbons in the mesh. Group darker locks into
	// inked masses and let the warm broken line of light stand out.
	float glint = smoothstep(.56,.8,base.g);
	float body = smoothstep(.12,.31,base.r)*(1.-glint);
	vec3 chestnut = base + vec3(.057,.052,.032)*glint;
	chestnut = mix(chestnut,base*vec3(.93,.927,.976),body);
	if (layer != 3) {
		return chestnut;
	}
	float top = smoothstep(260.,319.,p.y)*(1.-smoothstep(349.,458.,p.y));
	float streak = p.x * (1. + .000038*pow(max(365.-p.y,0.),2.)) + 3.*sin(.038*p.y);
	float fibres = sin(streak*1.64)*sin(.88*streak+.25)*sin(.63*streak);
	float fade = 1.-smoothstep(.68,1.8,fwidth(streak));
	return chestnut + vec3(.040,.029,.023)*fibres*fade*body*top;
}

vec3 iris(vec3 pigment,vec2 p) {
	float r = length(p);
	float angle = atan(p.x,p.y+.001);
	// Fade fine brushwork before the iris shrinks to a handful of pixels.
	float detail = 1.-smoothstep(.048,.14,length(fwidth(p)));
	float spokes = sin(24.*angle)*sin(13.*angle+.8)*detail;
	float rays = spokes * smoothstep(.33,.47,r) * (1.-smoothstep(.66,.91,r));
	vec3 lake = mix(vec3(.14,.101,.15),vec3(.29,.49,.514),smoothstep(-.49,.43,p.y));
	lake = mix(lake,vec3(.57,.836,.76),smoothstep(.08,.65,p.y));
	lake += vec3(.087,.072,.055)*rays;
	float light = 1.-smoothstep(.03,.62,length((p-vec2(0.,.67))*vec2(1.,1.56)));
	lake = mix(lake,vec3(.98,.953,.704),light);
	// The upper shade covers part of the pupil near the upper lashes.
	lake *= mix(.73,1.,smoothstep(-.24,-.14,p.y+.12*p.x));
	lake = mix(lake,vec3(.093,.091,.147),1.-smoothstep(.315,.398,r));
	vec3 rim = mix(vec3(.10,.062,.087),vec3(.192,.334,.329),smoothstep(-.06,.73,p.y));
	lake = mix(lake,rim,smoothstep(.807,.941,r));
	// Reflections are independent discs with their own gaze morphs. Keep
	// their original movement and reduce the opaque yellow spot at the base.
	float catch = smoothstep(.59,.81,pigment.b)*smoothstep(.47,.67,pigment.r);
	catch *= 1.-smoothstep(.12,.51,p.y);
	return mix(lake,pigment,.13+.87*catch);
}

void fragment() {
	vec3 c = max(COLOR.rgb,vec3(0.));
	c = mix(12.92*c,1.055*pow(c,vec3(1./2.4))-.055,greaterThan(c,vec3(.0031308)));
	if (layer == 0) {
		c = complexion(c,board);
	} else if (layer == 1) {
		// Above the lower lid the sclera catches a cool wedge of shade.
		float u = (abs(board.x)-57.3)/28.;
		float shade = 1.-smoothstep(455.,460.,board.y-7.*u*u);
		c = mix(c,vec3(.662,.635,.68),.88*shade + .08);
	} else if (layer == 2) {
		c = iris(c,pupil);
		// A cool reflected crescent in the lower iris survives warm
		// cabin light and the night palette. Keep the pupil and dots.
		float gleam = smoothstep(.22,.68,pupil.y)*(1.-smoothstep(.71,.95,length(pupil)));
		c += vec3(.0,.065,.088)*gleam*(daylight.z+daylight.w);
	} else if (layer == 3 || layer == 6) {
		c = locks(c,board);
		// The broad key follows the painted outer locks. Avoid hard
		// triangle highlights at individual strand seams.
		float wing = board.x*window_side + .51*(379.-board.y);
		float top = smoothstep(270.,321.,board.y)*(1.-smoothstep(445.,522.,board.y));
		float band = smoothstep(78.,84.,wing)*top*smoothstep(.11,.29,c.r);
		vec3 rim = daylight.x*vec3(.13,.087,.061) + daylight.y*vec3(.069,.047,.034)
			+ daylight.z*vec3(.206,.121,.049) + daylight.w*vec3(.055,.084,.13);
		c += rim*band;
	} else if (layer == 4) {
		c *= vec3(.73,.74,.79);
	} else {
		c = mix(c,vec3(1.,.847,.76),.58);
	}
	ALBEDO = cabin_ink(c,room,TIME);
}
