`timescale 1ns / 1ps

module midi_uart_tx #(
    parameter CLK_FREQ  = 100_000_000,  // Basys3: 100 MHz
    parameter BAUD_RATE = 38400         // Standart MIDI 31250 baud; Hairless MIDI gibi sanal köprülerde 31250 olmadığı için 38400
)(
    input  wire       clk,       
    input  wire       reset,     
    input  wire [7:0] tx_data,   
    input  wire       tx_start,  
    output reg        tx_busy,   
    output reg        midi_tx    
);

  
    localparam integer CLK_CYCLES_PER_BIT = CLK_FREQ / BAUD_RATE;  // 100e6 / 38400 ≈ 2604

    // Durumlar
    localparam [1:0] ST_IDLE = 2'd0;
    localparam [1:0] ST_SEND = 2'd1;

    reg [1:0]  state = ST_IDLE;
    reg [31:0] baud_cnt = 0;
    reg [3:0]  bit_cnt  = 0;          // 0..9 (start + 8 data + stop)
    reg [9:0]  shift_reg = 10'b1111111111;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state     <= ST_IDLE;
            baud_cnt  <= 0;
            bit_cnt   <= 0;
            shift_reg <= 10'b1111111111;
            midi_tx   <= 1'b1;       // idle = 1
            tx_busy   <= 1'b0;
        end else begin
            case (state)
                ST_IDLE: begin
                    midi_tx  <= 1'b1;    // hat boşta yüksek
                    tx_busy  <= 1'b0;
                    baud_cnt <= 0;
                    bit_cnt  <= 0;

                    if (tx_start) begin
                        // [stop][d7..d0][start] = 1 8bit 0
                        shift_reg <= {1'b1, tx_data, 1'b0};
                        tx_busy   <= 1'b1;
                        state     <= ST_SEND;
                    end
                end

                ST_SEND: begin
                    
                    midi_tx <= shift_reg[0];

                    if (baud_cnt == CLK_CYCLES_PER_BIT - 1) begin
                        baud_cnt  <= 0;
                        shift_reg <= shift_reg >> 1;  // sıradaki bit
                        bit_cnt   <= bit_cnt + 1;

                        if (bit_cnt == 4'd9) begin    // 10 bit bitti
                            state   <= ST_IDLE;
                            tx_busy <= 1'b0;
                        end
                    end else begin
                        baud_cnt <= baud_cnt + 1;
                    end
                end

                default: begin
                    state   <= ST_IDLE;
                    tx_busy <= 1'b0;
                    midi_tx <= 1'b1;
                end
            endcase
        end
    end

endmodule