shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Foam trail: churned water right behind the tube that thins into broken lace and dissolves. UV.x across, UV.y age 0..1, COLOR.r strength.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform vec3 tint = vec3(1.0); global uniform vec3 amb_col; uniform float open = 1.0; uniform float deep = 1.0;
// drawn a little nearer to the eye along the line of sight, so a steep wave cannot cut it
void vertex(){ vec3 e = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz-VERTEX; VERTEX += normalize(e)*min(0.45,length(e)*0.12)*smoothstep(0.02,0.22,UV.y); }
void fragment(){
	float a = UV.y; float x = abs(UV.x*2.0-1.0); vec2 q = vec2((UV.x-0.5)*(0.5+a*0.7),UV2.y*0.20);
	float w = texture(foam_t,q).r, w2 = texture(foam_t,q*vec2(2.3,2.1)+0.3).r, g = texture(foam_t,q*0.45+0.1).g; float web = w*0.5+w2*0.35+g*0.45;
	float wob = (g-0.45)*0.5; float r = (x-0.70+wob)/mix(0.17,0.30,a); float crest = exp(-r*r)*0.62; float churn = (1.0-smoothstep(0.35,0.95,x))*mix(0.95,0.25,smoothstep(0.0,0.35,a));
	float s = (crest+churn)*COLOR.r*pow(1.0-a,2.1)*mix(0.62,1.0,deep); float m = smoothstep(1.02-s*0.75,1.42-s*0.62,web);
	ALBEDO = vec3(0.70,0.76,0.80)*tint*(0.65+w2*0.5); EMISSION = ALBEDO*amb_col*mix(0.05,0.45,open); ROUGHNESS = 0.55; SPECULAR = 0.4; NORMAL = normalize(NORMAL+vec3(w2-0.4,w-0.4,0.0)*0.8);
	ALPHA = clamp(m*0.80+s*0.025,0.0,0.78)*smoothstep(1.0,0.82,x)*smoothstep(0.0,0.05,a+0.02);
}
