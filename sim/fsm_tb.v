`timescale 1ns/1ps

module fsm_tb;

    reg clk;
    reg rst;
    
    // FSM Inputs
    reg load;
    reg in_valid;
    reg [7:0] in_data;
    
    // FSM Outputs
    wire [7:0] out_data;
    wire out_valid;

    // File Descriptor for the Virtual Serial Port
    integer serial_port;
    integer read_char;

    // Instantiate your FSM
    fsm uut (
        .clk(clk),
        .rst(rst),
        .load(load),
        .in_valid(in_valid),
        .in_data(in_data),
        .out_data(out_data),
        .out_valid(out_valid)
    );

    // 10ns Clock
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 0;
        in_valid = 0;
        load = 0;
        
        // OPEN THE SECOND SOCAT PORT 
        // "rb+" is CRITICAL here to prevent binary corruption on Linux
        serial_port = $fopen("/dev/pts/6", "rb+"); 
        
        if (serial_port == 0) begin
            $display("Error: Could not open Virtual Serial Port /dev/pts/6!");
            $finish;
        end

        #20;
        rst = 1;
    end

    // --- UART RECEIVE EMULATOR (Python -> Verilog) ---
    // Notice this now triggers STRICTLY on the clock edge
    always @(posedge clk) begin
        // Default in_valid to 0 every cycle unless we explicitly get a byte
        in_valid <= 1'b0;

        read_char = $fgetc(serial_port);
        
        if (read_char !== -1) begin
            // 8'hFF mask prevents Vivado from sign-extending the byte
            if ((read_char & 8'hFF) == 8'hB0) begin
                load <= 1'b1;
                in_valid <= 1'b1;
            end else if ((read_char & 8'hFF) == 8'hA0) begin
                load <= 1'b0;
                in_valid <= 1'b1;
            end else begin
                in_data <= read_char[7:0];
                in_valid <= 1'b1;
            end
        end
    end

    // --- UART TRANSMIT EMULATOR (Verilog -> Python) ---
    always @(posedge clk) begin
        if (out_valid) begin
            // Write the output byte directly to the Linux port!
            $fwrite(serial_port, "%c", out_data);
            
            // Flush the buffer to ensure Python sees it immediately
            $fflush(serial_port); 
        end
    end

endmodule