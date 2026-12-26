// The whole cartridge as the console sees it: top.sv with models of its memory chips. clk stands for the 42.97 MHz clock.
module altpll #(parameter inclk0_input_frequency=0,clk0_multiply_by=0,clk0_divide_by=0,width_clock=5,parameter intended_device_family="",operation_mode="",compensate_clock="",port_locked="")
  (input [1:0] inclk,output [4:0] clk,output locked,input areset,pllena,pfdena,input [5:0] clkena,input [3:0] extclkena);
  assign clk={4'd0,inclk[0]}; assign locked=1'b1;
endmodule
module board(input clk,reset,input [23:0] a,input rd,input [1:0] wr,input [15:0] wd,input sck,ss,mosi,output miso,idle,output [15:0] rdata,output live,output [15:0] left,output [8:0] y,output [15:0] za);
    wire [15:0] md,pd,sd,bd; wire [21:0] pa; wire poe,pce; wire [17:0] sa,ba; wire soe,swe,sce,slb,boe,bwe,blb;
    assign md=wr!=0?wd:16'hzzzz; assign rdata=md;
    reg [7:0] rom[0:4194303]; integer f,n,i; initial begin f=$fopen("cart.bin","rb"); n=$fread(rom,f); $fclose(f); end
    // the big memory answers 93 ns after it is selected with a steady address, and wants refreshing: never selected for over 8 us
    reg [2:0] sel; reg [21:0] pl; integer low=0,longest=0; always @(posedge clk) begin pl<=pa; sel<=(pce || pa!=pl)?3'd0:sel==7?3'd7:sel+1'b1; low<=pce?0:low+1; if(live && low>longest) longest<=low; end
    assign pd=(poe || pce)?16'hzzzz:(sel<3 || pa!=pl)?16'hdead:{rom[{pa[20:0],1'b0}],rom[{pa[20:0],1'b1}]};
    reg [7:0] sram[0:262143],bram[0:262143]; initial for(i=0;i<262144;i=i+1) begin sram[i]=8'hbe;bram[i]=8'hff; end
    assign sd=(soe || sce)?16'hzzzz:{8'd0,sram[sa]}; assign bd=boe?16'hzzzz:{8'd0,bram[ba]};
    reg sw=0,bw=0; reg [17:0] sal,bal; reg [7:0] sdl,bdl; integer cut=0;
    always @(posedge clk) begin sw<=!swe && !sce; sal<=sa; sdl<=sd[7:0]; if(sw && swe) begin sram[sal]<=sdl; if(sa!=sal) cut<=cut+1; end
        bw<=!bwe; bal<=ba; bdl<=bd[7:0]; if(bw && bwe) bram[bal]<=bdl; end
    top dut(.BRM_A(ba),.BRM_D(bd),.BRM_OEn(boe),.BRM_WEn(bwe),.BRM_LBn(blb),.MD_D(md),.MD_A(a[23:1]),.MD_ASn(!(rd||wr!=0)),.MD_CASn(!rd),.MD_CEHn(1'b1),.MD_CELn(!(rd||wr!=0) || a[23:22]!=0),.MD_OEn(!rd),
        .MD_WEHn(!wr[1]),.MD_WELn(!wr[0]),.MD_VCLK(1'b0),.MD_ECLK(1'b0),.MD_SRSTFn(!reset),.PSR0_A(pa),.PSR0_D(pd),.PSR0_OEn(poe),.PSR0_CEn(pce),
        .SRM_A(sa),.SRM_D(sd),.SRM_OEn(soe),.SRM_WEn(swe),.SRM_CEn(sce),.SRM_LBn(slb),.FCI_MOSI(mosi),.FCI_SCK(sck),.FCI_MISO(miso),.FCI_IO(fci),.FPG_GPCK(1'b0),.CLK(clk),.BTN(1'b0));
    wire [9:0] fci; assign fci[1]=ss; assign idle=fci[2];
    assign live=dut.live;assign left=dut.sound;assign y=dut.y;assign za=dut.za;
    final $display("big memory longest select %0d clocks, work RAM writes cut short %0d",longest,cut);
endmodule
