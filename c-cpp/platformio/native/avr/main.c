// Blinks a pin and reports each cycle over serial (115200 baud).
// `make sim` checks it in a simulator.
//
// Written in C. If you want C++, just rename this file to main.cpp: it builds
// both ways (keep the `extern "C"` block below).
#include <avr/io.h>
#include <stdint.h>
#include <util/delay.h>

#define BAUD 115200
#include <util/setbaud.h>

// The pin that is blinked on @BOARD_NAME@: PB5.
#define LED_BIT _BV(5)

// The Pro Micro's USB serial needs a USB stack, so the UART pins (USART1) are
// used there; the Nano has a single UART (USART0) wired to its USB chip.
#if defined(__AVR_ATmega32U4__)
#define UBRR_HIGH UBRR1H
#define UBRR_LOW UBRR1L
#define UART_STATUS UCSR1A
#define UART_CONTROL UCSR1B
#define UART_DATA UDR1
#define UART_DOUBLE _BV(U2X1)
#define UART_TX_ENABLE _BV(TXEN1)
#define UART_EMPTY _BV(UDRE1)
#else
#define UBRR_HIGH UBRR0H
#define UBRR_LOW UBRR0L
#define UART_STATUS UCSR0A
#define UART_CONTROL UCSR0B
#define UART_DATA UDR0
#define UART_DOUBLE _BV(U2X0)
#define UART_TX_ENABLE _BV(TXEN0)
#define UART_EMPTY _BV(UDRE0)
#endif

static void uart_init(void) {
    UBRR_HIGH = UBRRH_VALUE;
    UBRR_LOW = UBRRL_VALUE;
#if USE_2X
    UART_STATUS |= UART_DOUBLE;
#endif
    UART_CONTROL = UART_TX_ENABLE;
}

static void uart_print(const char *text) {
    for (; *text; ++text) {
        while (!(UART_STATUS & UART_EMPTY)) {
        }
        UART_DATA = *text;
    }
}

int main(void) {
    DDRB |= LED_BIT;
    uart_init();

    for (uint32_t cycle = 1;; ++cycle) {
        char number[12];
        uint32_t value = cycle;
        uint8_t at = sizeof(number) - 1;
        number[at] = '\0';
        do {
            number[--at] = (char)('0' + value % 10);
            value /= 10;
        } while (value);

        PORTB |= LED_BIT;
        _delay_ms(100);
        PORTB &= (uint8_t)~LED_BIT;
        _delay_ms(100);

        uart_print("blink ");
        uart_print(&number[at]);
        uart_print("\r\n");
    }
}
