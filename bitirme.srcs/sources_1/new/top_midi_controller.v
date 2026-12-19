`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02.07.2026 23:10:17
// Design Name: 
// Module Name: top_midi_controller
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

module top_midi_controller (
    input  wire clk,           // 100 MHz sistem clock
    input  wire reset,         // Basys3 reset butonu
    input  wire ps2_clk,       // USB klavyeden gelen PS/2 clock
    input  wire ps2_data,      // USB klavyeden gelen PS/2 data
    output wire midi_tx_out    // UART MIDI çıkışı
);

    wire [7:0] scan_code;      // PS/2 receiver'dan gelen tuş kodu
    wire       scan_valid;     // Yeni scan code geldi sinyali

  ps2_rx U_PS2 (
    .clk          (clk),
    .reset        (reset),
    .ps2d         (ps2_data),
    .ps2c         (ps2_clk),
    .rx_en        (1'b1),
    .rx_done_tick (scan_valid),
    .dout         (scan_code)
);

    midi_controller UUT_CONTROLLER (
        .clk         (clk),          // Sistem clock
        .reset       (reset),        // Reset
        .scan_code   (scan_code),    // PS/2 tuş kodu
        .scan_valid  (scan_valid),   // Yeni tuş kodu geldi
        .midi_tx_out (midi_tx_out)   // UART MIDI çıkışı
    );

endmodule

