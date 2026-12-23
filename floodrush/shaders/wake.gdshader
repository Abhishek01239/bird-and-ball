shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Foam trail behind the tube: two bright shear lines with churned water between them. UV.x across, UV.y age 0..1, COLOR.r strength, COLOR.g metres along.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform vec3 tint = vec3(1.0); global uniform vec3 amb_col; uniform float open = 1.0;
void fragment(){
	float a = UV.y; float x = abs(UV.x*2.0-1.0); vec2 q = vec2(UV.x*0.9,UV2.y*0.23); float w = texture(foam_t,q).r; float w2 = texture(foam_t,q*vec2(2.1,2.7)+0.3).r; float g = texture(foam_t,q*0.6+0.1).g;
	float line = smoothstep(0.66,0.88,x)*smoothstep(1.0,0.88,x); float churn = 0.24*(1.0-a)*(1.0-a)*(1.0-smoothstep(0.55,0.9,x));
	float s = (line*0.92+churn)*COLOR.r*pow(1.0-a,1.7); float m = smoothstep(1.02-s,1.5-s*0.9,w*0.7+w2*0.45+g*0.45);
	ALBEDO = vec3(0.46,0.50,0.53)*tint*(0.65+w2*0.5); EMISSION = ALBEDO*amb_col*mix(0.05,0.55,open); ROUGHNESS = 0.6; SPECULAR = 0.4; NORMAL = normalize(NORMAL+vec3(w2-0.4,w-0.4,0.0)*0.5);
	ALPHA = clamp(m*0.85+s*0.08,0.0,0.74)*smoothstep(0.0,0.03,a+0.02);
}
