`timescale 1ns/1ps

module axi4_lite_tb;
    localparam int DATA_WIDTH = 32;
    localparam int ADDR_WIDTH = 8;

    logic ACLK;
    logic ARESETn;
    logic [ADDR_WIDTH-1:0] AWADDR;
    logic [2:0] AWPROT;
    logic AWVALID;
    logic AWREADY;
    logic [DATA_WIDTH-1:0] WDATA;
    logic [(DATA_WIDTH/8)-1:0] WSTRB;
    logic WVALID;
    logic WREADY;
    logic [1:0] BRESP;
    logic BREADY;
    logic BVALID;
    logic [ADDR_WIDTH-1:0] ARADDR;
    logic [2:0] ARPROT;
    logic ARVALID;
    logic ARREADY;
    logic [DATA_WIDTH-1:0] RDATA;
    logic [1:0] RRESP;
    logic RVALID;
    logic RREADY;

    axi4_lite #( .DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) dut (.*);

    initial ACLK = 1'b0;
    always #5 ACLK = ~ACLK;

    // Write Task
    task automatic axi_write(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strb,
        input logic [1:0] exp_resp,
        input string test_name
    );
        begin
            @(posedge ACLK);
            AWADDR <= addr;
            AWPROT <= 3'b000;
            AWVALID <= 1'b1;
            WDATA <= data;
            WSTRB <= strb;
            WVALID <= 1'b1;
            BREADY <= 1'b1;

            fork
                begin
                    wait (AWVALID && AWREADY);
                    @(posedge ACLK);
                    AWVALID <= 1'b0;
                end
                begin
                    wait (WVALID && WREADY);
                    @(posedge ACLK);
                    WVALID <= 1'b0;
                end
            join

            wait (BVALID && BREADY);
            if (BRESP === exp_resp)
                $display("[PASS] %s | ADDR=0x%02h BRESP=%02b", test_name, addr, BRESP);
            else
                $display("[FAIL] %s | ADDR=0x%02h Expected BRESP=%02b Got=%02b", test_name, addr, exp_resp, BRESP);

            @(posedge ACLK);
            BREADY <= 1'b0;
        end
    endtask

    // Read Task
    task automatic axi_read(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] exp_data,
        input logic [1:0] exp_resp,
        input string test_name
    );
        begin
            @(posedge ACLK);
            ARADDR  <= addr;
            ARPROT  <= 3'b000;
            ARVALID <= 1'b1;
            RREADY  <= 1'b1;

            wait (ARVALID && ARREADY);
            @(posedge ACLK);
            ARVALID <= 1'b0;

            wait (RVALID && RREADY);
            if (RRESP === exp_resp && RDATA === exp_data)
                $display("[PASS] %s | ADDR=0x%02h RDATA=0x%08h RRESP=%02b", test_name, addr, RDATA, RRESP);
            else
                $display("[FAIL] %s | ADDR=0x%02h Expected RDATA=0x%08h RRESP=%02b | Got RDATA=0x%08h RRESP=%02b", test_name, addr, exp_data, exp_resp, RDATA, RRESP);

            @(posedge ACLK);
            RREADY <= 1'b0;
        end
    endtask

    initial begin
        $dumpfile("axi4_lite.vcd");
        $dumpvars(0, axi4_lite_tb);
        ARESETn = 1'b0;
        AWADDR  = '0; AWPROT = '0; AWVALID = 1'b0;
        WDATA = '0; WSTRB = '0; WVALID = 1'b0;
        BREADY = 1'b0;
        ARADDR = '0; ARPROT = '0; ARVALID = 1'b0;
        RREADY = 1'b0;

        repeat (3) @(posedge ACLK);
        ARESETn = 1'b1;
        @(posedge ACLK);

        // Full word write & read back
        axi_write(8'h00, 32'hDEAD_BEEF, 4'b1111, 2'b00, "Write 0x00 full word");
        axi_read (8'h00, 32'hDEAD_BEEF, 2'b00, "Read  0x00 full word");

        // Partial byte write using WSTRB (update lower 2 bytes only)
        axi_write(8'h00, 32'h1234_5678, 4'b0011, 2'b00, "Write 0x00 WSTRB=0011");
        axi_read (8'h00, 32'hDEAD_5678, 2'b00, "Read  0x00 after WSTRB");

        // Second valid register
        axi_write(8'h04, 32'hCAFE_BABE, 4'b1111, 2'b00, "Write 0x04 full word");
        axi_read (8'h04, 32'hCAFE_BABE, 2'b00, "Read  0x04 full word");

        // Out-of-range address -> expect SLVERR (2'b10)
        axi_write(8'h10, 32'hAAAA_BBBB, 4'b1111, 2'b10, "Write out-of-range 0x10");
        axi_read (8'h10, 32'h0000_0000, 2'b10, "Read  out-of-range 0x10");

        // Unaligned address -> expect SLVERR (2'b10)
        axi_write(8'h02, 32'hCCCC_DDDD, 4'b1111, 2'b10, "Write unaligned 0x02");
        axi_read (8'h02, 32'h0000_0000, 2'b10, "Read  unaligned 0x02");

        repeat (3) @(posedge ACLK);
        $display("Simulation finished.");
        $finish;
    end
endmodule