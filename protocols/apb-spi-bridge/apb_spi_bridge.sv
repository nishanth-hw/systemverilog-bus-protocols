module apb_spi_bridge #(parameter int ADDR_WIDTH=8, parameter int DATA_WIDTH=32, parameter int MAX_DIV=256 ) (
    input logic PCLK,
    input logic PRESETn,
    input logic [7:0] PADDR,
    input logic [31:0] PWDATA,
    input logic PSEL,
    input logic PENABLE,
    input logic PWRITE,
    input logic miso,
    output logic [31:0] PRDATA,
    output logic PREADY,
    output logic PSLVERR,
    output logic sclk,
    output logic mosi,
    output logic cs_n
);  
    localparam logic [7:0] ADDR_CTRL = 8'h00;
    localparam logic [7:0] ADDR_STATUS = 8'h04;
    localparam logic [7:0] ADDR_TX_DATA = 8'h08;
    localparam logic [7:0] ADDR_RX_DATA = 8'h0C;

    logic enable_reg;
    logic cpol_reg;
    logic cpha_reg;
    logic [$clog2(MAX_DIV)-1:0] clock_div_reg;
    logic [7:0] rx_data_reg;
    logic [7:0] tx_data_reg;
    logic done_flag;

    //internal wires from spi_master
    logic spi_start;
    logic spi_busy;
    logic spi_done;
    logic [7:0] spi_rx_data;

    //APB Access Detection, PREADY, and PSLVERR
    logic apb_access;
    assign apb_access= PRESETn && PSEL && PENABLE;
    always_comb begin
        if (!PRESETn) begin
            PREADY  = 1'b0;
            PSLVERR = 1'b0;
        end else begin
            PREADY  = 1'b1;
            PSLVERR = 1'b0;

            if (apb_access) begin
                if ((PADDR > ADDR_RX_DATA) || (PADDR[1:0] != 2'b00)) begin
                    PSLVERR = 1'b1;
                end else if (PWRITE && (PADDR == ADDR_RX_DATA)) begin
                    PSLVERR = 1'b1;
                end
            end
        end
    end

    // spi_start Pulse (W1P) & CSR(control and status register) Write Logic
    assign spi_start = apb_access && PWRITE && !PSLVERR && (PADDR == ADDR_CTRL) && PWDATA[3] && enable_reg && !spi_busy;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            enable_reg <= 1'b0;
            cpol_reg <= 1'b0;
            cpha_reg <= 1'b0;
            clock_div_reg <= 'd2;
            tx_data_reg <= 8'h00;
            rx_data_reg <= 8'h00;
            done_flag <= 1'b0;
        end else begin
            if (spi_done) begin
                rx_data_reg <= spi_rx_data;
                done_flag <= 1'b1;
            end else if (spi_start) begin
                done_flag <= 1'b0;
            end


            if (apb_access && PWRITE && !PSLVERR) begin
                case (PADDR)
                    ADDR_CTRL: begin
                        enable_reg <= PWDATA[0];
                        cpol_reg <= PWDATA[1];
                        cpha_reg <= PWDATA[2];
                        clock_div_reg <= PWDATA[$clog2(MAX_DIV)+7:8];
                    end

                    ADDR_STATUS: begin
                        if (PWDATA[1]) begin
                            done_flag <= 1'b0;
                        end
                    end

                    ADDR_TX_DATA: begin
                        tx_data_reg <= PWDATA[7:0];
                    end

                    default: ;
                endcase
            end
        end
    end

    // APB Read Mux (PRDATA)
    always_comb begin
        PRDATA = '0;
        if (apb_access && !PWRITE && !PSLVERR) begin
            case (PADDR)
                ADDR_CTRL: begin
                    PRDATA[0] = enable_reg;
                    PRDATA[1] = cpol_reg;
                    PRDATA[2] = cpha_reg;
                    PRDATA[$clog2(MAX_DIV)+7:8] = clock_div_reg;
                end

                ADDR_STATUS: begin
                    PRDATA[0] = spi_busy;
                    PRDATA[1] = done_flag;
                end

                ADDR_TX_DATA: begin
                    PRDATA[7:0] = tx_data_reg;
                end

                ADDR_RX_DATA: begin
                    PRDATA[7:0] = rx_data_reg;
                end

                default: PRDATA = '0;
            endcase
        end
    end


    // SPI Master Instantiation
        spi_master #(.MAX_DIV (MAX_DIV)) u_spi_master (
        .clk(PCLK),
        .rst_n(PRESETn),
        .start(spi_start),
        .cpol(cpol_reg),
        .cpha(cpha_reg),
        .clock_div(clock_div_reg),
        .tx_data(tx_data_reg),
        .busy(spi_busy),
        .done(spi_done),
        .rx_data(spi_rx_data),
        .sclk(sclk),
        .mosi(mosi),
        .cs_n(cs_n),
        .miso(miso)
    );

endmodule




