shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float written = 0.;
uniform float closed = 0.;
uniform bool reading = false;
uniform bool pen_down = true;
uniform float lift = 0.;
uniform float read_contact = 0.;
uniform vec2 nib_shift;
varying vec3 room;
varying vec3 local;

void vertex() {
	// The gutter fans out from an almost flat hinge into a rounded spine.
	if (UV.x < 0.) {
		float theta = PI*closed*(-UV.x-1.);
		VERTEX.xy = mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*VERTEX.xy;
	}
	// The same bend is applied to the paper and its ink on both sides.
	if (lift > 0.) {
		float s = sign(VERTEX.x);
		float u = abs(VERTEX.x);
		float bow = lift*(.011*sin(PI*u/.152)+.006*VERTEX.z/.092*u/.152);
		VERTEX.y -= s*bow;
	}
	room = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	local = VERTEX;
}

float shadow(vec2 p, vec2 center, vec2 radii) {
	vec2 d = (p-center)/radii;
	return exp(-dot(d,d));
}

void fragment() {
	// UV.x stores the moment when the nib passes this point of a stroke.
	if (UV.x > written) discard;
	vec3 dye = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) dye = pow(dye,vec3(2.2));
	if (local.y > -.008 && UV.x >= 0.) {
		vec2 p = local.xz;
		float contact = 0.;
		if (!reading && pen_down) {
			vec2 q = p-nib_shift;
			contact = .40*shadow(q,vec2(-.113,-.055),vec2(.040,.061))
					+ .41*shadow(q,vec2(-.087,-.028),vec2(.036,.022))
					+ .21*shadow(q,vec2(-.051,-.018),vec2(.009,.006))
					+ .44*shadow(p,vec2(.113,-.065),vec2(.044,.051))
					+ .39*shadow(p,vec2(.087,-.018),vec2(.046,.032))
					+ .24*shadow(p,vec2(.058,-.003),vec2(.036,.017));
		}
		if (read_contact > .0) {
			// Reading hand touches the leaf at the ends of four curved fingers.
			float palm = .34*shadow(p,vec2(-.114,.005),vec2(.051,.047));
			for (int i=0; i<4; i++) {
				float n = float(i);
				vec2 tip = vec2(-.113 + .018*n,.056-.006*(n-1.65)*(n-1.65));
				palm += .63*shadow(p,tip,vec2(.009,.011));
			}
			contact += read_contact*palm;
		}
		dye *= vec3(1.) - vec3(.49,.66,.71)*contact*(1.-smoothstep(.0,.12,closed));
		dye *= 1.-smoothstep(.20,.94,closed)*.43;
		dye *= 1.-lift*(.09+.11*cos(PI*local.x/.152));
	}
	// The window sweeps across the lamp, the desk and both sides of the binding.
	float travel = smoothstep(.1,6.8,mod(TIME+1.8,12.7));
	float stripe = room.x+.73*room.z-.41*(room.y-.78)-mix(-1.6,1.7,travel);
	float pane = (1.-smoothstep(.21,.43,abs(stripe)))*(.34+.66*smoothstep(.025,.087,abs(stripe-.066)));
	ALBEDO = dye*(vec3(.968,.955,.961)+vec3(.110,.090,.073)*pane);
}
