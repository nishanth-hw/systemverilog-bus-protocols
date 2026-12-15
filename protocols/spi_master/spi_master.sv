module spi_master #(parameter int MAX_DIV=256) (
    input logic start,
    input logic [$clog2(MAX_DIV)-1:0] clock_div,
    input logic clk,
    input logic rst_n,
    input logic miso,
    input logic [7:0] tx_data,
    input logic cpol,
    input logic cpha,
    output logic [7:0] rx_data,
    output logic busy,
    output logic done,
    output logic cs_n,
    output logic mosi,
    output logic sclk
);
    typedef enum logic [1:0] {
        IDLE,
        TRANSFER,
        FINISH
    }state_t;

    state_t current_state, next_state;

    logic [$clog2(MAX_DIV)-1:0] clk_count;
    logic [7:0] rx_shift;
    logic [7:0] tx_shift;
    logic sclk_toggle;
    logic sclk_rising_edge;
    logic sclk_falling_edge;
    logic [3:0] edge_count;
    logic read_mode ;
    logic write_mode;

    assign sclk_toggle = (current_state==TRANSFER) && (clk_count==clock_div-1'b1) && (!cs_n);
    assign sclk_rising_edge = (sclk==1'b0 && sclk_toggle);
    assign sclk_falling_edge = (sclk==1'b1 && sclk_toggle);

    assign read_mode=(cpol^cpha)? sclk_falling_edge : sclk_rising_edge;
    assign write_mode=(cpol^cpha)? sclk_rising_edge : sclk_falling_edge;

    always_ff @(posedge clk or negedge rst_n)
    begin
        if(!rst_n) 
            current_state<=IDLE;
        else
            current_state<=next_state;
    end

    always_comb
    begin
        next_state=current_state; //to prevent latches but look into this further!!!!!//
        unique case (current_state)
            IDLE:     if (start) next_state = TRANSFER; else next_state = IDLE;
            TRANSFER: if (sclk_toggle && (edge_count == 4'd15)) next_state = FINISH; else next_state = TRANSFER;
            FINISH:   next_state = IDLE;
            default:  next_state = IDLE;
        endcase
    end

    always_ff @(posedge clk or negedge rst_n) 
    begin
        if (!rst_n) begin
            rx_data<=0;
            done<=0;
            sclk<=0;
            cs_n<=1;
            rx_shift<=0;
            clk_count<=0;
            tx_shift<=0;
            edge_count<=0;
        end
        else
            unique case (current_state)
            IDLE : begin sclk<=cpol; cs_n<=1'b1; clk_count<='0; done<='0; edge_count<='0;
                         if(start) begin
                            cs_n<=1'b0;
                            tx_shift<=tx_data;
                         end
                   end
            TRANSFER : begin if(sclk_toggle) begin
                                    sclk<=~sclk;
                                    edge_count<=edge_count + 1'b1;
                                    clk_count<='0;
                             end
                             else begin
                                clk_count<=clk_count+1'b1;
                             end
                            
                             if(read_mode) begin
                                 rx_shift<={rx_shift[6:0],miso};
                             end

                             if(write_mode && !(cpha==1'b1 && edge_count==4'd0)) begin
                                 tx_shift<={tx_shift[6:0],1'b0};
                             end
                       end 

            FINISH : begin cs_n<=1'b1; done<=1'b1; sclk<=cpol; rx_data<=rx_shift; end

            default : begin cs_n<=1'b1; sclk<=cpol; done<=1'b0; end
            endcase
    end
    assign mosi= tx_shift[7];
    assign busy=(current_state!=IDLE);
endmodule

                             