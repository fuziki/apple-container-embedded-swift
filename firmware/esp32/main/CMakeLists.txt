#===----------------------------------------------------------------------===#
#
# ESP-IDF "main" component configuration for the Embedded Swift firmware.
#
# Adapted from the Swift open source project's Embedded Swift examples:
#   https://github.com/swiftlang/swift-embedded-examples/blob/main/esp32-led-blink-sdk/main/CMakeLists.txt
#
# Copyright (c) 2024 Apple Inc. and the Swift project authors.
# Licensed under Apache License v2.0 with Runtime Library Exception.
# See LICENSE-Apache-2.0.txt for license information.
#
# Modifications:
#   - Swift sources live out-of-tree at ../../../Sources/ESP32 (shared repo layout)
#   - Target/module named swift-app / swift_app to match the Pico side
#
#===----------------------------------------------------------------------===#

# Register this component with ESP-IDF. We have no C sources of our own (the
# Swift code is the application), so SRCS points at an empty file. The Swift
# code is added via idf_component_register_swift() below.
if(WIN32)
  set(devnull NUL)
else()
  set(devnull /dev/null)
endif()

idf_component_register(
    SRCS ${devnull}
    PRIV_INCLUDE_DIRS "."
    PRIV_REQUIRES idf_swift esp_driver_gpio
)

# Where the shared Swift sources live, relative to this file.
set(SWIFT_SRC_DIR ${CMAKE_CURRENT_LIST_DIR}/../../../Sources/ESP32)

# idf_component_register_swift() is provided by the 'idf_swift' component
# (espressif/idf_swift, pulled in via idf_component.yml). It wires up the
# Embedded Swift compiler flags, the target triple for the selected chip, and
# the bridging header.
idf_component_register_swift(
    ${COMPONENT_LIB}
    BRIDGING_HEADER ${CMAKE_CURRENT_LIST_DIR}/BridgingHeader.h
    SRCS ${SWIFT_SRC_DIR}/Main.swift ${SWIFT_SRC_DIR}/Led.swift
)
