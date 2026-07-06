/**
 ******************************************************************************
 * @file    usbd_conf.h
 * @brief   USB device middleware configuration.
 ******************************************************************************
 */
#ifndef __USBD_CONF__H__
#define __USBD_CONF__H__

#ifdef __cplusplus
extern "C" {
#endif

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "stm32f4xx.h"
#include "stm32f4xx_hal.h"

/* Common config */
#define USBD_MAX_NUM_INTERFACES       1U
#define USBD_MAX_NUM_CONFIGURATION    1U
#define USBD_MAX_STR_DESC_SIZ         512U
#define USBD_DEBUG_LEVEL              0U
#define USBD_SELF_POWERED             1U
#define USBD_LPM_ENABLED              0U
#define DEVICE_FS                     0

/* CDC class config */
#define USBD_CDC_INTERVAL             2000U

/* Memory management: map middleware allocators to libc. */
#define USBD_malloc                   malloc
#define USBD_free                     free
#define USBD_memset                   memset
#define USBD_memcpy                   memcpy
#define USBD_Delay                    HAL_Delay

/* Debug macros (disabled at level 0). */
#if (USBD_DEBUG_LEVEL > 0)
#define USBD_UsrLog(...)  do { printf(__VA_ARGS__); printf("\n"); } while (0)
#else
#define USBD_UsrLog(...)
#endif
#if (USBD_DEBUG_LEVEL > 1)
#define USBD_ErrLog(...)  do { printf("ERROR: "); printf(__VA_ARGS__); printf("\n"); } while (0)
#else
#define USBD_ErrLog(...)
#endif
#if (USBD_DEBUG_LEVEL > 2)
#define USBD_DbgLog(...)  do { printf("DEBUG: "); printf(__VA_ARGS__); printf("\n"); } while (0)
#else
#define USBD_DbgLog(...)
#endif

#ifdef __cplusplus
}
#endif

#endif /* __USBD_CONF__H__ */
