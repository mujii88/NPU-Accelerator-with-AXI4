`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/02/2026 11:55:44 PM
// Design Name: 
// Module Name: npu_axi_wrapper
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


module npu_axi_wrapper(


// Active low reset as it is standard for the AXI
input wire clk,

(* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *)
(* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axis:m_axis, ASSOCIATED_RESET rst" *)
input wire rst,


// AXI4 lite interface 
input wire [31:0] s_axi_awaddr,
input wire s_axi_awvalid,
output wire s_axi_awready,


input wire [31:0] s_axi_wdata,
input wire s_axi_wvalid,
output wire s_axi_wready,


output wire [1:0] s_axi_bresp,
input wire s_axi_bready,
output wire s_axi_bvalid,

input wire [31:0] s_axi_araddr,
input wire s_axi_arvalid,
output wire s_axi_arready,


output wire [31:0] s_axi_rdata,
output wire [1:0] s_axi_rresp,
output wire s_axi_rvalid,
input wire s_axi_rready,

input wire [7:0] s_axis_tdata,
input wire s_axis_tvalid,
output wire m_axis_tlast,
output wire s_axis_tready,

output wire [7:0] m_axis_tdata,
output wire m_axis_tvalid,
input wire m_axis_tready

);

reg [31:0] control_reg;

assign s_axi_awready= 1'b1;
assign s_axi_wready=1'b1;
assign s_axi_bresp=2'b00;
assign s_axi_bvalid = s_axi_awvalid && s_axi_wvalid;


always @(posedge clk or negedge rst) begin
    if (!rst) begin
        control_reg <=32'd0;
    end else if (s_axi_awvalid && s_axi_wvalid && (s_axi_awaddr[7:0] == 8'h00)) begin
        control_reg <= s_axi_wdata;
    end

end

assign s_axi_arready = 1'b1;
assign s_axi_rvalid  = s_axi_arvalid;
assign s_axi_rresp   = 2'b00;
assign s_axi_rdata   = control_reg;


wire load_signal = control_reg[0]; 

assign s_axis_tready = 1'b1; 



wire [7:0] fsm_out_data;
wire fsm_out_valid;

assign m_axis_tdata = fsm_out_data;
assign m_axis_tvalid = fsm_out_valid;
assign m_axis_tlast  = fsm_out_valid;


fsm my_systolic_fsm (
    .clk(clk),
    .rst(rst),             
    .load(load_signal),        
    .in_valid(s_axis_tvalid), 
    .in_data(s_axis_tdata),   
    .out_data(fsm_out_data),   
    .out_valid(fsm_out_valid)  
);


endmodule
