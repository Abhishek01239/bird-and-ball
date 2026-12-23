shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Photographed materials on modelled geometry. UV in metres. COLOR = tint x baked occlusion, a = visible sky.
global uniform float wet;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D tn : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 0.5; uniform vec3 tint = vec3(1.0); uniform float gray = 0.0; uniform float metal = 0.0; uniform float rmul = 1.0; uniform float nmul = 1.0; uniform float wetup = 1.0; uniform float grime = 1.0; uniform vec3 vein = vec3(0.0); global uniform vec3 amb_col;
varying vec3 wp; varying vec3 wnrm;
float h(vec2 q){ return fract(sin(dot(q,vec2(41.3,289.1)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wnrm = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 c = texture(tc,UV*tile).rgb; vec3 m = texture(tn,UV*tile).rgb; c = mix(c,vec3(dot(c,vec3(0.3,0.59,0.11))),gray)*tint*COLOR.rgb;
	float side = 1.0-abs(wnrm.y); float s = n(vec2((wp.x+wp.z)*1.9,wp.y*0.16))*0.6+n(wp.xz*0.33+wp.y*0.21)*0.5; c *= mix(1.0,0.62+0.62*s,0.75*grime);
	float up = smoothstep(0.6,0.95,wnrm.y)*wetup*max(wet,0.55)*smoothstep(0.2,0.6,COLOR.a+0.15); c *= 1.0-0.42*up; c *= 1.0-0.18*wet*side;
	NORMAL_MAP = vec3(m.xy,1.0); NORMAL_MAP_DEPTH = nmul*(1.0-0.55*up);
	ALBEDO = c; ROUGHNESS = clamp(mix(m.z*rmul,0.13,up*0.85),0.05,1.0); METALLIC = metal; SPECULAR = 0.42*smoothstep(-0.1,0.5,COLOR.a); AO = COLOR.a*COLOR.a; AO_LIGHT_AFFECT = 0.0; EMISSION = c*amb_col*0.20*COLOR.a+c*vec3(0.085,0.080,0.075)*(1.0-smoothstep(0.0,0.6,COLOR.a));
	if(vein.x+vein.y>0.0){ float v = 1.0-smoothstep(0.0,0.045,abs(n(UV*0.42)*0.7+n(UV*1.3)*0.3-0.5)); EMISSION += vein*v*smoothstep(0.42,0.05,dot(c,vec3(0.33)))*smoothstep(0.35,0.62,n(UV*0.09+7.0))*smoothstep(90.0,25.0,-VERTEX.z); }
}
