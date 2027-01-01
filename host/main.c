/* SPDX-License-Identifier: GPL-3.0-or-later */
typedef unsigned short u16;
typedef unsigned char u8;
typedef unsigned long u32;
#define REG8(a) (*(volatile u8 *)(a))
#define REG(a) (*(volatile u16 *)(a))
#define CTRL (*(volatile u32 *)0xc00004)
#define VREG REG(0xc00004)
#define DATA REG(0xc00000)
#define DATAL (*(volatile u32 *)0xc00000)
#define CART(n) REG(0x3e0000+2*(n))
#define WIN 0x300000UL
#define ROM 0x8000UL        /* the game follows this 32 KiB launcher */
#define SMALL __attribute__((optimize("Os"),noinline))
#define PLAINLY __attribute__((optimize("Os","no-tree-loop-distribute-patterns"),noinline))   /* no memcpy, no memset */
#include "font.h"
/* The game's own tiles, name table and sprites live in the console's video memory and its chip draws the picture:
   0000 the game's 512 tiles, 4000 three plain tiles, 5000 font, c000 plane A, d000 window, e000 plane B (the colour
   behind each cell), f400 sideways scroll, f800 sprites. Palette lines 0 and 1 are the game's two. Line 2 holds
   colour 0 of each (1, 2) and the border (3).
   The FPGA keeps the game one line ahead of the end of the console's picture:
     207  the FPGA is told the time, so that the game stays in step
     208  the display goes off. Sprites, changed rows and changed tiles go over, in the game's lines 1 to about 66
     233  the colours go, in lines a television hides, where their dots can't be seen (258 on a 50 Hz console)
     0-14 the display comes on, behind a window in the border colour
     16   the game's line 0. The FPGA recorded it 70 lines ago, so each line's scroll and any change of colour
          partway down are known in time to be repeated. */
#define FONT 0x280
#define PLAIN 0x200
static u32 vram(u16 a) { return 0x40000000UL|((u32)(a&0x3fff)<<16)|(a>>14); }
static u16 glance(void) { return REG(0xc00008)>>8; }
/* A reading taken as the counter moves can be wrong, so two in a row must agree. */
static u16 line(void) { u16 a=glance(),b; while((b=glance())!=a) a=b; return a; }
static void at_next(u8 y,u16 v) {
    __asm__ volatile("1: cmp.b (%0),%1; bhi.s 1b; move.w %2,(%3)"
        :: "a"(0xc00008),"d"(y),"d"(v),"a"(0xc00004) : "cc","memory");
}
/* The same at the next change of line, whichever it is, as in EverGear. Switched on more than about 77 cycles into a line,
   the display shows stray dots at the left (seen on a console with EverGear 1.0). MAME doesn't draw them. */
static void at_change(u16 v) {
    u8 y,ok;
    do {
        y=line();
        __asm__ volatile("moveq #0,%0; cmp.b (%1),%2; bne.s 2f; 1: cmp.b (%1),%2; beq.s 1b; move.w %3,(%4); moveq #1,%0; 2:"
            : "=&d"(ok) : "a"(0xc00008),"d"(y),"d"(v),"a"(0xc00004) : "cc","memory");
    } while(!ok);
}
static void at_line(u8 y,u16 v) { while(line()<y-1) {} at_next(y,v); }
/* At 50 Hz the counter reads 0-255, 0-2, 202-255, so only 3-201 are sure to be in the picture. */
static void vblank(void) { while(line()>=202 || line()<3){} while(line()<224){} }
static u16 pal;                                        /* the console runs at 50 Hz: 313 lines instead of 262 */
/* Use the running VDP, including on switched consoles. Region is separate.
   Never block on the version register or a disagreement with its region bits. */
static u16 standard(void) {
    u16 a=VREG,b=VREG,c=VREG;
    return (((a&b)|(a&c)|(b&c))&1)<<2;
}
static u16 began;                                      /* the console's line when the game began its line 0: normally 207 or 223 */
/* The console's real line below its picture, 208-312, from the game's. The counter repeats itself there at 50 Hz. */
static u16 deep(void) { u16 a=CART(5),b; while((b=CART(5))!=a) a=b; return a+began; }
static u8 phase(u16 port,u8 th) {
    REG8(0xa10003+port)=th;
    __asm__ volatile("nop; nop; nop; nop; nop; nop; nop; nop" ::: "memory");
    return REG8(0xa10003+port);
}
/* pause 7, button 2 5, button 1 4, right 3, left 2, down 1, up 0. A and B are button 1, C is button 2, Start is pause.
   A and B are the same button to a game, so no game needs both. Held together with Start they open the menu. */
static u16 combo;
static u8 poll(u16 port) {
    u8 hi=~phase(port,0x40),lo=~phase(port,0);
    phase(port,0x40);
    if((hi&0x10) && (lo&0x30)==0x30 && (hi&3)!=3) { combo=1; return 0; }
    return (hi&0x3f)|(lo&0x10)|((lo&0x20)<<2);
}
static u8 key_a(void) { u8 a=~phase(0,0)&0x10; phase(0,0x40); return a; }

/* ---- the screen before the game */
#include "size.h"
#include "splash.h"
#define ART 0x300                                      /* the screen's tiles. They stay there for the menu. */
#define GREY 0x4000                                    /* palette line 2 */
#define GOLD 0x6000                                    /* palette line 3, the screen's own colours */
static void text(u16 look,u16 x,u16 y,const char *s) { CTRL=vram(0xc000+(y*32+x)*2); while(*s) DATA=look|(FONT+(u8)*s++-32); }
static void cell(u16 x,u16 y,u16 v) { CTRL=vram(0xc000+(y*32+x)*2); DATA=GOLD+ART+v; }
static u16 dd_patterns;
/* Start the SMS frame ahead of the host blanking interval. Double Dragon
   streams fighter patterns during active display, after writing the SAT.
   At host line 208 we want the game near line 153, with time to transfer
   patterns before its next vertical interrupt on line 192. */
#define DD_SYNC 55
static u16 size,kind,turbo,region,legacy_active;
static u16 limit,mute,edge,black,swap;                 /* the menu's: 8 sprites a line, FM off, left edge shown, black border, pads */
/* What games are told about where the console was sold. Auto goes by the Mega Drive's version register. */
static u16 japan(void) { return region?region==1:!(REG8(0xa10001)&0x80); }
static u16 scale(u16 v,u16 k) { __asm__("mulu.w %1,%0" : "+d"(v) : "d"(k) : "cc"); return v>>3; }
SMALL static void fade(u16 k) {                        /* 0 black to 8 full. Call after vblank() */
    if(VREG&1) while(line()>=202) {} else while(line()>=224 && line()<232) {}     /* the border still shows: no dots in it */
    CTRL=0xc0600000;
    for(u16 i=0;i<16;i++) { u16 c=splash_pal[i],v=0; for(u16 b=1;b<12;b+=4) v|=scale((c>>b)&7,k)<<b; DATA=v; }
    CTRL=0xc0460000; DATA=scale(1,k)<<9;               /* line 2: the background, then the text */
    u16 x=scale(6,k)<<1; CTRL=0xc05e0000; DATA=x|(x<<4)|(x<<8);
}

/* ---- the settings, kept in a file on the SD card through the EverDrive's own controller. The commands are Krikzz's (edio).
   Nothing here may hang: without an answer the game simply starts with the usual settings. */
#define LINK CART(32)
#define SAVED 16
static u8 saved[SAVED];                                /* what the file holds */
static u16 trouble;                                    /* 0, or why the settings can't be kept */
SMALL static u16 hear(u32 tries) { while(CART(33)&0x8000) if(!--tries) { trouble=0xff; return 0xff; } return LINK&255; }
SMALL static void say(const u8 *b,u16 n) { while(n--) LINK=*b++; }
SMALL static void order(u8 c) { LINK='+'; LINK='+'^255; LINK=c; LINK=c^255; }
SMALL static u16 answer(void) {                       /* how the last command went. A card may take a while to write */
    order(0x10); if(hear(300000)!=0xa5) return trouble=0xff;
    return hear(20000);
}
SMALL static u16 open(u8 how) {
    static const u8 name[]="MEGA/edapp/smg/options.dat";
    order(0xc9); LINK=how; LINK=0; LINK=sizeof name-1; say(name,sizeof name-1);
    return answer();
}
PLAINLY static void pack(u8 *b) {
    u8 sum=0x5a; for(u16 i=0;i<SAVED;i++) b[i]=0;
    b[0]='E'; b[1]='S'; b[2]='O'; b[3]=1; b[4]=turbo; b[5]=region; b[6]=limit; b[7]=mute; b[8]=edge; b[9]=black; b[10]=swap;
    for(u16 i=0;i<SAVED-1;i++) sum+=b[i];
    b[SAVED-1]=sum;
}
PLAINLY static void remember(void) {                    /* writes the file if a setting has changed */
    static const u8 length[4]={0,0,0,SAVED}; u8 b[SAVED]; u16 same=1;
    pack(b); for(u16 i=0;i<SAVED;i++) if(b[i]!=saved[i]) same=0;
    if(same || trouble==0xff) return;
    trouble=open(0x12); if(trouble) return;            /* write, made if it isn't there */
    order(0xcc); say(length,4);
    u16 bad=hear(300000); if(!bad) { say(b,SAVED); bad=answer(); }
    if(trouble==0xff) return;
    order(0xce); u16 shut=answer(); trouble=bad?bad:shut;
    if(!trouble) for(u16 i=0;i<SAVED;i++) saved[i]=b[i];
}
PLAINLY static void recall(void) {
    static const u8 length[4]={0,0,0,SAVED}; u8 b[SAVED],sum=0x5a;
    pack(saved);                                       /* the usual settings, until the file says otherwise */
    LINK=0; LINK=0; for(u16 i=0;i<600 && !(CART(33)&0x8000);i++) (void)LINK;
    order(0x10); if(hear(20000)!=0xa5) { trouble=0xff; return; }
    hear(20000); if(trouble || open(1)) return;        /* no file yet */
    order(0xca); say(length,4);
    u16 bad=hear(300000); if(!bad) for(u16 i=0;i<SAVED;i++) b[i]=hear(20000);
    if(trouble) return;
    order(0xce); if(answer() || bad) return;
    for(u16 i=0;i<SAVED-1;i++) sum+=b[i];
    if(sum!=b[SAVED-1] || b[0]!='E' || b[1]!='S' || b[2]!='O' || b[3]!=1 || b[5]>2) return;
    turbo=b[4]&1; region=b[5]; limit=b[6]&1; mute=b[7]&1; edge=b[8]&1; black=b[9]&1; swap=b[10]&1; pack(saved);
}
static u16 held,linger,b_up;                           /* held: 1 C, for the options. 2 Start */
static void draw_boost(void) { const u16 *c=boost_cells+(turbo?3*BOOST_W:0); for(u16 y=0;y<3;y++) for(u16 x=0;x<BOOST_W;x++) cell(BOOST_X+x,BOOST_ROW+y,*c++); }
static void boost_button(void) { u16 b=~phase(0,0x40)&0x10; if(b && b_up) { turbo^=1; draw_boost(); linger=50; } b_up=!b; }
static void frames(u16 n) { for(;n;n--) { vblank(); boost_button(); u8 k=poll(0); if(k&0x80) held=2; else if((k&0x20) && !held) held=1; if(linger) linger--; } }
static void wink(const u16 *c) { for(u16 i=0;i<EYE_N;i++) cell(EYE_X+i,EYE_ROW,c[i]); }
static void egg(u16 x,u16 n) { CTRL=vram(0xf800); DATA=128+BAR_ROW*8-15; DATA=0x0500; DATA=GOLD+ART+EGG_TILE+n*4; DATA=128+BAR_X*8-8+x; }
static const char *const sizes[]={"32 KB  ","64 KB  ","128 KB ","256 KB ","512 KB ","1024 KB","2048 KB","4096 KB"};
static const char *const kinds[]={"SEGA       ","CODEMASTERS","KOREAN     ","SG-1000    "};
static const char *region_name(void) { return region?region==1?"JAPAN      ":"EXPORT     ":japan()?"AUTO JAPAN ":"AUTO EXPORT"; }
SMALL static void show(void) { text(GREY,19,21,sizes[size]); text(GREY,19,22,kinds[kind]); text(GREY,19,23,region_name()); text(GREY,19,24,mute?"OFF":"ON "); }
/* Draws the loading screen's map: all of it on plane A, or the logo and the stars at the sides on the menu's window. */
SMALL static void draw(u16 menu) {
    const u16 *m=splash_map; u16 x=0,y=0,n;
    while((n=*m++)) {
        u16 v=*m++;
        for(;n;n--) {
            if(!menu) cell(x,y,v);
            else {
                u16 to=y>=LOGO_ROW && y<LOGO_ROW+4?y-LOGO_ROW+1:y>12 && (x<3 || x>28)?y:0;
                if(to) { CTRL=vram(0xd000+(to*32+x)*2); DATA=0x8000|(GOLD+ART+v); }
            }
            if(++x==32) { x=0; y++; }
        }
    }
}
SMALL static void setup(void) {
    static const u8 roll[4]={0,1,0,2};
    CTRL=vram(PLAIN*32); for(u16 c=0x1111;c<=0x3333;c+=0x1111) for(u16 i=0;i<16;i++) DATA=c;
    CTRL=vram(FONT*32);
    for(u16 i=0;i<64*8;i++) { u8 b=font_bits[i]; u32 v=0; for(u16 k=0;k<8;k++) { v<<=4; v|=b&0x80?15:3; b<<=1; } DATAL=v; }
    CTRL=vram(ART*32); for(u16 i=0;i<SPLASH_TILES*8;i++) DATAL=splash_tiles[i];
    /* the window hides line 15 of a game, where the display is already on: border colour, in front of everything */
    CTRL=vram(0xd000); for(u16 i=0;i<1024;i++) DATA=0xc000|(PLAIN+2);
    /* Double Dragon (World), Sega header checksum and product ID.
       Match the cartridge even when the EverDrive pads it to 512 KiB. */
    dd_patterns=REG(ROM+0x7ffa)==0xc65c && REG(ROM+0x7ffc)==0x1270 &&
                REG(ROM+0x7ffe)==0x004f && REG(ROM+0x0970)==0x3a20;
    size=detect_size(); kind=codemasters(); recall();
    if(REG(ROM+0xfff0)==0x4556 && REG(ROM+0xfff2)==0x4552 &&
       REG(ROM+0xfff4)==0x5359 && REG(ROM+0xfff6)==0x5354 &&
       REG(ROM+0xfff8)==0x454d && REG(ROM+0xfffa)==0x2d53 &&
       REG(ROM+0xfffc)==0x4731 && REG(ROM+0xfffe)==0x3030) {
        kind=3; size=1;
    }
    vblank(); fade(0); draw(0); draw_boost();
    text(GREY,28,1,"0.9"); text(GREY,1,1,standard()?"PAL 50 HZ":"NTSC 60 HZ"); { const char *t=sizes[size]; text(GREY,kind?6:10,21,t); text(GREY,kind?15:19,21,kinds[kind]); }
    text(GOLD,8,23,"C"); text(GREY,10,23,"MORE OPTIONS"); text(GOLD,2,25,"A+B+START"); text(GREY,12,25,"IN A GAME FOR MENU");
    egg(0,0);
    vblank(); VREG=0x9200; VREG=0x8144;
    for(u16 k=1;k<=8;k++) { frames(1); fade(k); }
    u16 at=0;
    for(u16 f=0;f<128 && !held;f++) {                  /* about two seconds, time enough to press a button */
        frames(1); at+=1+(f&1);
        egg(at,roll[(f>>3)&3]);
        cell(BAR_X+((at-1)>>3),BAR_ROW,LIT_CELL);
    }
    while(linger && !held) frames(1);                  /* time to see the last change */
    if(!held) { egg(at,0); frames(5); egg(at,3); frames(6); egg(at,4); wink(wink_cells); frames(14); wink(open_cells); frames(5); }
    if(held==1) {
        CTRL=vram(0xf800); DATA=0; DATA=0;             /* no egg: its track makes way */
        for(u16 x=BAR_X;x<BAR_X+BAR_N;x++) cell(x,BAR_ROW,0);
        for(u16 y=21;y<27;y++) text(GREY,2,y,"                            ");
        text(GOLD,12,15,"OPTIONS");
        text(GOLD,3,21,"< >"); text(GREY,8,21,"SIZE"); text(GOLD,3,22,"DOWN"); text(GREY,8,22,"CARTRIDGE"); text(GOLD,3,23,"A"); text(GREY,8,23,"REGION"); text(GOLD,3,24,"UP"); text(GREY,8,24,"FM SOUND");
        text(GOLD,10,26,"START"); text(GREY,16,26,"PLAY"); show();
        u8 old=0xff,a_old=1;
        for(;;) {
            vblank(); boost_button(); u8 k=poll(0),e=k&~old; old=k; u8 a=key_a(),ae=a&~a_old; a_old=a;
            if(e&8) size=(size+1)&7;
            if(e&4) size=(size-1)&7;
            if(e&1) mute^=1;
            if(e&2) kind=kind==3?0:kind+1;
            if(ae) region=region==2?0:region+1;
            if(e&15 || ae) show();
            if(e&0x80) break;
        }
    }
    for(u16 k=8;k--;) { vblank(); fade(k); }
    remember();
    do vblank(); while(poll(0)|poll(6-4));
    CTRL=vram(0xf800); DATA=0; DATA=0; DATA=0; DATA=0;
}
static u16 mode(void) { return ((kind>=2)<<11)|(japan()<<10)|(turbo<<9)|((kind&1)<<8)|((2u<<size)-1); }
static void options(void) { CART(4)=mode(); CART(24)=(limit<<1)|!mute; }
/* The console's side of a game starting: the FPGA counts on cleared tiles */
SMALL static u16 prepare(void) {
    options();
    vblank(); VREG=0x8104;
    CTRL=0xc0420000; DATA=0; DATA=0; DATA=0;
    CTRL=vram(0); for(u16 i=0;i<0x1000;i++) DATAL=0;
    CTRL=vram(0xc000); for(u16 i=0;i<0x400;i++) DATAL=0;
    CTRL=vram((PLAIN+3)*32); for(u16 i=0;i<16;i++) DATA=0;
    legacy_active=0;
    return CART(4)==mode();
}
static void fail(u16 c) { VREG=0x8700; CTRL=0xc0000000; DATA=c; VREG=0x8104; for(;;){} }

/* ---- the menu inside a game. The FPGA holds the game still. The window, in front of everything, covers the picture. */
static const char *const items[]={"SPEED BOOST","SPRITES A LINE","FM SOUND","REGION","LEFT EDGE","BORDER","SWAP PADS","RESTART GAME","BACK TO GAME"};
#define ITEMS 9
#define ROW(i) (6+(i)*2+((i)>6))
SMALL static void window(void) { CTRL=vram(0xd000); for(u16 i=0;i<32*28;i++) DATA=0xc000|(PLAIN+2); }
SMALL static void wtext(u16 look,u16 x,u16 y,const char *t) { CTRL=vram(0xd000+(y*32+x)*2); while(*t) DATA=0x8000|look|(FONT+(u8)*t++-32); }
SMALL static const char *value(u16 i) {
    switch(i) {
        case 0: return turbo?"ON      ":"OFF     ";
        case 1: return limit?"8       ":"UP TO 16";
        case 2: return mute?"OFF     ":"ON      ";
        case 3: return region_name();
        case 4: return edge?"SHOWN   ":"HIDDEN  ";
        case 5: return black?"BLACK   ":"GAME    ";
        case 6: return swap?"ON      ":"OFF     ";
    }
    return "";
}
SMALL static void item(u16 i,u16 on) {
    u16 look=on?GOLD:GREY;
    CTRL=vram(0xd000+(ROW(i)*32+3)*2); DATA=0x8000|(on?GOLD+ART+POINT_CELL:GREY+PLAIN+2);
    wtext(look,5,ROW(i),items[i]); if(i<7) wtext(look,20,ROW(i),value(i));
}
/* Called at a fixed line. Returns at the same line with the game going again, or 1 to start it afresh. */
SMALL static u16 menu(u16 at) {
    u16 pick=ITEMS-1,restart=0; u8 old=0xff;
    CART(2)=3; CART(3)=0; VREG=0x8114;
    if(legacy_active) {
        CTRL=vram(ART*32);
        for(u16 i=0;i<SPLASH_TILES*8;i++) DATAL=splash_tiles[i];
        CART(25)=128;
    }
    window(); draw(1); wtext(GOLD,3,26,"UP DOWN"); wtext(GREY,11,26,"CHOOSE"); wtext(GOLD,20,26,"B"); wtext(GREY,22,26,"CHANGE");
    for(u16 i=0;i<ITEMS;i++) item(i,i==pick);
    if(trouble) wtext(GREY,4,24,"NOT SAVED TO THE SD CARD");
    vblank(); fade(8); VREG=0x921c; VREG=0x8004; VREG=0x8154;
    for(;;) {
        vblank(); u8 k=poll(0),e=k&~old; old=k;
        if(combo) { old=0xff; combo=0; }
        u16 was=pick;
        if(e&1) pick=pick?pick-1:ITEMS-1;
        if(e&2) pick=pick==ITEMS-1?0:pick+1;
        if(e&0x1c) {
            u16 back=e&4;
            if(pick==0) turbo^=1; else if(pick==1) limit^=1; else if(pick==2) mute^=1; else if(pick==4) edge^=1;
            else if(pick==5) black^=1; else if(pick==6) swap^=1;
            else if(pick==3) region=back?(region?region-1:2):(region==2?0:region+1);
            else if(e&0x10) { restart=pick==7; break; }
        }
        if(e&0x1f) {
            if(was!=pick) item(was,0);
            item(pick,1); wtext(GREY,4,24,pick==2 || pick==3?"SOME GAMES NEED A RESTART":"                         ");
        }
        if(e&0xa0) break;
    }
    do { combo=0; vblank(); if((poll(0)|poll(2))&0xb0) combo=1; }   /* a held direction may carry on into the game */ while(combo);
    remember(); options();
    vblank(); VREG=0x8114; window();
    if(restart) { CART(2)=4; return 1; }              /* stop, and clear the game's memory */
    while(line()>=180 || line()<16) {}
    while(line()<at) {}
    CART(2)=1; return 0;
}

/* ---- the game */
/* One VDP block copy: length, source, step and command, ready to send. */
#define RUNS 128
struct dma { u32 w[4]; };
static struct dma sat,colours,line2,cut,scroll,runs[RUNS];
static u16 run_n,run_at,run_words[RUNS],cost;            /* changed tiles still to send: how many, and the first. They go round */
static void make(struct dma *d,u16 words,u32 from,u32 cmd) {
    u32 s=(WIN+from)>>1;
    d->w[0]=((u32)(0x9400|(words>>8))<<16)|0x9300|(words&255);
    d->w[1]=((u32)(0x9500|(s&255))<<16)|0x9600|((s>>8)&255);
    d->w[2]=((u32)(0x9700|(u16)(s>>16))<<16)|0x8f02;
    d->w[3]=cmd|0x80;
}
/* The command's last word starts the copy and must come from work RAM. */
static inline void go(const struct dma *d) {
    __asm__ volatile("move.l (%0)+,(%1)\n\tmove.l (%0)+,(%1)\n\tmove.l (%0)+,(%1)\n\tmove.w (%0)+,(%1)\n\tmove.w (%0)+,(%1)"
        : "+a"(d) : "a"(0xc00004) : "memory");
#ifdef REAL_DMA
    /* Test builds only. MAME copies 222 words a line, a console 83 with the display off. This waits for the difference,
       3.65 cycles a word: 10 cycles a turn, so 3 turns for 8 words and a little less for the way here. */
    { const u8 *b=(const u8 *)d-16; u16 w=((u16)b[1]<<8)|b[3]; w=(w>>2)+(w>>3); __asm__ volatile("1: dbra %0,1b" : "+d"(w) :: "cc"); }
#endif
}
/* Takes the next run of changed tiles from the FPGA, which writes out the copy commands itself. */
static u16 take(void) {
    if(run_n==96) return 0;
    u16 k=(run_at+run_n)&(RUNS-1);
    const volatile u32 *s=(const volatile u32 *)0x3e0020; u32 *w=runs[k].w;
    w[0]=s[0]; if(!(w[0]>>16)) return 0;               /* the first word alone tells whether there is one */
    w[1]=s[1]; w[2]=s[2]; w[3]=s[3]; CART(11)=1;
    run_words[k]=((u16)(w[0]>>8)&0xff00)|(u8)w[0];
    /* The dedicated transfer already covers these tiles. Keep any
       run crossing the boundary so its suffix is never dropped. */
    if(dd_patterns && ((w[3]>>17)&0x1fff)+run_words[k]<=1536) return 1;
    run_n++;
    return 1;
}
/* A blank line takes 167 bytes, and a copy costs about a third of a line to start. There are 67 of them. */
#define BUDGET 5350                                   /* words */
#define START_COST 28
static u16 coloured;
/* Colours sent while any border shows leave dots in it, so they go in the lines a television hides: 232-250 at 60 Hz,
   256-274 at 50 Hz. The console's own counter goes back 6 lines in the middle of that, so the game's line is used. */
static u16 shadow[32];
/* PAL has time for a software copy. Stage one coherent palette before
   touching CRAM, so replay and the background use exactly the same data. */
SMALL static void send_colours(void) {
#ifdef PAL_CPU_TEST
    if(pal) {
        const volatile u16 *src=(const volatile u16 *)(WIN+0x6200);
        for(u16 i=0;i<32;i++) shadow[i]=src[i];
        u16 border=black?0:src[35];
        CTRL=0xc0000000;
        for(u16 i=0;i<32;i++) DATA=shadow[i];
        CTRL=0xc0420000;
        DATA=shadow[0]; DATA=shadow[16]; DATA=border;
        coloured=1;
        return;
    }
#endif
    go(&colours); go(&line2);
    if(black) { CTRL=0xc0460000; DATA=0; }
    coloured=1;
}
static void colour_time(void) { if(!coloured && deep()>=(pal?258:233)) send_colours(); }
/* Before a copy of this many words: if it would last past the hidden lines, wait for them and send the colours first. */
static void room(u16 words) {
    if(coloured || deep()+(words>>6)+2<(pal?272:247)) return;
    while(!coloured) colour_time();
}
static void rows(u16 lo16,u16 hi16,u16 from,u16 to,u16 tall) {
    u32 m=((u32)hi16<<16)|lo16; if(!tall) m&=0x0fffffff;
    if(!m) return;
    u16 lo=0,hi=31,R=tall?32:28; struct dma d;
    for(u32 b=m;!(b&1);b>>=1) lo++;
    for(;!(m&0x80000000UL);m<<=1) hi--;
    u16 n=hi-lo+1;
    /* the table is there twice, one copy under the other, because it wraps after 28 rows and the plane after 64 */
    room(n>=20?(n+R)<<5:n<<6);
    if(n>=20) { n+=R; make(&d,n<<5,from+(lo<<6),vram(to+(lo<<6))); go(&d); cost+=(n<<5)+START_COST; }
    else {
        make(&d,n<<5,from+(lo<<6),vram(to+(lo<<6))); go(&d);
        make(&d,n<<5,from+(lo<<6),vram(to+((lo+R)<<6))); go(&d); cost+=(n<<6)+2*START_COST+20;
    }
    colour_time();
}
struct change { u16 at,value; };
static struct change change[256];

static void apply(const struct change *c) {
    u16 k=c->at&31;
    if(c->at&0x80) {
        if(c->at&0x40) { if(black) return; CTRL=0xc0460000; DATA=shadow[16+(c->value&15)]; }
        else VREG=c->value&1?0x8154:0x8114;
        return;
    }
    CTRL=0xc0000000UL|((u32)(k<<1)<<16); DATA=c->value;
    if(!(k&15)) { CTRL=k?0xc0440000:0xc0420000; DATA=c->value; }
    shadow[k]=c->value;
}
/* Legacy graphics use one MD tile per screen cell. The upper third
   skips the font and the sprites in MD VRAM. Acknowledge only complete
   groups. Each copy stays inside one source and destination bank. */
static void legacy_copy(u16 words,u16 from,u16 dest) {
    struct dma d;
    make(&d,words,0x10000UL+from,vram(dest)); go(&d);
}
SMALL static void legacy_palette(const u16 *fixed,u16 back) {
    CTRL=0xc0000000;
    for(u16 i=0;i<16;i++) DATA=fixed[i];
    CTRL=0xc0460000; DATA=fixed[back&15];
    VREG=0x8700|(black?0:(back&15));
}
SMALL static void legacy_frame(u16 flags,u16 back) {
    static const u16 fixed[16]={0,0,0x2c2,0x6c4,0xe44,0xe66,0x44c,0xee2,
        0x44e,0x66e,0x4cc,0x6cc,0x2a2,0xa4c,0xccc,0xeee};
    /* Graphics I reuses 256 tiles. Other modes have a cell per tile. */
    static u16 resume;
    u16 layout=REG(WIN+0x1b010UL)&3, shared=layout&1;
    u16 entering=legacy_active!=1+layout;
    VREG=0x8004; VREG=0x9202; VREG=0x8b00;
    CTRL=0x40000010; DATA=496; DATA=496;
    CTRL=vram(0xf400); DATA=0; DATA=0;
    if(entering) {
        legacy_active=1+layout; resume=0; CART(25)=128;
        legacy_copy(1024,0xc800,0xe000);
        if(!shared) legacy_copy(1024,0xc000,0xc000);
    }
    legacy_copy(128,0xa000,0xf800);
    if(shared) legacy_copy(768,0xc000,0xc000);
    /* Update sprites before background patterns. Keep the current palette
       window, but spend the early blank lines on uploads as well. */
    u16 deadline=pal?305:255, target=pal?258:233, painted=0;
    u16 groups=layout==1?2:6;
    for(u16 j=0;j<groups+2;j++) {
        u16 block=j<2?6+j:resume;
        u16 mask=REG(WIN+0x1b000UL+2*block);
        for(u16 i=0;mask;i++,mask>>=1) if(mask&1) {
            u16 k=block*16+i,now=deep();
            if(now>=deadline) goto finish;
            if(!painted && now>=target) {
                legacy_palette(fixed,back); painted=1;
            }
            if(k<96) {
                u16 addr=k<<8;
                legacy_copy(128,addr,k<64?addr:addr+0x6000);
            } else {
                u16 addr=0x6000+((k-96)<<9);
                legacy_copy((flags&3)==3?256:(flags&3)?64:16,addr,addr);
            }
            CART(25)=k;
        }
        if(j>=2) resume=(block+1==groups)?0:block+1;
    }
finish:
    if(!painted) {
        while(deep()<target) {}
        legacy_palette(fixed,back);
    }
    if(pal) while(deep()<300) {}
    u16 y; do y=line(); while(y>=200 && y!=255);
    at_change(flags&0x40?0x8154:0x8114);
    while(line()<120) {}
    u8 one=poll(0);u16 save=combo;u8 two=poll(2);combo=save;
    if(combo) one=two=0;
    CART(3)=swap?((u16)one<<8)|two:((u16)two<<8)|one;
}
static void play(void) {
    struct dma patterns[2];
    if(dd_patterns) {
        make(&patterns[0],1024,0,vram(0));
        make(&patterns[1],512,0x800,vram(0x800));
    }
    make(&sat,256,0x6000,vram(0xf800)); make(&colours,32,0x6200,0xc0000000); make(&line2,3,0x6242,0xc0420000);
    combo=0;
    run_n=run_at=0;
    while(line()>=180 || line()<16) {}
    if(dd_patterns) { while(line()>=DD_SYNC) {} while(line()<DD_SYNC) {} }
    else while(line()<207) {}
    pal=standard(); CART(10)=1|pal; CART(3)=0; CART(2)=1;
    u16 tall=0;
    for(;;) {
        /* ---- the picture is over */
        u16 end=tall?224:208;
        if(combo && menu(end-3)) return;
        at_line(end-1,0x8f02); pal=standard();
        if(dd_patterns) began=DD_SYNC;
        else { CART(10)=(tall?3:1)|pal; began=end-1; }
        at_line(end,0x8114);
        u16 s=CART(9),flags=CART(10); tall=s>>15; coloured=0;
        if(!(flags&0x400)) {
            legacy_frame(flags,s&15); run_n=run_at=0; continue;
        }
        if(legacy_active) {
            legacy_active=0; VREG=0x8723;
            /* A Mode 4 game may have filled pattern RAM in legacy mode. */
            struct dma d;
            for(u16 i=0;i<4;i++) {
                make(&d,2048,i<<12,vram(i<<12)); go(&d);
            }
            CART(9)=1;
            make(&d,2048,0x4000,vram(0xc000));go(&d);
            make(&d,2048,0x5000,vram(0xe000));go(&d);
            while(line()>=180 || line()<16) {}
            continue;
        }
        go(&sat); cost=256+START_COST;
        CART(9)=1;                                     /* fix the list of changed rows */
        VREG=0x8004|(edge?0:(flags>>8)&0x20);                  /* the left column can be masked, as on the original */
        VREG=tall?0x9200:0x9202;
        u16 v=tall?s&255:((s&255)-16)&511;
        VREG=flags&0x8000?0x8b07:0x8b03;                /* the right 8 columns can be kept from scrolling */
        CTRL=0x40000010;
        for(u16 i=0;i<16;i++) { u16 w=i>=12 && (flags&0x8000)?(tall?0:496):v; DATA=w; DATA=w; }
        { u16 n=CART(24); if(n) { room(n<<5); make(&cut,n<<5,0x6400,vram((FONT+0x40)<<5)); go(&cut); cost+=(n<<5)+START_COST; } }
        /* Double Dragon reuses the low pattern slots for different fighters.
           Copy them with this SAT before any queued background work. */
        if(dd_patterns) {
            for(u16 i=0;i<2;i++) {
                u16 words=i?512:1024;
                room(words); go(&patterns[i]); cost+=words+START_COST; colour_time();
            }
        }
        rows(CART(12),CART(13),0x4000,0xc000,tall);
        rows(CART(14),CART(15),0x5000,0xe000,tall);
        u16 budget=(tall?2650:BUDGET)+(pal?4000:0);
        /* the cost is an estimate, and many small copies take longer. The picture must not start late. */
        u16 limit_line=(pal?313:262)+(tall?0:12)-9;
        if(dd_patterns) limit_line-=6; /* longer scroll DMA with the earlier sync */
        for(;;) {
            if(!run_n && !take()) break;
            /* Skipped runs still consume bus time. Stop fetching before
               scroll DMA even if the game is streaming tiles continuously. */
            if(!run_n) {
                colour_time();
                if(deep()+2>=limit_line) break;
                continue;
            }
            u16 c=run_words[run_at]+START_COST;
            if(cost+c>budget || deep()+(c>>6)>limit_line) break;
            cost+=c; room(c); go(&runs[run_at]); run_at=(run_at+1)&(RUNS-1); run_n--; colour_time();
        }
        /* What is left waits for the next picture, where it is. Moving it up took over 20 lines when there was a lot, and the
           display came on late: the top of the picture was covered when Sonic ran fast (seen on a console with 0.4). */
        while(!coloured) colour_time();
        /* sideways scroll of the lines already played */
        u16 sent=CART(6),top=tall?0:16,lines=tall?224:192;
        if(sent>lines) sent=lines;
        if(sent) { make(&scroll,sent*2,0x7000,vram(0xf400+top*4)); go(&scroll); }
        if(pal) while(deep()<300) {}                    /* the counter has been round once by then */
        u16 y; do y=line(); while(y>=200 && y!=255);   /* on as line 0 begins, or as the next one does if late */
        at_change(flags&0x40?0x8154:0x8114);
        /* ---- the console draws. Follow the game down the rest of its picture. */
#ifdef PAL_CPU_TEST
        if(!pal)
#endif
        { const volatile u32 *c=(const volatile u32 *)(WIN+0x6200); u32 *t=(u32 *)shadow; for(u16 i=0;i<16;i++) t[i]=c[i]; }
        u16 got=0,used=0,padded=0,synced=0;
        for(;;) {
            y=line(); if(y>=end-3) break;
            /* The event and scroll buffers restart at the SMS frame
               boundary. Consume only events from the current picture. */
            if(dd_patterns && !synced && y>=DD_SYNC) { CART(10)=1|pal; synced=1; }
            u16 e=synced?got:CART(7); if(e>256) e=256;
            if(got<e) { *(u32 *)&change[got]=*(const volatile u32 *)(WIN+0x7400+got*4); got++; }
            if(used<got) {
                u16 at=(change[used].at>>8)+top;
                if(y+2>=at) {
                    /* in the gap at the end of the line before */
                    while((y=line())+1<at) {}
                    if(y+1==at) while(!(VREG&4) && line()==y) {}
                    u16 same=change[used].at>>8;
                    while(used<got && (change[used].at>>8)==same) apply(&change[used++]);
                    continue;
                }
            }
            if(sent<lines) {
                u16 r=CART(6); if(r>lines) r=lines;
                if(sent<r) {
                    /* Up to 3 lines at a time: this must outrun the beam, and the chip takes 16 bytes a line. Nothing else until caught up. */
                    u16 n=r-sent; if(n>3) n=3;
                    CTRL=vram(0xf400+(top+sent)*4); const volatile u32 *h=(const volatile u32 *)(WIN+0x7000+sent*4); sent+=n;
                    do DATAL=*h++; while(--n);
                    if(sent<r) continue;
                }
            }
            if(!padded && y>=120) { u8 one=poll(0); u16 save=combo; u8 two=poll(2); combo=save; if(combo) one=two=0;
                CART(3)=swap?((u16)one<<8)|two:((u16)two<<8)|one; padded=1; }
            else if(run_n<90) take();
        }
    }
}
void main(void) {
    if(CART(0)!=0x534d || CART(1)!=6) fail(0x00e);     /* red: wrong mapper */
    VREG=0x8104;
    REG8(0xa1000b)=0x40;
    setup();
    REG(0xa11100)=0x100;                               /* keep the Z80 off the bus */
    for(;;) {
        if(!prepare()) fail(0xe0e);                    /* magenta: no readback */
        play();                                        /* comes back to start afresh */
    }
}
