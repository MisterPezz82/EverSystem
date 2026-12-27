// SPDX-License-Identifier: GPL-3.0-or-later
// Exercise CPU-visible TMS status via actual VDP control and data writes.
module status_tb;
reg clk=0,reset=1,ce=0,wr=0,rd=0,port=0;
reg [7:0] d;
wire [7:0] q;
wire [8:0] x,y;
sms_vdp dut(.clk(clk),.reset(reset),.ce_pix(ce),.wr(wr),.rd(rd),
    .port(port),.d(d),.q(q),.x(x),.y(y),.pal(1'b1),.sg(1'b1),.a(14'd0),
    .bank(2'b00),.ack(1'b0),.index(8'd0),.limit(1'b0),.run_hold(1'b0),
    .run_take(1'b0),.rows_take(1'b0));
always #1 clk=~clk;
task send(input ctrl,input [7:0] data);begin
 @(negedge clk);port=ctrl;d=data;wr=1;
 @(negedge clk);wr=0;repeat(10) @(negedge clk);
end endtask
task regwrite(input [7:0] n,input [7:0] data);begin
 send(1,data);send(1,8'h80|n);
end endtask
task read_status;begin
 @(negedge clk);port=1;rd=1;@(negedge clk);rd=0;
end endtask
integer i;
initial begin
 repeat(4) @(negedge clk); reset=0;
 regwrite(0,0);regwrite(1,'h40);regwrite(5,'h36);regwrite(6,7);
 send(1,0);send(1,'h78);send(0,'h80);
 send(1,0);send(1,'h5b);
 for(i=0;i<5;i=i+1) begin
   send(0,0);send(0,40);send(0,0);send(0,2);
 end
 send(0,'hd0);
 for(i=0;i<610;i=i+1) begin
  @(negedge clk);ce=1;@(negedge clk);ce=0;repeat(6) @(negedge clk);
 end
 read_status;
 if(q!==8'h64) $fatal(1,"expected collision, overflow, index 4 at %d:%d, got %h",y,x,q);
 read_status;
 if(q[7:5]!==0) $fatal(1,"failed to clear status %h",q);
 $display("PASS legacy overflow, fifth sprite, collision and read-to-clear");$finish;
end
endmodule
