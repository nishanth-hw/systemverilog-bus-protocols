`timescale 1ns/1ps

module tb_spi_slave();

    logic clk;
    logic rst_n;
    logic sclk;
    logic mosi;
    logic cs_n;
    logic [7:0] tx_data;
    logic cpol;
    logic cpha;
    logic [7:0] rx_data;
    logic done;
    logic miso;

    spi_slave dut (
        .sclk(sclk),
        .mosi(mosi),
        .cs_n(cs_n),
        .rst_n(rst_n),
        .clk(clk),
        .tx_data(tx_data),
        .cpol(cpol),
        .cpha(cpha),
        .rx_data(rx_data),
        .done(done),
        .miso(miso)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic test_transfer(
        input logic mode_cpol,
        input logic mode_cpha,
        input logic [7:0] master_tx,
        input logic [7:0] slave_tx
    );
        logic [7:0] captured_miso;
        begin
            cpol = mode_cpol;
            cpha = mode_cpha;
            sclk = mode_cpol;
            tx_data = slave_tx;
            cs_n = 1'b1;
            mosi = 1'b0;
            captured_miso = 8'h00;

            #50;
            cs_n = 1'b0;

            if (mode_cpha == 1'b0) begin  //read on edge 1 and write on edge 2
                mosi = master_tx[7]; //the 7th bit must be present before on mosi before even the first edge arrives so that reading can take place
                #50;
                for (int i = 7; i >= 0; i--) begin
                    captured_miso[i] = miso;
                    sclk = ~sclk;
                    #50;
                    sclk = ~sclk;
                    if (i > 0)
                        mosi = master_tx[i - 1]; // similarly, the next bit must be placed early on so that mosi captures the data before the first edge arrives
                    #50;
                end
            end else begin //write on edge 1 and read on edge 2
                #50;
                for (int i = 7; i >= 0; i--) begin
                    sclk = ~sclk;
                    mosi = master_tx[i];
                    #50;
                    captured_miso[i] = miso;
                    sclk = ~sclk;
                    #50;
                end
            end

            cs_n = 1'b1;
            mosi = 1'b0;
            #50;

            if (rx_data === master_tx && captured_miso === slave_tx)
                $display("PASS | Mode (%0b,%0b) | Master->Slave: 0x%0h (got 0x%0h) | Slave->Master: 0x%0h (got 0x%0h)",
                         mode_cpol, mode_cpha, master_tx, rx_data, slave_tx, captured_miso);
            else
                $display("FAIL | Mode (%0b,%0b) | Master->Slave: 0x%0h (got 0x%0h) | Slave->Master: 0x%0h (got 0x%0h)",
                         mode_cpol, mode_cpha, master_tx, rx_data, slave_tx, captured_miso);
        end
    endtask

    initial begin
        $dumpfile("spi_slave.vcd");
        $dumpvars(0, tb_spi_slave);

        rst_n = 1'b0;
        cs_n  = 1'b1;
        sclk  = 1'b0;
        mosi  = 1'b0;
        cpol  = 1'b0;
        cpha  = 1'b0;
        tx_data = 8'h00;

        #25;
        rst_n = 1'b1;
        #25;

        test_transfer(1'b0, 1'b0, 8'hA5, 8'h3C); // Mode 0
        test_transfer(1'b0, 1'b1, 8'h5A, 8'hC3); // Mode 1
        test_transfer(1'b1, 1'b0, 8'hF0, 8'h0F); // Mode 2
        test_transfer(1'b1, 1'b1, 8'h96, 8'h69); // Mode 3

        #50;
        $finish;
    end

endmodule
