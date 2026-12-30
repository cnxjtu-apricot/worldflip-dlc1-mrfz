shader_type canvas_item;
uniform vec4 ink : source_color = vec4(0.2,0.15,0.1,1.0);
void fragment() {
	float dark = 1.0 - smoothstep(.2,.65,COLOR.r);
	COLOR.rgb = mix(COLOR.rgb,ink.rgb,dark);
}
