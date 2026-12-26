// A real game on the core, with a model of the launcher and of the console's video chip. Writes the console's picture.
// +rom=file mask flags(1 codies,2 korean,4 turbo,8 japan) frames script(frame+len:keys,...) shots(frame or every/N) prefix
#include "Vtbs.h"
#include "verilated.h"
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <string>
#include <vector>
#include <set>
struct S{int f,l,k;}; typedef unsigned short u16;
static u16 vram[0x8000],pal[64],hsb[224]; static unsigned char out[224][256][3];
int main(int c,char**v){ Verilated::commandArgs(c,v); Vtbs t; t.mask=atoi(v[2]);int fl=atoi(v[3]);t.codies=fl&1;t.korean=fl>>1&1;t.turbo=fl>>2&1;t.japan=fl>>3&1;t.fm_on=!(fl>>4&1);t.limit=fl>>5&1;int cuts=0;
 int last=atoi(v[4]),every=0; std::vector<S> sc; std::set<int> shots; for(char*p=strtok(v[5],",");p;p=strtok(0,",")){S s{0,0,0};char k[9]={0};sscanf(p,"%d+%d:%8s",&s.f,&s.l,k);for(char*x=k;*x;x++)s.k|=1<<(int)std::string("UDLR12?P").find(*x);sc.push_back(s);}
 if(!strncmp(v[6],"every/",6)) every=atoi(v[6]+6); else for(char*p=strtok(v[6],",");p;p=strtok(0,","))shots.insert(atoi(p)); std::string pre=v[7];
 FILE*wv=getenv("FMOUT")?fopen(getenv("FMOUT"),"wb"):0; auto tick=[&]{t.clk=0;t.eval();t.clk=1;t.eval(); if(wv&&t.fmgo){short s[2]={(short)t.fmo,(short)t.sound};fwrite(s,2,2,wv);}}; auto rd=[&](int a){t.va=a>>1;t.clk=0;t.eval();tick();tick();tick();return (u16)t.vq;};
 t.reset=1; for(int i=0;i<1200;i++)tick(); t.reset=0; FILE*log=fopen((pre+".csv").c_str(),"w"); fprintf(log,"frame,bytes,blocks,events,display,pc\n"); long worst=0; int over=0,evmax=0;
 for(int i=0;i<16;i++){vram[0x2000+i]=0x1111;vram[0x2010+i]=0x2222;vram[0x2020+i]=0x3333;}
 int n=0; while(n<last){
  while(t.y!=1) tick();                                  // the console's line 208
  int f=t.frames; bool tall=t.tall; int H=tall?224:192,on=t.f_r1&64,r0=t.f_r0,vs=t.f_scroll; long bytes=0; int blocks=0;
  int pad=0;
  u16 sat[256]; for(int i=0;i<256;i++) sat[i]=rd(0x6000+i*2); bytes+=512;blocks++; if(t.cut_n){int c=t.cut_n;if(c>cuts)cuts=c;for(int i=0;i<c*32;i++)vram[0x2c00+i]=rd(0x6400+i*2);bytes+=c*64;blocks++;}
  for(int i=0;i<32;i++) pal[i]=rd(0x6200+i*2); for(int i=1;i<4;i++) pal[32+i]=rd(0x6240+i*2);
  t.rows_take=1;tick();t.rows_take=0;tick();
  for(int k=0;k<2;k++){unsigned m=k?t.rows_b:t.rows_a; if(!tall)m&=0xfffffff; if(!m)continue; int lo=__builtin_ctz(m),hi=31-__builtin_clz(m),R=tall?32:28; blocks++;
   if(hi-lo+1<20){blocks++;bytes+=2*(hi-lo+1)*64;}else bytes+=(R+hi-lo+1)*64;
   for(int d=0;d<2;d++)for(int r=lo;r<=hi;r++)for(int x=0;x<32;x++) vram[(k?0x7000:0x6000)+(r+d*R)*32+x]=rd((k?0x5000:0x4000)+(r+d*R)*64+x*2);}
  for(;;){t.run_hold=1;for(int i=0;i<4;i++)tick(); if(!t.run_ok){t.run_hold=0;int q=0;for(;q<40&&!t.run_ok;q++)tick(); if(q==40)break; continue;}
   int T=t.run_tile,L=t.run_len; for(int i=0;i<L*16;i++) vram[T*16+i]=rd(T*32+i*2); bytes+=L*32;blocks++; t.run_take=1;tick();t.run_take=0;t.run_hold=0;tick();}
  if(shots.count(n+1)||(every&&(f%every)==0)){ // every tile the console holds must be the game's
   std::string bad; int nbad=0; for(int T=0;T<512;T++){bool same=true;for(int i=0;i<16&&same;i++)same=vram[T*16+i]==rd(T*32+i*2); if(!same){nbad++;bool used=false;for(int i=0;i<(tall?1024:896);i++)used|=(vram[0x6000+i]&0x7ff)==T; if(used)bad+=" "+std::to_string(T);}}
   if(!bad.empty()) printf("frame %d: %d tiles differ, of which on screen:%s\n",f,nbad,bad.c_str()); }
  if(bytes>worst)worst=bytes; if(bytes+blocks*51>10900)over++;
  // the rest of the game's picture goes by, then the console draws with what was recorded
  while(t.y!=H) {tick();} for(int i=0;i<H;i++) hsb[i]=rd(0x7000+i*4); int ev=t.events; if(ev>evmax)evmax=ev; std::vector<u16> e0(ev),e1(ev); for(int i=0;i<ev;i++){e0[i]=rd(0x7400+i*4);e1[i]=rd(0x7402+i*4);}
  n=f; pad=0; for(auto&s:sc)if(n>=s.f&&n<s.f+s.l)pad|=s.k; t.pad=pad;
  fprintf(log,"%d,%ld,%d,%d,%d,%04x\n",n,bytes,blocks,ev,on?1:0,t.a);
  bool shot=shots.count(n)||(every&&n%every==0); if(shot){ int e=0,bd=0; 
   for(int y=0;y<H;y++){ while(e<ev&&(e0[e]>>8)<=y){int k=e0[e]&31; if(e0[e]&0x80){ if(e0[e]&0x40)pal[35]=pal[16+(e1[e]&15)]; else on=e1[e]&1;} else {pal[k]=e1[e];if(k==0)pal[33]=e1[e];if(k==16)pal[34]=e1[e];} e++;}
    int spr[256]={0},cnt=0; if(on) for(int s=0,g=1;g||s;g=0){ int yy=(sat[s*4]&1023)-(tall?128:144),h=sat[s*4+1]&0x100?16:8; if(y>=yy&&y<yy+h&&cnt<16){cnt++;int xx=(sat[s*4+3]&511)-128,T=(sat[s*4+2]&0x7ff)+((y-yy)>>3),r=(y-yy)&7;for(int p=0;p<8;p++){int d=vram[T*16+r*2+(p>>2)]>>(12-4*(p&3))&15;int X=xx+p;if(d&&X>=0&&X<256&&!spr[X])spr[X]=16+d;}} s=sat[s*4+1]&127; if(!s)break;}
    for(int x=0;x<256;x++){ int col=35; if(on&&!((r0&0x20)&&x<8)){ int vv=(r0&0x80)&&x>=192?0:vs,py=(y+vv)&511,px=(x-hsb[y])&255; auto pix=[&](int base,int&pri){int w=vram[base+(py>>3)*32+(px>>3)];int xx=px&7,yy=py&7;if(w&0x800)xx=7-xx;if(w&0x1000)yy=7-yy;pri=w>>15;int d=vram[(w&0x7ff)*16+yy*2+(xx>>2)]>>(12-4*(xx&3))&15;return d?(w>>13&3)*16+d:0;};
      int pa,pb,A=pix(0x6000,pa),B=pix(0x7000,pb); col=(A&&pa)?A:spr[x]?spr[x]:A?A:B?B:35; }
     int m=pal[col]; static const int lv[8]={0,52,87,116,144,172,206,255}; out[y][x][0]=lv[m>>1&7];out[y][x][1]=lv[m>>5&7];out[y][x][2]=lv[m>>9&7]; } }
   FILE*o=fopen((pre+"-"+std::to_string(n)+".ppm").c_str(),"wb"); fprintf(o,"P6 256 %d 255\n",H); fwrite(out,3,256*H,o); fclose(o); (void)bd; }
  else {for(int e=0;e<ev;e++) if(!(e0[e]&0x80)) pal[e0[e]&31]=e1[e];}
 }
 fclose(log); printf("%s frames %d worst %ld bytes, over budget %d times, most events %d, most cut sprites %d\n",pre.c_str(),n,worst,over,evmax,cuts); return 0; }
