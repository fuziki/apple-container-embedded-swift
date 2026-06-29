// Stub declarations for sourcekit-lsp (host aarch64 clang).
// The actual firmware build uses BridgingHeader.h with the real Pico SDK headers.
// configure.sh patches compile_commands.json to point sourcekit-lsp here instead,
// avoiding the arm-none-eabi-specific header dependencies that the host clang
// cannot process (__unused, hardware/structs/accessctrl.h, etc.).
//
// Keep in sync with the symbols used in Sources/Application/Main.swift.
#pragma once
#include <stdint.h>
#include <stdbool.h>

typedef unsigned int uint;

// From Pico SDK boards/pico.h — actual value depends on PICO_BOARD but the
// onboard LED on stock Pico/Pico2 is GPIO 25.
#define PICO_DEFAULT_LED_PIN 25

void gpio_init(uint gpio);
void gpio_set_dir(uint gpio, bool out);
void gpio_put(uint gpio, bool value);
void sleep_ms(uint32_t ms);
