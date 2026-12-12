`timescale 1ns / 1ps

module tb_npu_wrapper_axi();

    // Clock and Reset
    reg clk;
    reg rst;

    // AXI-Lite Interface Signals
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

    // AXI-Stream Slave (Input to NPU)
    reg [7:0] s_axis_tdata;
    reg s_axis_tvalid;
    wire s_axis_tready;

    // AXI-Stream Master (Output from NPU)
    wire [7:0] m_axis_tdata;
    wire m_axis_tvalid;
    wire m_axis_tlast;
    reg m_axis_tready;

    // Testbench Variables
    integer i;
    integer errors;
    reg [7:0] captured_val;

    // Instantiate the Unit Under Test (UUT)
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
        .m_axis_tready(m_axis_tready),
        .m_axis_tdata(m_axis_tdata),
        .m_axis_tvalid(m_axis_tvalid)
    );

    // Clock Generation: 100 MHz (10ns period)
    always #5 clk = ~clk;

    initial begin
        // Initialize Signals
        clk = 0;
        rst = 0;
        errors = 0;
        
        s_axi_awaddr = 0;
        s_axi_awvalid = 0;
        s_axi_wdata = 0;
        s_axi_wvalid = 0;
        s_axi_bready = 1;
        s_axi_araddr = 0;
        s_axi_arvalid = 0;
        s_axi_rready = 1;
        
        s_axis_tdata = 0;
        s_axis_tvalid = 0;
        m_axis_tready = 1;

        $display("\n==================================================");
        $display("  STARTING NPU 3x3 SYSTOLIC ARRAY VERIFICATION  ");
        $display("==================================================");

        // Hold reset for 50ns
        #50;
        rst = 1; // Release reset
        #20;

        // Step 1: Write to AXI-Lite control register to set 'load = 1' (Weights loading phase)
        @(posedge clk);
        s_axi_awaddr = 32'h00;
        s_axi_awvalid = 1;
        s_axi_wdata = 32'h00000001;
        s_axi_wvalid = 1;
        @(posedge clk);
        s_axi_awvalid = 0;
        s_axi_wvalid = 0;
        #40;

        $display("[INFO] Streaming in Matrix B (Weights) - All values set to 2...");
        // Step 2: Stream 9 bytes of weight data (B matrix) -> Value: 2
        for (i = 0; i < 9; i = i + 1) begin
            @(posedge clk);
            s_axis_tvalid = 1;
            s_axis_tdata = 8'd2; 
        end
        @(posedge clk);
        s_axis_tvalid = 0;
        #40;

        // Step 3: Write to AXI-Lite control register to set 'load = 0' (Computation phase)
        @(posedge clk);
        s_axi_awaddr = 32'h00;
        s_axi_awvalid = 1;
        s_axi_wdata = 32'h00000000;
        s_axi_wvalid = 1;
        @(posedge clk);
        s_axi_awvalid = 0;
        s_axi_wvalid = 0;
        #40;

        $display("[INFO] Streaming in Matrix A (Activations) - All values set to 2...");
        // Step 4: Stream 9 bytes of input data (A matrix) -> Value: 2
        for (i = 0; i < 9; i = i + 1) begin
            @(posedge clk);
            s_axis_tvalid = 1;
            s_axis_tdata = 8'd2; 
        end
        @(posedge clk);
        s_axis_tvalid = 0;

        // Step 5: Self-Checking Result Verification
        $display("[INFO] Waiting for NPU computation to finish...");
        $display("--------------------------------------------------");
        $display("EXPECTED MAC RESULT: (2*2) + (2*2) + (2*2) = 12");
        $display("--------------------------------------------------");

        for (i = 0; i < 9; i = i + 1) begin
            // Wait until NPU asserts valid output
            wait (m_axis_tvalid == 1'b1);
            captured_val = m_axis_tdata;
            
            if (captured_val === 8'd12) begin
                $display(" Output Byte %0d: %0d  -> [PASS]", i+1, captured_val);
            end else begin
                $display(" Output Byte %0d: %0d  -> [FAIL] Expected 12!", i+1, captured_val);
                errors = errors + 1;
            end
            @(posedge clk);
        end

        $display("==================================================");
        if (errors == 0)
            $display(" >> SUCCESS! HARDWARE NPU VERIFICATION PASSED <<");
        else
            $display(" >> FAILURE! DETECTED %0d ERRORS IN COMPUTATION <<", errors);
        $display("==================================================\n");
        
        #100;
        $finish;
    end

endmodule