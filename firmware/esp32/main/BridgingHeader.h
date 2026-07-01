//===----------------------------------------------------------------------===//
//
// C declarations exposed to Swift (ESP32 firmware build).
//
// Adapted from the Swift open source project's Embedded Swift examples.
// Copyright (c) 2024 Apple Inc. and the Swift project authors.
// Licensed under Apache License v2.0 with Runtime Library Exception.
// See LICENSE-Apache-2.0.txt for license information.
//
// With a bridging header, these C declarations are injected into Swift's
// global scope — no `import` is needed on the Swift side.
//
//===----------------------------------------------------------------------===//

#include <stdio.h>

#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/gpio.h"
#include "sdkconfig.h"
