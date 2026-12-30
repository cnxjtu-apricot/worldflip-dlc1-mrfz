shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D print_sheet : source_color, filter_linear;
uniform sampler2D survey_stock : source_color, filter_linear;
uniform float survey_open = 0.;
uniform vec4 paper_tint : source_color = vec4(1.);
uniform vec4 reverse_ink : source_color = vec4(0.88,0.8,0.66,1.);
uniform bool printed = false;
uniform bool duplex = false;
uniform bool table = false;
uniform vec2 diary_center;
uniform float diary_closed = 0.;
uniform float standing = 0.;
uniform float leaning = 0.;
uniform vec3 pen_nib;
uniform vec3 pen_cap;
varying vec3 room_position;
varying float face_up;

void vertex() {
	room_position = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face_up = normalize(MODEL_MATRIX[1].xyz).y;
}

void fragment() {
	vec3 dye = paper_tint.rgb;
	if (printed) {
		dye *= texture(print_sheet, UV).rgb;
		if (face_up < 0. && !duplex) dye = reverse_ink.rgb;
	}
	// Two soft-edged panes pass the projected shadow of the window mullion.
	float phase = mod(TIME + 1.8, 12.7);
	float travel = smoothstep(0.1,6.8,phase);
	float along = room_position.x + 0.73*room_position.z - 0.41*(room_position.y-.78);
	float stripe = along - mix(-1.6,1.7,travel);
	float pane = 1.0-smoothstep(.21,.43,abs(stripe));
	pane *= .34+.66*smoothstep(.025,.087,abs(stripe-.066));
	float veil = .90+.04*sin(TIME*.65 + room_position.z*2.);
	if (table) {
		float grain = sin(room_position.x * 1500. + sin(room_position.z*32.))*0.004;
		dye *= 1.0+grain-.12*length(room_position.xz);
		// Changing contact under the cover and soft falloff under the two sleeves.
		vec2 p = room_position.xz - diary_center;
		float fold = .080 * (1.0-max(0.,cos(3.14159*diary_closed)));
		vec2 edge = abs(p+vec2(.004+fold,-.005))-vec2(.153-fold,.091);
		float gap = length(max(edge,vec2(0.))) - .007;
		float book = 1.-smoothstep(-.004,.013,gap);
		float soft = 1.-smoothstep(.0,.046,gap);
		float sleeve = 1.-smoothstep(.015,.12,length(vec2(abs(p.x)-.19,p.y+.14)));
		// Contact travels from the nib to the cap as the barrel comes down.
		vec2 shaft = pen_cap.xz-pen_nib.xz;
		vec2 tip = room_position.xz-pen_nib.xz;
		float along_pen = clamp(dot(tip,shaft)/max(dot(shaft,shaft),.000001),0.,1.);
		float height = max(0.,mix(pen_nib.y,pen_cap.y,along_pen)-room_position.y-.0056);
		float d = length(tip-shaft*along_pen);
		float pen = (1.-smoothstep(.0,.041,height))*(1.-smoothstep(.002,.014+.45*height,d));
		// Supporting fingers and the forearm darken the narrow strip behind the diary.
		vec2 pillow = (p-vec2(.127,-.148))*vec2(.48,1.);
		float arm = 1.-smoothstep(.024,.087,length(pillow));
		vec2 touch = (p-vec2(-.077,-.138))*vec2(.80,1.);
		float pads = 1.-smoothstep(.014,.066,length(touch));
		dye *= 1.-leaning*(.38*arm+.51*pads);
		dye *= 1.-.32*book-.12*soft-.28*sleeve*(1.-standing)-.55*pen;
	}
	float tilt = .77 + .23*abs(face_up);
	ALBEDO = dye*tilt*(vec3(veil) + vec3(.195,.164,.115)*pane)
			+ vec3(.050,.030,.011)*pane;
	if (survey_open > 0.) {
		ALBEDO = mix(ALBEDO, texture(survey_stock, UV2).rgb, survey_open);
	}
}
