shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://home/cabin_ink.gdshaderinc"

uniform bool inverted_rim = false;
uniform bool sleeve = false;
uniform bool daylight_fill = true;
uniform bool has_fabric = false;
uniform vec4 fabric_pressure = vec4(0.);
uniform float pillow = 0.;
uniform float ledge = 0.;
uniform float at_window = 0.;
varying vec3 room;
varying float cloth_light;

void vertex() {
	cloth_light = 1.;
	// UV2 carries the signed, painted ridge of each corrective shape.
	// Shade only its own sleeve or yoke; per-instance light follows later.
	if (sleeve) {
		vec2 pressure = UV2.x < 0. ? fabric_pressure.xz : fabric_pressure.yw;
		cloth_light += UV2.y * (abs(UV2.x) > 1.5 ? pressure.y : pressure.x);
	}
	if (sleeve && UV.y > 0.) {
		vec3 p = VERTEX;
		// Compress only the folds under the supported cheek, keeping a
		// broad contact with the sleeve and a soft shadow at each side.
		float rest = pillow*smoothstep(1.05,1.32,UV.x);
		float d = length((p.xz-vec2(.126,.267))*vec2(.81,1.));
		float hollow = rest*(1.-smoothstep(.028,.085,d));
		p.y -= max(p.y-.876,0.)*.72*hollow;
		float on_desk = mix(smoothstep(.167,.198,p.z),smoothstep(.045,.11,p.z),at_window);
		float bed = mix(.781,.805,1.-smoothstep(.152,.169,abs(p.x)))*smoothstep(.296,.310,p.z);
		// The writing desk and the window pad are different support planes.
		float floor_y = mix(max(bed,.781),.90935-.126*ledge,at_window);
		p.y = mix(p.y,max(p.y,floor_y),on_desk);
		cloth_light *= 1.-.30*hollow;
		VERTEX = p;
	}
	room = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Ink in cut coordinates remains fixed to the moving fabric and the ID cord.
const vec3 glacier=vec3(.10,.65,.77);
const vec3 print_white=vec3(.87,.865,.80);
const vec3 terracotta=vec3(.96,.55,.135);
const vec3 carbon=vec3(.062,.078,.115);
float stroke(float d,float r) {
	float edge=max(fwidth(d)*.58,.00001);
	return 1.-smoothstep(r-edge,r+edge,abs(d));
}
float field_patch(vec2 q,vec2 size) {
	return stroke(q.x,size.x)*stroke(q.y,size.y);
}
const ivec2 EMBROIDERY[13]=ivec2[13](ivec2(1001022,18004),ivec2(1033777,17969),ivec2(575022,14897),ivec2(575038,31281),ivec2(999967,32272),ivec2(475663,30753),ivec2(0,0),ivec2(135327,31876),ivec2(475663,30753),ivec2(541200,32272),ivec2(1033774,17969),ivec2(714545,18035),ivec2(575038,31281));
float lettering(vec2 q) {
	vec2 t=(q+.5)*vec2(78.,7.);
	if (t.x<0. || t.y<0. || t.x>=78. || t.y>=7.) return 0.;
	ivec2 glyph=EMBROIDERY[int(t.x)/6];
	int line=int(t.y);
	int bit=4-int(mod(t.x,6.));
	if (bit<0) return 0.;
	int rows=(line<4)?glyph.x:glyph.y;
	return float((rows>>((line%4)*5+bit))&1);
}
vec3 weave(vec3 dye,vec2 uv,vec2 cloth){
	int piece=int(round(cloth.y));
	float x=uv.x;
	float y=uv.y;
	float z=cloth.x;
	float s=abs(x);
	if (piece==41 && z>.115) {
		vec2 q=(uv-vec2(.002,1.064))*1000.;
		vec3 panel=mix(dye,vec3(.085,.126,.172),.94);
		panel=mix(panel,print_white,.52*(field_patch(q,vec2(23.,34.))-field_patch(q,vec2(22.45,33.45))));
		panel=mix(panel,glacier,field_patch(q-vec2(.0,19.),vec2(22.4,6.3)));
		panel=mix(panel,carbon,lettering(vec2(q.x,19.-q.y)/vec2(40.,5.6)));
		panel=mix(panel,print_white,.68*field_patch(q-vec2(-8.,3.),vec2(9.,5.)));
		panel=mix(panel,carbon,field_patch(q-vec2(-9.,3.),vec2(1.,5.)));
		panel=mix(panel,carbon,.82*field_patch(q-vec2(-8.,3.),vec2(9.,.6)));
		panel=mix(panel,terracotta,.95*field_patch(q-vec2(13.,4.),vec2(3.,4.)));
		float thermal=smoothstep(.05,.36,sin(2.36*q.x)+.5*cos(q.x*4.91));
		panel=mix(panel,print_white,.8*field_patch(q+vec2(.0,9.),vec2(16.7,2.9))*thermal);
		panel=mix(panel,glacier,field_patch(q-vec2(15.,-24.),vec2(2.8,5.6)));
		dye=panel;
	} else if (piece==42) {
		dye=mix(dye,vec3(.09,.19,.25),.66);
		dye=mix(dye,glacier,.51*stroke(y-1.144,.0024));
		dye=mix(dye,print_white,.53*stroke(y-1.153,.0011));
	} else if (piece==43) {
		vec2 q=vec2(1.158-y,x+.104-.135*(y-1.151));
		dye=mix(dye,vec3(.072,.185,.191),.85);
		dye=mix(dye,print_white,.58*lettering(q/vec2(.060,-.0065)));
		dye=mix(dye,glacier,.75*stroke(y-1.047,.004));
	} else if (piece==44) {
		dye=mix(dye,vec3(.075,.245,.309),.32);
		dye=mix(dye,glacier,.75*stroke(y-1.206,.0025)*smoothstep(.05,.088,z));
	} else if (piece==45) {
		vec2 q=vec2(-x-.048,y-1.229);
		dye=mix(dye,carbon,.87*field_patch(q,vec2(.038,.010)));
		dye=mix(dye,print_white,.79*lettering(vec2(q.x,-q.y)/vec2(.066,.008)));
		dye=mix(dye,glacier,.91*field_patch(q-vec2(0.,-.012),vec2(.038,.0013)));
	} else if (piece==46) {
		dye=mix(dye,vec3(.046,.188,.24),.52);
		dye=mix(dye,terracotta,.92*stroke(y-.613,.008));
		dye=mix(dye,print_white,.73*stroke(y-.632,.0015));
	} else if (piece==47) {
		dye=mix(dye,vec3(.058,.215,.261),.31);
		dye=mix(dye,glacier,.75*stroke(y-.925,.002));
	} else if (piece==48) {
		dye=mix(dye,vec3(.064,.198,.556),.43);
	} else if (piece==49) {
		float blue=smoothstep(.10,.29,dye.b-dye.r);
		dye=mix(dye,glacier,blue*.36);
	} else if (piece==50) {
		dye=mix(dye,vec3(.1,.22,.247),.38);
		dye=mix(dye,print_white,.42*stroke(s-.052,.0016));
	} else if (piece==51) {
		dye=mix(dye,vec3(.43,.49,.56),.58);
	} else if (piece==52) {
		dye=mix(dye,terracotta,.67);
	}
	return dye;
}
vec3 sleeve_ink(vec3 dye,vec2 cut){
	float ring=abs(cut.x);
	if (ring<4.2 || ring>9.5 || abs(cut.y)>1.53) return dye;
	// A woven label follows the radius of the left upper arm. Its coordinate
	// frame is carried by the same sleeve rings as the fabric underneath.
	vec2 p=vec2((cut.y+.27)*.052,(ring-6.82)*.0174);
	if (cut.x>0.) {
		float label=field_patch(p,vec2(.044,.026));
		dye=mix(dye,vec3(.078,.163,.187),label);
		dye=mix(dye,glacier,.82*(field_patch(p,vec2(.042,.024))-field_patch(p,vec2(.040,.022))));
		dye=mix(dye,print_white,.94*lettering((p+vec2(0.,.008))/vec2(.071,.009)));
		dye=mix(dye,glacier,.76*field_patch(p-vec2(-.009,.009),vec2(.025,.003)));
		dye=mix(dye,terracotta,field_patch(p-vec2(.026,.009),vec2(.007,.003)));
	} else {
		float bar=stroke(p.x-.27*p.y+.011,.003)+stroke(p.x-.27*p.y,.003);
		dye=mix(dye,print_white,.72*bar*stroke(p.y,.008));
		dye=mix(dye,glacier,.92*stroke(p.x-.27*p.y-.011,.003)*stroke(p.y,.008));
	}
	return dye;
}

void fragment() {
	// The thin ink hull has reversed winding. Its near side must remain
	// transparent even when overriding the GLB's one-sided material.
	if (inverted_rim && !FRONT_FACING) discard;
	vec3 color = max(COLOR.rgb, vec3(0.0));
	if (OUTPUT_IS_SRGB) {
		color = mix(color * 12.92, 1.055 * pow(color,vec3(1.0/2.4)) - 0.055, greaterThan(color,vec3(0.0031308)));
	}
	// The dark coat and the sleeve folds already have hand-painted
	// colour. Group those values into large planes. Preserve zipper
	// ink, piping, the underlayer, hands and the original face line.
	float navy = smoothstep(.017,.046,color.b-color.r)*(1.-smoothstep(.22,.31,color.g));
	float value = dot(color,vec3(.28,.58,.14));
	float edge = clamp(.005+.66*fwidth(value),.006,.024);
	float tint = .054+.058*smoothstep(.087-edge,.087+edge,value)
		+.051*smoothstep(.144-edge,.144+edge,value);
	float cloth = navy*smoothstep(.025,.061,value)*(1.-smoothstep(.17,.235,value));
	color += vec3(.91,.94,1.)*(tint-value)*cloth*.73;
	if (daylight_fill && has_fabric) {
		vec3 n = normalize(NORMAL);
		n *= dot(n,VIEW)<0. ? -1. : 1.;
		float wrap = smoothstep(-.45,.82,dot(n,normalize(vec3(-.57,.81,.48))));
		float border = pow(1.-abs(dot(n,VIEW)),2.8);
		float blue = smoothstep(.026,.067,value)*(1.-smoothstep(.21,.34,value))*navy;
		// Keep ink lines dark but give the upper arm and collar a shared,
		// broad light plane instead of three posterized bands.
		vec3 raw = max(COLOR.rgb,vec3(.0));
		if (OUTPUT_IS_SRGB) raw = mix(raw*12.92,1.055*pow(raw,vec3(1./2.4))-.055,greaterThan(raw,vec3(.0031308)));
		vec3 ground = mix(raw,vec3(.112,.119,.169),.29);
		vec3 lit = ground*(.92+.235*wrap) + vec3(.044,.054,.072)*wrap + vec3(.049,.064,.081)*border;
		color=mix(color,lit,blue);
	}
	if (has_fabric) {
		if (sleeve) color=sleeve_ink(color,UV);
		else if (UV2.y>40.5) color=weave(color,UV,UV2);
	}
	ALBEDO = cabin_ink(color*cloth_light,room,0.);

}
