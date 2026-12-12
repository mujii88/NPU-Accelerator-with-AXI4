`timescale 1ns/1ps
module pe(input wire clk,input wire rst,input wire [7:0] a,input wire [7:0] b , input wire [19:0] d,output wire [19:0] d_out,output wire [7:0] a_out);

reg [7:0] reg_b;

always @(posedge clk or negedge rst) begin
	if (!rst) begin
		reg_b<=8'b0;
	end else begin 
		reg_b<=b;
	end

end

assign a_out=a;
assign d_out=(a*reg_b)+d;



endmodule
