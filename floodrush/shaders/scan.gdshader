shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Photogrammetry surfaces. tc = colour with occlusion, tn = normal xy + roughness. COLOR = baked occlusion x instance tint.
global uniform float wet; global uniform float snowfall; global uniform vec3 amb_col;
uniform sampler2D tc : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tn : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0;
uniform float gray = 0.0; // 1 removes the scan's own hue before tinting
uniform vec3 top_col : source_color = vec3(0.9,0.93,0.97); uniform float top_amt = 0.0;
uniform vec3 glow_col : source_color = vec3(0.0); uniform float glow = 0.0;
varying vec3 wp;
float h(vec2 q){ return fract(sin(dot(q,vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec4 t = texture(tc,UV); vec3 m = texture(tn,UV).rgb;
	float l = dot(t.rgb,vec3(0.3,0.59,0.11));
	vec3 c = mix(t.rgb,vec3(l),gray)*tint*gain*COLOR.rgb;
	vec2 q = m.xy*2.0-1.0; vec3 nn = normalize(TANGENT*q.x+BINORMAL*q.y+NORMAL*sqrt(max(0.05,1.0-dot(q,q))));
	vec3 wn = (INV_VIEW_MATRIX*vec4(nn,0.0)).xyz;
	float ro = m.z*(1.0-wet*0.55*smoothstep(-0.2,0.5,wn.y));
	c *= 1.0-wet*0.3;
	EMISSION = vec3(0.0); float cover = max(top_amt,snowfall);
	if(cover>0.01){ float k = n(wp.xz*1.7+wp.y)*0.5+n(wp.xz*6.0)*0.2; float s = smoothstep(0.72,0.92,wn.y+k*0.55+l*0.25-(1.0-cover)*0.7);
		c = mix(c, (snowfall>top_amt?vec3(0.82,0.86,0.92):top_col)*(0.86+0.2*k), s); ro = mix(ro,0.75,s); nn = normalize(mix(nn,NORMAL,s*0.5)); }
	if(glow>0.0){ float v = 1.0-smoothstep(0.0,0.035,abs(n(wp.xz*0.42+wp.y*0.35)-0.5)); EMISSION += glow_col*glow*v*smoothstep(0.35,0.05,l)*smoothstep(0.6,0.0,wn.y)*smoothstep(70.0,20.0,-VERTEX.z); }
	EMISSION += c*amb_col*0.32; ALBEDO = c; NORMAL = nn; ROUGHNESS = clamp(ro,0.08,1.0); SPECULAR = 0.4;
}
