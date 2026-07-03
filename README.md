# Fruit Jam TRMNL

![Fruit Jam TRMNL showing a live TRMNL screen](images/trmnl.jpg)

Fruit Jam TRMNL is a native Apache NuttX firmware profile for the Adafruit
Fruit Jam RP2350B. It turns the board into a small TRMNL-compatible display
client: the RP2350 runs NuttX, uses an ESP32-C6 coprocessor for Wi-Fi through
ESP-Hosted-MCU, calls the TRMNL `/api/display` endpoint over HTTPS, downloads
the returned PNG, decodes it, converts it to a four-level 800x480 grayscale
framebuffer, and drives it over the Fruit Jam HSTX/DVI output.

This repository packages the exact source profile used for the first working
Fruit Jam TRMNL bring-up, with private credentials removed. The public UF2 is
credential-free; you provision TRMNL and Wi-Fi credentials at runtime from an SD
card or over the USB serial console.

## Status

This is a beta display-client release, not a full clone of the ESP32 TRMNL
firmware.

Working in this release:

- 800x480 TRMNL-style grayscale output on `/dev/fb0`
- Stable HSTX/DVI timing for the tested HDMI monitor
- TRMNL `/api/display` request flow
- HTTPS with NuttX `webclient` and mbedTLS
- Long presigned image URL download support
- PNG decode and Y2 framebuffer packing
- ESP-Hosted-MCU Wi-Fi through the Fruit Jam ESP32-C6
- SD card runtime configuration under `/mnt/sd0/trmnl`
- Serial provisioning commands for device and Wi-Fi credentials
- Boot-time autostart through NSH `rcS`
- Watchdog/bootguard protection around DVI start and TRMNL fetch/render passes

Not included yet:

- TRMNL pairing/setup UI
- OTA firmware update
- Battery/sensor telemetry
- E-paper panel power management
- LVGL, Berry, FruitClaw, MCP, games, audio demos, telnet, FTP, HTTPD, or USB
  host extras
- Reset-persistent onboard flash credential storage on RP2350

The `trmnl` app already knows how to prefer `/flash/trmnl` when that mount
exists. The current RP2350 board layer in this release does not yet expose and
mount a small internal flash filesystem at `/flash`, so the reset-persistent
path today is SD card storage.

## Repository Layout

- `nuttx/` - pinned NuttX submodule
- `apps/` - pinned nuttx-apps submodule
- `overlays/` - Fruit Jam TRMNL app/profile/DVI changes applied over the
  submodules
- `scripts/apply-overlays.sh` - copies overlay files into `nuttx/` and `apps/`
- `scripts/build-release-uf2.sh` - configures and builds the release UF2
- `scripts/make-sd-card-files.sh` - creates `device.json` and `wifi.conf`
  templates on an SD card
- `release/fruit-jam-trmnl.uf2` - RP2350 firmware release artifact
- `release/fruitjam-esp32c6-esp-hosted-mcu-20260629.bin` - ESP32-C6
  ESP-Hosted-MCU firmware used during bring-up
- `images/trmnl.jpg` - photo of the working display

The most important source locations are:

- `overlays/apps/system/trmnl/trmnl_main.c`
- `overlays/apps/system/trmnl/README.md`
- `overlays/nuttx/boards/arm/rp23xx/adafruit-fruit-jam-rp2350/configs/trmnl/defconfig`
- `overlays/nuttx/boards/arm/rp23xx/adafruit-fruit-jam-rp2350/configs/trmnl/README.md`
- `overlays/nuttx/boards/arm/rp23xx/adafruit-fruit-jam-rp2350/TRMNL_DVI_TIMING.md`
- `overlays/nuttx/arch/arm/src/rp23xx/rp23xx_dvi.c`

## Hardware

You need:

- Adafruit Fruit Jam RP2350B
- HDMI/DVI display that accepts the validated 800x480 timing
- ESP32-C6 coprocessor on the Fruit Jam, flashed with ESP-Hosted-MCU slave
  firmware
- USB-C cable for serial console and UF2 programming
- Optional but recommended: microSD card for persistent runtime credentials

The working display path was validated on a monitor that reported HDMI support
for 1920x1080 but also accepted the tight 800x480 timing described below.

## Installed Firmware Features

The release profile is intentionally small. It enables:

- `trmnl` display client
- `dvictrl` framebuffer/DVI diagnostics
- `bootguard` watchdog helper
- `bootsel` recovery command and 1200-baud USB CDC BOOTSEL touch
- `nsh` and `sh` over USB CDC ACM
- `wapi` Wi-Fi command tool
- `renew` DHCP client helper
- `dd` for small file/device copy tasks

Drivers and libraries enabled by the `trmnl` defconfig include:

- RP23xx HSTX/DVI framebuffer
- 800x480 `FB_FMT_Y2` 2 bpp framebuffer
- single internal SRAM scanout buffer for stable HDMI output
- PSRAM user heap for large app buffers
- SPI SD/MMC and FAT for SD card runtime files
- TMPFS fallback under `/data`
- procfs
- ESP-Hosted SPI Wi-Fi device on `wlan0`
- IPv4, TCP, UDP, ICMP, ARP, DNS, and DHCP
- NuttX `webclient`
- mbedTLS
- cJSON
- zlib
- USB device CDC ACM console
- watchdog

The profile deliberately leaves out the larger FruitClaw operator stack and
other demos so the TRMNL image has a clean, understandable base.

## Memory Use

The clean public release build reports:

```text
FLASH: 466,140 bytes used of 16 MiB (2.78%)
RAM:    87,508 bytes used of 512 KiB (16.69%)
```

The DVI scanout uses one 800x480 2 bpp internal SRAM buffer:

```text
800 * 480 * 2 / 8 = 96,000 bytes
```

Large runtime buffers, including PNG download/decode buffers and app-side
working memory, are intended to use the PSRAM/user heap where possible. The key
stability point is that PSRAM is useful for bulk storage, but it was not stable
enough as the live HSTX/DVI scanout source on the tested monitor.

## HSTX/DVI Details

This project lost a lot of time to display timing, so this part matters.

The working TRMNL profile uses native 800x480 output with four grayscale levels
packed as `FB_FMT_Y2`: four pixels per byte, 2 bits per pixel. The framebuffer
is exposed at `/dev/fb0`.

The validated timing is:

```text
horizontal active:      800
horizontal front porch:   8
horizontal sync:         16
horizontal back porch:   16
horizontal total:       840

vertical active:        480
vertical front porch:     5
vertical sync:            5
vertical back porch:     10
vertical total:         500

pixel clock:     25.200 MHz
refresh:         60.000 Hz
```

The Fruit Jam clock plan is:

```text
VREG:     1.30 V
clk_sys:  252 MHz
clk_hstx: 126 MHz
USB:       48 MHz
```

This matches the known-good Fruit Jam direction used during standalone Pico SDK
2.2.0 probes. Do not "fix" this profile by reverting to the older 150 MHz
system clock or the earlier 31.5 MHz 800x480 DVI attempt. The 31.5 MHz mode was
one of the paths that produced blank output.

The stable NuttX result uses:

```text
CONFIG_RP23XX_HSTX_DVI_PIXEL_CLOCK=25200000
CONFIG_RP23XX_HSTX_DVI_Y2_OUTPUT_NATIVE_800X480=y
CONFIG_RP23XX_HSTX_DVI_SINGLE_SCANOUT_INTERNAL=y
```

The important lesson was scanout placement. A PSRAM live scanout could draw a
beautiful frame, but the monitor would intermittently drop sync and recover.
The stable profile keeps the active scanout buffer in internal SRAM and updates
it only when the TRMNL image changes. Static TRMNL content does not need double
buffering.

For diagnostics, use:

```sh
dvictrl info
dvictrl pattern colorbars
trmnl test-pattern
```

Useful `dvictrl info` signs:

- `800x480`
- `bpp=2`
- pixel clock near `25200000`
- scanout address in internal SRAM (`0x200...`)
- `dma_errors=0`

The detailed bring-up notes are in
`overlays/nuttx/boards/arm/rp23xx/adafruit-fruit-jam-rp2350/TRMNL_DVI_TIMING.md`.

## TRMNL API and TLS

The runtime flow is:

1. Read `device.json`.
2. Start ESP-Hosted Wi-Fi on `wlan0`.
3. Apply `wifi.conf` through `wapi`.
4. Run DHCP with `renew`.
5. Send `GET /api/display` to the configured TRMNL API URL.
6. Parse the JSON response with cJSON.
7. Download the returned PNG URL, usually a long presigned S3 URL.
8. Decode PNG data locally.
9. Convert grayscale to four Y2 levels.
10. Write the packed frame to `/dev/fb0`.
11. Sleep until the server refresh interval, defaulting to 15 minutes.

The TRMNL display request includes these headers:

```text
ID
Access-Token
Content-Type
Refresh-Rate
FW-Version
Model
Width
Height
Image-Cached
Update-Source
```

Image downloads also include `ID` and `Access-Token`.

TLS is implemented in the `trmnl` app using NuttX `webclient` with an mbedTLS
transport adapter. The app owns the socket, initializes mbedTLS, connects,
performs the handshake, and provides bounded send/receive callbacks to
`webclient`.

The bring-up lessons:

- Presigned S3 URLs are long, so `WEBCLIENT_MAXFILENAME` and HTTP line limits
  must be large enough.
- The TRMNL/S3 endpoints require a usable mbedTLS cipher set; the profile
  includes modern AEAD suites and RSA/ECDHE fallbacks.
- Keep request, response, URL, and PNG buffers bounded.
- `CONFIG_SYSTEM_TRMNL_TLS_ALLOW_UNVERIFIED=y` is enabled in this beta profile
  to make bring-up practical before a CA bundle is installed.
- A stricter production image should install CA roots and disable unverified
  TLS.

The app never prints the TRMNL token or Wi-Fi password from `config` or
`status`.

## ESP-Hosted-MCU on the ESP32-C6

Fruit Jam uses an ESP32-C6 as a Wi-Fi coprocessor. In this project the ESP32-C6
runs Espressif ESP-Hosted-MCU slave firmware. NuttX on the RP2350 is the host:
it talks to the ESP32-C6 over SPI, and the ESP-hosted driver exposes a normal
network interface named `wlan0`.

The Fruit Jam signal mapping used by this profile is:

```text
RP2350 GPIO30 SCK  -> ESP32-C6 IO22
RP2350 GPIO31 MOSI -> ESP32-C6 IO21
RP2350 GPIO28 MISO <- ESP32-C6 IO6
RP2350 GPIO46 CS   -> ESP32-C6 IO7
RP2350 GPIO3  RDY  <- ESP32-C6 IO18
RP2350 GPIO23 IRQ  <- ESP32-C6 IO9
RP2350 GPIO22 RST  -> ESP32-C6 EN / peripheral reset
```

This repository includes the ESP32-C6 binary used during bring-up:

```text
release/fruitjam-esp32c6-esp-hosted-mcu-20260629.bin
```

To build ESP-Hosted-MCU yourself:

```sh
git clone --recurse-submodules https://github.com/espressif/esp-hosted-mcu.git
cd esp-hosted-mcu/slave
. "$HOME/esp/v5.5.4/esp-idf/export.sh"
idf.py -DSDKCONFIG_DEFAULTS="sdkconfig.defaults;sdkconfig.defaults.esp32c6;sdkconfig.defaults.fruitjam-esp32c6" set-target esp32c6
idf.py -DSDKCONFIG_DEFAULTS="sdkconfig.defaults;sdkconfig.defaults.esp32c6;sdkconfig.defaults.fruitjam-esp32c6" build
idf.py merge-bin
```

The Fruit Jam-specific ESP-IDF defaults live in the NuttX board tree used by
this work:

```text
nuttx/boards/arm/rp23xx/adafruit-fruit-jam-rp2350/esp-hosted-mcu/
```

One practical flashing path is:

1. Put the RP2350 in BOOTSEL.
2. Flash a SerialESPPassthrough UF2 onto the RP2350.
3. Use `esptool.py` through the passthrough serial port to write the ESP32-C6
   image.
4. Put the RP2350 back in BOOTSEL.
5. Flash `release/fruit-jam-trmnl.uf2`.

Example ESP32-C6 flash command:

```sh
python -m esptool --chip esp32c6 --before no_reset --after no_reset \
  -p /dev/cu.usbmodem<PASSTHROUGH> -b 115200 \
  write_flash 0 release/fruitjam-esp32c6-esp-hosted-mcu-20260629.bin
```

Replace `/dev/cu.usbmodem<PASSTHROUGH>` with the serial port shown on your
machine while the passthrough UF2 is running.

## Flash the RP2350 UF2

Put the Fruit Jam RP2350 into BOOTSEL, then copy the UF2:

```sh
cp release/fruit-jam-trmnl.uf2 /Volumes/RPI-RP2/
```

Or use `picotool`:

```sh
picotool load -x release/fruit-jam-trmnl.uf2
```

On boot, NSH runs the board `rcS`, starts DVI, then starts:

```sh
trmnl boot &
```

## Provision Credentials on SD

SD is the recommended persistent configuration path for this beta.

On your computer, mount a FAT-formatted SD card and run:

```sh
scripts/make-sd-card-files.sh /Volumes/YOUR_SD_CARD \
  AA:BB:CC:DD:EE:FF your_trmnl_token your_wifi_ssid your_wifi_password
```

This creates:

```text
trmnl/device.json
trmnl/wifi.conf
```

Example `device.json`:

```json
{
  "TrmnlId": "AA:BB:CC:DD:EE:FF",
  "TrmnlToken": "your_trmnl_token",
  "TrmnlApiUrl": "https://usetrmnl.com/api",
  "ImageFormat": "png"
}
```

Example `wifi.conf`:

```text
ssid=your_wifi_ssid
password=your_wifi_password
key_mgmt=3
cipher=2
```

Then insert the SD card into the Fruit Jam and reset.

## Provision Credentials Over Serial

Connect to the USB CDC ACM serial console. On macOS the device usually appears
as `/dev/cu.usbmodem...`.

```sh
screen /dev/cu.usbmodemXXXX 115200
```

At the `nsh>` prompt:

```sh
trmnl storage
trmnl set-device AA:BB:CC:DD:EE:FF your_trmnl_token https://usetrmnl.com/api png
trmnl set-wifi your_wifi_ssid your_wifi_password
trmnl config
trmnl once
```

If SD is mounted, these commands write under `/mnt/sd0/trmnl`. If a future
board image mounts onboard flash at `/flash`, they will write under
`/flash/trmnl`. If neither path exists, they write under `/data/trmnl`, which is
volatile and will disappear on reset.

Useful runtime commands:

```sh
trmnl status
trmnl storage
trmnl config
trmnl once
trmnl start
trmnl test-pattern
trmnl clear-cache
dvictrl info
ifconfig
wapi wlan0
renew wlan0
```

## Build From Source

Clone with submodules:

```sh
git clone --recurse-submodules https://github.com/speccy88/Fruit_Jam_TRMNL.git
cd Fruit_Jam_TRMNL
```

Required local tools:

- ARM GNU toolchain, tested with `arm-gnu-toolchain-14.2.rel1`
- kconfig-frontends
- Pico SDK 2.2.0 at `$HOME/.pico-sdk/sdk/2.2.0`
- `picotool` in PATH or built under the Pico SDK `_deps` directory

Build:

```sh
scripts/build-release-uf2.sh
```

The output is:

```text
release/fruit-jam-trmnl.uf2
```

The script applies the overlay files, configures:

```text
adafruit-fruit-jam-rp2350:trmnl
```

and builds the NuttX image.

## Troubleshooting

No HDMI output:

- Confirm you flashed the `trmnl` UF2, not an older FruitClaw or probe image.
- Try `dvictrl info` from serial.
- Try `trmnl test-pattern`.
- Use the 25.2 MHz 800x480 timing in this repo.
- Keep `CONFIG_RP23XX_HSTX_DVI_SINGLE_SCANOUT_INTERNAL=y`.
- Do not go back to the old 31.5 MHz 800x480 mode unless you are intentionally
  running a timing experiment.

Screen briefly works, then drops out:

- This was the symptom of PSRAM live scanout on the tested monitor.
- Keep the active scanout in internal SRAM.
- Use PSRAM for large app buffers, not the live HSTX scanout source.

Wi-Fi does not come up:

- Confirm the ESP32-C6 has ESP-Hosted-MCU slave firmware.
- Check `ifconfig`.
- Check `wapi wlan0`.
- Run `renew wlan0`.
- Confirm `wifi.conf` exists and has `ssid=` and `password=`.

TRMNL API fails:

- Run `trmnl config`; it should show that the token is configured without
  printing it.
- Confirm DNS and DHCP are working.
- Confirm `TrmnlApiUrl` is `https://usetrmnl.com/api`.
- Remember this beta allows unverified TLS; a stricter build needs CA roots.
- Long S3 URLs require the webclient URL and HTTP line limits used by this
  profile.

Board seems stuck:

- The profile includes bootguard/watchdog support for DVI start and finite
  TRMNL fetch/render passes.
- USB CDC 1200-baud touch BOOTSEL is enabled.
- You can always hold BOOTSEL and reset to reflash the RP2350 UF2.

## Checksums

ESP32-C6 ESP-Hosted-MCU binary:

```text
1a1b35659dd62f44fa8c91b3e03f3fec80886072d04aeb6f192823eb28921c08  release/fruitjam-esp32c6-esp-hosted-mcu-20260629.bin
```

The RP2350 UF2 checksum is printed by `scripts/build-release-uf2.sh` and is
also included in each GitHub release.

RP2350 UF2:

```text
7ed4b80258030a72fc91eacde8258dc5a5a38e2dbc89a8eea946c0902a35ac9e  release/fruit-jam-trmnl.uf2
```

## License

The overlay code added here follows the Apache-2.0 license used by Apache NuttX.
The NuttX, nuttx-apps, mbedTLS, cJSON, zlib, Pico SDK, ESP-IDF, and
ESP-Hosted-MCU components retain their upstream licenses.
