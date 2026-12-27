module tbs(input pal50,output [7:0] vc,output overflow,input clk,reset,codies,korean,turbo,japan,fm_on,limit,input [7:0] mask,input [15:0] pad,input ack,input [7:0] index,input [16:1] va,output [15:0] vq,
  output [8:0] x,y,output tall,output [8:0] run_tile,output [6:0] run_len,output run_ok,input run_hold,run_take,rows_take,
  output [31:0] rows_a,rows_b,output [7:0] f_scroll,f_r0,f_r1,recorded,output [8:0] events,output [15:0] frames,output [4:0] cut_n,output [15:0] a,output signed [15:0] sound,fmo,output fmgo);
  assign fmo=core.fm.sound,fmgo=core.fm.go;
  reg [7:0] rom[0:4194303],ram[0:8191],bat[0:32767]; integer f,n,i; string name;
  initial begin for(i=0;i<8192;i=i+1) ram[i]=0; void'($value$plusargs("rom=%s",name)); f=$fopen(name,"rb"); n=$fread(rom,f); $fclose(f); end
  wire [7:0] d;wire [21:0] ra;wire rw,cs,cw;wire [14:0] ca;
  always @(posedge clk) begin if(rw) ram[codies && korean?{3'd0,a[9:0]}:a[12:0]]<=d; if(cw) bat[ca]<=d; end
  reg [9:0] dc=0; reg stall=0; always @(posedge clk) begin dc<=dc+1'b1; stall<=dc==0 && !steady; end
  reg steady=0; initial steady=$test$plusargs("steady");
  sms_machine core(.clk(clk),.reset(reset),.codemasters(codies),.korean(korean),.turbo(turbo),.japan(japan),.fm_on(fm_on),.limit(limit),.pal(pal50),.cut_n(cut_n),.stall(stall),.page_mask(mask),.pad(pad),
    .a(a),.dout(d),.rom_addr(ra),.rom_q(rom[ra]),.ram_wr(rw),.ram_q(ram[codies && korean?{3'd0,a[9:0]}:a[12:0]]),.cart_sel(cs),.cart_wr(cw),.cart_addr(ca),.cart_q(bat[ca]),
    .x(x),.y(y),.tall(tall),.va(va),.sg(codies && korean),.ack(ack),.index(index),.vq(vq),.run_tile(run_tile),.run_len(run_len),.run_ok(run_ok),.run_hold(run_hold),.run_take(run_take),
    .rows_take(rows_take),.rows_a(rows_a),.rows_b(rows_b),.f_scroll(f_scroll),.f_r0(f_r0),.f_r1(f_r1),.recorded(recorded),.events(events),.frames(frames),.sound(sound));
assign vc=core.vcount;
  assign overflow=core.video.overflow;
endmodule
