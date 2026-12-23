shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, diffuse_burley;
// COLOR.r = water depth (0..1 = 0..8 m). Waves are geometry near the camera plus two scrolling normal layers.
global uniform float wind;
uniform sampler2D tn : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D ice_t : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.01,0.05,0.08); uniform vec3 shallow : source_color = vec3(0.1,0.4,0.42);
uniform float amp = 0.5; uniform float lava = 0.0; uniform float ice = 0.0; uniform float open_sea = 0.0;
varying vec2 w; varying float hh; varying float dp;
float H(vec2 a){ return fract(sin(dot(a,vec2(27.1,61.7)))*4375.85); }
float n(vec2 q){ vec2 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(H(i),H(i+vec2(1,0)),f.x),mix(H(i+vec2(0,1)),H(i+vec2(1,1)),f.x),f.y); }
void vertex(){ w = UV; dp = mix(COLOR.r,1.0,open_sea); float t = TIME*(1.0-ice)*(1.0-lava*0.7);
	hh = sin(w.x*0.11+t*1.0)*0.42+sin(w.y*0.2094395+t*1.35+w.x*0.05)*0.38+sin(w.x*0.23-w.y*0.4188790+t*1.9)*0.20;
	VERTEX.y += hh*amp*(0.6+0.4*wind)*smoothstep(0.0,0.5,dp)*(1.0-open_sea); }
void fragment(){
	float t = TIME*(1.0-ice);
	if(lava>0.5){ float a = n(w*0.55+vec2(t*0.3,t*0.2)); float c = n(w*0.16+vec2(0.0,t*0.06))*0.55+n(w*0.5+t*0.05)*0.28+a*0.17; float hot = smoothstep(0.42,0.62,c);
		vec3 cr = texture(tn,w*0.07).rgb; ALBEDO = vec3(0.03,0.025,0.025); EMISSION = mix(vec3(0.02,0.002,0.0),vec3(2.2,0.55,0.06),hot*hot)+vec3(0.5,0.06,0.0)*smoothstep(0.02,0.0,abs(c-0.40)); 
		NORMAL_MAP = vec3(cr.xy,1.0); ROUGHNESS = 0.65; }
	else {
		vec3 a = texture(tn,w*0.045+vec2(t*0.020,t*0.012)).rgb; vec3 b = texture(tn,w.yx*0.117+vec2(-t*0.031,t*0.024)).rgb; vec3 c = texture(tn,w*0.014-vec2(t*0.006,0.0)).rgb;
		vec2 q = (a.xy*2.0-1.0)*0.75+(b.xy*2.0-1.0)*0.35+(c.xy*2.0-1.0)*1.1; float dist = -VERTEX.z; float cal = mix(0.34,0.07,smoothstep(8.0,140.0,dist))*(0.6+0.4*wind)*(1.0-ice*0.92);
		vec3 up = (VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz, ex = (VIEW_MATRIX*vec4(1.0,0.0,0.0,0.0)).xyz, ez = (VIEW_MATRIX*vec4(0.0,0.0,1.0,0.0)).xyz;
		vec3 nn = normalize(up+(ex*q.x+ez*q.y)*cal);
		float crest = a.b*0.5+b.b*0.5; float dd = 1.0-exp(-dp*3.2);
		vec3 body = mix(shallow,deep,dd)*1.15+shallow*0.35*smoothstep(0.45,1.0,crest+hh*0.25)*(1.0-open_sea*0.5);
		float sh = 1.0-dp; float surf = smoothstep(0.80,1.0,sh+0.10*sin(sh*42.0-t*1.6+n(w*0.4)*5.0)+(crest-0.5)*0.35)*(1.0-ice);
		float cap = smoothstep(0.80,0.92,crest+hh*0.10*amp)*smoothstep(0.55,0.85,b.b)*smoothstep(160.0,40.0,dist)*min(amp,1.0)*0.8*(1.0-ice);
		float foam = clamp(max(surf*0.9,cap),0.0,1.0)*(0.55+0.45*n(w*5.0+t*0.2));
		vec3 alb = mix(body,vec3(0.82,0.86,0.88),foam); float al = mix(smoothstep(0.0,0.35,dp)*0.55+0.40,1.0,smoothstep(0.25,0.7,dp)); 
		float ro = mix(0.06,0.30,smoothstep(20.0,260.0,dist))+foam*0.6;
		if(ice>0.5){ vec3 s = texture(ice_t,w*0.09).rgb; float cr = 1.0-smoothstep(0.0,0.05,abs(n(w*0.13)-0.5)); float fine = 1.0-smoothstep(0.0,0.03,abs(n(w*0.5+9.0)-0.5)); float dust = smoothstep(0.42,0.72,n(w*0.07+4.0)*0.7+s.g*0.6);
			alb = mix(mix(vec3(0.035,0.10,0.14),vec3(0.10,0.24,0.30),n(w*0.05)),vec3(0.55,0.68,0.74),max(cr*0.7,fine*0.35)); alb = mix(alb,s*1.7,dust*0.9); ro = mix(0.07,0.8,dust); al = 1.0; }
		ALBEDO = alb; NORMAL = nn; ROUGHNESS = ro; SPECULAR = mix(0.42,0.20,smoothstep(20.0,160.0,dist)); METALLIC = 0.0; ALPHA = max(al,foam);
	}
}
