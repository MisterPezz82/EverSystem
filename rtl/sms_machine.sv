// SPDX-License-Identifier: GPL-3.0-or-later
// The Master System around the Z80, sound and video parts. Clock is 12x the CPU clock (42.97 MHz).
module sms_machine(input clk,reset,codemasters,korean,turbo,japan,fm_on,limit,pal,stall,input [7:0] page_mask,
    input [15:0] pad, // active high. low byte player 1, high byte player 2: pause,-,2,1,right,left,down,up
    output [15:0] a,output [7:0] dout,
    output [21:0] rom_addr,input [7:0] rom_q,
    output ram_wr,input [7:0] ram_q,
    output cart_sel,cart_wr,output [14:0] cart_addr,input [7:0] cart_q,
    output [8:0] x,y,output tall,
    input sg,ack,input [7:0] index,input [16:1] va,output [15:0] vq,output [8:0] run_tile,output [6:0] run_len,output run_ok,input run_hold,run_take,
    input rows_take,output [31:0] rows_a,rows_b,output [7:0] f_scroll,f_r0,f_r1,recorded,output [8:0] events,output [15:0] frames,output [4:0] cut_n,
    output signed [15:0] sound);
    reg [4:0] phase=0; reg ce_pix=0,ce_cpu=0;
    always @(posedge clk) begin
`ifdef QUICK                                   // simulation only: half as many clocks for the same machine
        if(!stall) phase<=phase==11?5'd0:phase+1'b1;
        ce_pix<=!stall && phase[1:0]==0; ce_cpu<=!stall && (phase==2 || phase==8);
`else
        if(!stall) phase<=phase==23?5'd0:phase+1'b1;
        ce_pix<=!stall && phase[2:0]==0;
        ce_cpu<=!stall && (phase==4 || phase==16);
`endif
    end
    // SMS_MiSTer's "Z80 Speed: Turbo": the CPU steps on every pixel, 1.5 times as often. Sound and picture keep their pace.
    wire ce_z80=turbo?ce_pix:ce_cpu;
    wire m1_n,mreq_n,iorq_n,rd_n,wr_n,irq_n; reg nmi_n; reg [7:0] di,io_q; wire [7:0] vdp_q,vcount;
    T80s #(.Mode(0),.T2Write(0),.IOWait(1)) cpu(.RESET_n(!reset),.CLK(clk),.CEN(ce_z80),
        .WAIT_n(1'b1),.INT_n(irq_n),.NMI_n(nmi_n),.BUSRQ_n(1'b1),.OUT0(1'b0),
        .M1_n(m1_n),.MREQ_n(mreq_n),.IORQ_n(iorq_n),.RD_n(rd_n),.WR_n(wr_n),
        .A(a),.DI(di),.DO(dout),.DIRSet(1'b0),.DIR(230'd0));
    wire io=!iorq_n && m1_n; wire mem_wr=!mreq_n && !wr_n;
    gg_mapper map(.clk(clk),.reset(reset),.codemasters(codemasters && !sg),.korean(korean && !sg),.page_mask(page_mask),
        .a(a),.d(dout),.wr(mem_wr && !sg),.rom_addr(rom_addr),.cart_ram(cart_sel),.cart_addr(cart_addr));
    assign ram_wr=mem_wr && a[15:14]==2'b11; assign cart_wr=mem_wr && cart_sel;
    // One strobe for each access, two clocks after it begins so that address and data have settled.
    wire io_rd=io && !rd_n, io_wr=io && !wr_n; reg [3:0] rh,wh; always @(posedge clk) begin rh<={rh[2:0],io_rd};wh<={wh[2:0],io_wr}; end
    wire rd_go=rh[1:0]==2'b11 && !rh[2]; wire wr_go=wh[1:0]==2'b11 && !wh[2];
    // Pause is an interrupt, not a button that games can read.
    reg was_pause; always @(posedge clk) begin was_pause<=pad[7]||pad[15]; nmi_n<=!((pad[7]||pad[15]) && !reset); end
    // Controller ports. The two TH lines can be driven by the game, which is how games tell export consoles from Japanese ones.
    reg [7:0] ctl; reg [7:0] hlatch;
    wire th1=ctl[1]?1'b1:(japan?!ctl[5]:ctl[5]); wire th2=ctl[3]?1'b1:(japan?!ctl[7]:ctl[7]);
    wire [8:0] hx=x<296 ? x:x+9'd170;               // the counter skips from 93 to e9
    reg th1o,th2o;
    always @(posedge clk) begin
        th1o<=th1;th2o<=th2;
        if(reset) begin ctl<=8'hff;hlatch<=0; end
        else begin
            if(wr_go && a[7:6]==0 && a[0]) ctl<=dout;
            if((th1 && !th1o) || (th2 && !th2o)) hlatch<=hx[8:1];
        end
    end
    always @(posedge clk) case(a[7:6])
        2'b11:io_q<=!sg && fm_on && a[7:0]==8'hf2 ? {6'd0,mode}:a[0]?{th2,th1,1'b1,1'b1,~pad[13:10]}:{~pad[9:8],~pad[5:0]};
        2'b01:io_q<=a[0]?hlatch:vcount;
        default:io_q<=8'hff;
    endcase
    always @* if(!iorq_n) di=a[7:6]==2'd2 ? vdp_q:io_q;
        else if(a[15:14]==2'b11) di=ram_q;
        else if(cart_sel) di=cart_q;
        else di=rom_q;
    sms_vdp video(.clk(clk),.reset(reset),.ce_pix(ce_pix),.wr(wr_go && a[7:6]==2'b10),.rd(rd_go && a[7:6]==2'b10),.port(a[0]),
        .d(dout),.q(vdp_q),.irq_n(irq_n),.vcount(vcount),.x(x),.y(y),.tall(tall),.a(va[14:1]),.bank(va[16:15]),.sg(sg),.ack(ack),.index(index),.mq(vq),
        .run_tile(run_tile),.run_len(run_len),.run_ok(run_ok),.run_hold(run_hold),.run_take(run_take),
        .rows_take(rows_take),.rows_a(rows_a),.rows_b(rows_b),.f_scroll(f_scroll),.f_r0(f_r0),.f_r1(f_r1),
        .recorded(recorded),.events(events),.frames(frames),.limit(limit),.pal(pal),.cut_n(cut_n));
    wire signed [10:0] l,r;
    jt89 psg(.rst(reset),.clk(clk),.clk_en(ce_cpu),.din(dout),.wr_n(!(io_wr && a[7:6]==2'b01)),.mux(8'hff),
        .soundL(l),.soundR(r),.ss_set(1'b0),.ss_in(56'd0),.ss_ext_in(96'd0),.ss_ext_set(1'b0),.ss_div_in(4'd0));
    // The FM sound unit. Games look for it at port f2, which also says who is heard: 0 the usual chip, 1 FM, 2 neither, 3 both.
    reg [1:0] mode; always @(posedge clk) if(reset) mode<=0; else if(wr_go && a[7:0]==8'hf2) mode<=dout[1:0];
    wire signed [15:0] fm_out; fm_sound fm(.clk(clk),.reset(reset),.ce(ce_cpu),.wr(wr_go && a[7:1]==7'h78),.a0(a[0]),.d(dout),.sound(fm_out));
    // One FM channel is nearly as loud as one of the usual chip's, as in MAME. The sum gets room by halving the latter.
    wire fm_heard=!sg && fm_on && mode[0], psg_heard=sg || !fm_on || mode[0]==mode[1];
    wire signed [17:0] f18={{2{fm_out[15]}},fm_out}, p18={{2{l[10]}},l,5'd0};
    wire signed [17:0] both=(psg_heard?(fm_heard?p18>>>1:p18):18'sd0)+(fm_heard?(f18<<<4)-(f18<<<1):18'sd0);
    reg signed [15:0] mixed; always @(posedge clk) mixed<=both>18'sd32767 ?16'sd32767:both<-18'sd32768 ?-16'sd32768:both[15:0];
    assign sound=mixed;
endmodule
