shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Painted, plastic, rubber and glass surfaces: vertex colour with fine wear. COLOR.a = visible sky.
uniform float rough = 0.6; uniform float metal = 0.0; uniform float glow = 0.0; uniform float wear = 0.3; uniform float spec = 0.5; uniform float glassy = 0.0;
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec3 c = COLOR.rgb; float g = texture(foam_t,UV*0.31).g; float g2 = texture(foam_t,UV*1.7).r;
	c *= mix(1.0,0.55+g*0.9,wear); ALBEDO = c; ROUGHNESS = clamp(rough+(g-0.5)*0.35*wear+g2*0.1*wear,0.03,1.0); METALLIC = metal; SPECULAR = spec; AO = COLOR.a*COLOR.a; AO_LIGHT_AFFECT = 0.0;
	if(glassy>0.5){ float f = pow(1.0-max(dot(NORMAL,VIEW),0.0),3.0); METALLIC = 0.55+0.4*f; ALBEDO = mix(c,vec3(0.75,0.82,0.88),0.25+0.6*f); }
	EMISSION = COLOR.rgb*glow+c*vec3(0.085,0.080,0.075)*(1.0-smoothstep(0.0,0.6,COLOR.a));
}
