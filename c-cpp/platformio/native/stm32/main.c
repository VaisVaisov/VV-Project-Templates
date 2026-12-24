// Blinks a pin and reports each cycle over serial (115200 baud).
// `make sim` checks it in a simulator.
//
// Written in C. If you want C++, just rename this file to main.cpp: it builds
// both ways (keep the `extern "C"` block below).
#include <stdio.h>
#include <string.h>

#if defined(STM32F1)
#include "stm32f1xx_hal.h"
#else
#include "stm32f4xx_hal.h"
#endif

// The LED of @BOARD_NAME@ is on PC13 (lit when the pin is low).
#define LED_PORT GPIOC
#define LED_PIN GPIO_PIN_13

static UART_HandleTypeDef uart; // USART1, TX on PA9

#ifdef __cplusplus
extern "C" {
#endif
void SysTick_Handler(void); // called by the SDK: keep its C name in C++
#ifdef __cplusplus
}
#endif

void SysTick_Handler(void) { HAL_IncTick(); }

static void pins_init(void) {
    __HAL_RCC_GPIOA_CLK_ENABLE();
    __HAL_RCC_GPIOC_CLK_ENABLE();

    GPIO_InitTypeDef led;
    memset(&led, 0, sizeof(led));
    led.Pin = LED_PIN;
    led.Mode = GPIO_MODE_OUTPUT_PP;
    led.Speed = GPIO_SPEED_FREQ_LOW;
    HAL_GPIO_Init(LED_PORT, &led);

    GPIO_InitTypeDef tx;
    memset(&tx, 0, sizeof(tx));
    tx.Pin = GPIO_PIN_9;
    tx.Mode = GPIO_MODE_AF_PP;
    tx.Speed = GPIO_SPEED_FREQ_HIGH;
#if !defined(STM32F1)
    tx.Alternate = GPIO_AF7_USART1;
#endif
    HAL_GPIO_Init(GPIOA, &tx);
}

static void uart_init(void) {
    __HAL_RCC_USART1_CLK_ENABLE();
    uart.Instance = USART1;
    uart.Init.BaudRate = 115200;
    uart.Init.WordLength = UART_WORDLENGTH_8B;
    uart.Init.StopBits = UART_STOPBITS_1;
    uart.Init.Parity = UART_PARITY_NONE;
    uart.Init.Mode = UART_MODE_TX;
    HAL_UART_Init(&uart);
}

int main(void) {
    HAL_Init();
    pins_init();
    uart_init();

    for (unsigned cycle = 1;; ++cycle) {
        HAL_GPIO_WritePin(LED_PORT, LED_PIN, GPIO_PIN_RESET);
        HAL_Delay(100);
        HAL_GPIO_WritePin(LED_PORT, LED_PIN, GPIO_PIN_SET);
        HAL_Delay(100);

        char line[24];
        int length = snprintf(line, sizeof(line), "blink %u\r\n", cycle);
        HAL_UART_Transmit(&uart, (uint8_t *)line, (uint16_t)length, 100);
    }
}
