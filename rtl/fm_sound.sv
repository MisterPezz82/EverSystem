// SPDX-License-Identifier: GPL-3.0-or-later
// The Mark III's FM sound chip (YM2413), written for EverSystem from public documentation of how the chip works.
// Nine channels of two operators, or six and five drums. One sample every 72 steps of ce (49,716 Hz). Between samples
// one set of arithmetic serves all 18 operators in turn: first every envelope and phase, then every output.
// The fixed instruments are those read from the chip itself by its researchers (tools/fmtables.py).
module fm_sound(input clk,reset,ce,input wr,a0,input [7:0] d,output reg signed [15:0] sound);
`include "fm_tables.svh"
    // ---- registers
    reg [5:0] at; reg [63:0] user; reg [5:0] drums; reg [7:0] lo[0:8]; reg [5:0] hi[0:8]; reg [7:0] iv[0:8]; integer i;
    always @(posedge clk) if(reset) begin
            at<=0;user<=0;drums<=0; for(i=0;i<9;i=i+1) begin lo[i]<=0;hi[i]<=0;iv[i]<=0; end end
        else if(wr) begin
            if(!a0) at<=d[5:0];
            else if(at<8) user[63-8*at[2:0]-:8]<=d;
            else if(at==6'h0e) drums<=d[5:0];
            else if(at[3:0]<9) case(at[5:4]) 1:lo[at[3:0]]<=d; 2:hi[at[3:0]]<=d[5:0]; 3:iv[at[3:0]]<=d; default:; endcase
        end
    // ---- one round for each sample
    reg [6:0] div; reg go;
    always @(posedge clk) begin go<=0; if(reset) div<=0; else if(ce) begin div<=div==71?7'd0:div+1'b1; go<=div==71; end end
    reg busy,pass; reg [3:0] st; reg [3:0] ch; reg car;
    wire drum=drums[5] && ch>=6;
    // ---- the tremolo, vibrato, envelope clock and noise
    reg [13:0] amc; reg [12:0] pmc; reg [23:0] egl; reg [22:0] lfsr;
    wire [13:0] tri_=amc<14'd6720 ?amc:14'd13503-amc; reg [5:0] am;
    // ---- what the current operator is set to
    reg [7:0] rlo; reg [5:0] rhi; reg [7:0] riv; reg [63:0] p; reg dr,kon;
    wire [7:0] flags=car?p[55:48]:p[63:56], ksltl=car?p[39:32]:p[47:40], adr=car?p[23:16]:p[31:24], slr=car?p[7:0]:p[15:8];
    wire [2:0] block=rhi[3:1]; wire [8:0] fnum={rhi[0],rlo};
    wire [3:0] ks=flags[4]?{block,fnum[8]}:{2'b00,block[2:1]};
    function [5:0] rate(input [3:0] r,input [3:0] k); reg [6:0] s; begin s={1'b0,r,2'b00}+{3'd0,k}; rate=r==0?6'd0:s[6]?6'd63:s[5:0]; end endfunction
    // attenuation of high notes, in steps of 3/32 dB
    reg [5:0] kb; always @* case(fnum[8:5]) 0:kb=0;1:kb=24;2:kb=32;3:kb=37;4:kb=40;5:kb=43;6:kb=45;7:kb=47;8:kb=48;9:kb=50;10:kb=51;11:kb=52;12:kb=53;13:kb=54;14:kb=55;default:kb=56; endcase
    wire [6:0] ka={1'b0,kb}-{1'b0,3'd7-block,3'd0}; wire [8:0] kd=(ka[6] || ksltl[7:6]==0)?9'd0:{3'd0,ka[5:0]}<<ksltl[7:6];
    // ---- operator state
    localparam DAMP=0,ATTACK=1,DECAY=2,SUSTAIN=3,RELEASE=4;
    reg [19:0] ph[0:17]; reg [9:0] eg[0:17]; reg [2:0] es[0:17]; reg ek[0:17]; reg [9:0] lv[0:17];
    wire [4:0] n={ch,car};
    initial for(i=0;i<18;i=i+1) begin ph[i]=0;eg[i]=1023;es[i]=RELEASE;ek[i]=0;lv[i]=0; end
    reg [19:0] cp; reg [9:0] ce_; reg [2:0] cs; reg ck; reg [5:0] r;
    // Two things MAME does its own way: here a note's two operators start together, when the carrier does, and a modulator
    // that is let go follows its own release rate. FM_LIKE_MAME is only for comparing with MAME.
`ifdef FM_LIKE_MAME
    localparam QUIET=10'h200; wire melody_mod=0; wire pair=0;
`else
    localparam QUIET=10'h1f0; wire melody_mod=!car && !(dr && ch>=7); wire pair=car && !(dr && ch>=7);
`endif
    reg start; reg [19:0] ms;
    // The envelope's step at each rate: how often, and by how much
    wire [3:0] rs=r[5:2]; wire [13:0] egfull=egl[13:0]<<rs; wire [2:0] sel=rs<=11?egfull[13:11]:egl[2:0];
    reg [3:0] inc;
    always @* begin
        case(rs)
            0:inc=r[1]?{3'd0,sel[0]}:4'd0;
            1:inc=r[1]?{3'd0,sel[1:0]!=0}:{3'd0,sel[0]};
            12:case(r[1:0]) 0:inc=1; 1:inc=sel[1:0]==3?4'd2:4'd1; 2:inc=sel[0]?4'd2:4'd1; default:inc=sel[1:0]==0?4'd1:4'd2; endcase
            13:case(r[1:0]) 0:inc=2; 1:inc=sel[1:0]==3?4'd4:4'd2; 2:inc=sel[0]?4'd4:4'd2; default:inc=sel[1:0]==0?4'd2:4'd4; endcase
            14:case(r[1:0]) 0:inc=4; 1:inc=sel[1:0]==3?4'd8:4'd4; 2:inc=sel[0]?4'd8:4'd4; default:inc=sel[1:0]==0?4'd4:4'd8; endcase
            15:inc=8;
            default:case(r[1:0]) 0:inc={3'd0,sel[0]}; 1:inc={3'd0,sel[0] || sel==4}; 2:inc={3'd0,sel[1:0]!=0}; default:inc={3'd0,sel!=0}; endcase
        endcase
    end
    wire signed [14:0] fall=-$signed({5'd0,ce_})-15'sd1; wire signed [14:0] attacked=(fall*$signed({1'b0,inc}))>>>4;
    wire [10:0] raised={1'b0,ce_}+{7'd0,inc}; wire [9:0] up=raised[10]?10'h3ff:raised[9:0];
    wire [9:0] sus={&slr[7:4],slr[7:4],5'd0};
    // ---- vibrato and the phase step
    reg signed [4:0] pmv; always @* case(pmc[12:10]) 0:pmv=8;1:pmv=4;2:pmv=0;3:pmv=-5'sd4;4:pmv=-5'sd8;5:pmv=-5'sd4;6:pmv=0;default:pmv=4; endcase
    wire signed [8:0] pmx=(pmv*$signed({1'b0,fnum[8:6]}))>>>1;
    wire [11:0] fn={fnum,3'd0}+(flags[6]?{{3{pmx[8]}},pmx}:12'd0);
    reg [18:0] step; reg [22:0] sum; reg [4:0] mult;
    always @* case(flags[3:0]) 0:mult=1; 11:mult=20; 13:mult=24; 14:mult=30; default:mult={flags[3:0],1'b0}; endcase
    // ---- output
    reg signed [13:0] fbn[0:8],fb0[0:8],fb1[0:8]; initial for(i=0;i<9;i=i+1) begin fbn[i]=0;fb0[i]=0;fb1[i]=0; end
    reg signed [13:0] first; reg [9:0] idx; reg [11:0] sn; reg neg,off,half; reg [10:0] att; reg [12:0] full; reg [9:0] pw; reg signed [13:0] val;
    reg signed [15:0] mix; wire signed [14:0] fbs={fb0[ch][13],fb0[ch]}+{fb1[ch][13],fb1[ch]};
    wire signed [14:0] fbx=p[34:32]==0?15'sd0:fbs>>>(4'd10-p[34:32]);
    wire [9:0] p13=ph[14][19:10],p17=ph[17][19:10];                // the high hat's and top cymbal's own phases
    wire metal=(p13[2]^p13[7])|p13[3]|(p17[5]^p17[3]); wire noise=lfsr[22];
    wire [9:0] here=ph[n][19:10];
    wire signed [8:0] sml=val>>>5;
    always @(posedge clk) begin
        if(reset) begin busy<=0;st<=0;amc<=0;pmc<=0;egl<=0;lfsr<=1;sound<=0;mix<=0;pass<=0;ch<=0;car<=0; end
        else if(go) begin
            busy<=1;pass<=0;st<=0;ch<=0;car<=0;mix<=0;
            egl<=egl+1'b1;pmc<=pmc+1'b1;amc<=amc==14'd13439 ?14'd0:amc+1'b1;am<=tri_[12:7];
            lfsr<={lfsr[21:0],lfsr[22]^lfsr[8]^lfsr[7]^lfsr[0]};
        end else if(busy) begin
            st<=st+1'b1;
            case(st)
                0:begin rlo<=lo[ch];rhi<=hi[ch];riv<=iv[ch];dr<=drum; end
                1:begin
                    p<=dr?patch({3'b100,ch[1:0]-2'd2}):riv[7:4]==0?user:patch({1'b0,riv[7:4]});
                    kon<=rhi[4] || (dr && (ch==6?drums[4]:ch==7?(car?drums[3]:drums[0]):(car?drums[1]:drums[2])));
                    cp<=ph[n];ce_<=eg[n];cs<=es[n];ck<=ek[n];
                end
                default:if(!pass) case(st)
                    2:begin                                        // key pressed or let go
                        if(kon && !ck) begin
                            if(ce_<QUIET) cs<=DAMP;
                            else begin cs<=ATTACK;cp<=0;if(rate(adr[7:4],ks)>=62) ce_<=0; end
                        end else if(!kon && ck) cs<=RELEASE;
                        ck<=kon; start<=kon && !ck && ce_>=QUIET; step<=({7'd0,fn}<<block)>>2;
                    end
                    3:if(cs==ATTACK && ce_==0) cs<=ce_>=sus?SUSTAIN:DECAY; else if(cs==DECAY && ce_>=sus) cs<=SUSTAIN;
                    4:begin
                        case(cs)
                            DAMP:r<=rate(4'd12,ks);
                            ATTACK:r<=rate(adr[7:4],ks);
                            DECAY:r<=rate(adr[3:0],ks);
                            SUSTAIN:r<=flags[5]?6'd0:rate(slr[3:0],ks);
default:r<=rate(rhi[5]?4'd5:(flags[5] || melody_mod)?slr[3:0]:4'd7,ks);
                        endcase
                        sum<=0;
                    end
                    5:begin
                        if(egfull[10:0]==0) begin
                            if(cs==ATTACK) begin if(r<62) ce_<=ce_+attacked[9:0]; end
                            else begin ce_<=up; if(cs==DAMP && up>=QUIET) begin cs<=ATTACK;start<=1;cp<=0;if(rate(adr[7:4],ks)>=62) ce_<=0; end end
                        end
                        sum<=(mult[0]?{4'd0,step}:23'd0)+(mult[1]?{3'd0,step,1'b0}:23'd0);
                    end
                    6:sum<=sum+(mult[2]?{2'd0,step,2'b0}:23'd0)+(mult[3]?{1'b0,step,3'b0}:23'd0);
                    7:sum<=sum+(mult[4]?{step,4'b0}:23'd0);
                    8:begin
                        ph[n]<=cp+sum[20:1];if(!car) ms<=sum[20:1];if(pair && start) ph[{ch,1'b0}]<=ms;eg[n]<=ce_;es[n]<=cs;ek[n]<=ck;
                        lv[n]<={1'b0,kd}+(car?{1'b0,riv[3:0],5'd0}:(dr && ch>=7)?{1'b0,riv[7:4],5'd0}:{1'b0,ksltl[5:0],3'd0});
                        if(!car) begin fb0[ch]<=fb1[ch];fb1[ch]<=fbn[ch]; end
                        next_op;
                    end
                    default:;
                endcase else case(st)
                    2:begin
                        if(!car) idx<=here+((dr && ch>=7)?10'd0:fbx[9:0]); else idx<=here+((dr && ch>=7)?10'd0:first[10:1]);
                        if(dr && ch==7) idx<=car?({p13[8],!p13[8],8'd0}^{1'b0,noise,8'd0}):{metal,1'b0,metal^noise?8'h34:8'hd0};
                        if(dr && ch==8 && car) idx<={metal,1'b1,8'd0};
                        half<=car?p[36]:p[35];
                    end
                    3:begin sn<=logsin(idx[8]?~idx[7:0]:idx[7:0]);neg<=idx[9];off<=eg[n]>10'h380 || (half && idx[9]); end
                    4:att<={1'b0,eg[n]}+{1'b0,lv[n]}+(flags[7]?{5'd0,am}:11'd0);
                    5:full<={1'b0,sn}+{1'b0,att[10]?10'h3ff:att[9:0],2'b00};
                    6:pw<=power(full[7:0]);
                    7:val<=off?14'sd0:$signed({1'b0,{1'b1,pw,2'b00}>>full[12:8]});
                    8:if(neg) val<=-val;
                    9:begin
                        if(!car) begin first<=val;fbn[ch]<=val; end
                        if(car || (dr && ch>=7)) mix<=mix+(dr?{{6{sml[8]}},sml,1'b0}:{{7{sml[8]}},sml});
                        next_op;
                    end
                    default:;
                endcase
            endcase
            if(pass && ch==9) begin busy<=0;sound<=mix; end
        end
    end
    task next_op; begin
        st<=0;car<=!car;
        if(car) begin ch<=ch+1'b1; if(ch==8 && !pass) begin ch<=0;pass<=1; end end
    end endtask
endmodule
