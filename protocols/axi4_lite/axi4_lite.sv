module axi4_lite #(parameter int DATA_WIDTH=32, parameter int ADDR_WIDTH=8) (
    input logic ACLK,
    input logic ARESETn,
    input logic [ADDR_WIDTH-1:0] AWADDR,
    input logic [2:0] AWPROT,
    input logic AWVALID,
    output logic AWREADY,
    input logic [DATA_WIDTH-1:0] WDATA,
    input logic  [(DATA_WIDTH/8)-1:0] WSTRB,
    input logic WVALID,
    output logic WREADY,
    output logic [1:0] BRESP,
    input logic BREADY,
    output logic BVALID,
    input logic [ADDR_WIDTH-1:0] ARADDR,
    input logic [2:0] ARPROT,
    input logic ARVALID,
    output logic ARREADY,
    output logic [DATA_WIDTH-1:0] RDATA,
    output logic [1:0] RRESP,
    output logic RVALID,
    input logic RREADY
);
    logic [DATA_WIDTH-1:0] mem [0:3];

    logic [ADDR_WIDTH-1:0] AWADDR_reg;
    logic [DATA_WIDTH-1:0] WDATA_reg;
    logic [(DATA_WIDTH/8)-1:0] WSTRB_reg;
    logic aw_captured;
    logic w_captured;


    //Write (AW, W, B)
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            AWREADY<='0;
            WREADY<='0;
            AWADDR_reg<='0;
            WDATA_reg <='0;
            WSTRB_reg<='0;
            aw_captured<='0;
            w_captured<='0;
            BVALID<='0;
            BRESP<='0;
            for(int i=0;i<=3; i=i+1'b1)
                mem[i]<='0;
        end
        else begin
            //AW Bundle
            if(AWVALID && AWREADY) begin
                AWADDR_reg <= AWADDR;
                AWREADY<='0;
                aw_captured<='1;
            end
            else if (!aw_captured && !BVALID )
                AWREADY<=1'b1;

            //W Bundle
            if(WVALID && WREADY) begin
                WDATA_reg<=WDATA;
                WSTRB_reg<=WSTRB;
                w_captured<='1;
                WREADY<='0;
            end
            else if (!w_captured && !BVALID)
                WREADY<='1;
            
            if(w_captured && aw_captured && !BVALID) begin
                BVALID<='1;
                if( AWADDR_reg<=8'h0C && AWADDR_reg%4==0 ) begin
                    for(int b=0; b<=(DATA_WIDTH/8)-1; b=b+1'b1) begin
                        if(WSTRB_reg[b])
                            mem[AWADDR_reg[3:2]][b*8 +: 8]<=WDATA_reg[b*8 +: 8];
                    end
                    BRESP<=2'b00;
                end
                else begin
                    BRESP<=2'b10;
                end
            end
            else if (BVALID && BREADY) begin
                BVALID<='0;
                aw_captured<='0;
                w_captured<='0;
            end
        end
    end

    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            ARREADY <= 1'b0;
            RVALID  <= 1'b0;
            RRESP   <= 2'b00;
            RDATA   <= '0;
        end else begin
            if (ARVALID && ARREADY) begin
                ARREADY <= 1'b0;
                RVALID  <= 1'b1;
                if(ARADDR<=8'h0C && ARADDR%4==0 ) begin
                    RDATA<=mem[ARADDR[3:2]];
                    RRESP<='0;
                end
                else begin
                    RRESP<=2'b10;
                    RDATA<='0;
                end
            end
            else if (RVALID && RREADY) begin
                RVALID<='0;
            end
            else if (!RVALID) begin
                ARREADY <= 1'b1;
            end
        end
    end
endmodule