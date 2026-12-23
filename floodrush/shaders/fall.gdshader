shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, shadows_disabled;
// Falling water: a clear sheet at the lip that tears into strands and mist. UV.x metres across, UV.y metres fallen. COLOR r density, g edge softness, a sky.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; global uniform vec3 amb_col; uniform float speed = 7.0;
void fragment(){
	float y = UV.y; float t = TIME*speed; vec2 q = vec2(UV.x*0.36,(y-t)*0.040);
	float a = texture(foam_t,q).r, b = texture(foam_t,q*vec2(2.9,1.6)+0.37).r, c = texture(foam_t,vec2(UV.x*1.35,(y-t*1.15)*0.016)).g, d2 = texture(foam_t,vec2(UV.x*0.13,(y-t*0.8)*0.012)+0.6).g;
	float d = COLOR.r; float torn = smoothstep(0.5,6.0,y); float str = a*0.40+b*0.35+c*0.55+d2*0.35;
	float m = smoothstep(1.05-d*0.62,1.55-d*0.55,str); float edge = COLOR.g*smoothstep(0.0,0.35,COLOR.g+(str-0.75)*0.9);
	vec3 clear = vec3(0.20,0.33,0.36); ALBEDO = mix(clear,vec3(0.88,0.93,0.96),m*(0.72+0.38*b)); EMISSION = ALBEDO*amb_col*(0.05+0.42*COLOR.a*COLOR.a); ROUGHNESS = mix(0.12,0.6,m); SPECULAR = 0.55*COLOR.a;
	NORMAL = normalize(NORMAL+vec3((b-0.4)*1.3+(c-0.4)*0.9,0.0,(a-0.4)*0.8)); ALPHA = clamp(mix(0.42,0.10,torn)+m*mix(0.62,0.86,torn),0.0,0.95)*edge;
}
