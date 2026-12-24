#include <Arduino.h>

// Blinks a pin and reports each cycle over serial.
// `make sim` checks both: the text and the pin toggling.

// The pin that is blinked on @BOARD_NAME@.
constexpr uint8_t kLedPin = @LED_PIN@;

// The Pro Micro's "Serial" is its USB port, the simulator reads the UART pins.
#if defined(ARDUINO_AVR_PROMICRO)
#define LOG Serial1
#else
#define LOG Serial
#endif

void setup() {
    pinMode(kLedPin, OUTPUT);
    LOG.begin(115200);
}

void loop() {
    static uint32_t cycle = 0;

    digitalWrite(kLedPin, HIGH);
    delay(100);
    digitalWrite(kLedPin, LOW);
    delay(100);

    LOG.print("blink ");
    LOG.println(++cycle);
}
