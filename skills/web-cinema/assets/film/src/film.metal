kernel void highlights(texture2d<float,access::read> hdr[[texture(0)]],
 texture2d<float,access::write> seed[[texture(1)]],uint2 gid[[thread_position_in_grid]]){
 float3 c=0.;
 for(uint j=0;j<2;j++)for(uint i=0;i<2;i++){
   float3 b=hdr.read(gid*2+uint2(i,j)).rgb;
   float level=max3(b);
   c+=min(b,float3(17.))*(.25*smoothstep(.08,.87,level));
 }
 seed.write(float4(c,1.),gid);
}
inline float3 tone(float3 c){
 c=max(c,0.);
 float3 f=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);
 return powr(saturate(f),float3(.465));
}
kernel void finish(texture2d<float> hdr[[texture(0)]],texture2d<float> soft[[texture(1)]],
 texture2d<float> wash[[texture(2)]],texture2d<float> veil[[texture(3)]],texture3d<float> field[[texture(4)]],
 device uchar4 *out[[buffer(0)]],constant float4 *pass[[buffer(1)]],uint2 gid[[thread_position_in_grid]]){
 float4 u=pass[0],control=pass[1],Q=pass[2];
 float2 xy=(float2(gid)+.5)/u.zw;
 float2 offset=xy-.5;float t=u.x,f=u.y;
 float lens=dot(offset,offset*float2(3.4,2.31));

 float3 c=hdr.sample(linearClamp,xy).rgb;
 float3 grain=volume(field,float3(float2(gid)+.5,floor(Q.z)+.5)).rgb;
 if(control.w!=1.&&control.w!=2.){
   float2 split=offset*(.00036+.0018*lens);
   c.r=hdr.sample(linearClamp,xy-split).r;
   c.b=hdr.sample(linearClamp,xy+split).b;
   float3 fine=soft.sample(linearClamp,xy).rgb;
   float3 haze=wash.sample(linearClamp,xy).rgb;
   float3 broad=veil.sample(linearClamp,xy).rgb;
   float3 streak=0.;
   for(int k=0;k<8;k++){
      float hop=.003+sc((k+.5)/8.)*.126;
      streak+=(wash.sample(linearClamp,xy+float2(hop,0)).rgb+wash.sample(linearClamp,xy-float2(hop,0)).rgb)*.004*(1.-float(k)/12.);
   }
   c+=control.y*(.107*fine+.118*haze+.181*broad+streak*float3(.73,.95,1.26));
   c=mix(c,c*.53+fine*.67,.161*smoothstep(.28,1.31,lens));
   c*=float3(.953,.99,1.01)*control.z*(1.-.374*lens);
   c=mix(c,float3(mean3(c)),.084);
   c=tone(c);c=c*(1.093-.065*c)-.031;
   c-=float3(.006,.014,.021)*smoothstep(.61,.98,c);
   c+=float3(.011,.021,.025)*(1.-smoothstep(.036,.44,mean3(c)));
   c+=(grain.rrr-.5)*.027+(grain.gbr-.5)*.004;
   c*=Q.w;
 }else c=tone(c);
 out[gid.x+gid.y*uint(u.z)]=uchar4(uchar3(255.*saturate(c)+.5),255);
}
