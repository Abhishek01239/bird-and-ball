shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(1.0); uniform vec3 glow_col : source_color = vec3(1.0,0.4,0.1);
uniform float glow = 2.0; uniform float charge = 0.0; uniform float scale_tile = 1.0; uniform float scale_amt = 0.6; uniform float rough = 0.55;
uniform float rim = 0.35; uniform float fade = 1.0; uniform int skin = 0; // 0 scales, 1 fur, 2 smooth
global uniform vec4 sky_hor : source_color;
uniform sampler2D scales : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D fur : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; global uniform vec3 amb_col;
void fragment(){
	if(fade<0.99){ if(fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.98,78.23)))*43758.5)>fade) discard; }
	vec3 c = COLOR.rgb*tint; float e = 1.0-COLOR.a; vec3 nn = NORMAL; float ro = rough; float mo = texture(foam_t,UV*0.11).g;
	float sa = scale_amt*(1.0-smoothstep(0.0,0.03,e));
	if(skin==0){ vec2 q = UV*scale_tile/9.0; vec3 m = texture(scales,q).rgb; vec3 m2 = texture(scales,q*3.1+0.3).rgb; vec2 d = (m.xy*2.0-1.0)+(m2.xy*2.0-1.0)*0.35;
		c *= mix(1.0,0.34+0.86*m.b*(0.85+0.3*m2.b),sa)*(0.72+0.56*mo); nn = normalize(nn+(TANGENT*d.x+BINORMAL*d.y)*1.0*sa); ro = clamp(rough*(0.85+0.5*(1.0-m.b)),0.34,1.0); }
	else if(skin==2){ vec2 d = texture(scales,UV*1.7).xy*2.0-1.0; c *= 0.76+0.48*mo; nn = normalize(nn+(TANGENT*d.x+BINORMAL*d.y)*0.10); ro *= 0.7+0.5*mo; }
	else { vec3 m = texture(fur,UV.yx*vec2(0.55,0.30)*scale_tile).rgb; vec3 m2 = texture(fur,UV.yx*vec2(1.9,0.8)*scale_tile+0.4).rgb; vec2 d = (m.yx*2.0-1.0)*0.8+(m2.yx*2.0-1.0)*0.5; float k = m.b*0.65+m2.b*0.45;
		c *= (0.30+0.95*k)*(0.70+0.62*mo); nn = normalize(nn+(TANGENT*d.x+BINORMAL*d.y)*0.75); ro = 0.85; }
	NORMAL = nn; ALBEDO = c; ROUGHNESS = ro; SPECULAR = 0.5; BACKLIGHT = c*0.10;
	float fr = pow(1.0-clamp(dot(nn,VIEW),0.0,1.0),3.0);
	EMISSION = glow_col*e*(glow+charge*4.0) + sky_hor.rgb*fr*rim*0.35 + c*amb_col*0.30;
}
