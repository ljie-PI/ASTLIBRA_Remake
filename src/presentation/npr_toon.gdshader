shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Japanese hand-painted NPR cel-shading for Option A 45-degree 2.5D cave lighting.
uniform vec4 albedo_color : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.46, 0.62, 1.0);
uniform vec4 rim_color : source_color = vec4(0.95, 0.88, 0.72, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.28;
uniform float rim_power : hint_range(1.0, 8.0) = 3.2;
uniform float shadow_threshold : hint_range(-0.5, 0.6) = 0.08;
uniform float midtone_threshold : hint_range(0.1, 0.9) = 0.52;
uniform float band_smoothness : hint_range(0.005, 0.25) = 0.05;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.14;
uniform float specular_shininess : hint_range(4.0, 64.0) = 24.0;

void fragment() {
	ALBEDO = albedo_color.rgb;
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float atten = ATTENUATION;
	float lit_val = ndotl * atten;

	float band1 = smoothstep(shadow_threshold - band_smoothness, shadow_threshold + band_smoothness, lit_val);
	float band2 = smoothstep(midtone_threshold - band_smoothness, midtone_threshold + band_smoothness, lit_val);

	vec3 shade_col = mix(shadow_tint.rgb, vec3(0.82), band1);
	shade_col = mix(shade_col, vec3(1.06), band2 * 0.65);

	vec3 diffuse = ALBEDO * shade_col * LIGHT_COLOR / PI;

	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndoth = max(dot(NORMAL, half_vec), 0.0);
	float spec = smoothstep(0.65, 0.78, pow(ndoth, specular_shininess)) * specular_strength * atten;
	vec3 spec_col = LIGHT_COLOR * spec;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	vec3 rim = rim_color.rgb * fresnel * rim_strength * max(atten, 0.25) * 0.35;

	DIFFUSE_LIGHT += diffuse + rim;
	SPECULAR_LIGHT += spec_col;
}
