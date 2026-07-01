// Firmware logic in Embedded Swift, for the RISC-V ESP32 chips (C3 / C6).
//
// The C symbols (gpio_*, vTaskDelay, configTICK_RATE_HZ, ...) come from the
// ESP-IDF SDK via the bridging header (firmware/esp32/main/BridgingHeader.h).
// No `import` is needed: with the bridging header the C declarations are
// injected into the global scope.
//
// Unlike the Pico side (which uses `@main`), the ESP-IDF runtime calls a
// C-style `app_main` after hardware init, so the entry point is a function
// exported with @_cdecl("app_main") rather than a @main type.
//
// Real-time diagnostics in VS Code work because the CMake build emits a
// compile_commands.json entry for the Swift sources; scripts/configure.sh
// links it to the workspace root where sourcekit-lsp looks for it.

@_cdecl("app_main")
func app_main() {
    print("Hello from Embedded Swift on ESP32!")

    // Onboard LED is on GPIO8 for ESP32-C3 / ESP32-C6 DevKits. Change the pin
    // here if your board wires the LED elsewhere.
    let led = Led(gpioPin: 8)
    let blinkDelayMs: UInt32 = 250
    var isOn = false

    while true {
        led.set(isOn)
        isOn.toggle()
        // Convert milliseconds to RTOS ticks.
        vTaskDelay(blinkDelayMs / (1000 / UInt32(configTICK_RATE_HZ)))
    }
}
