shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(1.0); uniform vec3 glow_col : source_color = vec3(1.0,0.4,0.1);
uniform float glow = 2.0; uniform float charge = 0.0; uniform float scale_tile = 1.0; uniform float scale_amt = 0.6; uniform float rough = 0.55;
uniform float rim = 0.35; uniform float fade = 1.0; uniform int skin = 0; // 0 scales, 1 fur, 2 smooth
global uniform vec4 sky_hor : source_color;
vec2 h2(vec2 p){ return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5); }
void fragment(){
	if(fade<0.99){ if(fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.98,78.23)))*43758.5)>fade) discard; }
	vec3 c = COLOR.rgb*tint; float e = 1.0-COLOR.a; vec3 nn = NORMAL;
	if(skin==0){ vec2 q = UV*scale_tile; q.x += 0.5*mod(floor(q.y),2.0); vec2 f = fract(q)-0.5; float d = length(f*vec2(1.0,0.9)); float fw = clamp(fwidth(q.y)*1.5,0.0,1.0);
		float k = mix(smoothstep(0.55,0.25,d),0.75,fw); c *= mix(1.0,0.55+0.6*k,scale_amt); nn = normalize(nn+(TANGENT*f.x+BINORMAL*f.y)*0.55*scale_amt*(1.0-fw)); }
	else if(skin==1){ float s = fract(sin(dot(floor(UV*vec2(70.0,16.0)*scale_tile),vec2(12.98,78.23)))*43758.5); float fw=clamp(fwidth(UV.x*70.0*scale_tile),0.0,1.0); c *= mix(1.0,0.72+0.5*mix(s,0.5,fw),scale_amt); }
	NORMAL = nn; ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.45;
	float fr = pow(1.0-clamp(dot(nn,VIEW),0.0,1.0),3.0);
	EMISSION = glow_col*e*(glow+charge*4.0) + sky_hor.rgb*fr*rim*0.5;
}
