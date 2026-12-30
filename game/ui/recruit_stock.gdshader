shader_type canvas_item;

// The dossier and the badges were photographed on different dark cloths.
// Keep the illustrated edges, along with the ink inside the selected badge.
uniform vec2 badge_origin;
uniform bool mute_action = false;

void fragment() {
	if (mute_action) {
		// Only the embossed orange key on the lower right is part of the action.
		if (UV.x > .412 && UV.x < .943 && UV.y > .874 && UV.y < .967) {
			float amount = smoothstep(.275, .35, (COLOR.r-COLOR.g) / max(COLOR.r,.06));
			float value = dot(COLOR.rgb,vec3(.32,.57,.11));
			COLOR.rgb = mix(COLOR.rgb,vec3(.93,.95,.91)*value,amount);
		}
	} else {
		vec2 p = UV / TEXTURE_PIXEL_SIZE - badge_origin;
		float margin = min(p.x,254.-p.x);
		if (margin < 9. || p.y < 16.5 || p.y > 287. ||
			margin+p.y < 35. || margin+295.-p.y < 31. ||
			(abs(p.x-126.) < 27. && p.y < 32.)) {
			COLOR.a *= smoothstep(.14,.72,COLOR.r);
		}
	}
}
