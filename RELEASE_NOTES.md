# Fruit Jam TRMNL beta 0.1.0

First public beta UF2 for the Adafruit Fruit Jam RP2350B TRMNL display client.

## What Is Included

- Native NuttX `trmnl` app and `adafruit-fruit-jam-rp2350:trmnl` profile
- 800x480 `FB_FMT_Y2` four-level grayscale framebuffer
- Validated 25.2 MHz tight 800x480 HSTX/DVI timing
- Single internal SRAM scanout buffer for stable HDMI output
- ESP-Hosted-MCU Wi-Fi support on `wlan0`
- TRMNL `/api/display` fetch, JSON parse, PNG download/decode, and Y2 render
- Runtime credential provisioning from SD or serial
- NSH, `dvictrl`, `bootguard`, `bootsel`, `wapi`, `renew`, `dd`
- ESP32-C6 ESP-Hosted-MCU binary used during bring-up

## Important Notes

- The RP2350 UF2 does not contain private TRMNL or Wi-Fi credentials.
- Use SD card provisioning for persistent credentials in this beta.
- `/flash/trmnl` is app-supported, but reset-persistent onboard flash storage
  still needs RP2350 board-layer flash filesystem work.
- TLS certificate verification is disabled in this beta profile for bring-up.
  Install CA roots and disable unverified TLS for stricter deployments.
- This is a display-client milestone only. It does not include pairing UI, OTA,
  battery telemetry, e-paper power management, FruitClaw, MCP, LVGL, Berry,
  telnet, FTP, HTTPD, or games.

## Artifacts

- `fruit-jam-trmnl.uf2` - flash this to the RP2350.
- `fruitjam-esp32c6-esp-hosted-mcu-20260629.bin` - flash this to the ESP32-C6
  coprocessor if your Fruit Jam is not already running the matching
  ESP-Hosted-MCU slave firmware.

## Checksums

```text
7ed4b80258030a72fc91eacde8258dc5a5a38e2dbc89a8eea946c0902a35ac9e  fruit-jam-trmnl.uf2
1a1b35659dd62f44fa8c91b3e03f3fec80886072d04aeb6f192823eb28921c08  fruitjam-esp32c6-esp-hosted-mcu-20260629.bin
```
