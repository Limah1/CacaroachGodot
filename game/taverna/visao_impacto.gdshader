shader_type canvas_item;
render_mode unshaded;

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 passo = SCREEN_PIXEL_SIZE * vec2(13.0, 8.0) * intensidade;
	vec3 cor = texture(tela, uv).rgb * 0.24;
	cor += texture(tela, uv + vec2(passo.x, 0.0)).rgb * 0.12;
	cor += texture(tela, uv - vec2(passo.x, 0.0)).rgb * 0.12;
	cor += texture(tela, uv + vec2(0.0, passo.y)).rgb * 0.12;
	cor += texture(tela, uv - vec2(0.0, passo.y)).rgb * 0.12;
	cor += texture(tela, uv + passo).rgb * 0.07;
	cor += texture(tela, uv - passo).rgb * 0.07;
	cor += texture(tela, uv + vec2(-passo.x, passo.y)).rgb * 0.07;
	cor += texture(tela, uv + vec2(passo.x, -passo.y)).rgb * 0.07;
	COLOR = vec4(cor * mix(1.0, 0.78, intensidade), 1.0);
}
