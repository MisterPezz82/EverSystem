// Serves MAME's cartridge accesses from the real FPGA code. Requests: {op, clock, address, data, byte mask}
#include "Vboard.h"
#include <cstdio>
#include <cstdlib>
static Vboard t; static long now=0;
#include "mcu.h"
static void tick(){if(now%2==0)mcu();t.clk=0;t.eval();t.clk=1;t.eval();now++;}
static void rel(){ if(t.rd){t.rd=0;for(int i=0;i<4;i++)tick();} }
int main(int c,char**v){ Verilated::commandArgs(c,v);
  FILE*q=fopen(v[1],"rb"),*r=fopen(v[2],"wb"); t.reset=1;for(int i=0;i<2000;i++)tick();t.reset=0;for(int i=0;i<200000;i++)tick(); now=0; fprintf(stderr,"ready\n");
  #pragma pack(push,1)
  struct{unsigned char op;unsigned long long clk;unsigned a;unsigned short d,m;}m;
  #pragma pack(pop)
  long lag=0,hist[40]={0},syncs=0,offs[313]={0},last=0;
  while(fread(&m,sizeof m,1,q)==1){
    if(m.op=='Q')break;
    long to=(long)m.clk; if(!t.live&&to-now>60)now=to-60; while(now<to)tick(); if(now-to>lag)lag=now-to;
    if(m.op=='W'){rel(); t.a=m.a;t.wd=m.d;t.wr=m.m;for(int i=0;i<11;i++)tick();t.wr=0;for(int i=0;i<4;i++)tick(); if(m.a==0x3e0014&&t.live){syncs++;if(syncs>5)offs[t.y%313]++;} continue;}
    // block copy words follow each other every 766 ns with the display off; here they come faster, so later ones are never late
    bool D=m.op=='D'; int hold=D?9:14,gap=D?4:4; rel(); t.a=m.a;t.rd=1; int k=0; unsigned short p=0; for(int i=1;i<=hold;i++){tick(); if(t.rdata!=p||i==1){p=t.rdata;k=i;}}
    t.rd=0; for(int i=0;i<gap;i++)tick(); hist[k]++; fwrite(&p,2,1,r);fflush(r);
  }
  printf("answers settled after (23 ns steps):");for(int i=0;i<40;i++)if(hist[i])printf(" %d:%ld",i,hist[i]); printf("\ngame line at each sync:");for(int i=0;i<313;i++)if(offs[i])printf(" %d:%ld",i,offs[i]);
  printf("\nfurthest behind %ld clocks\n",lag); t.final(); fflush(stdout);_Exit(0); }
