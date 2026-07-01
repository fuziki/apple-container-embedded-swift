// Firmware logic in Embedded Swift.
//
// The C symbols (PICO_DEFAULT_LED_PIN, gpio_*, sleep_ms) come from the Pico
// SDK via the bridging header (firmware/BridgingHeader.h). No `import` is
// needed: with the bridging header the C declarations are injected into the
// global scope.
//
// @main makes the compiler emit a C-callable `main` symbol that the Pico SDK
// runtime (crt0) calls after hardware init. Requires -parse-as-library.
//
// Real-time diagnostics in VS Code work because the CMake build emits a
// compile_commands.json entry for this file that includes the exact swiftc
// flags (target triple, -import-bridging-header, all -Xcc -I include paths).
// sourcekit-lsp reads that and type-checks this file against the stub bridging
// header (firmware/BridgingHeaderLSP.h).
//
// NOTE: run the "Configure (CMake)" task once before expecting full diagnostics,
// otherwise sourcekit-lsp has no compile_commands.json and the C calls show as
// unresolved.

@main
struct MainApp {
    static func main() {
        let led = UInt32(PICO_DEFAULT_LED_PIN)
        gpio_init(led)
        gpio_set_dir(led, true)
        while true {
            gpio_put(led, true)
            sleep_ms(250)
            gpio_put(led, false)
            sleep_ms(250)
        }
    }
}
