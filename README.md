# FPGA MIDI Klavye Kontrolcüsü (Basys3)

PS/2 (USB HID) bilgisayar klavyesini bir MIDI kontrolcüsüne dönüştüren Verilog projesi. Basys3 (Artix-7) kartı üzerinde Vivado ile geliştirilmiştir.

## Nasıl çalışır

```
PS/2 klavye ──► ps2_rx ──► midi_controller ──► midi_uart_tx ──► MIDI TX (A18)
               (scan code)  (tuş → nota eşleme)   (UART, 38400 baud)
```

- **`top_midi_controller.v`** – Üst seviye modül; alt modülleri birbirine bağlar.
- **`ps2_rx.v`** – PS/2 alıcısı; klavyeden gelen scan code'ları çözer.
- **`midi_controller.v`** – Scan code'ları MIDI notalarına eşler, Note On / Note Off mesajlarını üretir (break code `F0` ile tuş bırakma algılanır).
- **`midi_uart_tx.v`** – MIDI byte'larını UART üzerinden seri olarak gönderir.
- **`basys3.xdc`** – Pin atamaları (clk: W5, reset: T18 / btnU, ps2_clk: C17, ps2_data: B17, midi_tx_out: A18).

## Klasör yapısı

| Klasör | İçerik |
|---|---|
| `fpga-midi-controller.srcs/sources_1/new/` | Verilog kaynak kodları |
| `fpga-midi-controller.srcs/constrs_1/new/` | XDC kısıt dosyası |
| `fpga-midi-controller.runs/impl_1/top_midi_controller.bit` | Karta yüklenebilir bitstream |
| `fpga-midi-controller.runs/` | Sentez ve implementasyon çıktıları, raporlar |
| `fpga-midi-controller.xpr` | Vivado proje dosyası |

## Kullanım

1. `fpga-midi-controller.xpr` dosyasını Vivado (2024.1) ile açın.
2. *Generate Bitstream* çalıştırın ya da hazır `top_midi_controller.bit` dosyasını Hardware Manager ile Basys3'e yükleyin.
3. Klavyeyi Basys3'ün USB HID portuna bağlayın; MIDI çıkışı A18 pininden alınır.
