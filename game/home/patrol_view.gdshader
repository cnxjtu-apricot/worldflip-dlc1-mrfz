shader_type canvas_item;
render_mode unshaded;
uniform vec2 cuts;
uniform float road;
uniform float horizon;

// The walkable strip on each landscape has different optical bounds.
// Fit it to the three fighting ranks and scroll at their ground speed.
float mirrored(float x) {
	return 1.0-abs(mod(x,2.0)-1.0);
}
void fragment() {
	vec2 p=UV;
	float x=mirrored(p.x*.375 + road);
	float y;
	if (p.y < .4765625) {
		x=mirrored(p.x*.375 + horizon);
		y=p.y*(cuts.x/.4765625);
	} else if (p.y < .6765625) {
		y=mix(cuts.x,cuts.y,(p.y-.4765625)*5.);
	} else {
		y=mix(cuts.y,1.,(p.y-.6765625)/.3234375);
	}
	vec3 c=texture(TEXTURE,vec2(x,y)).rgb;
	float shade=.82*(1.-smoothstep(.0,.20,p.y))+.88*smoothstep(.664,.915,p.y);
	shade+=.08*pow(abs(p.x*2.-1.),3.);
	c=mix(c,vec3(.030,.063,.077),shade);
	COLOR=vec4(c,1.);
}
