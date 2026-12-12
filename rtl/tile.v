`timescale 1ns/1ps

module tile (
    input wire clk,
    input wire rst,
    input wire [59:0] d_in,
    input wire [23:0] a_in,
    output wire [23:0] a_out,
    output wire [59:0] d_out,
    input wire [71:0] b_in
);

reg [7:0] a0_d1, a1_d1, a1_d2, a2_d1, a2_d2, a2_d3;

always @(posedge clk or negedge rst) begin
    if (!rst) begin
        a0_d1 <= 8'd0;
        a1_d1 <= 8'd0;
        a1_d2 <= 8'd0;
        a2_d1 <= 8'd0;
        a2_d2 <= 8'd0;
        a2_d3 <= 8'd0;
    end else begin
        a0_d1 <= a_in[7:0];
        a1_d1 <= a_in[15:8];
        a1_d2 <= a1_d1;
        a2_d1 <= a_in[23:16];
        a2_d2 <= a2_d1;
        a2_d3 <= a2_d2;
    end
end

wire [23:0] co_0_in;
assign co_0_in[7:0] = a0_d1;
assign co_0_in[15:8] = a1_d2;
assign co_0_in[23:16] = a2_d3;

wire [23:0] co_0_out;
wire [23:0] co_1_out;

wire [23:0] b_col0;
wire [23:0] b_col1;
wire [23:0] b_col2;

assign b_col0[7:0] = b_in[7:0];
assign b_col0[15:8] = b_in[15:8];
assign b_col0[23:16] = b_in[23:16];

assign b_col1[7:0] = b_in[31:24];
assign b_col1[15:8] = b_in[39:32];
assign b_col1[23:16] = b_in[47:40];

assign b_col2[7:0] = b_in[55:48];
assign b_col2[15:8] = b_in[63:56];
assign b_col2[23:16] = b_in[71:64];

column uut1(
    .a(co_0_in),
    .b(b_col0),
    .d_in(d_in[19:0]),
    .a_out(co_0_out),
    .d_out(d_out[19:0]),
    .clk(clk),
    .rst(rst)
);

column uut2(
    .a(co_0_out),
    .b(b_col1),
    .d_in(d_in[39:20]),
    .a_out(co_1_out),
    .d_out(d_out[39:20]),
    .clk(clk),
    .rst(rst)
);

column uut3(
    .a(co_1_out),
    .b(b_col2),
    .d_in(d_in[59:40]),
    .a_out(a_out),
    .d_out(d_out[59:40]),
    .clk(clk),
    .rst(rst)
);

endmodule