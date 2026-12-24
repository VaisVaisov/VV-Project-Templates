// Blinks a pin and reports each cycle over serial (115200 baud).
// `make sim` checks it in a simulator.
//
// Written in C. If you want C++, just rename this file to main.cpp: it builds
// both ways (keep the `extern "C"` block below).
#include <stdio.h>

#ifdef __cplusplus
extern "C" {
#endif
#include "esp_common.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "gpio.h"
#include "uart.h"

uint32 user_rf_cal_sector_set(void);
void user_init(void);
#ifdef __cplusplus
}
#endif

// The pin that is blinked on @BOARD_NAME@: GPIO2, the on-board LED.
#define LED_PIN 2

// Required by this SDK: the flash sector it may use for RF calibration data.
uint32 user_rf_cal_sector_set(void) { return 1024 - 5; }

static void blink(void *arg) {
    (void)arg;
    PIN_FUNC_SELECT(PERIPHS_IO_MUX_GPIO2_U, FUNC_GPIO2);

    for (unsigned cycle = 1;; ++cycle) {
        GPIO_OUTPUT_SET(LED_PIN, 1);
        vTaskDelay(100 / portTICK_RATE_MS);
        GPIO_OUTPUT_SET(LED_PIN, 0);
        vTaskDelay(100 / portTICK_RATE_MS);

        printf("blink %u\n", cycle);
    }
}

void user_init(void) {
    UART_SetBaudrate(UART0, 115200);
    xTaskCreate(blink, (const signed char *)"blink", 512, NULL, 2, NULL);
}
