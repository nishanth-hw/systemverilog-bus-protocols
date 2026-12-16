`timescale 1ns/1ps
module tb_apb_slave();
    localparam ADDR_WIDTH=8;
    localparam DATA_WIDTH=32;
    logic PCLK;
    logic PRESETn;
    logic [ADDR_WIDTH-1:0] PADDR;
    logic PWRITE;
    logic PSEL;
    logic PENABLE;
    logic [DATA_WIDTH-1:0] PWDATA;
    logic [DATA_WIDTH-1:0] PRDATA;
    logic PREADY;
    logic PSLVERR;

    apb_slave #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (.PCLK(PCLK), .PRESETn(PRESETn), .PADDR(PADDR), .PWRITE(PWRITE), .PSEL(PSEL), .PENABLE(PENABLE), .PWDATA(PWDATA), .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR));

    initial PCLK='0;
    always #5 PCLK=~PCLK;

    initial
    begin
        $dumpfile("apb_slave.vcd");
        $dumpvars(0,tb_apb_slave);
        PRESETn<='0;
        PSEL<='0;
        PENABLE<='0;
        PWRITE<='0;
        PADDR<='0;
        PWDATA<='0;

        // IDLE(PSEL=0, PENABLE=0) -> SETUP(PSEL=1, PENABLE=0) -> ACCESS(PSEL=1,PENABLE=1) -> IDLE(PSEL=0, PENABLE=0)
        
        repeat(2) @(posedge PCLK);
        PRESETn<='1;
        //WRITING DATA TO 0x00 reg
        
        @(posedge PCLK);//SETUP
        PSEL <= '1;
        PWRITE<='1;
        PWDATA<=32'hABCD_ABCD;
        PADDR<=8'h00;

        @(posedge PCLK); //ACCESS
        PENABLE<='1;
        #1 $display ("PWDATA=%h, PSLVERR=%b", PWDATA, PSLVERR );

        @(posedge PCLK); //IDLE
        PSEL<='0;
        PENABLE<='0;

        //READING DATA FROM 0x00 reg
        repeat(2) @(posedge PCLK);
        
        @(posedge PCLK);
        PSEL<='1;
        PADDR<=8'h00;
        PWRITE<='0;

        @(posedge PCLK);
        PENABLE<='1;
        #1 $display ("PRDATA=%h, PSLVERR=%b", PRDATA, PSLVERR );

        @(posedge PCLK);
        PSEL<='0;
        PENABLE<='0;

        //Error check when we try to access an invalid address like 0x02
        repeat(2) @(posedge PCLK);
        
        @(posedge PCLK);
        PSEL<='1;
        PADDR<=8'h02;
        PWRITE<='0;

        @(posedge PCLK);
        PENABLE<='1;
        #1 $display ("PSLVERR=%b, Expected = 1", PSLVERR );

        @(posedge PCLK);
        PSEL<='0;
        PENABLE<='0;

        #5 $finish;
    end
endmodule


