// SPDX-License-Identifier: GPL-3.0-or-later
// The way to the EverDrive's own controller, which can read and write files on the SD card. Two queues of bytes, one each
// way. The controller reaches them over SPI. Timing and addresses follow Krikzz's pi.sv and base_io.sv (MIT licence).
// Only the queues answer. The controller reads anything else as ff, as it did when this link was left unconnected.
module file_link(input clk,
    input wr,rd,input [7:0] d,output [7:0] q,output empty,       // the console: strobes straight from its bus
    input sck,ss,mosi,output miso,output idle);                  // idle: nothing for the controller to fetch
    // ---- SPI: command a0 write or a1 read, address low byte first, then the bytes
    reg [7:0] sin=0,sout=8'hff,cmd=0,dout=0,buff=0; reg [31:0] at=0; reg [2:0] bits=0,bytes=0; reg act=0,wr_ok=0,exec=0;
    wire [7:0] to_mcu;
    wire fifo=act && at[24:23]==2'd3 && at[22:16]==7'd1;         // 1810000
    assign miso=ss?1'bz:sout[7];
    always @(posedge sck) sin<={sin[6:0],mosi};
    always @(negedge sck or posedge ss)
        if(ss) begin cmd<=0;sout<=8'hff;bits<=0;bytes<=0;act<=0;wr_ok<=0;exec<=0; end
        else begin
            bits<=bits+1'b1;
            if(bits==7 && !exec) begin
                case(bytes) 0:cmd<=sin; 1:at[7:0]<=sin; 2:at[15:8]<=sin; 3:at[23:16]<=sin; 4:begin at[31:24]<=sin;exec<=1; end default:; endcase
                bytes<=bytes+1'b1;
            end
            if(exec && cmd==8'ha0) begin
                if(bits==7) begin dout<=sin;wr_ok<=1; end
                if(bits==0 && wr_ok) act<=1;
                if(bits==5 && wr_ok) act<=0;
                if(bits==6 && wr_ok) at<=at+1'b1;
            end
            if(exec && cmd==8'ha1) begin
                if(bits==1) act<=1;
                if(bits==5) begin buff<=fifo?to_mcu:8'hff;at<=at+1'b1;act<=0; end
                sout<=bits==7?buff:{sout[6:0],1'b1};
            end
        end
    // ---- the console's side: a strobe is settled three clocks after it starts
    reg [2:0] w=0; reg [7:0] held=0; wire push=w==3'b011;
    always @(posedge clk) begin w<={w[1:0],wr}; held<=d; end
    link_queue to(.clk(clk),.we(push),.d(held),.re(fifo && cmd==8'ha1),.q(to_mcu),.empty(idle));
    link_queue from(.clk(clk),.we(fifo && cmd==8'ha0),.d(dout),.re(rd),.q(q),.empty(empty));
endmodule
// 512 bytes. Both strobes come from elsewhere: a byte counts as written or read when its strobe ends.
module link_queue(input clk,we,input [7:0] d,input re,output reg [7:0] q,output empty);
    reg [7:0] m[0:511]; reg [8:0] wa=0,ra=0; reg [2:0] ws=0,rs=0;
    assign empty=wa==ra;
    always @(posedge clk) begin
        ws<={ws[1:0],we}; rs<={rs[1:0],re};
        if(ws[1]) m[wa]<=d;
        if(ws[2:1]==2'b10) wa<=wa+1'b1;
        if(rs[2:1]==2'b10 && !empty) ra<=ra+1'b1;
        q<=m[ra];
    end
endmodule
