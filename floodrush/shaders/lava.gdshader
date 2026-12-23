shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
// Falling and pooled lava: dark crust torn open by the flow. UV.x metres across, UV.y metres fallen.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 q = vec2(UV.x*0.16,(UV.y-TIME*1.6)*0.05); float a = texture(foam_t,q).g, b = texture(foam_t,q*vec2(2.3,1.8)+0.4).r, c = texture(foam_t,q*0.5+0.7).g;
	float hot = smoothstep(0.25,0.95,a*0.6+b*0.35+c*0.35);
	ALBEDO = vec3(0.03,0.02,0.018); EMISSION = mix(vec3(0.28,0.012,0.0),mix(vec3(1.5,0.22,0.01),vec3(3.2,1.25,0.22),smoothstep(0.55,1.0,hot)),smoothstep(0.1,0.6,hot))*1.5; ROUGHNESS = 0.9;
}
