shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// The cabin is mirrored to put the window on screen right. Work in apparent
// screen space, 180 x 260 drawing units, with the painted arch initially near
// the centre of the portion of window visible behind the writing desk.
uniform sampler2D view_art : source_color, filter_linear, repeat_disable;
uniform sampler2D horizon_art : source_color, filter_linear, repeat_disable;
uniform float journey = 0.;
uniform bool side_window = false;
// Dawn, midday, sunset and night, sampled together for the two windows.
uniform vec4 daylight = vec4(0.,1.,0.,0.);
uniform vec2 arc = vec2(0.,1.);

// Local coordinates of the nearest feature in one row of the landscape.
// The shape always fits within one cell, so a change of cell is invisible.
vec2 row(vec2 p, float speed, float spacing, vec2 anchor, float variation) {
	float travel = p.x - anchor.x + speed*journey;
	float id = floor(travel/spacing + .5);
	float y = anchor.y + variation*sin(id*2.65);
	float width = 1.0 + .11*sin(id*1.83);
	return vec2((travel-id*spacing)/width, p.y-y);
}

// Flat-bottomed cloud banks with a sunlit edge, like the ones in the
// painted reference. Layer spacing and speeds are intentionally different.
float cloud(vec2 p) {
	float a = length(p + vec2(18.,2.)) - 11.;
	float b = length(p + vec2(1.,2.)) - 19.;
	float c = length(p - vec2(17.,0.)) - 13.;
	float d = length(p - vec2(32.,3.)) - 8.;
	float crest = min(min(a,b),min(c,d));
	float base = abs(p.x-2.)*.013 + p.y - 7.;
	float shape = min(crest, max(5.8-p.y,abs(p.x-4.)-28.));
	return 1.-smoothstep(-.65,.65,max(shape,base));
}

// One point per irregular cell. The stars stay on the most distant
// plane, while the passing islands and clouds can occlude them.
float stars(vec2 p) {
	vec2 tile = p/12.;
	vec2 id = floor(tile);
	vec3 v = fract(id.xyx*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	vec3 random = fract((v.xxy+v.yzz)*v.zyx);
	vec2 offset = (fract(tile)-.2-.6*random.xy)*12.;
	float sparkle = .75+.25*sin(2.*journey+random.y*97.);
	float size = .3+.47*random.z;
	float point = 1.-smoothstep(.05,size,length(offset));
	if (random.z > .94) {
		vec2 d = abs(offset);
		point += .7*(1.-smoothstep(0.,1.85,max(d.x,d.y)+3.*min(d.x,d.y)));
	}
	return min(1.,point)*sparkle*smoothstep(.28,.73,random.z);
}

vec3 sky(vec2 p) {
	float horizon = smoothstep(-29.,254.,p.y);
	float low = smoothstep(-21.,152.,p.y);
	vec3 noon = mix(vec3(.558,.728,.818),vec3(.820,.888,.867),horizon);
	vec3 morning = mix(vec3(.527,.629,.823),vec3(1.,.825,.675),low);
	vec3 evening = mix(vec3(.304,.289,.531),vec3(.978,.505,.283),low);
	vec3 night = mix(vec3(.055,.085,.205),vec3(.246,.362,.570),horizon);
	if (daylight.w > 0.) {
		vec2 moon = p - (side_window ? vec2(446.,100.) : vec2(90.,79.)) - arc*vec2(12.,40.);
		moon /= side_window ? 15. : 12.;
		float r = length(moon);
		float crescent = (1.-smoothstep(.96,1.04,r))
			*smoothstep(.85,.93,length(moon-vec2(.39,-.28)));
		night += vec3(.097,.169,.233)*exp(-dot(moon,moon)*.22);
		night += vec3(.75,.80,.91)*stars(p)*smoothstep(1.,1.4,r)*(1.-low*.85);
		night = mix(night,vec3(1.,.958,.804),crescent);
	}
	vec3 color = daylight.x*morning + daylight.y*noon + daylight.z*evening + daylight.w*night;
	if (daylight.x + daylight.z > 0.) {
		vec2 sun = p - (side_window ? vec2(459.,108.) : vec2(90.,82.)) + arc*vec2(13.,110.);
		sun /= side_window ? 18. : 14.;
		float halo = exp(-dot(sun,sun)*.067);
		float disc = 1.-smoothstep(.97,1.03,length(sun));
		vec3 glow = mix(vec3(1.,.774,.465),vec3(1.,.942,.715),disc);
		color = mix(color,glow,(daylight.x + daylight.z)*max(disc,.62*halo));
	}
	return color;
}

// Reuse the actual arch and small floating rock in the side window of
// rover_cabin.png. Key the pale sky locally to keep the archway open.
vec3 ruin(vec3 sky, vec2 p, bool arch, float depth) {
	vec2 half_size = arch ? vec2(49.,56.) : vec2(15.,16.5);
	if (any(greaterThan(abs(p),half_size))) return sky;
	vec2 texel = (arch ? vec2(110.,394.) : vec2(183.,406.)) + vec2(-p.x,p.y);
	vec3 tint = texture(view_art, texel / vec2(941.,1672.)).rgb;
	if (!OUTPUT_IS_SRGB) tint = pow(tint,vec3(1./2.2));
	float opacity = 1.-smoothstep(.731,.778,dot(tint.gb,vec2(.63,.37)));
	if (arch && texel.y > 418.+.77*(texel.x-60.) && texel.x < 89.) opacity = 0.;
	// Foreground rock keeps its dark facets and warmer moss even when
	// crossing the bright cloud bank at the bottom of the window.
	float close = smoothstep(.91,.98,depth);
	tint += (tint-.75)*.32*close;
	// Preserve the painted facets and moss. The key above must always
	// be computed in daylight, before the stone falls into blue shadow.
	vec3 morning = tint*vec3(.95,.84,.88)+vec3(.082,.056,.063);
	vec3 sunset = tint*vec3(1.,.629,.533)+vec3(.052,.013,.096);
	vec3 night = tint*vec3(.255,.323,.491)+vec3(.0,.018,.052);
	tint = daylight.x*morning + daylight.y*tint + daylight.z*sunset + daylight.w*night;
	return mix(sky,tint,opacity*depth);
}

void fragment() {
	vec2 scene = vec2(1.-UV.x,UV.y)*vec2(180.,260.);
	// The real gasket occludes the moving scenery. Keep the camera term
	// independent of the driving velocity during a lean or a head turn.
	vec2 eye = (CAMERA_POSITION_WORLD.xy-vec2(.02,1.405))*vec2(73.,-84.);
	if (side_window) {
		// Separate landscape projection behind the long opening. Its
		// overscan keeps the panorama visible at grazing incidence.
		scene = (vec2(1.-UV.x,UV.y)-.5)*vec2(894.,374.)+vec2(426.,131.);
		eye = (CAMERA_POSITION_WORLD.zy-vec2(.18,1.40))*vec2(79.,-86.);
	}
	vec2 far_view = scene - eye;
	vec2 middle = scene - .75*eye;
	vec2 near_view = scene - .48*eye;
	// A mirrored panoramic strip provides a continuous series of distant
	// islands, behind the nearer geometry, with the same clock and parallax.
	vec2 atlas = (far_view + vec2(2.85 * journey,0.)) / vec2(954.,318.) + vec2(.41,.075);
	atlas.x = 1. - abs(mod(atlas.x,2.)-1.);
	vec3 painted = texture(horizon_art,atlas).rgb;
	if (!OUTPUT_IS_SRGB) painted=pow(painted,vec3(1./2.2));
	vec3 dyed = painted * (daylight.x*vec3(.96,.84,.81) + daylight.y
		+ daylight.z*vec3(.99,.59,.42) + daylight.w*vec3(.145,.255,.48));
	dyed += daylight.z*vec3(.118,.041,.068)+daylight.w*vec3(.005,.02,.063);
	vec3 vista = mix(sky(far_view),dyed,.89*smoothstep(.06,.425,atlas.y));
	vec3 ivory = daylight.x*vec3(1.,.892,.789) + daylight.y*vec3(.969,.920,.843)
		+ daylight.z*vec3(1.,.679,.465) + daylight.w*vec3(.293,.397,.624);
	vista = ruin(vista,row(near_view,11.4,282.,vec2(112.,241.),20.)/vec2(-3.2,3.94),false,.985);
	vista = ruin(vista,row(near_view,11.4,282.,vec2(-2.,180.),32.)/vec2(2.97,2.40),false,.95);
	vista = mix(vista,ivory,.23*cloud(row(near_view,14.1,254.,vec2(183.,248.),16.)/2.32));
	ALBEDO = OUTPUT_IS_SRGB ? vista : pow(vista,vec3(2.2));
}
