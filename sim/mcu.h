// Stands in for the EverDrive's controller: fetches the console's bytes over SPI and answers the file commands EverSystem uses.
// It is written from Krikzz's published launcher code, not from the controller's own. options.dat is the file on the card.
#include <vector>
#include <deque>
#include <string>
typedef std::vector<unsigned char> Bytes;
static Bytes sp_out,sp_in; static size_t sp_bit=0; static int sp_phase=0; static bool sp_busy=false,sp_read=false;
static std::deque<unsigned char> heard; static Bytes say; static int result=0; static bool opened=false,writable=false; static size_t want=0; static long mcu_wait=0;
static void spi(bool rd,Bytes d){ // n bytes to or from the queue. A read starts n bytes before the queue's end, as one more is always fetched
  unsigned at=rd?0x1820000-1:0x1810000; sp_out={(unsigned char)(rd?0xa1:0xa0),(unsigned char)at,(unsigned char)(at>>8),(unsigned char)(at>>16),(unsigned char)(at>>24)};
  if(rd)sp_out.insert(sp_out.end(),{0,0}); else {sp_out.insert(sp_out.end(),d.begin(),d.end());sp_out.push_back(0);} sp_in.assign(sp_out.size(),0); sp_bit=0;sp_phase=0;sp_busy=true;sp_read=rd; }
static void obey(){
  while(heard.size()>=4&&!want&&!(heard[0]=='+'&&heard[1]==(unsigned char)~'+'))heard.pop_front();
  if(want){ if(heard.size()<want)return; FILE*f=fopen("options.dat","wb"); for(size_t i=0;i<want;i++){fputc(heard.front(),f);heard.pop_front();} fclose(f); fprintf(stderr,"MCU wrote %d bytes\n",(int)want); want=0;result=0;mcu_wait=400000;return; }
  if(heard.size()<4)return; int c=heard[2]; if((c^heard[3])!=255){fprintf(stderr,"MCU bad command\n");heard.pop_front();return;}
  auto u32=[&](int i){return heard[i]<<24|heard[i+1]<<16|heard[i+2]<<8|heard[i+3];}; size_t used=4;
  if(c==0x10){say={0xa5,(unsigned char)result};}
  else if(c==0xc9){ if(heard.size()<7)return; size_t n=heard[5]<<8|heard[6]; if(heard.size()<7+n)return; std::string p(heard.begin()+7,heard.begin()+7+n); int m=heard[4]; used=7+n;
    FILE*f=fopen("options.dat","rb"); bool there=f; if(f)fclose(f); result=p!="MEGA/edapp/smg/options.dat"?5:getenv("NOCARD")?3:there||(m&0x10)?0:4; opened=!result; writable=m&2; fprintf(stderr,"MCU open %s mode %x result %d\n",p.c_str(),m,result); }
  else if(c==0xce){result=opened?0:9;opened=false;}
  else if(c==0xca){ if(heard.size()<8)return; used=8; int n=u32(4); FILE*f=opened?fopen("options.dat","rb"):0; if(!f)say={9}; else{say={0};for(int i=0;i<n;i++){int b=fgetc(f);say.push_back(b<0?0:b);}fclose(f);} fprintf(stderr,"MCU read %d\n",n); }
  else if(c==0xcc){ if(heard.size()<8)return; used=8; if(!opened||!writable)say={9}; else{say={0};want=u32(4);} }
  else fprintf(stderr,"MCU unknown command %x\n",c);
  heard.erase(heard.begin(),heard.begin()+used); }
static void mcu(){ static bool off=getenv("NOMCU"); 
  if(off){t.ss=1;return;}
  if(!sp_busy){ t.ss=1;t.sck=0; if(mcu_wait){mcu_wait--;return;} if(!say.empty()){spi(false,say);say.clear();} else if(!t.idle)spi(true,{}); else obey(); return; }
  if(sp_bit==sp_out.size()*8){ t.ss=1;t.sck=0;sp_busy=false; if(sp_read){heard.push_back(sp_in[6]);obey();mcu_wait=6;} else mcu_wait=6; return; }
  t.ss=0; if(sp_phase==0){t.sck=0;t.mosi=(sp_out[sp_bit>>3]>>(7-(sp_bit&7)))&1;} else {sp_in[sp_bit>>3]=sp_in[sp_bit>>3]<<1|(t.miso&1);t.sck=1;sp_bit++;} sp_phase^=1; }
