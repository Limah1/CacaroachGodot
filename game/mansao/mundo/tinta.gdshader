shader_type spatial;
render_mode specular_disabled;
uniform vec4 pigmento : source_color = vec4(1.0);
uniform float brilho : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	ALBEDO = pigmento.rgb * COLOR.rgb;
	EMISSION = ALBEDO * brilho;
}
void light() {
	float incidence = dot(NORMAL, LIGHT);
	float band = incidence > 0.55 ? 0.75 : (incidence > 0.04 ? 0.44 : 0.12);
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
