// World-space moving ripples over a lit, visible bed. Shared phases with
// the calm-water material in shade.metal, with Z reversed for the camera convention.
varying vec3 P;
uniform sampler2D reflectionMap;
uniform mat4 waterVP;
uniform float available,ripple,rough,waterDepth,time,lit,lamp;
uniform vec3 eye,aim;

void main(){
 vec2 u=vec2(P.x,-P.z);
 vec2 slope=vec2(.032,.013)*cos(dot(u,vec2(6.7,2.7))-2.48*time)
          +vec2(-.012,.041)*cos(dot(u,vec2(-3.8,13.47))-3.23*time+.65)
          +vec2(.033,-.026)*cos(dot(u,vec2(26.4,-20.8))-4.81*time+1.2)
          +vec2(.013,.01)*cos(dot(u,vec2(52.,40.))+6.27*time);
 vec3 n=normalize(vec3(-ripple*slope.x,1.,ripple*slope.y));
 vec3 v=normalize(cameraPosition-P);
 float nv=clamp(dot(n,v),0.,1.);
 float F=.02037+.97963*pow(1.-nv,5.);
 vec3 ambient=vec3(.018,.058,.085)*(.45+.55*lit);
 vec3 reflected=ambient;
 if(available>.5){
  float d=length(P-cameraPosition);
  vec3 offset=vec3(n.x,0.,n.z)*min(2.45,d*.62);
  vec4 a=waterVP*vec4(P+offset,1.);
  vec2 uv=.5+.5*a.xy/max(.0001,a.w);
  float edge=min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y));
  float valid=smoothstep(.002,.041,edge)*step(.001,a.w);
  float blur=clamp(rough*6.1+min(1.1,length(fwidth(n))*9.),0.,5.);
  reflected=mix(ambient,textureLod(reflectionMap,clamp(uv,.001,.999),blur).rgb,valid);
 }
 // Approximate attenuation across a shallow layer. The real bed color,
 // including animated shadows, is already in the destination color buffer.
 float travel=waterDepth*inversesqrt(1.-(1.-nv*nv)/1.776889);
 float trans=exp(-3.82*travel);
 float alpha=1.-trans*(1.-F);
 vec3 scattering=vec3(.007,.041,.051)*(.41+.59*lit);
 vec3 light=reflect(-v,n);
 float beam=lamp*smoothstep(.921,.989,dot(normalize(P-eye),aim));
 float sheen=pow(max(0.,dot(light,v)),79.)*beam;
 vec3 radiance=reflected*F+scattering*(1.-F)*(1.-trans)+vec3(.73,.86,.95)*sheen*.39;
 gl_FragColor=vec4(radiance,alpha);
}
