shader_type canvas_item;
// Drains most of the colour, for pictures on cards that can't be used.

void fragment() {
	float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(grey), COLOR.rgb, 0.15);
}
