/**
 ******************************************************************************
 * @file    system_stm32f4xx.c
 * @brief   Minimal CMSIS system init for STM32F411 (vendor template trimmed).
 ******************************************************************************
 */
#include "stm32f4xx.h"

#if !defined  (HSE_VALUE)
  #define HSE_VALUE    25000000U
#endif
#if !defined  (HSI_VALUE)
  #define HSI_VALUE    16000000U
#endif

/* Place vector table in internal FLASH at base. */
#define VECT_TAB_OFFSET  0x00U

uint32_t SystemCoreClock = 16000000U;
const uint8_t AHBPrescTable[16] = {0,0,0,0,0,0,0,0,1,2,3,4,6,7,8,9};
const uint8_t APBPrescTable[8]  = {0,0,0,0,1,2,3,4};

void SystemInit(void)
{
    /* FPU: full access to CP10 and CP11. */
#if (__FPU_PRESENT == 1) && (__FPU_USED == 1)
    SCB->CPACR |= ((3UL << 10*2) | (3UL << 11*2));
#endif

    /* Reset RCC to a known default state. */
    RCC->CR |= (uint32_t)0x00000001;      /* HSION */
    RCC->CFGR = 0x00000000U;
    RCC->CR &= (uint32_t)0xFEF6FFFF;      /* clear HSEON, CSSON, PLLON */
    RCC->PLLCFGR = 0x24003010U;
    RCC->CR &= (uint32_t)0xFFFBFFFF;      /* clear HSEBYP */
    RCC->CIR = 0x00000000U;               /* disable all interrupts */

    SCB->VTOR = FLASH_BASE | VECT_TAB_OFFSET;
}

void SystemCoreClockUpdate(void)
{
    uint32_t tmp, pllvco, pllp, pllsource, pllm;

    tmp = RCC->CFGR & RCC_CFGR_SWS;
    switch (tmp) {
    case 0x00:  SystemCoreClock = HSI_VALUE; break;
    case 0x04:  SystemCoreClock = HSE_VALUE; break;
    case 0x08:
        pllsource = (RCC->PLLCFGR & RCC_PLLCFGR_PLLSRC) >> 22;
        pllm = RCC->PLLCFGR & RCC_PLLCFGR_PLLM;
        if (pllsource != 0) {
            pllvco = (HSE_VALUE / pllm) * ((RCC->PLLCFGR & RCC_PLLCFGR_PLLN) >> 6);
        } else {
            pllvco = (HSI_VALUE / pllm) * ((RCC->PLLCFGR & RCC_PLLCFGR_PLLN) >> 6);
        }
        pllp = (((RCC->PLLCFGR & RCC_PLLCFGR_PLLP) >> 16) + 1) * 2;
        SystemCoreClock = pllvco / pllp;
        break;
    default:    SystemCoreClock = HSI_VALUE; break;
    }

    tmp = AHBPrescTable[((RCC->CFGR & RCC_CFGR_HPRE) >> 4)];
    SystemCoreClock >>= tmp;
}
