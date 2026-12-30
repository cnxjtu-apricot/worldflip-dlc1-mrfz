// The painted palette is in sRGB. The window and desk lamp are
// independent: don't drag the sun stripe across a moonlit sleeve.
uniform vec4 daylight = vec4(0.,1.,0.,0.);

vec3 cabin_ink(vec3 ink, vec3 point, float clock) {
	float travel = smoothstep(.1,6.8,mod(clock+1.8,12.7));
	float stripe = point.x+.73*point.z-.41*(point.y-.78)-mix(-1.6,1.7,travel);
	float pane = (1.-smoothstep(.21,.43,abs(stripe)))*(.34+.66*smoothstep(.025,.087,abs(stripe-.066)));
	float light = dot(ink,vec3(.27,.6,.13));
	float lamp = smoothstep(.18,.8,light);
	vec3 dawn = mix(vec3(.92,.88,.97),vec3(1.,.945,.91),lamp);
	vec3 amber = mix(vec3(.87,.76,.88),vec3(1.,.851,.742),lamp);
	vec3 night = mix(vec3(.64,.72,.94),vec3(.91,.836,.84),lamp);
	vec3 tone = dawn*daylight.x + vec3(.985,.975,.982)*daylight.y + amber*daylight.z + night*daylight.w;
	vec3 ray = vec3(.045,.035,.008)*daylight.y + vec3(.061,.043,.022)*daylight.x + vec3(.088,.054,.028)*daylight.z;
	vec3 result = clamp(ink*(tone+pane*ray),0.,1.);
	if (!OUTPUT_IS_SRGB) {
		result = mix(result/12.92,pow((result+.055)/1.055,vec3(2.4)),greaterThan(result,vec3(.04045)));
	}
	return result;
}
