/**
 ******************************************************************************
 * @file    main.c
 * @brief   STM32F411 — read all ADC1 channels via DMA, send over USB CDC.
 ******************************************************************************
 * Target  : STM32F411CEU6 "Black Pill" (HSE = 25 MHz) — see stm32f4xx_hal_conf.h
 *           For Nucleo-F411RE set HSE_VALUE to 8000000U and enable HSE bypass.
 *
 * ADC1 channels sampled (in scan order):
 *   IN0=PA0  IN1=PA1  IN2=PA2  IN3=PA3  IN4=PA4  IN5=PA5  IN6=PA6  IN7=PA7
 *
 * Note: on a Black Pill, PA9/PA10 are not used by USB. USB FS uses PA11/PA12.
 ******************************************************************************
 */
#include "main.h"
#include "usb_device.h"
#include "usbd_cdc_if.h"
#include <string.h>

ADC_HandleTypeDef hadc1;
DMA_HandleTypeDef hdma_adc1;

/* DMA target buffer: one 16-bit word per channel. Aligned/word access via DMA. */
static volatile uint16_t adc_dma_buf[ADC_NUM_CHANNELS];
/* Set by the DMA conversion-complete callback when a full scan is ready. */
static volatile uint8_t  adc_ready = 0;

void SystemClock_Config(void);
static void MX_GPIO_Init(void);
static void MX_DMA_Init(void);
static void MX_ADC1_Init(void);

int main(void)
{
    HAL_Init();
    SystemClock_Config();

    MX_GPIO_Init();
    MX_DMA_Init();
    MX_ADC1_Init();
    MX_USB_DEVICE_Init();

    /* Start ADC in DMA circular mode: hardware refills the buffer continuously. */
    if (HAL_ADC_Start_DMA(&hadc1, (uint32_t *)adc_dma_buf, ADC_NUM_CHANNELS) != HAL_OK) {
        Error_Handler();
    }

    char line[256];

    for (;;) {
        if (adc_ready) {
            adc_ready = 0;

            uint16_t snap[ADC_NUM_CHANNELS];
            for (uint32_t i = 0; i < ADC_NUM_CHANNELS; i++) {
                snap[i] = adc_dma_buf[i];
            }

            int n = 0;
            for (uint32_t i = 0; i < ADC_NUM_CHANNELS; i++) {
                if (i) line[n++] = ',';
                uint16_t v = snap[i];
                char tmp[5];
                int t = 0;
                do {
                    tmp[t++] = (char)('0' + (v % 10U));
                    v /= 10U;
                } while (v);
                while (t) line[n++] = tmp[--t];
            }
            line[n++] = '\r';
            line[n++] = '\n';

            /* Non-blocking: skip packet if USB is still busy transmitting */
            CDC_Transmit_FS((uint8_t *)line, (uint16_t)n);
        }
    }
}

/**
 * @brief ADC conversion-complete (full scan in DMA buffer) callback.
 */
void HAL_ADC_ConvCpltCallback(ADC_HandleTypeDef *hadc)
{
    if (hadc->Instance == ADC1) {
        adc_ready = 1;
    }
}

/**
 * @brief System Clock: HSE(25 MHz) -> PLL -> SYSCLK 96 MHz, USB clock 48 MHz.
 *        PLLM=25, PLLN=192, PLLP=2 => 96 MHz; PLLQ=4 => 48 MHz for USB.
 */
void SystemClock_Config(void)
{
    RCC_OscInitTypeDef RCC_OscInitStruct = {0};
    RCC_ClkInitTypeDef RCC_ClkInitStruct = {0};

    __HAL_RCC_PWR_CLK_ENABLE();
    __HAL_PWR_VOLTAGESCALING_CONFIG(PWR_REGULATOR_VOLTAGE_SCALE1);

    RCC_OscInitStruct.OscillatorType = RCC_OSCILLATORTYPE_HSE;
    RCC_OscInitStruct.HSEState = RCC_HSE_ON;
    RCC_OscInitStruct.PLL.PLLState = RCC_PLL_ON;
    RCC_OscInitStruct.PLL.PLLSource = RCC_PLLSOURCE_HSE;
    RCC_OscInitStruct.PLL.PLLM = 25;
    RCC_OscInitStruct.PLL.PLLN = 192;
    RCC_OscInitStruct.PLL.PLLP = RCC_PLLP_DIV2;
    RCC_OscInitStruct.PLL.PLLQ = 4;
    if (HAL_RCC_OscConfig(&RCC_OscInitStruct) != HAL_OK) {
        Error_Handler();
    }

    RCC_ClkInitStruct.ClockType = RCC_CLOCKTYPE_HCLK | RCC_CLOCKTYPE_SYSCLK |
                                  RCC_CLOCKTYPE_PCLK1 | RCC_CLOCKTYPE_PCLK2;
    RCC_ClkInitStruct.SYSCLKSource = RCC_SYSCLKSOURCE_PLLCLK;
    RCC_ClkInitStruct.AHBCLKDivider = RCC_SYSCLK_DIV1;
    RCC_ClkInitStruct.APB1CLKDivider = RCC_HCLK_DIV2;   /* 48 MHz */
    RCC_ClkInitStruct.APB2CLKDivider = RCC_HCLK_DIV1;   /* 96 MHz */
    if (HAL_RCC_ClockConfig(&RCC_ClkInitStruct, FLASH_LATENCY_3) != HAL_OK) {
        Error_Handler();
    }
}

/**
 * @brief ADC1 init: 8 channels, scan + continuous + DMA, 12-bit.
 */
static void MX_ADC1_Init(void)
{
    ADC_ChannelConfTypeDef sConfig = {0};

    hadc1.Instance = ADC1;
    hadc1.Init.ClockPrescaler = ADC_CLOCK_SYNC_PCLK_DIV4;   /* 96MHz/2(APB2? no, /4)=24MHz -> ok < 36MHz */
    hadc1.Init.Resolution = ADC_RESOLUTION_12B;
    hadc1.Init.ScanConvMode = ENABLE;
    hadc1.Init.ContinuousConvMode = ENABLE;
    hadc1.Init.DiscontinuousConvMode = DISABLE;
    hadc1.Init.ExternalTrigConvEdge = ADC_EXTERNALTRIGCONVEDGE_NONE;
    hadc1.Init.ExternalTrigConv = ADC_SOFTWARE_START;
    hadc1.Init.DataAlign = ADC_DATAALIGN_RIGHT;
    hadc1.Init.NbrOfConversion = ADC_NUM_CHANNELS;
    hadc1.Init.DMAContinuousRequests = ENABLE;
    hadc1.Init.EOCSelection = ADC_EOC_SINGLE_CONV;
    if (HAL_ADC_Init(&hadc1) != HAL_OK) {
        Error_Handler();
    }

    /* Configure each channel into its rank. Long sample time for accuracy. */
    const uint32_t channels[ADC_NUM_CHANNELS] = {
        ADC_CHANNEL_0, ADC_CHANNEL_1, ADC_CHANNEL_2, ADC_CHANNEL_3,
        ADC_CHANNEL_4, ADC_CHANNEL_5, ADC_CHANNEL_6, ADC_CHANNEL_7
    };
    for (uint32_t i = 0; i < ADC_NUM_CHANNELS; i++) {
        sConfig.Channel = channels[i];
        sConfig.Rank = i + 1;                              /* ranks are 1-based */
        sConfig.SamplingTime = ADC_SAMPLETIME_56CYCLES;    /* 56+12=68 cycles @ 24MHz = 2.8µs/ch, 8ch = 22µs -> ~44kSPS */

        if (HAL_ADC_ConfigChannel(&hadc1, &sConfig) != HAL_OK) {
            Error_Handler();
        }
    }
}

/**
 * @brief DMA controller clock + ADC1 stream IRQ enable.
 */
static void MX_DMA_Init(void)
{
    __HAL_RCC_DMA2_CLK_ENABLE();
    HAL_NVIC_SetPriority(DMA2_Stream0_IRQn, 3, 0);  /* Lower than USB (1) */
    HAL_NVIC_EnableIRQ(DMA2_Stream0_IRQn);
}

/**
 * @brief GPIO init: ADC input pins PA0..PA7 as analog. USB pins are set by HAL MSP.
 */
static void MX_GPIO_Init(void)
{
    GPIO_InitTypeDef GPIO_InitStruct = {0};

    __HAL_RCC_GPIOA_CLK_ENABLE();
    __HAL_RCC_GPIOC_CLK_ENABLE();

    GPIO_InitStruct.Pin = GPIO_PIN_0 | GPIO_PIN_1 | GPIO_PIN_2 | GPIO_PIN_3 |
                          GPIO_PIN_4 | GPIO_PIN_5 | GPIO_PIN_6 | GPIO_PIN_7;
    GPIO_InitStruct.Mode = GPIO_MODE_ANALOG;
    GPIO_InitStruct.Pull = GPIO_NOPULL;
    HAL_GPIO_Init(GPIOA, &GPIO_InitStruct);
}

void Error_Handler(void)
{
    __disable_irq();
    for (;;) {
        /* Trap: attach a debugger to inspect, or blink an LED here. */
    }
}

#ifdef USE_FULL_ASSERT
void assert_failed(uint8_t *file, uint32_t line)
{
    (void)file; (void)line;
}
#endif
