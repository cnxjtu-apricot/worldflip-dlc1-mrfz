shader_type canvas_item;

// Reuse the same printed silhouette in light ink against the night view.
varying vec4 ink;
void vertex() {
	ink = COLOR;
}
void fragment() {
	COLOR = vec4(ink.rgb,ink.a * texture(TEXTURE, UV).a);
}
