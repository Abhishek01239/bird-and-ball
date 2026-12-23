shader_type sky;
uniform vec3 top : source_color; uniform vec3 hor : source_color; uniform vec3 sunc : source_color;
uniform float clouds = 0.4; uniform float stars = 0.0; uniform float aurora = 0.0; uniform float planet = 0.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ return n(p)*0.5+n(p*2.1+3.1)*0.27+n(p*4.3+7.7)*0.15+n(p*8.9)*0.08; }
void sky(){
	vec3 d = EYEDIR; float y = max(d.y,0.0);
	vec3 c = mix(hor,top,pow(y,0.55));
	float sd = max(dot(d,LIGHT0_DIRECTION),0.0);
	c += sunc*(pow(sd,900.0)*6.0+pow(sd,40.0)*0.35+pow(sd,6.0)*0.14);
	if(stars>0.01 && d.y>0.0){ vec2 q = d.xz/(d.y+0.35)*90.0; float s = h(floor(q)); vec2 f=fract(q)-0.5; c += stars*step(0.985,s)*smoothstep(0.35,0.0,length(f))*(0.6+0.4*sin(TIME*3.0+s*900.0)); }
	if(planet>0.01){
		vec3 pd = normalize(vec3(-0.32,0.40,-0.86)); float a = dot(d,pd); float R=0.965;
		if(a>R){ vec3 rt=normalize(cross(vec3(0,1,0),pd)); vec3 upv=cross(pd,rt); vec2 q=vec2(dot(d,rt),dot(d,upv))/sqrt(1.0-R*R); float z=sqrt(max(0.0,1.0-dot(q,q))); vec3 nn=vec3(q,z);
			float bands = 0.5+0.5*sin(q.y*16.0+fbm(q*3.0)*5.0); vec3 pc = mix(vec3(0.75,0.35,0.55),vec3(0.98,0.75,0.55),bands);
			c = mix(c, pc*(0.12+0.95*max(0.0,dot(nn,normalize(vec3(0.7,0.4,0.5)))))+hor*0.12, planet*smoothstep(0.0,0.12,z)); }
		vec3 md = normalize(vec3(0.42,0.62,-0.66)); float m=dot(d,md); c = mix(c, vec3(0.75,0.95,1.0)*(0.55+0.4*n(d.xy*60.0)), planet*smoothstep(0.9972,0.9976,m)); }
	if(clouds>0.01 && d.y>0.02){ vec2 q = d.xz/(d.y+0.12)*1.5+TIME*0.012; float k = fbm(q); float m = smoothstep(1.0-clouds*0.75-0.12,1.0-clouds*0.75+0.25,k+0.12)*smoothstep(0.02,0.22,d.y);
		c = mix(c, mix(hor*0.75,hor*0.6+sunc*0.55,smoothstep(0.3,0.9,k)), m*0.9); }
	if(aurora>0.01 && d.y>0.05){ vec2 q=d.xz/(d.y+0.25); float v = fbm(vec2(q.x*1.6+sin(q.y+TIME*0.06),q.y*0.35+TIME*0.03)); float b = pow(1.0-abs(v-0.5)*2.0,9.0);
		c += aurora*b*mix(vec3(0.1,1.0,0.55),vec3(0.55,0.25,1.0),smoothstep(0.25,0.8,d.y))*0.9*smoothstep(0.05,0.3,d.y); }
	COLOR = c;
}
