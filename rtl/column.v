`timescale 1ns/1ps

module column (
    input wire clk,
    input wire rst,
    input wire [23:0] a,
    input wire [23:0] b,
    input wire [19:0] d_in,
    output wire [19:0] d_out,
    output wire [23:0] a_out
);

wire [19:0] wire1;
wire [19:0] wire2;
wire [19:0] wire3;

reg [7:0] b_reg [2:0];
reg [19:0] d_reg [3:0];

always @(posedge clk or negedge rst) begin
    if (!rst) begin
        b_reg[0] <= 8'd0;
        b_reg[1] <= 8'd0;
        b_reg[2] <= 8'd0;
        d_reg[0] <= 20'd0;
        d_reg[1] <= 20'd0;
        d_reg[2] <= 20'd0;
        d_reg[3] <= 20'd0;
    end else begin
        b_reg[0] <= b[7:0];
        b_reg[1] <= b[15:8];
        b_reg[2] <= b[23:16];
        d_reg[0] <= d_in;
        d_reg[1] <= wire1;
        d_reg[2] <= wire2;
        d_reg[3] <= wire3;
    end
end

pe uut1(
    .a(a[7:0]),
    .b(b_reg[0]),
    .d(d_reg[0]),
    .d_out(wire1),
    .a_out(a_out[7:0]),
    .clk(clk),
    .rst(rst)
);

pe uut2(
    .a(a[15:8]),
    .b(b_reg[1]),
    .d(d_reg[1]),
    .d_out(wire2),
    .a_out(a_out[15:8]),
    .clk(clk),
    .rst(rst)
);

pe uut3(
    .a(a[23:16]),
    .b(b_reg[2]),
    .d(d_reg[2]),
    .d_out(wire3),
    .a_out(a_out[23:16]),
    .clk(clk),
    .rst(rst)
);

assign d_out = d_reg[3];

endmodule