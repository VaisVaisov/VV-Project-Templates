// Blinks a pin and reports each cycle over serial (115200 baud).
// `make sim` checks it in a simulator.
//
// Written in C. If you want C++, just rename this file to main.cpp: it builds
// both ways (keep the `extern "C"` block below).
#include <stdio.h>

#include "driver/gpio.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"

// The pin that is blinked on @BOARD_NAME@.
#define LED_PIN ((gpio_num_t)@LED_PIN@)

#ifdef __cplusplus
extern "C" {
#endif
void app_main(void); // called by the SDK: keep its C name in C++
#ifdef __cplusplus
}
#endif

void app_main(void) {
    gpio_reset_pin(LED_PIN);
    gpio_set_direction(LED_PIN, GPIO_MODE_OUTPUT);

    for (unsigned cycle = 1;; ++cycle) {
        gpio_set_level(LED_PIN, 1);
        vTaskDelay(pdMS_TO_TICKS(100));
        gpio_set_level(LED_PIN, 0);
        vTaskDelay(pdMS_TO_TICKS(100));

        printf("blink %u\n", cycle);
    }
}
