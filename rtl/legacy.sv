// SPDX-License-Identifier: GPL-3.0-or-later
// Legacy TMS picture cache. Reuse the collision port during vertical blank.
// A cell row is 8 pattern bits and two colours. The MD reads four pixels
// per word. There are 96 groups of eight cells and 32 sprite groups.
module legacy(input clk,reset,begin_frame,enable,
 input [7:0] r0,r1,r2,r3,r4,r5,r6,r7,
 output reg [11:0] address,input [31:0] data,
 input [15:1] a,input ack,input [7:0] index,
 output reg [15:0] q,output reg busy);
 reg [7:0] b2,b3,b4,b5,b6,b7;
 reg textmode,multi,g2,large_sp,zoom,valid;
 reg [12:0] row;
 reg [3:0] step;
 reg [7:0] name0,name1,pattern,colour;
 reg [1:0] lane;
 wire [7:0] byte_in=data[{lane,3'b000}+:8];
 wire [4:0] cy=row[12:8],cx=row[7:3];
 wire [2:0] py=row[2:0];
 wire sprite=cy>=24 && cy<28;
 // Graphics I has 256 patterns and one shared colour byte per eight.
 // Reuse otherwise idle pattern rows for the 768-entry MD name map.
 wire shared=!textmode && !multi;
 wire map_row=cy>=28;
 wire [13:0] map_addr={b2[3:0],row[9:0]};
 wire [4:0] number=row[9:5];
 wire [4:0] pos=row[4:0];
 wire [4:0] tx=cx-1'b1;
 // Text has 40 columns of six pixels, centred between eight-pixel margins.
 wire [5:0] col={tx,2'b0}/7'd3;
 wire [1:0] shift=tx%5'd3;
 wire [13:0] na={b2[3:0],10'b0}+(textmode?({cy,5'b0}+{cy,3'b0}+col):{cy,cx});
 wire [12:0] offset={cy[4:3],name0,py};
 wire [13:0] pa=g2?{b4[2],offset & {b4[1:0],11'h7ff}}:
         {b4[2:0],name0,multi?{cy[1:0],py[2]}:py};
 wire [13:0] ca=g2?{b3[7],offset & {b3[6:0],6'h3f}}:{b3,6'd0}+{9'd0,name0[7:3]};
 wire [11:0] joined={pattern[7:2],byte_in[7:2]};
 wire [7:0] strung=shift==0?joined[11:4]:shift==1?joined[9:2]:joined[7:0];
 reg [31:0] sat[0:31]; reg [31:0] attr,object_q;
 reg ended;
 wire [7:0] tile=large_sp?{attr[23:18],pos[4],pos[3]}:attr[23:16];
 wire [13:0] sa={b6[2:0],tile,pos[2:0]};
 reg [13:0] fetch;
 always @* begin
   case(step)
    0:fetch=map_row?map_addr:sprite?{b5[6:0],number,2'b00}:na;
    2:fetch=sprite?sa:pa;
    4:fetch=textmode?na+1'b1:ca;
    default:fetch={b4[2:0],name1,py};
   endcase
   address=fetch[13:2];
 end
 reg [127:0] dirty;
 wire [6:0] group_id=sprite?{2'b11,number}:row[12:6];
 reg [15:0] cache[0:8191]; reg [15:0] prev,pix;
 wire [15:0] content=map_row?{5'd0,g2 && row[9],1'b0,g2 && (row[8] || row[9]),name0}:sprite?{pattern,attr[27:24],4'd0}:
    textmode?{cx==0 || cx==31?8'd0:strung,b7}:multi?{8'hf0,pattern}:{pattern,colour};
 wire store=busy && step==7;
 // The sprite tile order on MD is column first. Stretch each axis
 // independently on reads so a magnified object needs no extra storage.
 wire [4:0] obj=a[13:9]; // for a 512-byte slot per object at 6000
 wire [4:0] obj_no=obj-5'd16;
 wire [4:0] obj_y=large_sp && zoom?{a[6:5],a[4:2]}:{1'b0,a[5],a[4:2]};
 wire [4:0] obj_x=large_sp && zoom?{a[8:7],a[1],2'b00}:{1'b0,a[6],a[1],2'b00};
 wire [4:0] sy=zoom?obj_y>>1:obj_y;
 wire [4:0] sx=zoom?obj_x>>1:obj_x;
 // Resolve the first four objects independently for every output line.
 reg [2:0] count[0:255]; reg [2:0] seen;
 reg clipped[0:1023]; reg was_clipped,hide;
 wire [7:0] line_no=attr[7:0]+8'd1+{3'd0,pos};
 wire in_sprite={1'b0,pos}<((large_sp?6'd16:6'd8)<<zoom) && !ended && !textmode;
 wire clip=in_sprite && seen>=4;
 always @(posedge clk) begin
    seen<=count[line_no];
    was_clipped<=clipped[row[9:0]];
    hide<=clipped[{obj_no,obj_y}];
    if(store && !sprite && row<256) count[row[7:0]]<=0;
    else if(store && sprite && in_sprite && !clip) count[line_no]<=seen+1'b1;
    if(store && sprite) clipped[row[9:0]]<=clip;
 end
 wire [12:0] read_at=shared && a[15:14]==3?{3'b111,a[10:1]}:a<15'h3000 ?a[14:2]:{3'b110,obj_no,sx[3],sy[3:0]};
 always @(posedge clk) begin
    if(store) cache[row]<=content;
    prev<=cache[row];
    pix<=cache[read_at];
    object_q<=sat[a[7:3]];
 end
 wire [3:0] mask=(a>=15'h3000 && zoom)?
   (sx[2]?(sx[1]?{{2{pix[9]}},{2{pix[8]}}}:{{2{pix[11]}},{2{pix[10]}}}):
          (sx[1]?{{2{pix[13]}},{2{pix[12]}}}:{{2{pix[15]}},{2{pix[14]}}})):
   a[1]?pix[11:8]:pix[15:12];
 wire [9:0] ypos=10'd145+{{2{object_q[7:0]>=8'he0}},object_q[7:0]};
 wire [1:0] dim=large_sp && zoom?2'd3:large_sp || zoom?2'd1:2'd0;
 integer k;
 always @* begin
    for(k=0;k<4;k=k+1) q[k*4+:4]=mask[k]?pix[7:4]:pix[3:0];
    if(a>=15'h3000 && hide) q=0;
    if(a>=15'h5000) begin
      if(a[14]) begin
        // C000 and C800 hold the fixed MD plane maps.
        if(a[11] || a[10:1]>=768) q=16'h4202;
        else if(shared) q=pix;
        else q=a[10:1]+(a[10]?16'h0300:16'd0);
      end else if(a[12] && a[4]) q={14'd0,g2,shared};
      else if(a[12]) q=dirty[{a[3:1],4'b0}+:16];
      else case(a[2:1])
       0:q=object_q[27:24]==0?0:{6'd0,ypos};
       1:q={4'd0,dim,dim,3'd0,a[7:3]+5'd1};
       2:q=16'h0300+{7'd0,a[7:3],4'd0};
       3:q=16'd128+object_q[15:8]-(object_q[31]?16'd32:16'd0);
      endcase
    end
 end
 always @(posedge clk) begin
   if(ack) begin
     if(index[7]) dirty<={128{1'b1}};
     else dirty[index[6:0]]<=0;
   end
   if(begin_frame) begin
     busy<=enable; valid<=enable; row<=0;step<=0;ended<=0;
     textmode<=r1[4]; multi<=r1[3];g2<=r0[1];
     large_sp<=r1[1];zoom<=r1[0];
     b2<=r2;b3<=r3;b4<=r4;b5<=r5;b6<=r6;b7<=r7;
     if(!valid || textmode!=r1[4] || multi!=r1[3] || g2!=r0[1] || large_sp!=r1[1] || zoom!=r1[0]) dirty<={128{1'b1}};
   end else if(busy) begin
     step<=step+1'b1;
     if(!step[0]) lane<=fetch[1:0];
     case(step)
      1:begin
        name0<=shared && !sprite && !map_row?row[10:3]:byte_in;
        if(sprite && pos==0) begin
          attr<=data;
          if(data[7:0]==8'hd0) ended<=1;
          sat[number]<=ended || textmode || data[7:0]==8'hd0 ?32'd0:data;
        end
      end
      3:pattern<=byte_in;
      5:begin colour<=byte_in;name1<=byte_in;end
      7:begin
        if(!map_row && (prev!=content || (sprite && was_clipped!=clip))) dirty[group_id]<=1;
        step<=0;row<=row+1'b1;
        if(shared && !g2 && row==2047) row<=6144;
        if(row==7935 || (!shared && row==7167)) busy<=0;
      end
      default:;
     endcase
   end
   if(reset) begin busy<=0;valid<=0;dirty<=0;step<=0;row<=0; end
 end
endmodule
