`timescale 1ns / 1ps

module tb_npu_inference();

    reg clk;
    reg rst;
    
    // AXI-Lite Inputs
    reg [31:0] s_axi_awaddr;
    reg s_axi_awvalid;
    wire s_axi_awready;

    reg [31:0] s_axi_wdata;
    reg s_axi_wvalid;
    wire s_axi_wready;

    wire [1:0] s_axi_bresp;
    reg s_axi_bready;
    wire s_axi_bvalid;

    reg [31:0] s_axi_araddr;
    reg s_axi_arvalid;
    wire s_axi_arready;

    wire [31:0] s_axi_rdata;
    wire [1:0] s_axi_rresp;
    wire s_axi_rvalid;
    reg s_axi_rready;

    // AXI-Stream Inputs to NPU
    reg [7:0] s_axis_tdata;
    reg s_axis_tvalid;
    wire s_axis_tready;
    wire m_axis_tlast;
    
    // AXI-Stream Outputs from NPU
    wire [7:0] m_axis_tdata;
    wire m_axis_tvalid;
    reg m_axis_tready;

    // Instantiate your exact working NPU
    npu_axi_wrapper uut (
        .clk(clk),
        .rst(rst),
        .s_axi_awaddr(s_axi_awaddr),
        .s_axi_awvalid(s_axi_awvalid),
        .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata),
        .s_axi_wvalid(s_axi_wvalid),
        .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp),
        .s_axi_bready(s_axi_bready),
        .s_axi_bvalid(s_axi_bvalid),
        .s_axi_araddr(s_axi_araddr),
        .s_axi_arvalid(s_axi_arvalid),
        .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata),
        .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid),
        .s_axi_rready(s_axi_rready),
        .s_axis_tdata(s_axis_tdata),
        .s_axis_tvalid(s_axis_tvalid),
        .s_axis_tready(s_axis_tready),
        .m_axis_tlast(m_axis_tlast),
        .m_axis_tdata(m_axis_tdata),
        .m_axis_tvalid(m_axis_tvalid),
        .m_axis_tready(m_axis_tready)
    );

    // Memory arrays to hold the Python data
    reg [7:0] mem_weights [0:8];       // 9 bytes for 1 filter
    reg [7:0] mem_image [0:6083];      // 6084 bytes for the image
    
    integer f_out; // File descriptor for saving outputs
    integer i, w, b;
    reg [3:0] out_byte_count;

    // Clock generation (100MHz)
    always #5 clk = ~clk;

    initial begin
        // 1. Load the data from Python
        $readmemh("weights.hex", mem_weights);
        $readmemh("image.hex", mem_image);
        
        // Open output file to capture NPU predictions
        f_out = $fopen("hardware_output.hex", "w");
        
        // 2. Initialize
        clk = 0;
        rst = 0;
        s_axis_tvalid = 0;
        m_axis_tready = 1; // Always ready to receive output
        s_axi_awaddr = 0;
        s_axi_awvalid = 0;
        s_axi_wdata = 0;
        s_axi_wvalid = 0;
        s_axi_bready = 1;
        s_axi_araddr = 0;
        s_axi_arvalid = 0;
        s_axi_rready = 1;
        out_byte_count = 0;
        
        #20 rst = 1; // Release reset
        #20;

        // Write control_reg to set load=1
        $display("Setting load=1 to load weights...");
        s_axi_awaddr = 32'h00;
        s_axi_wdata = 32'd1;
        s_axi_awvalid = 1;
        s_axi_wvalid = 1;
        wait(s_axi_awready && s_axi_wready);
        #10;
        s_axi_awvalid = 0;
        s_axi_wvalid = 0;
        #10;
        
        // 3. Feed the 9 Weights
        $display("Loading weights...");
        for (i = 0; i < 9; i = i + 1) begin
            s_axis_tdata = mem_weights[i];
            s_axis_tvalid = 1;
            wait(s_axis_tready == 1'b1);
            #10;
        end
        s_axis_tvalid = 0;
        #50; // Give FSM a moment to transition
        
        // Write control_reg to set load=0
        $display("Setting load=0 to process image...");
        s_axi_awaddr = 32'h00;
        s_axi_wdata = 32'd0;
        s_axi_awvalid = 1;
        s_axi_wvalid = 1;
        wait(s_axi_awready && s_axi_wready);
        #10;
        s_axi_awvalid = 0;
        s_axi_wvalid = 0;
        #10;
        
        // 4. Feed 676 windows of 9 bytes
        $display("Processing 676 windows...");
        for (w = 0; w < 676; w = w + 1) begin
            for (b = 0; b < 9; b = b + 1) begin
                s_axis_tdata = mem_image[w*9 + b];
                s_axis_tvalid = 1;
                wait(s_axis_tready == 1'b1);
                #10;
            end
            s_axis_tvalid = 0;
            
            // Wait for this window to output
            wait(m_axis_tvalid == 1'b1);
            #90; // Wait 9 cycles for full output
            
            if (w % 100 == 0) $display("Processed %0d windows", w);
        end
        
        // Wait for pipeline to finish calculating
        #500;
        $fclose(f_out);
        $display("Hardware AI Inference Complete!");
        $finish;
    end

    // 5. Monitor and Save the Outputs
    always @(posedge clk) begin
        if (m_axis_tvalid && m_axis_tready) begin
            if (out_byte_count == 0) begin
                // Write only the first valid output byte from each 9-byte sequence
                $fdisplay(f_out, "%h", m_axis_tdata);
            end
            out_byte_count = out_byte_count + 1;
            if (out_byte_count == 9) out_byte_count = 0;
        end
    end

endmodule