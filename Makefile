# ------------------------------------------------------------------------------
# STM32F411 ADC -> USB CDC  — bare Makefile (arm-none-eabi-gcc + STM32CubeF4)
# ------------------------------------------------------------------------------
#
# This project uses the STM32 HAL and the ST USB Device library, which ship in
# the STM32CubeF4 package. Point CUBE_F4 at an extracted copy of that package:
#
#   make CUBE_F4=/path/to/STM32CubeF4
#
# or run ./fetch_deps.sh once to download it into ./STM32CubeF4 (the default).
# ------------------------------------------------------------------------------

TARGET = stm32f411-adc-usb

DEBUG   = 1
OPT     = -Og

BUILD_DIR = build

# Path to the STM32CubeF4 package (Drivers/ + Middlewares/).
CUBE_F4 ?= STM32CubeF4

HAL_DIR  = $(CUBE_F4)/Drivers/STM32F4xx_HAL_Driver
CMSIS_DIR = $(CUBE_F4)/Drivers/CMSIS
USB_CORE = $(CUBE_F4)/Middlewares/ST/STM32_USB_Device_Library/Core
USB_CDC  = $(CUBE_F4)/Middlewares/ST/STM32_USB_Device_Library/Class/CDC

# ---- C sources -------------------------------------------------------------
C_SOURCES =  \
  Core/Src/main.c \
  Core/Src/stm32f4xx_it.c \
  Core/Src/stm32f4xx_hal_msp.c \
  Core/Src/system_stm32f4xx.c \
  Core/Src/syscalls.c \
  USB_DEVICE/App/usb_device.c \
  USB_DEVICE/App/usbd_desc.c \
  USB_DEVICE/App/usbd_cdc_if.c \
  USB_DEVICE/Target/usbd_conf.c \
  $(USB_CORE)/Src/usbd_core.c \
  $(USB_CORE)/Src/usbd_ctlreq.c \
  $(USB_CORE)/Src/usbd_ioreq.c \
  $(USB_CDC)/Src/usbd_cdc.c \
  $(HAL_DIR)/Src/stm32f4xx_hal.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_rcc.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_rcc_ex.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_gpio.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_dma.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_dma_ex.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_cortex.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_pwr.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_pwr_ex.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_flash.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_flash_ex.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_adc.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_adc_ex.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_pcd.c \
  $(HAL_DIR)/Src/stm32f4xx_hal_pcd_ex.c \
  $(HAL_DIR)/Src/stm32f4xx_ll_usb.c

# ---- ASM sources -----------------------------------------------------------
ASM_SOURCES = Core/Startup/startup_stm32f411xe.s

# ---- Toolchain -------------------------------------------------------------
PREFIX  = arm-none-eabi-
CC  = $(PREFIX)gcc
AS  = $(PREFIX)gcc -x assembler-with-cpp
CP  = $(PREFIX)objcopy
SZ  = $(PREFIX)size

HEX = $(CP) -O ihex
BIN = $(CP) -O binary -S

# ---- MCU flags -------------------------------------------------------------
CPU = -mcpu=cortex-m4
FPU = -mfpu=fpv4-sp-d16
FLOAT-ABI = -mfloat-abi=hard
MCU = $(CPU) -mthumb $(FPU) $(FLOAT-ABI)

C_DEFS = \
  -DUSE_HAL_DRIVER \
  -DSTM32F411xE

C_INCLUDES = \
  -ICore/Inc \
  -IUSB_DEVICE/App \
  -IUSB_DEVICE/Target \
  -I$(USB_CORE)/Inc \
  -I$(USB_CDC)/Inc \
  -I$(HAL_DIR)/Inc \
  -I$(HAL_DIR)/Inc/Legacy \
  -I$(CMSIS_DIR)/Device/ST/STM32F4xx/Include \
  -I$(CMSIS_DIR)/Include

CFLAGS = $(MCU) $(C_DEFS) $(C_INCLUDES) $(OPT) -Wall -fdata-sections -ffunction-sections
ASFLAGS = $(MCU) $(OPT) -Wall -fdata-sections -ffunction-sections

ifeq ($(DEBUG), 1)
CFLAGS += -g -gdwarf-2
endif

CFLAGS += -MMD -MP -MF"$(@:%.o=%.d)"

# ---- Link flags ------------------------------------------------------------
LDSCRIPT = STM32F411CEUx_FLASH.ld
LIBS = -lc -lm -lnosys
LDFLAGS = $(MCU) -specs=nano.specs -T$(LDSCRIPT) $(LIBS) \
          -Wl,-Map=$(BUILD_DIR)/$(TARGET).map,--cref -Wl,--gc-sections

# ---- Build rules -----------------------------------------------------------
all: $(BUILD_DIR)/$(TARGET).elf $(BUILD_DIR)/$(TARGET).hex $(BUILD_DIR)/$(TARGET).bin

OBJECTS  = $(addprefix $(BUILD_DIR)/,$(notdir $(C_SOURCES:.c=.o)))
vpath %.c $(sort $(dir $(C_SOURCES)))
OBJECTS += $(addprefix $(BUILD_DIR)/,$(notdir $(ASM_SOURCES:.s=.o)))
vpath %.s $(sort $(dir $(ASM_SOURCES)))

$(BUILD_DIR)/%.o: %.c Makefile | $(BUILD_DIR)
	$(CC) -c $(CFLAGS) -Wa,-a,-ad,-alms=$(BUILD_DIR)/$(notdir $(<:.c=.lst)) $< -o $@

$(BUILD_DIR)/%.o: %.s Makefile | $(BUILD_DIR)
	$(AS) -c $(CFLAGS) $< -o $@

$(BUILD_DIR)/$(TARGET).elf: $(OBJECTS) Makefile
	$(CC) $(OBJECTS) $(LDFLAGS) -o $@
	$(SZ) $@

$(BUILD_DIR)/%.hex: $(BUILD_DIR)/%.elf | $(BUILD_DIR)
	$(HEX) $< $@

$(BUILD_DIR)/%.bin: $(BUILD_DIR)/%.elf | $(BUILD_DIR)
	$(BIN) $< $@

$(BUILD_DIR):
	mkdir $@

# ---- Flash helpers ---------------------------------------------------------
flash: $(BUILD_DIR)/$(TARGET).bin
	st-flash write $< 0x08000000

flash-dfu: $(BUILD_DIR)/$(TARGET).bin
	dfu-util -a 0 -s 0x08000000:leave -D $<

clean:
	-rm -fR $(BUILD_DIR)

-include $(wildcard $(BUILD_DIR)/*.d)
