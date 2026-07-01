#===----------------------------------------------------------------------===#
#
# Top-level ESP-IDF project file for the Embedded Swift firmware.
#
# Adapted from the Swift open source project's Embedded Swift examples:
#   https://github.com/swiftlang/swift-embedded-examples/blob/main/esp32-led-blink-sdk/CMakeLists.txt
#
# Copyright (c) 2024 Apple Inc. and the Swift project authors.
# Licensed under Apache License v2.0 with Runtime Library Exception.
# See LICENSE-Apache-2.0.txt for license information.
#
#===----------------------------------------------------------------------===#

cmake_minimum_required(VERSION 3.29)

# Pull in the ESP-IDF build system. IDF_PATH is set by the container image.
include($ENV{IDF_PATH}/tools/cmake/project.cmake)

# MINIMAL_BUILD trims the set of IDF components pulled in, keeping the Swift
# build (and the resulting binary) small.
idf_build_set_property(MINIMAL_BUILD ON)

project(swift-app)
