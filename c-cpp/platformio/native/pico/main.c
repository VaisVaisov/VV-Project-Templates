// Blinks a pin and reports each cycle over serial (115200 baud).
// `make sim` checks it in a simulator.
//
// Written in C. If you want C++, just rename this file to main.cpp: it builds
// both ways (keep the `extern "C"` block below).
#include <stdio.h>

#include "pico/stdlib.h"

// The LED of @BOARD_NAME@.
#define LED_PIN PICO_DEFAULT_LED_PIN

int main(void) {
    stdio_init_all(); // UART0, TX on GP0
    gpio_init(LED_PIN);
    gpio_set_dir(LED_PIN, GPIO_OUT);

    for (unsigned cycle = 1;; ++cycle) {
        gpio_put(LED_PIN, 1);
        sleep_ms(100);
        gpio_put(LED_PIN, 0);
        sleep_ms(100);

        printf("blink %u\n", cycle);
    }
}
