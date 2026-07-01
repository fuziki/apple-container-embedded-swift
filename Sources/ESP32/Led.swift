// A tiny wrapper around the ESP-IDF GPIO C API.
//
// The functions called here (gpio_reset_pin, gpio_set_direction, gpio_set_level
// and the gpio_num_t / gpio_mode_t types) are not defined in Swift — they come
// from the ESP-IDF "driver/gpio.h" header via the bridging header.

struct Led {
    let pin: gpio_num_t

    init(gpioPin: Int32) {
        self.pin = gpio_num_t(rawValue: gpioPin)
        gpio_reset_pin(pin)
        gpio_set_direction(pin, GPIO_MODE_OUTPUT)
    }

    func set(_ on: Bool) {
        gpio_set_level(pin, on ? 1 : 0)
    }
}
