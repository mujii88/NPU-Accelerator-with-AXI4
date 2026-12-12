`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/11/2026 09:33:47 PM
// Design Name: 
// Module Name: fsm
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module fsm(
input wire clk,
input wire rst,
input wire load,
input wire in_valid,
input wire [7:0] in_data,
output reg [7:0] out_data,
output reg out_valid
);
  
  
reg [71:0] A_buffer;
reg [71:0] B_buffer;
reg [6:0] byte_number; 

reg [179:0] tx_shift_reg; 


reg [3:0] compute_cycle;

reg [59:0] C_row0;
reg [59:0] C_row1;
reg [59:0] C_row2;


reg [23:0] tile_a_in;
wire [23:0] tile_a_out;
wire [59:0] tile_d_out;


tile systolic_array(
    .clk(clk),
    .rst(rst),
    .d_in(60'd0),
    .a_in(tile_a_in),
    .a_out(tile_a_out),
    .d_out(tile_d_out),
    .b_in(B_buffer)
);


localparam IDLE=3'b000;
localparam START=3'b001;
localparam LOAD_WEIGHT=3'b010;
localparam COMPUTE=3'b011;
localparam STORE_RESULT=3'b100;
localparam DONE=3'b101;

reg [2:0] current_state;



always @(posedge clk or negedge rst) begin
    if (!rst) begin
        current_state<=IDLE;
        byte_number<=7'd0;
        A_buffer<=72'd0;
        B_buffer<=72'd0;
        out_valid<=1'b0; 
        compute_cycle<=4'd0;
        tx_shift_reg<=180'd0; 
    end else begin
        out_valid<=1'b0;
        
        case(current_state)
            IDLE: begin
                if (in_valid) begin
                    if (load == 1'b1) begin
                        current_state <= LOAD_WEIGHT;
                        B_buffer[0+:8] <= in_data; // Store the 1st byte!
                    end else begin
                        current_state <= START;
                        A_buffer[0+:8] <= in_data; // Store the 1st byte!
                    end
                    byte_number <= 7'd8; // Mark 1 byte as processed
                end else begin
                    byte_number <= 7'd0;
                end
            end
            
            LOAD_WEIGHT: begin
                if (in_valid) begin
                    B_buffer[byte_number+:8] <= in_data;
                    byte_number <= byte_number + 7'd8;
                    if (byte_number == 7'd64) begin // 64 means we just stored the 9th byte
                        current_state <= IDLE;
                    end                
                end
            end
            
           START : begin
                if (in_valid) begin
                    A_buffer[byte_number+:8] <= in_data;
                    byte_number <= byte_number + 7'd8;                  
                    if (byte_number == 7'd64) begin // 64 means we just stored the 9th byte
                        current_state <= COMPUTE;
                        byte_number <= 7'd0;
                    end                
                end
            end 
            
            COMPUTE: begin
                compute_cycle <= compute_cycle + 4'd1;
                
                // Feed the 3 rows of Matrix A into the array one cycle at a time
                if (compute_cycle == 4'd0) 
                    tile_a_in <= A_buffer[23:0];
                else if (compute_cycle == 4'd1)
                    tile_a_in <= A_buffer[47:24];
                else if (compute_cycle == 4'd2)
                    tile_a_in <= A_buffer[71:48];  
                else
                    tile_a_in <= 24'd0;
                    
                // Capture the results exactly as they ripple out of the systolic array!
                if (compute_cycle == 4'd5)
                    C_row0 <= tile_d_out; // Row 0 finishes at cycle 5
                
                if (compute_cycle == 4'd6)
                    C_row1 <= tile_d_out; // Row 1 finishes at cycle 6
                    
                if (compute_cycle == 4'd7) begin
                    C_row2 <= tile_d_out; // Row 2 finishes at cycle 7
                    
                    // Pack ONLY the lower 8 bits of each 20-bit MAC result so we output exactly 9 bytes
                    tx_shift_reg <= {
                        108'd0, // Pad the unused top bits of the 180-bit register
                        tile_d_out[47:40], tile_d_out[27:20], tile_d_out[7:0], // Row 2
                        C_row1[47:40],     C_row1[27:20],     C_row1[7:0],     // Row 1
                        C_row0[47:40],     C_row0[27:20],     C_row0[7:0]      // Row 0
                    };
                    
                    current_state <= DONE; // Skip STORE_RESULT entirely!
                    byte_number <= 7'd0;
                end
            end
            
            DONE: begin
                out_data <= tx_shift_reg[7:0];
                tx_shift_reg <= tx_shift_reg >> 8;
                out_valid <= 1'b1;
                byte_number <= byte_number + 7'd1;
                
                if (byte_number == 7'd8) begin // Output exactly 9 bytes (0 through 8)
                    current_state <= IDLE;
                end
            end
            
            default:
                current_state<=IDLE;
        
        
        
        endcase
    
    
    end


end
           

    
   
endmodule
