`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02.07.2026 23:10:53
// Design Name: 
// Module Name: midi_controller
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


module midi_controller (
    input  wire       clk,
    input  wire       reset,

    input  wire [7:0] scan_code,
    input  wire       scan_valid,

    output wire       midi_tx_out
);

    localparam [7:0] VELOCITY = 8'h5A;

    reg  [7:0] tx_data_s;
    reg        tx_start_s;
    wire       tx_busy_s;

    midi_uart_tx #(
        .CLK_FREQ (100_000_000),
        .BAUD_RATE(38400)
    ) MIDI_UART_INST (
        .clk     (clk),
        .reset   (reset),
        .tx_data (tx_data_s),
        .tx_start(tx_start_s),
        .tx_busy (tx_busy_s),
        .midi_tx (midi_tx_out)
    );

    reg break_code;
    reg [15:0] key_pressed;

    reg        mapped_valid;
    reg [3:0]  mapped_index;
    reg [3:0]  mapped_channel;
    reg [7:0]  mapped_note;

    always @(*) begin
        mapped_valid   = 1'b1;
        mapped_index   = 4'd0;
        mapped_channel = 4'd0;
        mapped_note    = 8'd0;

        case (scan_code)

            // Channel 1 - Piano: A S D F G H J K
            8'h1C: begin mapped_index = 4'd0;  mapped_channel = 4'd0; mapped_note = 8'd60; end // A -> C4
            8'h1B: begin mapped_index = 4'd1;  mapped_channel = 4'd0; mapped_note = 8'd62; end // S -> D4
            8'h23: begin mapped_index = 4'd2;  mapped_channel = 4'd0; mapped_note = 8'd64; end // D -> E4
            8'h2B: begin mapped_index = 4'd3;  mapped_channel = 4'd0; mapped_note = 8'd65; end // F -> F4
            8'h34: begin mapped_index = 4'd4;  mapped_channel = 4'd0; mapped_note = 8'd67; end // G -> G4
            8'h33: begin mapped_index = 4'd5;  mapped_channel = 4'd0; mapped_note = 8'd69; end // H -> A4
            8'h3B: begin mapped_index = 4'd6;  mapped_channel = 4'd0; mapped_note = 8'd71; end // J -> B4
            8'h42: begin mapped_index = 4'd7;  mapped_channel = 4'd0; mapped_note = 8'd72; end // K -> C5

            // Channel 2 - Drum: Numpad 1 2 3 4 5 6 7 8
            8'h69: begin mapped_index = 4'd8;  mapped_channel = 4'd1; mapped_note = 8'd36; end // Num1 -> Kick
            8'h72: begin mapped_index = 4'd9;  mapped_channel = 4'd1; mapped_note = 8'd38; end // Num2 -> Snare
            8'h7A: begin mapped_index = 4'd10; mapped_channel = 4'd1; mapped_note = 8'd42; end // Num3 -> Closed Hat
            8'h6B: begin mapped_index = 4'd11; mapped_channel = 4'd1; mapped_note = 8'd46; end // Num4 -> Open Hat
            8'h73: begin mapped_index = 4'd12; mapped_channel = 4'd1; mapped_note = 8'd45; end // Num5 -> Low Tom
            8'h74: begin mapped_index = 4'd13; mapped_channel = 4'd1; mapped_note = 8'd48; end // Num6 -> Mid Tom
            8'h6C: begin mapped_index = 4'd14; mapped_channel = 4'd1; mapped_note = 8'd49; end // Num7 -> Crash
            8'h75: begin mapped_index = 4'd15; mapped_channel = 4'd1; mapped_note = 8'd51; end // Num8 -> Ride

            default: begin
                mapped_valid   = 1'b0;
                mapped_index   = 4'd0;
                mapped_channel = 4'd0;
                mapped_note    = 8'd0;
            end
        endcase
    end

    reg        event_valid;
    reg        event_is_on;
    reg [3:0]  event_channel;
    reg [7:0]  event_note;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            break_code    <= 1'b0;
            key_pressed   <= 16'd0;
            event_valid   <= 1'b0;
            event_is_on   <= 1'b0;
            event_channel <= 4'd0;
            event_note    <= 8'd0;
        end else
         begin
         
         event_valid <= 1'b0;
            if (scan_valid) begin
                if (scan_code == 8'hF0) begin
                    break_code <= 1'b1;
                end else if (mapped_valid) begin
                    if (break_code) begin
                        break_code <= 1'b0;

                        if (key_pressed[mapped_index]) begin
                            key_pressed[mapped_index] <= 1'b0;
                            event_valid               <= 1'b1;
                            event_is_on               <= 1'b0;
                            event_channel             <= mapped_channel;
                            event_note                <= mapped_note;
                        end
                    end else begin
                        if (!key_pressed[mapped_index]) begin
                            key_pressed[mapped_index] <= 1'b1;
                            event_valid               <= 1'b1;
                            event_is_on               <= 1'b1;
                            event_channel             <= mapped_channel;
                            event_note                <= mapped_note;
                        end
                    end
                end else begin
                    break_code <= 1'b0;
                end
            end
        end
    end

    localparam [1:0] MSG_IDLE = 2'd0;
    localparam [1:0] MSG_SEND = 2'd1;
    localparam [1:0] MSG_WAIT = 2'd2;

    reg [1:0] msg_state;
    reg [1:0] msg_byte_idx;

    reg [7:0] cur_status;
    reg [7:0] cur_note;
    reg       cur_is_on;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            msg_state    <= MSG_IDLE;
            msg_byte_idx <= 2'd0;
            cur_status   <= 8'd0;
            cur_note     <= 8'd0;
            cur_is_on    <= 1'b0;
            tx_start_s   <= 1'b0;
            tx_data_s    <= 8'd0;
        end else begin
            tx_start_s <= 1'b0;

            case (msg_state)

                MSG_IDLE: begin
                    if (event_valid) begin
                        cur_is_on    <= event_is_on;
                        cur_note     <= event_note;
                        cur_status   <= event_is_on ? (8'h90 + event_channel) : (8'h80 + event_channel);
                        msg_byte_idx <= 2'd0;
                        msg_state    <= MSG_SEND;
                       
                    end
                end

                MSG_SEND: begin
                    if (!tx_busy_s) begin
                        case (msg_byte_idx)
                            2'd0: tx_data_s <= cur_status;
                            2'd1: tx_data_s <= cur_note;
                            2'd2: tx_data_s <= cur_is_on ? VELOCITY : 8'h00;
                        endcase

                        tx_start_s <= 1'b1;
                        msg_state  <= MSG_WAIT;
                    end
                end

                MSG_WAIT: begin
                    if (!tx_busy_s) begin
                        if (msg_byte_idx == 2'd2) begin
                            msg_byte_idx <= 2'd0;
                            msg_state    <= MSG_IDLE;
                        end else begin
                            msg_byte_idx <= msg_byte_idx + 1'b1;
                            msg_state    <= MSG_SEND;
                        end
                    end
                end

                default: begin
                    msg_state <= MSG_IDLE;
                end
            endcase
        end
    end

endmodule