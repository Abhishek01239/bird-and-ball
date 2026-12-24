shader_type canvas_item;
render_mode unshaded;
// Drawn speed lines at the edges while boosting, and a short white star when something is hit. Never over the middle, where the rider and the way ahead are.
uniform float amt = 0.0; uniform float flash = 0.0; uniform vec2 at = vec2(0.5,0.55); uniform vec2 eye = vec2(0.5,0.40);
float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
void fragment(){
	vec2 d = (UV-eye)*vec2(0.62,1.0); float r = length(d); float a = atan(d.y,d.x)*13.0; float tk = floor(TIME*14.0); float o = 0.0;
	for(int i=0;i<2;i++){ float f = a*(1.0+float(i)*0.7)+float(i)*3.1; float c = floor(f); float n = h(vec2(c,tk+float(i)*7.0)); float in_ = mix(0.60,0.34,amt*n); float w = smoothstep(in_,in_+0.32,r)*0.40*n; o = max(o,step(0.45,n)*smoothstep(w,w*0.7,abs(fract(f)-0.5))*step(in_,r)); }
	o *= amt*0.60;
	if(flash>0.01){ vec2 q = (UV-at)*vec2(0.56,1.0); float t = atan(q.y,q.x); float s = 0.10+0.16*abs(sin(t*5.0+1.0))*abs(cos(t*3.0)); float l = length(q)/max(s*(1.6-flash),0.01); o = max(o,(1.0-smoothstep(0.96,1.0,l))*smoothstep(0.50,0.56,l)*flash); }
	COLOR = vec4(1.0,1.0,1.0,o);
}
