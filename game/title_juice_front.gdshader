shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// Reuse the painted juice edge while keeping the solids in the underlying cel.
	float coverage = texture(TEXTURE, UV).a;
	COLOR = vec4(vec3(1.0, 0.2863, 0.2118), smoothstep(0.12, 0.88, coverage));
}
