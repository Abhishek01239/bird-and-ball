shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(1.0); uniform vec3 glow_col : source_color = vec3(1.0,0.4,0.1);
uniform float glow = 2.0; uniform float charge = 0.0; uniform float scale_tile = 1.0; uniform float scale_amt = 0.6; uniform float rough = 0.55;
uniform float rim = 0.35; uniform float fade = 1.0; uniform int skin = 0; // 0 scales, 1 fur, 2 smooth
global uniform vec4 sky_hor : source_color;
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); vec4 k=fract(sin(vec4(dot(i,vec2(12.98,78.23)),dot(i+vec2(1,0),vec2(12.98,78.23)),dot(i+vec2(0,1),vec2(12.98,78.23)),dot(i+vec2(1,1),vec2(12.98,78.23))))*43758.5); return mix(mix(k.x,k.y,f.x),mix(k.z,k.w,f.x),f.y); }
vec2 h2(vec2 p){ return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5); }
void fragment(){
	if(fade<0.99){ if(fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.98,78.23)))*43758.5)>fade) discard; }
	vec3 c = COLOR.rgb*tint; float e = 1.0-COLOR.a; vec3 nn = NORMAL;
	if(skin==0){ vec2 q = UV*scale_tile; q.x += 0.5*mod(floor(q.y),2.0); vec2 f = fract(q)-0.5; float d = length(f*vec2(1.0,0.9)); float fw = clamp(fwidth(q.y)*1.5,0.0,1.0);
		float k = mix(smoothstep(0.55,0.25,d),0.75,fw); c *= mix(1.0,0.55+0.6*k,scale_amt); nn = normalize(nn+(TANGENT*f.x+BINORMAL*f.y)*0.55*scale_amt*(1.0-fw)); }
	else if(skin==2){ float mo = vn(UV*vec2(3.0,2.2)); c *= 0.84+0.32*mo; }
	else if(skin==1){ float mo = vn(UV*vec2(2.0,1.6))*0.6+vn(UV*vec2(5.0,4.0))*0.4; c *= 0.62+0.72*mo; float st = vn(UV*vec2(26.0,3.2)*scale_tile); c *= 0.80+0.40*st; nn = normalize(nn+TANGENT*(st-0.5)*0.55); float s = fract(sin(dot(floor(UV*vec2(70.0,16.0)*scale_tile),vec2(12.98,78.23)))*43758.5); float fw=clamp(fwidth(UV.x*70.0*scale_tile),0.0,1.0); c *= mix(1.0,0.72+0.5*mix(s,0.5,fw),scale_amt); }
	NORMAL = nn; ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.45;
	float fr = pow(1.0-clamp(dot(nn,VIEW),0.0,1.0),3.0);
	EMISSION = glow_col*e*(glow+charge*4.0) + sky_hor.rgb*fr*rim*0.5;
}
