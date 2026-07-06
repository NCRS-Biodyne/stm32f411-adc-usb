/**
 ******************************************************************************
 * @file      startup_stm32f411xe.s
 * @brief     STM32F411xE startup: vector table, reset handler, default ISRs.
 ******************************************************************************
 */
  .syntax unified
  .cpu cortex-m4
  .fpu softvfp
  .thumb

.global  g_pfnVectors
.global  Default_Handler

.word  _sidata
.word  _sdata
.word  _edata
.word  _sbss
.word  _ebss

  .section  .text.Reset_Handler
  .weak  Reset_Handler
  .type  Reset_Handler, %function
Reset_Handler:
  ldr   sp, =_estack          /* set stack pointer */

/* Copy .data from FLASH to RAM. */
  ldr   r0, =_sdata
  ldr   r1, =_edata
  ldr   r2, =_sidata
  movs  r3, #0
  b     LoopCopyDataInit
CopyDataInit:
  ldr   r4, [r2, r3]
  str   r4, [r0, r3]
  adds  r3, r3, #4
LoopCopyDataInit:
  adds  r4, r0, r3
  cmp   r4, r1
  bcc   CopyDataInit

/* Zero-fill .bss. */
  ldr   r2, =_sbss
  ldr   r4, =_ebss
  movs  r3, #0
  b     LoopFillZerobss
FillZerobss:
  str   r3, [r2]
  adds  r2, r2, #4
LoopFillZerobss:
  cmp   r2, r4
  bcc   FillZerobss

/* Call the clock system intitialization function. */
  bl    SystemInit
/* Call static constructors. */
  bl    __libc_init_array
/* Call the application's entry point. */
  bl    main
  bx    lr
.size  Reset_Handler, .-Reset_Handler

  .section  .text.Default_Handler,"ax",%progbits
Default_Handler:
Infinite_Loop:
  b     Infinite_Loop
  .size  Default_Handler, .-Default_Handler

/******************************************************************************
* The vector table.
******************************************************************************/
  .section  .isr_vector,"a",%progbits
  .type  g_pfnVectors, %object
  .size  g_pfnVectors, .-g_pfnVectors

g_pfnVectors:
  .word  _estack
  .word  Reset_Handler
  .word  NMI_Handler
  .word  HardFault_Handler
  .word  MemManage_Handler
  .word  BusFault_Handler
  .word  UsageFault_Handler
  .word  0
  .word  0
  .word  0
  .word  0
  .word  SVC_Handler
  .word  DebugMon_Handler
  .word  0
  .word  PendSV_Handler
  .word  SysTick_Handler

  /* External Interrupts */
  .word  WWDG_IRQHandler
  .word  PVD_IRQHandler
  .word  TAMP_STAMP_IRQHandler
  .word  RTC_WKUP_IRQHandler
  .word  FLASH_IRQHandler
  .word  RCC_IRQHandler
  .word  EXTI0_IRQHandler
  .word  EXTI1_IRQHandler
  .word  EXTI2_IRQHandler
  .word  EXTI3_IRQHandler
  .word  EXTI4_IRQHandler
  .word  DMA1_Stream0_IRQHandler
  .word  DMA1_Stream1_IRQHandler
  .word  DMA1_Stream2_IRQHandler
  .word  DMA1_Stream3_IRQHandler
  .word  DMA1_Stream4_IRQHandler
  .word  DMA1_Stream5_IRQHandler
  .word  DMA1_Stream6_IRQHandler
  .word  ADC_IRQHandler
  .word  0
  .word  0
  .word  0
  .word  0
  .word  EXTI9_5_IRQHandler
  .word  TIM1_BRK_TIM9_IRQHandler
  .word  TIM1_UP_TIM10_IRQHandler
  .word  TIM1_TRG_COM_TIM11_IRQHandler
  .word  TIM1_CC_IRQHandler
  .word  TIM2_IRQHandler
  .word  TIM3_IRQHandler
  .word  TIM4_IRQHandler
  .word  I2C1_EV_IRQHandler
  .word  I2C1_ER_IRQHandler
  .word  I2C2_EV_IRQHandler
  .word  I2C2_ER_IRQHandler
  .word  SPI1_IRQHandler
  .word  SPI2_IRQHandler
  .word  USART1_IRQHandler
  .word  USART2_IRQHandler
  .word  0
  .word  EXTI15_10_IRQHandler
  .word  RTC_Alarm_IRQHandler
  .word  OTG_FS_WKUP_IRQHandler
  .word  0
  .word  0
  .word  0
  .word  0
  .word  DMA1_Stream7_IRQHandler
  .word  0
  .word  SDIO_IRQHandler
  .word  TIM5_IRQHandler
  .word  SPI3_IRQHandler
  .word  0
  .word  0
  .word  0
  .word  0
  .word  DMA2_Stream0_IRQHandler
  .word  DMA2_Stream1_IRQHandler
  .word  DMA2_Stream2_IRQHandler
  .word  DMA2_Stream3_IRQHandler
  .word  DMA2_Stream4_IRQHandler
  .word  0
  .word  0
  .word  0
  .word  0
  .word  0
  .word  0
  .word  OTG_FS_IRQHandler
  .word  DMA2_Stream5_IRQHandler
  .word  DMA2_Stream6_IRQHandler
  .word  DMA2_Stream7_IRQHandler
  .word  USART6_IRQHandler
  .word  I2C3_EV_IRQHandler
  .word  I2C3_ER_IRQHandler
  .word  0
  .word  0
  .word  0
  .word  0
  .word  0
  .word  0
  .word  0
  .word  SPI4_IRQHandler
  .word  SPI5_IRQHandler

/******************************************************************************
* Weak aliases for each interrupt handler to Default_Handler.
******************************************************************************/
  .macro IRQ handler
  .weak \handler
  .thumb_set \handler, Default_Handler
  .endm

  IRQ NMI_Handler
  IRQ HardFault_Handler
  IRQ MemManage_Handler
  IRQ BusFault_Handler
  IRQ UsageFault_Handler
  IRQ SVC_Handler
  IRQ DebugMon_Handler
  IRQ PendSV_Handler
  IRQ SysTick_Handler
  IRQ WWDG_IRQHandler
  IRQ PVD_IRQHandler
  IRQ TAMP_STAMP_IRQHandler
  IRQ RTC_WKUP_IRQHandler
  IRQ FLASH_IRQHandler
  IRQ RCC_IRQHandler
  IRQ EXTI0_IRQHandler
  IRQ EXTI1_IRQHandler
  IRQ EXTI2_IRQHandler
  IRQ EXTI3_IRQHandler
  IRQ EXTI4_IRQHandler
  IRQ DMA1_Stream0_IRQHandler
  IRQ DMA1_Stream1_IRQHandler
  IRQ DMA1_Stream2_IRQHandler
  IRQ DMA1_Stream3_IRQHandler
  IRQ DMA1_Stream4_IRQHandler
  IRQ DMA1_Stream5_IRQHandler
  IRQ DMA1_Stream6_IRQHandler
  IRQ ADC_IRQHandler
  IRQ EXTI9_5_IRQHandler
  IRQ TIM1_BRK_TIM9_IRQHandler
  IRQ TIM1_UP_TIM10_IRQHandler
  IRQ TIM1_TRG_COM_TIM11_IRQHandler
  IRQ TIM1_CC_IRQHandler
  IRQ TIM2_IRQHandler
  IRQ TIM3_IRQHandler
  IRQ TIM4_IRQHandler
  IRQ I2C1_EV_IRQHandler
  IRQ I2C1_ER_IRQHandler
  IRQ I2C2_EV_IRQHandler
  IRQ I2C2_ER_IRQHandler
  IRQ SPI1_IRQHandler
  IRQ SPI2_IRQHandler
  IRQ USART1_IRQHandler
  IRQ USART2_IRQHandler
  IRQ EXTI15_10_IRQHandler
  IRQ RTC_Alarm_IRQHandler
  IRQ OTG_FS_WKUP_IRQHandler
  IRQ DMA1_Stream7_IRQHandler
  IRQ SDIO_IRQHandler
  IRQ TIM5_IRQHandler
  IRQ SPI3_IRQHandler
  IRQ DMA2_Stream0_IRQHandler
  IRQ DMA2_Stream1_IRQHandler
  IRQ DMA2_Stream2_IRQHandler
  IRQ DMA2_Stream3_IRQHandler
  IRQ DMA2_Stream4_IRQHandler
  IRQ OTG_FS_IRQHandler
  IRQ DMA2_Stream5_IRQHandler
  IRQ DMA2_Stream6_IRQHandler
  IRQ DMA2_Stream7_IRQHandler
  IRQ USART6_IRQHandler
  IRQ I2C3_EV_IRQHandler
  IRQ I2C3_ER_IRQHandler
  IRQ SPI4_IRQHandler
  IRQ SPI5_IRQHandler
