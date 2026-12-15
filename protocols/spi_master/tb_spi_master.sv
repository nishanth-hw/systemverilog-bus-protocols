module tb_spi_master;
    localparam int MAX_DIV=256;

    logic start;
    logic [$clog2(MAX_DIV)-1:0] clock_div;
    logic clk;
    logic rst_n;
    logic miso;
    logic [7:0] tx_data;
    logic cpol;
    logic cpha;
    logic [7:0] rx_data;
    logic busy;
    logic done;
    logic cs_n;
    logic mosi;
    logic sclk;

    assign miso=mosi; //feedback (helps to easily debug errors if required)
    spi_master #(.MAX_DIV(MAX_DIV)) dut (.start(start), .clock_div(clock_div), .clk(clk), .rst_n(rst_n), .miso(miso), .tx_data(tx_data), .cpol(cpol), .cpha(cpha), .rx_data(rx_data), .busy(busy), .done(done), .cs_n(cs_n),.mosi(mosi), .sclk(sclk));

    initial  clk=0;
    always #5 clk=~clk;

    task automatic test_transfer (input logic t_cpol, input logic t_cpha, input logic [$clog2(MAX_DIV)-1:0] t_clock_div, input logic [7:0] t_data);
    begin

        @(posedge clk);
        tx_data<=t_data;
        cpol<=t_cpol;
        cpha<=t_cpha;
        clock_div<=t_clock_div;

        @(posedge clk);
        start<=1'b1;
        @(posedge clk);
        start<=1'b0;

        wait(done==1'b1);
        @(posedge clk);

        if(rx_data===t_data)
            $display("[PASS] MODE:(%0b,%0b) Div=%0b |  Sent : 8'h%0h | Recieved : 8'h%0h", t_cpol, t_cpha, t_clock_div, t_data, rx_data);
        else if (rx_data!==t_data)
            $error("[FAIL] MODE:(%0b,%0b) Div=%0b |  Sent : 8'h%0h | Recieved : 8'h%0h", t_cpol, t_cpha, t_clock_div, t_data, rx_data);
    end
    endtask

    initial
    begin
        $dumpfile("spi_master.vcd");
        $dumpvars(0,tb_spi_master);
        start=1'b0;
        tx_data=8'h00;
        cpol=1'b0;
        cpha=1'b0;
        clock_div=8'd4;
        rst_n=0;
        @(negedge clk);
        rst_n=1;
        repeat(2) @(posedge clk);
        test_transfer(1'b0, 1'b0, 8'd4, 8'hA5); // Mode 0, Div = 4
        repeat(2) @(posedge clk);
        test_transfer(1'b0, 1'b1, 8'd1, 8'h3C); // Mode 1, fastest speed (Div = 1)
        repeat(2) @(posedge clk);
        test_transfer(1'b1, 1'b0, 8'd8, 8'hF0);// Mode 2, slower speed (Div = 8)
        repeat(2) @(posedge clk); 
        test_transfer(1'b1, 1'b1, 8'd2, 8'h5A); // Mode 3, Div = 2
        repeat(2) @(posedge clk);
        $finish;
    end
endmodule
