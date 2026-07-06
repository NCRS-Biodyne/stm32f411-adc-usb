# STM32F411 — alle ADC-Kanäle über USB CDC (virtueller COM-Port)

Liest die ADC1-Kanäle **IN0…IN7 (PA0…PA7)** per DMA im Continuous/Scan-Modus ein
und gibt sie ca. alle 100 ms als Textzeile über **USB CDC** (virtueller COM-Port)
aus. Basiert auf der STM32 **HAL** und der ST **USB Device Library** (STM32CubeF4).

Beispielausgabe (am Terminal):

```
ADC: PA0=2048(1650mV) PA1=  12(   9mV) PA2=4095(3300mV) ... PA7= 800( 644mV)
```

## Zielhardware

- **STM32F411CEU6 „Black Pill"** — HSE = 25 MHz (Standardeinstellung).
- **Nucleo-F411RE** — dann in [Core/Inc/stm32f4xx_hal_conf.h](Core/Inc/stm32f4xx_hal_conf.h)
  `HSE_VALUE` auf `8000000U` setzen und in `SystemClock_Config()` HSE-Bypass +
  `PLLM = 8` verwenden (sonst stimmt der USB-48-MHz-Takt nicht).

USB liegt fest auf **PA11 (DM)** und **PA12 (DP)**, AF10.
ADC-Eingänge: **PA0–PA7** (analog).

## Bauen

Voraussetzungen: `arm-none-eabi-gcc`, `make`, `git`.

```bash
./fetch_deps.sh      # holt STM32CubeF4 (HAL + CMSIS + USB-Lib) inkl. Submodule
make                 # erzeugt build/stm32f411-adc-usb.{elf,hex,bin}
```

Liegt CubeF4 schon woanders:

```bash
make CUBE_F4=/pfad/zu/STM32CubeF4
```

## Flashen

```bash
make flash       # via ST-Link (st-flash)
make flash-dfu   # via USB-DFU (BOOT0 high beim Reset, dfu-util)
```

## Auslesen am PC

Nach dem Flashen meldet sich das Board als USB-Serial (VID:PID `0483:5740`):

```bash
# Linux: Gerät heißt meist /dev/ttyACM0
screen /dev/ttyACM0 115200      # Baudrate ist beliebig (CDC ignoriert sie)
#   oder
picocom -b 115200 /dev/ttyACM0
```

## Aufbau

| Datei | Zweck |
|-------|-------|
| [Core/Src/main.c](Core/Src/main.c) | Clock, ADC+DMA-Setup, Hauptschleife mit CDC-Ausgabe |
| [Core/Src/stm32f4xx_hal_msp.c](Core/Src/stm32f4xx_hal_msp.c) | ADC-Clock + DMA2-Stream0-Verkabelung |
| [Core/Src/stm32f4xx_it.c](Core/Src/stm32f4xx_it.c) | IRQ-Handler (SysTick, DMA, USB OTG) |
| [USB_DEVICE/App/usbd_cdc_if.c](USB_DEVICE/App/usbd_cdc_if.c) | CDC-Interface, `CDC_Transmit_FS()` |
| [USB_DEVICE/App/usbd_desc.c](USB_DEVICE/App/usbd_desc.c) | USB-Descriptoren (VID/PID, Strings, Seriennummer aus UID) |
| [USB_DEVICE/Target/usbd_conf.c](USB_DEVICE/Target/usbd_conf.c) | HAL-PCD ↔ USB-Core-Glue, FIFO-Setup |
| [Makefile](Makefile) | Build über arm-none-eabi-gcc + CubeF4 |

## Anpassen

- **Andere/mehr Kanäle:** `ADC_NUM_CHANNELS` in [Core/Inc/main.h](Core/Inc/main.h)
  und die `channels[]`/`kChannelPin[]`-Tabellen in [Core/Src/main.c](Core/Src/main.c).
- **Ausgaberate:** das `>= 100U` (Millisekunden) in der Hauptschleife.
- **Interner Temperatursensor / VREFINT:** zusätzlich `ADC_CHANNEL_TEMPSENSOR`
  bzw. `ADC_CHANNEL_VREFINT` in die Tabelle aufnehmen und im ADC-Init aktivieren.
