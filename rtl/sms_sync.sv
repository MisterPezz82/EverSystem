// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps the game in step with the console, as in EverGear. `stall` drops clocks to slow the core down. At 60 Hz the core
// clock runs about 331 ppm fast. A 50 Hz console's lines are longer: there the core must lose one clock in 106, which
// also makes it as fast as a European Master System. The launcher writes `sync` as the console starts line 207, the last
// of the picture. The game should just have begun line 0 of its next one. Before the game starts, the timing waits there.
module sms_sync(input clk,reset,again,sync,pal,input [8:0] y,output reg stall);
    wire [8:0] past=y;
    reg go; reg [1:0] rate; reg [9:0] count;       // rate: 0 run fast, 1 slow down gently, 2 catch up from far away
    wire [9:0] every=pal?(rate==0?10'd109:rate==1?10'd101:10'd56):rate==2?10'd127:10'd1023;
    always @(posedge clk)
        if(reset) begin go<=0;rate<=0;count<=0;stall<=0; end
        else begin
            count<=count>=every?10'd0:count+1'b1;
            if(again) go<=0; else
            if(sync) begin go<=1;rate<=past>=9'd200 ? 2'd0:past>=9'd4 ? 2'd2:2'd1; end
            stall<=go?count==0 && (pal || rate!=0):!sync && y==0;
        end
endmodule
