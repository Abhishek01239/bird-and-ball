shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, shadows_disabled;
// Falling sheets of water. UV.x metres across, UV.y metres fallen. COLOR.r density, a sky.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; global uniform vec3 amb_col; uniform float speed = 7.0;
void fragment(){
	float y = UV.y; vec2 q = vec2(UV.x*0.32,(y-TIME*speed)*0.055); float a = texture(foam_t,q).r, b = texture(foam_t,q*vec2(2.7,1.7)+0.37).r, c = texture(foam_t,vec2(UV.x*0.9,(y-TIME*speed*1.2)*0.02)).g;
	float d = COLOR.r; float m = smoothstep(0.95-d*0.7,1.35-d*0.5,a*0.55+b*0.45+c*0.65); float edge = COLOR.g;
	ALBEDO = mix(vec3(0.45,0.55,0.58),vec3(0.90,0.94,0.96),m); EMISSION = ALBEDO*amb_col*(0.06+0.5*COLOR.a*COLOR.a); ROUGHNESS = 0.35; SPECULAR = 0.5*COLOR.a;
	NORMAL = normalize(NORMAL+vec3(b-0.4,0.0,a-0.4)*0.7); ALPHA = clamp(0.16+m*0.85,0.0,0.96)*edge;
}
