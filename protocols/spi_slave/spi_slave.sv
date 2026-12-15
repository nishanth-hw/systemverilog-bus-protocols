module spi_slave (
    input logic sclk,
    input logic mosi,
    input logic cs_n,
    input logic rst_n,
    input logic clk,
    input logic [7:0] tx_data,
    input logic cpol,
    input logic cpha,
    output logic [7:0] rx_data,
    output logic done,
    output logic miso
);
    typedef enum logic[1:0] {
        IDLE,
        TRANSFER,
        FINISH
    }state_t;

    state_t current_state, next_state;

    logic [2:0] sclk_sync;
    logic [1:0] mosi_sync;
    logic [2:0] cs_n_sync;

    logic cs_n_falling_edge, cs_n_rising_edge;
    logic sclk_falling_edge, sclk_rising_edge;

    logic [7:0] tx_shift;
    logic [7:0] rx_shift;
    logic [3:0] edge_count;
    logic read_mode;
    logic write_mode;

    always_ff @(posedge clk or negedge rst_n)
    begin
        if(!rst_n) begin
            sclk_sync <= {3{cpol}};
            cs_n_sync <= 3'b111;
            mosi_sync <= 2'b00;
        end
        else begin
            sclk_sync <= {sclk_sync[1:0], sclk};
            cs_n_sync <= {cs_n_sync[1:0], cs_n};
            mosi_sync <= {mosi_sync[0], mosi};
        end
    end

    assign cs_n_rising_edge = (cs_n_sync[2:1]==2'b01);
    assign cs_n_falling_edge = (cs_n_sync[2:1] == 2'b10);
    assign sclk_rising_edge = (sclk_sync[2:1]==2'b01);
    assign sclk_falling_edge = (sclk_sync[2:1]==2'b10);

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
        case(current_state)
        IDLE : begin
            if(cs_n_falling_edge)
                next_state = TRANSFER;
            else
                next_state = IDLE;
        end
        TRANSFER : begin
            if(((sclk_rising_edge || sclk_falling_edge) && edge_count == 4'd15 ) || cs_n_rising_edge)  //8 edges for read_mode and 8 edges for write_mode => we get a total of 8bits read and written when edge_count=15// we can also do edge_count==16 but that would use another flipfop and it keeps us in the transfer state for an extra clock cycle unnecessarily!!! we also add || cs_n_rising_edge case to push the slave to finish if in case the master aborts early before finishing the transmission!!!
                next_state = FINISH;
            else
                next_state = TRANSFER;
        end
        FINISH : next_state = IDLE;        //this state exists exactly for 1 clock cycle just to make done=1
        default : next_state = IDLE;
        endcase
    end

    always_ff @(posedge clk or negedge rst_n)
    begin
        if(!rst_n) begin
            rx_data<='0;
            done<=1'b0;
            edge_count<='0;
            tx_shift<='0;
            rx_shift<='0;
        end
        else
            case(current_state)
            IDLE : begin    done<=1'b0;edge_count<='0; 
                            if(cs_n_falling_edge) begin  //if cs_n drops from 1 -> 0 then we start the slave
                                tx_shift<=tx_data;
                                rx_shift<='0;
                            end
                   end

            TRANSFER :begin if(sclk_rising_edge || sclk_falling_edge)
                                edge_count<=edge_count + 1'b1;

                            if(write_mode && !(cpha == 1'b1 && edge_count == 4'd0))
                                tx_shift<={tx_shift[6:0],1'b0};

                            if(read_mode)
                                rx_shift<={rx_shift[6:0],mosi_sync[1]};
                      end
            FINISH : begin  done<=1'b1;
                            rx_data<=rx_shift;
                     end
            endcase
    end

    assign miso = (!cs_n_sync[1]) ? tx_shift[7] : 1'bz;     //we can do 'assign miso=tx_shift[7]' which is fine if the master is connected to a single slave. This method will help us  connect a single master to multiple slaves and select a particular slave with cs_n_0, cs_n_1, cs_n_2, etc. 1'bz is high impedence/open circuit!!!
endmodule
                             