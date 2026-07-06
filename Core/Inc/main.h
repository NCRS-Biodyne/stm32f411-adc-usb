/**
 ******************************************************************************
 * @file    main.h
 * @brief   Header for main.c — STM32F411 ADC -> USB CDC
 ******************************************************************************
 */
#ifndef __MAIN_H
#define __MAIN_H

#ifdef __cplusplus
extern "C" {
#endif

#include "stm32f4xx_hal.h"

void Error_Handler(void);

/* Number of ADC channels we sample. */
#define ADC_NUM_CHANNELS  8U

#ifdef __cplusplus
}
#endif

#endif /* __MAIN_H */
