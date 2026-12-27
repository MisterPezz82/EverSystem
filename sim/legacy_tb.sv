// SPDX-License-Identifier: GPL-3.0-or-later
module legacy_tb;
reg clk=0,reset=1,start=0,ack=0;
reg [7:0] r0=0,r1=64,r2=6,r3=128,r4=0,r5=54,r6=7,r7=8'hf1;
wire [11:0] addr; reg [31:0] d; reg [15:1] a;
wire [15:0] q;wire busy;
reg [7:0] v[0:16383];
legacy u(clk,reset,start,1'b1,r0,r1,r2,r3,r4,r5,r6,r7,addr,d,a,ack,8'd0,q,busy);
always #1 clk=~clk;
always @(posedge clk) d<={v[{addr,2'd3}],v[{addr,2'd2}],v[{addr,2'd1}],v[{addr,2'd0}]};
task render; begin
 @(negedge clk);reset=0; start=1;@(negedge clk); start=0;
 wait(!busy); @(negedge clk);
end endtask
task check(input [15:0] offset,input [15:0] expected);begin
 a=offset>>1;repeat(3) @(negedge clk);
 if(q!==expected) $fatal(1,"at %h got %h expected %h",offset,q,expected);
end endtask
integer i;
initial begin
 for(i=0;i<16384;i=i+1)v[i]=0;
 v['h1800]=8;v[64]='ha5;v['h2001]='h42;
 v['h1b00]=10;v['h1b01]=20;v['h1b02]=1;v['h1b03]=5;v['h1b04]='hd0;v['h3808]='h90;
 repeat(5) @(negedge clk);
 render; check(256,'h4242);check(258,'h2424);check('h6000,'h5005);
 check('ha000,155);check('ha006,148);check('ha008,0);
 check('hb010,1);check('hc000,8);check('hc400,0);check('hc800,'h4202);
 // Two cells reuse one pattern. A name change must not mark graphics.
 a=0;ack=1;@(negedge clk);ack=0;
 v['h1801]=8;render;check('hc002,8);check('hb000,'hfffe);
 v['h1801]=0;
 r1='h50;v[64]='hf0;v[0]='hcc;render;
 check('hb010,0);check('hc400,'h500);check(0,'h1111);check(32,'hffff);check(34,'h11ff);check(64,'h11ff);check('ha000,0);
 r1='h40;r0=2;r3='hff;r4=3;v['h2040]='h65;v['h1a00]=8;v['h1040]='hf0;v['h3040]='h78;
 render;check('hb010,3);check('hc000,8);check('hc200,'h100);check('hc400,'h508);check(256,'h6666);check(258,'h5555);check('h4100,'h7777);check('h4102,'h8888);
 r1='h48;r0=0;r4=0;v[64]='hab;v[65]='hcd;render;
 check(0,'haaaa);check(2,'hbbbb);check(16,'hcccc);check(18,'hdddd);
 // A 16x16 sprite stores its two left tiles before its two right ones.
 r1='h42;v['h3800]='h80;v['h3810]='h40;v['h3818]='h10;render;
 check('h6000,'h5000);check('h6020,'h5005);check('h6040,'h0500);check('h6060,'h0005);
 r1='h41;render;check('h6000,'h5500);check('h6002,'h0055);
 for(i=0;i<5;i=i+1)begin
  v['h1b00+4*i]=10;v['h1b01+4*i]=i*8;v['h1b02+4*i]=1;v['h1b03+4*i]=5;
 end
 v['h1b14]='hd0; r1='h40; render;check('h6600,'h5005);check('h6800,0);
 v['h1b00]=25;render;check('h6800,'h5005);
 $display("PASS legacy modes, maps, sprite, zoom");$finish;
end
initial #1300000 $fatal(1,"timeout");
endmodule
