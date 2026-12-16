module apb_slave #(parameter DATA_WIDTH=32 , parameter ADDR_WIDTH=8)(     // tb_apb_slave will act as our apb_master
    input logic PCLK,
    input logic PRESETn,
    input logic [ADDR_WIDTH-1:0] PADDR,
    input logic PWRITE,
    input logic PSEL,
    input logic PENABLE,
    input logic [DATA_WIDTH-1:0] PWDATA,
    output logic [DATA_WIDTH-1:0] PRDATA,
    output logic PREADY,
    output logic PSLVERR
);
    logic [DATA_WIDTH-1:0] register [0:3];

    always_comb
    begin
        if(!PRESETn) begin
            PREADY=1'b0;
            PRDATA='0;
        end
        else begin
            PREADY=1'b1;
            if(!PWRITE && PSEL && PENABLE && !PSLVERR)
                PRDATA = register [PADDR[3:2]];
            else 
                PRDATA='0;
        end
    end

    always_comb
    begin
        if(PRESETn && PSEL && PENABLE && !(PADDR<=8'h0C && (PADDR%4 == 1'b0))) begin
            PSLVERR='1;
        end
        else
            PSLVERR='0;
    end 
    always_ff @(posedge PCLK or negedge PRESETn)
    begin
        if(!PRESETn) begin
            for(int i=0; i<=3; i=i+1'b1) 
                register[i]<='0;
        end
        else if (PWRITE && PSEL && PENABLE && !PSLVERR)
                register[PADDR[3:2]] <= PWDATA;
    end
endmodule
        
        

