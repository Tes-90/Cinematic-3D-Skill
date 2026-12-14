varying vec3 P,N;
varying vec2 chart;
varying float local;
uniform float time,ping;
uniform vec3 eye;
uniform int type;
float hash(vec2 p){vec3 q=fract(p.xyx*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);}
void main(){
 vec3 v=normalize(cameraPosition-P),n=normalize(N);
 float dist=length(cameraPosition-P);
 float sig=exp(-1.65*abs(length(P-eye)-ping*5.));
 float alpha=1.;
 vec3 fog=vec3(.004,.096,.146);
 vec3 col;
 if(type==0){
   vec2 st=(P.xy+vec2(0.,3.))/(21.-cameraPosition.z);
   float f=st.x+.85*st.y;
   float shafts=.57*noise(vec2(28.*f,time*.079))+.25*noise(vec2(72.*f,time*.12))+.18*noise(vec2(121.*f,time*.148));
   float w=pow(max(.0,shafts),3.);
   float g=smoothstep(-.14,.74,st.y);
   col=mix(vec3(.001,.008,.026),vec3(.008,.116,.24),g*g);
   col+=vec3(.061,.318,.44)*w*(.09+1.31*g)*smoothstep(-.1,.36,st.y);
   col*=.77+.29*noise(st*6.+time*.033);
 }else if(type==1){
   float u=chart.x,h=chart.y;
   float rim=pow(max(0.,1.-abs(dot(n,v))),2.);
   float ribs=pow(.5+.5*cos(u*16.+sin(h*6.)*.51),12.);
   float speck=noise(vec2(u*44.,h*111.));
   float freckles=smoothstep(.69,.86,speck);
   float vein=pow(.5+.5*cos(u*63.+sin(h*21.+u*3.)),12.);
   float bands=pow(.5+.5*cos(h*52.+sin(u*16.)*2.),8.);
   float heart=pow(max(0.,cos(4.*u+sin(6.*h))),4.)*exp(-35.*(h-.58)*(h-.58));
   col=mix(vec3(.104,.39,.91),vec3(1.57,.237,.06),smoothstep(.34,.96,h));
   col*=.58+.85*ribs+.16*vein+.12*bands+.11*speck;
   col+=vec3(.49,.96,1.32)*(rim*1.48+freckles*.62);
   col+=vec3(1.8,.69,.24)*(heart+smoothstep(.91,1.,h)*1.13);
   col+=vec3(.17,.72,.82)*pow(1.-h,3.);
   alpha=clamp(.49+.43*rim+.21*ribs+.15*h,.43,.99);
 }else if(type==2){
   float h=chart.y;
   col=mix(vec3(2.2,.672,.212),vec3(.39,.159,.33),h)*(.48+.5*abs(dot(v,n))+.5*local);
   col+=vec3(.9,.38,.18)*pow(.5+.5*cos(69.*h+chart.x*2.-time*2.),4.);
   alpha=.86-.39*h;
 }else if(type==3){
   col=mix(vec3(.25,1.24,1.43),vec3(2.24,.61,.18),step(.52,local));
   alpha=1.-smoothstep(.21,1.,chart.y);
 }else if(type==4){
   col=vec3(.002,.016,.026)*(.63+.5*n.y);
   col+=vec3(.016,.114,.136)*pow(max(n.y,0.),2.)*noise(P.xy*3.);
 }else{
   col=vec3(.002,.023,.037)+vec3(.01,.09,.127)*max(0.,n.y);
 }
 if(type!=0){
   col=mix(col,fog,smoothstep(4.,29.,dist)*.88);if(type<=3)col*=vec3(.88,.54,.62);
   col+=sig*vec3(.03,.89,1.31);
 }
 gl_FragColor=vec4(col,alpha);
}
