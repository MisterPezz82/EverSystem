// SPDX-License-Identifier: GPL-3.0-or-later
// Master System video chip, written for EverSystem from public documentation. It draws nothing. It keeps the chip's
// memory, registers, timing, interrupts and sprite flags for the game, and offers what it holds in the Mega Drive's own
// formats, so that the console's video chip draws the picture from real tiles, planes and sprites.
//
// One line is 342 pixels, 262 lines a picture (60 Hz) or 313 (50 Hz). Line y of the picture is recorded here about 70 lines before
// the console draws it, so scrolling and colours changed partway down can be repeated on the right line.
module sms_vdp(input clk,reset,ce_pix,
    input wr,rd,port,input [7:0] d,output reg [7:0] q,     // one-clock strobes. port: 0 data, 1 control
    output irq_n,output [7:0] vcount,output reg [8:0] x,y,output tall,
    // console side. a is the word address inside the 32 KiB window; answers follow two clocks after a settles
    input [14:1] a,input [16:15] bank,input ack,input [7:0] index,input sg,output reg [15:0] mq,
    output [8:0] run_tile,output [6:0] run_len,output run_ok,input run_hold,run_take,
    input rows_take,output reg [31:0] rows_a,rows_b,
    output reg [7:0] f_scroll,f_r0,f_r1,output reg [7:0] recorded,output reg [8:0] events,output reg [15:0] frames,
    input pal,limit,output reg [4:0] cut_n);
    initial begin x=0;y=0;frames=0; end
    localparam EDGE=318;                       // interrupts, line count and scroll latch happen here
    // ---- registers
    reg [7:0] r0,r1,r2,r3,r4,r5,r6,r7,r8,r9,r10;
    reg [13:0] addr; reg [1:0] code; reg second; reg [7:0] buffer;
    assign tall=r1[4] && r0[1] && r0[2] && !r1[3];
    wire [8:0] height=tall?9'd224:9'd192;
    // ---- timing
    wire [8:0] bottom=pal?9'd312:9'd261;         // the last line of a picture
    wire line_end=ce_pix && x==341;
    wire edge_now=ce_pix && x==EDGE;
    always @(posedge clk) if(ce_pix) begin
        x<=x==341?9'd0:x+1'b1;
        if(x==341) begin y<=y>=bottom?9'd0:y+1'b1; if(y>=bottom) frames<=frames+1'b1; end
    end
    wire [8:0] v=x>EDGE ? (y==bottom?9'd0:y+1'b1):y;
    assign vcount=pal?(v>(tall?9'd258:9'd242)?v[7:0]-8'd57:v[7:0]):v>(tall?9'd234:9'd218)?v[7:0]-8'd6:v[7:0];
    reg set_ovf,set_coll;
    reg [4:0] fifth;
    wire tms_mode=!r0[2];
    reg vint,lint,ovf,coll; reg [7:0] count;
    assign irq_n=!((vint && r1[5]) || (lint && r0[4]));
    // ---- video memory: four byte lanes, so a row of a tile is one read. A second copy serves the sprite check.
    reg [7:0] cd; reg [2:0] st; reg [13:0] ca; wire [31:0] cq,mrow,srow;
    wire we=st==4; wire [11:0] maddr; reg [11:0] saddr;
    wire [11:0] legacy_addr;
    wire [15:0] legacy_q;
    wire legacy_busy;
    legacy tms(.clk(clk),.reset(reset),.begin_frame(line_end && y==193),
        .enable(!r0[2]),.r0(r0),.r1(r1),.r2(r2),.r3(r3),.r4(r4),.r5(r5),.r6(r6),.r7(r7),
        .address(legacy_addr),.data(srow),.a({bank[15],a}),.ack(ack),.index(index),.q(legacy_q),.busy(legacy_busy));
    genvar g;
    generate for(g=0;g<4;g=g+1) begin: lane
        sms_ram2 #(12) main(.clk(clk),.aa(ca[13:2]),.awe(we && ca[1:0]==g),.ad(cd),.aq(cq[g*8+:8]),.ba(maddr),.bq(mrow[g*8+:8]));
        sms_ram1 #(12,8) copy(.clk(clk),.wa(ca[13:2]),.we(we && ca[1:0]==g),.d(cd),.ra(legacy_busy?legacy_addr:saddr),.q(srow[g*8+:8]));
    end endgenerate
    wire [7:0] old=cq[{ca[1:0],3'd0}+:8];
    // ---- the game's accesses. They come at least 60 clocks apart; one takes five.
    reg [2:0] fetch; reg cram_we; reg [4:0] cram_wa; reg [5:0] cram_wd; reg changed;
    always @(posedge clk) begin
        cram_we<=0;changed<=0;
        if(st!=0) st<=st==5?3'd0:st+1'b1;      // 1-2 fetch the old value, 3 compare, 4 write
        if(st==3) changed<=old!=cd;
        if(fetch!=0) begin fetch<=fetch+1'b1; if(fetch==4) begin buffer<=old;fetch<=0; end end
        if(edge_now) begin
            if(y<=height) begin if(count==0) begin count<=r10;lint<=1; end else count<=count-1'b1; end else count<=r10;
            if(y==height) vint<=1;
        end
        if(set_ovf) ovf<=1; if(set_coll) coll<=1;
        if(reset) begin
            r0<=sg?8'd0:8'h36;r3<=0;r4<=0;r1<=8'h80;r2<=8'hff;r5<=8'hff;r6<=8'hfb;r7<=0;r8<=0;r9<=0;r10<=8'hff;
            addr<=0;code<=0;second<=0;buffer<=0;vint<=0;lint<=0;ovf<=0;coll<=0;st<=0;fetch<=0;ca<=0;cd<=0;q<=8'hff;count<=8'hff;
        end else if(rd) begin
            second<=0;
            if(port) begin q<={vint,ovf,coll,tms_mode && ovf?fifth:5'b11111};vint<=0;lint<=0;ovf<=0;coll<=0; end
            else begin q<=buffer;ca<=addr;fetch<=1;addr<=addr+1'b1; end
        end else if(wr) begin
            if(port) begin
                second<=!second;
                if(!second) addr[7:0]<=d;
                else begin
                    addr[13:8]<=d[5:0];code<=d[7:6];
                    if(d[7:6]==0) begin ca<={d[5:0],addr[7:0]};fetch<=1;addr<={d[5:0],addr[7:0]}+1'b1; end
                    if(d[7:6]==2) case(sg?{1'b0,d[2:0]}:d[3:0])
                        0:r0<=sg?{6'd0,addr[1:0]}:addr[7:0]; 1:r1<=addr[7:0]; 2:r2<=addr[7:0]; 3:r3<=addr[7:0]; 4:r4<=addr[7:0]; 5:r5<=addr[7:0]; 6:r6<=addr[7:0];
                        7:r7<=addr[7:0]; 8:r8<=addr[7:0]; 9:r9<=addr[7:0]; 10:r10<=addr[7:0]; default:; endcase
                end
            end else begin
                second<=0;buffer<=d;addr<=addr+1'b1;
                if(code==3 && !sg) begin cram_we<=1;cram_wa<=addr[4:0];cram_wd<=d[5:0]; end
                else begin ca<=addr;cd<=d;st<=1; end
            end
        end
    end
    // ---- colours: the live set, and the set each picture starts with
    reg [5:0] cram[0:31]; reg [5:0] snap[0:31]; reg [5:0] c0,c16,cb; reg [5:0] ci,ciq; reg [5:0] snapq,cramq; integer i;
    initial for(i=0;i<32;i=i+1) begin cram[i]=0;snap[i]=0; end
    wire start=line_end && y==bottom;             // the picture's registers and colours are fixed here
    reg [2:0] nb; reg nt; reg remap;
    always @(posedge clk) begin
        if(cram_we) cram[cram_wa]<=cram_wd;
        cramq<=cram[ci[4:0]];
        remap<=0;
        if(start) begin
            ci<=0;f_scroll<=r0[2]?r9:{4'd0,r7[3:0]};f_r0<=r0;f_r1<=r1;
            nb<=r2[3:1];nt<=tall;remap<=nb!=r2[3:1] || nt!=tall;
        end else if(!ci[5]) ci<=ci+1'b1;
        ciq<=ci;
        if(!ciq[5]) begin
            snap[ciq[4:0]]<=cramq;
            if(ciq==0) c0<=cramq; if(ciq==16) c16<=cramq; if(ciq=={2'b01,r7[3:0]}) cb<=cramq;
        end
        if(reset) begin ci<=32;ciq<=32;nb<=7;nt<=0;f_r1<=0;f_r0<=8'h36;f_scroll<=0;c0<=0;c16<=0;cb<=0; end
    end
    // ---- what happens partway down: each line's sideways scroll, and changes of colour, backdrop and display
    reg [8:0] hs[0:255]; reg [8:0] hsq;
    reg overflow;
    reg [19:0] ev[0:255]; reg [19:0] evq; reg [7:0] r7o; reg r1o;
    wire [8:0] next=y==bottom?9'd0:y+1'b1;
    wire [5:0] cram_was=cram[cram_wa];
    reg cw1; reg [4:0] cwa1; reg [5:0] cwd1,cwo1;
    wire [8:0] at=x<128 ? y:next;
    wire showing=y<height;
    always @(posedge clk) begin
        if(ce_pix && x==EDGE+2 && next<height) begin hs[next[7:0]]<={1'b0,r0[6] && next<16 ? 8'd0:r8};recorded<=next[7:0]+1'b1; end
        else if(ce_pix && x==EDGE && y==bottom) recorded<=0;
        cw1<=cram_we;cwa1<=cram_wa;cwd1<=cram_wd;cwo1<=cram_was;
        if(showing && events[8] && ((cw1 && cwd1!=cwo1) || r1o!=r1[6] || r7o[3:0]!=r7[3:0])) overflow<=1;
        if(start || reset) begin overflow<=0;events<=0;r7o<=r7;r1o<=r1[6]; end
        else if(showing && !events[8]) begin
            if(cw1) begin if(cwd1!=cwo1) begin ev[events[7:0]]<={at[7:0],1'b0,cwa1,cwd1};events<=events+1'b1; end end
            else if(r1o!=r1[6]) begin r1o<=r1[6];ev[events[7:0]]<={at[7:0],6'b100000,5'd0,r1[6]};events<=events+1'b1; end
            else if(r7o[3:0]!=r7[3:0]) begin r7o<=r7;ev[events[7:0]]<={at[7:0],6'b110000,2'b01,r7[3:0]};events<=events+1'b1; end
        end
    end
    // ---- which tiles and which rows of the name table have changed since the console last took them
    reg [31:0] da,db; reg [7:0] was;
    wire [13:0] ntoff=ca-(nt?{nb[2:1],12'h700}:{nb,11'd0});
    wire in_nt=ntoff[13:11]==0 && (nt || ntoff[10:8]!=7);
    reg queued[0:511]; reg qq; reg [8:0] fifo[0:511]; reg [8:0] fq; reg [9:0] wp,rp; integer j;
    initial begin for(j=0;j<512;j=j+1) queued[j]=0; end
    reg [2:0] ds; reg [8:0] dt; reg want; reg [8:0] wt;             // the marker
    reg [8:0] tile; reg [6:0] len; reg have,hold; reg [1:0] rs; reg [9:0] boot;
    assign run_tile=tile; assign run_len=len; assign run_ok=have;
    wire fifo_some=wp!=rp;
    reg [8:0] qa; reg qwe,qd;
    always @(posedge clk) begin qq<=queued[qa]; if(qwe) queued[qa]<=qd; fq<=fifo[rp[8:0]]; end
    always @(posedge clk) begin
        qwe<=0;
        if(changed && r0[2]) begin
            if(in_nt) begin da[ntoff[10:6]]<=1; if(ca[0] && (was[3]^cd[3])) db[ntoff[10:6]]<=1; end
            want<=1;wt<=ca[13:5];               // games keep tiles in unused rows of the name table too (OutRun)
        end
        if(rows_take) begin rows_a<=da;rows_b<=db;da<=0;db<=0;
            if(changed && in_nt) begin da[ntoff[10:6]]<=1; if(ca[0] && (was[3]^cd[3])) db[ntoff[10:6]]<=1; end end
        if(remap) begin da<=32'hffffffff;db<=32'hffffffff; end
        if(run_take) have<=0;
        hold<=run_hold;
        case(ds)
            0:if(want) begin want<=0;dt<=wt;qa<=wt;ds<=1; end
              else if(fifo_some && !run_hold && !hold && !run_take && (!have || (fq==tile+len && len!=64 && fq!=0)) && rs==0) begin
                  if(!have) begin tile<=fq;len<=1;have<=1; end else len<=len+1'b1;
                  rp<=rp+1'b1;qa<=fq;qwe<=1;qd<=0;rs<=3; end
            1:ds<=2;
            2:ds<=3;
            3:begin if(!qq) begin fifo[wp[8:0]]<=dt;wp<=wp+1'b1;qwe<=1;qd<=1; end ds<=4; end
            4:ds<=0;
            default:ds<=0;
        endcase
        if(rs!=0) rs<=rs-1'b1;
        if(reset) begin
            // the console starts with cleared tiles, and with every row of the planes to fetch
            da<=32'hffffffff;db<=32'hffffffff;want<=0;ds<=0;wp<=0;rp<=0;have<=0;len<=1;tile<=0;rs<=0;
            boot<=boot+1'b1;qa<=boot[8:0];qwe<=1;qd<=0;
        end
    end
    initial boot=0;
    always @(posedge clk) if(st==3) was<=old;
    // ---- sprite check: eight to a line, as the original counts them
    reg [2:0] ss; reg [1:0] w; reg [6:0] si; reg [3:0] sn,sk; reg [5:0] sl[0:7]; reg [4:0] sd[0:7]; reg [8:0] cl;
    reg [6:0] last; reg ended; reg [4:0] px; reg [8:0] sx; reg [7:0] bits; reg [7:0] stile;
    reg occ[0:255]; reg oq,owe,od; reg [7:0] oa; reg [6:0] found;
    initial for(i=0;i<256;i=i+1) occ[i]=0;
    always @(posedge clk) begin oq<=occ[oa]; if(owe) occ[oa]<=od; end
    wire [7:0] sy=tms_mode?srow[7:0]:srow[{si[1:0],3'd0}+:8];
    wire [7:0] dy=y[7:0]-sy-8'd1;
    wire [5:0] sh=(r1[1]?6'd16:6'd8)<<r1[0];
    wire [4:0] cd5=sd[sk[2:0]]; wire [3:0] srown=r1[0]?cd5[4:1]:cd5[3:0];
    wire [8:0] stn={r6[2],r1[1]?{stile[7:1],srown[3]}:stile};
    wire [7:0] solid=srow[7:0]|srow[15:8]|srow[23:16]|srow[31:24];
    wire [15:0] pair=sl[sk[2:0]][0]?srow[31:16]:srow[15:0];
    wire [8:0] spx=sx+px;
    wire [2:0] bitn=3'd7-(r1[0]?px[3:1]:px[2:0]);
    reg right_half;
    wire [7:0] tms_tile=r1[1]?{stile[7:2],right_half,srown[3]}:stile;
    wire [11:0] tms_row={r6[2:0],tms_tile,srown[2]};
    always @(posedge clk) begin
        set_ovf<=0;set_coll<=0;owe<=0; w<=w+1'b1;
        if(line_end) begin ss<=1;w<=0;si<=0;sn<=0;sk<=0;ended<=0;found<=64;saddr<=tms_mode?{r5[6:0],5'd0}:{r5[6:1],6'd0};cl<=0; end
        else case(ss)
            1:if(w==3) begin                                   // which sprites are on this line
                if(!ended && sy==8'hd0 && !tall) begin ended<=1;found<=si; end
                else if(!ended && dy<sh && showing && r1[6] && !(tms_mode && r1[4])) begin
                    if(sn==(tms_mode?4:8)) begin
                        if(!ovf) fifth<=si[4:0];
                        set_ovf<=1;
                    end else begin sl[sn[2:0]]<=si[5:0];sd[sn[2:0]]<=dy[4:0];sn<=sn+1'b1; end end
                si<=si+1'b1; saddr<=tms_mode?{r5[6:0],si[4:0]+5'd1}:{r5[6:1],2'b00,si[5:2]}+(si[1:0]==3);
                if(si==(tms_mode?31:63)) begin ss<=2; last<=(!ended && sy==8'hd0 && !tall)?si:ended?found:7'd64; end
              end
            2:begin                                            // forget the line before
                oa<=cl[7:0];od<=0;owe<=1;cl<=cl+1'b1; if(cl==255) begin ss<=sn==0?3'd0:3'd3;w<=0;saddr<=tms_mode?{r5[6:0],sl[0][4:0]}:{r5[6:1],1'b1,sl[0][5:1]}; end
              end
            3:if(w==3) begin right_half<=0;
                sx<=tms_mode?{1'b0,srow[15:8]}-(srow[31]?9'd32:9'd0):{1'b0,pair[7:0]}-(r0[3]?9'd8:9'd0);
                stile<=tms_mode?srow[23:16]:pair[15:8];ss<=4;w<=0; end
            4:begin saddr<=tms_mode?tms_row:{stn,srown[2:0]}; if(w==3) begin bits<=tms_mode?srow[{srown[1:0],3'd0}+:8]:solid;px<=0;ss<=5;w<=0; end end
            5:begin                                            // its dots, four clocks each
                if(w==0) oa<=spx[7:0];
                if(w==3) begin
                    if(bits[bitn] && !spx[8]) begin if(oq) set_coll<=1; od<=1;owe<=1; end
                    px<=px+1'b1;
                    if(px==(r1[0]?5'd15:5'd7)) begin
                        w<=0;
                        if(tms_mode && r1[1] && !right_half) begin
                            right_half<=1; sx<=sx+(r1[0]?16:8); ss<=4;
                        end else begin sk<=sk+1'b1; if(sk+1'b1==sn) ss<=0; else ss<=6; end
                    end
                end
              end
            6:begin saddr<=tms_mode?{r5[6:0],sl[sk[2:0]][4:0]}:{r5[6:1],1'b1,sl[sk[2:0]][5:1]};ss<=3;w<=0; end
            default:;
        endcase
        if(reset) begin ss<=0;last<=0; end
    end
    // ---- the console's window
    //  0000-3fff tiles   4000-4fff plane A   5000-5fff plane B   6000-61ff sprites   6200-623f colours
    //  6240-6247 colours of palette line 2   6400-67ff tiles of sprites cut by the limit   7000-73ff sideways scroll   7400-77ff changes partway down
    wire [5:0] row=a[11:6]; wire [4:0] crow=nt?row[4:0]:row>=28?row-6'd28:row[4:0];
    wire [13:0] cell_at=(nt?{nb[2:1],12'h700}:{nb,11'd0})+{crow,a[5:1],1'b0};
    wire [5:0] sn_=a[8:3];
    wire [13:0] sat_at=a[2]?{r5[6:1],1'b1,sn_,1'b0}:{r5[6:1],2'b00,sn_};
    wire [13:0] want_at=lim!=0?lim_at:a[14:10]==5'b11001 ?cut_at:!a[14]?{a[13:2],2'b00}:a[13]?sat_at:cell_at;
    assign maddr=want_at[13:2];
    wire [15:0] cellw=cell_at[1]?mrow[31:16]:mrow[15:0]; wire [15:0] satw=sn_[0]?mrow[31:16]:mrow[15:0];
    wire [7:0] saty=mrow[{sn_[1:0],3'd0}+:8];
    wire [8:0] top=saty>=(tall?8'hf0:8'he0)?{1'b1,saty}:{1'b0,saty};
    reg [15:0] tw; integer k;
    always @* for(k=0;k<4;k=k+1) tw[15-4*k-:4]={mrow[31-k-(a[1]?4:0)],mrow[23-k-(a[1]?4:0)],mrow[15-k-(a[1]?4:0)],mrow[7-k-(a[1]?4:0)]};
    function [15:0] md(input [5:0] c); // 0, 85, 170, 255 become the console's 0, 87, 172, 255
        reg [2:0] r,g_,b; begin r=c[1:0]==0?0:c[1:0]==1?2:c[1:0]==2?5:7; g_=c[3:2]==0?0:c[3:2]==1?2:c[3:2]==2?5:7; b=c[5:4]==0?0:c[5:4]==1?2:c[5:4]==2?5:7;
        md={4'd0,b,1'b0,g_,1'b0,r,1'b0}; end
    endfunction
    always @(posedge clk) begin snapq<=snap[a[5:1]]; hsq<=hs[a[9:2]]; evq<=ev[a[9:2]]; end
    // ---- eight sprites to a line, when the player wants the original's limit. The console's chip would show 16, so just
    // before each picture this works out which lines of which sprites the original would drop. A sprite with nothing left
    // is taken off the list. One that loses only some lines (up to 16 of them) gets its own copy of its tiles without them.
    reg [2:0] lim; reg [1:0] lw; reg [6:0] ls; reg [4:0] lk; reg [7:0] ly,lt; reg [15:0] lm; reg keeps,drops;
    reg [5:0] fate[0:63]; reg [5:0] fateq; reg [15:0] cut_mask[0:15]; reg [8:0] cut_tile[0:15];
    reg [3:0] cnt[0:255]; reg [3:0] cntq; reg cwe; reg [7:0] cwa; reg [3:0] cwd; reg [7:0] lc;
    wire [7:0] ln=ly+8'd1+{3'd0,lk}; wire lon={1'b0,ln}<height; wire [4:0] lh=r1[1]?5'd16:5'd8;
    wire [13:0] lim_at=lim==2?{r5[6:1],2'b00,ls[5:0]}:{r5[6:1],1'b1,ls[5:0],1'b0};
    wire [8:0] cut_no=cut_tile[a[9:6]]|{8'd0,a[5]}; wire [13:0] cut_at={cut_no,a[4:2],2'b00};
    initial begin lim=0;cut_n=0; for(i=0;i<64;i=i+1) fate[i]=0; for(i=0;i<256;i=i+1) cnt[i]=0; end
    always @(posedge clk) begin cntq<=cnt[ln]; if(cwe) cnt[cwa]<=cwd; fateq<=fate[sn_]; end
    always @(posedge clk) begin
        cwe<=0; lw<=lw+1'b1;
        case(lim)
            0:if(r0[2] && line_end && y==bottom-9'd3) begin lim<=1;lc<=0;cut_n<=0; end
            1:begin cwe<=1;cwa<=lc;cwd<=0;fate[lc[5:0]]<=0;lc<=lc+1'b1; if(lc==255) begin ls<=0;lw<=0;lim<=limit && !r1[0] && r1[6]?3'd2:3'd0; end end
            2:if(lw==3) begin ly<=mrow[{ls[1:0],3'd0}+:8]; lim<=mrow[{ls[1:0],3'd0}+:8]==8'hd0 && !tall?3'd0:3'd3; end
            3:if(lw==3) begin lt<=ls[0]?mrow[31:24]:mrow[15:8];lk<=0;lm<=0;keeps<=0;drops<=0;lim<=4; end
            4:lim<=5;                                         // the count for this line is on its way
            5:begin
                if(lon) begin if(cntq==8) begin lm[lk[3:0]]<=1;drops<=1; end else begin keeps<=1;cwe<=1;cwa<=ln;cwd<=cntq+1'b1; end end
                lk<=lk+1'b1; lim<=lk+1'b1==lh?3'd6:3'd4;
              end
            6:begin
                if(drops && !keeps) fate[ls[5:0]]<=6'b100000;
                else if(drops && !cut_n[4]) begin
                    fate[ls[5:0]]<={2'b01,cut_n[3:0]};cut_mask[cut_n[3:0]]<=lm;cut_tile[cut_n[3:0]]<={r6[2],lt[7:1],lt[0] && !r1[1]};cut_n<=cut_n+1'b1; end
                ls<=ls+1'b1;lw<=0;lim<=ls==63?3'd0:3'd2;
              end
            default:lim<=0;
        endcase
        if(reset) begin lim<=0;cut_n<=0; end
    end
    wire gone=sn_>=last; wire [9:0] base=tall?10'd129:10'd145;
    always @* if(bank[16]) mq=legacy_q; else if(!a[14]) mq=tw;
        else if(!a[13]) mq=a[12]?{2'b01,4'd0,1'b1,8'd0,cellw[11]}:{cellw[12],1'b0,cellw[11],cellw[10],cellw[9],2'b00,cellw[8:0]};
        else if(!a[12]) begin
            if(a[10]) mq=cut_mask[a[9:6]][a[5:2]]?16'd0:tw;
            else if(!a[9]) case(a[2:1])
                0:mq=gone || fateq[5]?16'd0:{6'd0,base+{top[8],top}};
                1:mq={7'd0,r1[1],1'b0,sn_==63?7'd0:{1'b0,sn_}+7'd1};
                2:if(fateq[4]) mq={3'b001,2'd0,6'b010110,fateq[3:0],1'b0}; else mq={3'b001,4'd0,r6[2],satw[15:9],satw[8] && !r1[1]};
                default:mq={7'd0,9'd128+{1'b0,satw[7:0]}-(r0[3]?9'd8:9'd0)};
            endcase
            else if(!a[6]) mq=md(snapq);
            else mq=md(a[2:1]==1?c0:a[2:1]==2?c16:cb);
        end
        else if(!a[10]) mq={8'd0,hsq[7:0]};
        else mq=a[1]?(evq[11]?{10'd0,evq[5:0]}:md(evq[5:0])):{evq[19:12],evq[11],evq[10],1'b0,evq[10:6]};
endmodule

module sms_ram2 #(parameter N=12)(input clk,input [N-1:0] aa,input awe,input [7:0] ad,output reg [7:0] aq,input [N-1:0] ba,output reg [7:0] bq);
    reg [7:0] mem[0:(1<<N)-1]; integer i; initial for(i=0;i<(1<<N);i=i+1) mem[i]=0;
    always @(posedge clk) begin if(awe) mem[aa]<=ad; aq<=mem[aa]; end
    always @(posedge clk) bq<=mem[ba];
endmodule
module sms_ram1 #(parameter N=12,W=8)(input clk,input [N-1:0] wa,input we,input [W-1:0] d,input [N-1:0] ra,output reg [W-1:0] q);
    reg [W-1:0] mem[0:(1<<N)-1]; integer i; initial for(i=0;i<(1<<N);i=i+1) mem[i]=0;
    always @(posedge clk) begin if(we) mem[wa]<=d; q<=mem[ra]; end
endmodule
