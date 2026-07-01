// Exposes the Pico SDK C declarations to Swift via -import-bridging-header.
// (sourcekit-lsp gets a stub version, BridgingHeaderLSP.h — see scripts/configure.sh.)
#pragma once

// __printflike is a BSD/Apple extension. Define it as a no-op so pico/stdio.h
// parses cleanly across environments where it isn't already provided.
#ifndef __printflike
#define __printflike(fmtarg, firstvararg)
#endif

#include "pico/stdlib.h"
