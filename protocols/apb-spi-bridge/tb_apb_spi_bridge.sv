`timescale 1ns/1ps

module tb_apb_spi_bridge();

    logic PCLK;
    logic PRESETn;
    logic [7:0] PADDR;
    logic [31:0] PWDATA;
    logic PSEL;
    logic PENABLE;
    logic PWRITE;
    logic [31:0] PRDATA;
    logic PREADY;
    logic PSLVERR;
    logic sclk;
    logic mosi;
    logic cs_n;
    logic miso;

    assign miso = mosi;

    apb_spi_bridge dut (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),
        .sclk(sclk),
        .mosi(mosi),
        .cs_n(cs_n),
        .miso(miso)
    );

    initial PCLK = 1'b0;
    always #5 PCLK = ~PCLK;

    task apb_write(input logic [7:0] addr, input logic [31:0] data);
        @(posedge PCLK);
        PSEL <= 1'b1;
        PENABLE <= 1'b0;
        PWRITE <= 1'b1;
        PADDR <= addr;
        PWDATA <= data;

        @(posedge PCLK);
        PENABLE <= 1'b1;

        @(posedge PCLK);
        PSEL <= 1'b0;
        PENABLE <= 1'b0;
        PWRITE <= 1'b0;
    endtask

    task apb_read(input logic [7:0] addr);
        @(posedge PCLK);
        PSEL <= 1'b1;
        PENABLE <= 1'b0;
        PWRITE <= 1'b0;
        PADDR <= addr;

        @(posedge PCLK);
        PENABLE <= 1'b1;

        @(posedge PCLK);
        $display("READ addr=0x%02h data=0x%08h err=%b", addr, PRDATA, PSLVERR);
        PSEL <= 1'b0;
        PENABLE <= 1'b0;
    endtask

    initial begin
        $dumpfile("tb_apb_spi_bridge.vcd");
        $dumpvars(0, tb_apb_spi_bridge);

        PRESETn = 1'b0;
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = '0;
        PWDATA = '0;
        repeat (3) @(posedge PCLK);
        PRESETn = 1'b1;

        apb_write(8'h00, 32'h0000_0401);
        apb_write(8'h08, 32'h0000_00A5);
        apb_write(8'h00, 32'h0000_0409);

        repeat (100) @(posedge PCLK);

        apb_read(8'h04);
        apb_read(8'h0C);
        apb_write(8'h0C, 32'h0000_0055);

        repeat (5) @(posedge PCLK);
        $finish;
    end

endmodule