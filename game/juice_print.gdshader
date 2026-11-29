shader_type canvas_item;
render_mode unshaded;
uniform float age = 0.0;
uniform float ripple_offset = 0.0;

void fragment() {
	vec2 uv = UV;
	float hem = smoothstep(0.70, 0.89, uv.y) * (1.0 - smoothstep(0.93,1.0,uv.y));
	float phase = age + ripple_offset;
	uv.y += hem * (sin(uv.x*27.0 + phase*2.5)*0.003 + sin(uv.x*41.0-phase*1.6)*0.002);
	vec2 p = (UV-vec2(0.505,0.472))*vec2(1.6,1.0);
	float a = atan(p.y,p.x);
	float lobes = 1.0+0.11*sin(7.0*a)+0.063*cos(11.0*a);
	float spread = 1.31*(1.0-pow(1.0-clamp(age/0.29,0.0,1.0),2.2));
	float mask = 1.0-smoothstep(spread-0.005,spread+0.005,length(p)*lobes);
	COLOR = texture(TEXTURE,uv) * vec4(1.0,1.0,1.0,mask);
}
