#pragma once

/*
 * AOT Host feature & display configuration.
 * When built via `passport build --host folotoy-ai-passport`, the CLI generates
 * `generated/passport_config.h` from `passport.toml`. Standalone C host tests
 * fall back to the defaults below.
 */
#if defined(__has_include)
#if __has_include("generated/passport_config.h")
#include "generated/passport_config.h"
#endif
#endif

#ifndef PASSPORT_FEAT_BUTTONS
#define PASSPORT_FEAT_BUTTONS 1
#endif

#ifndef PASSPORT_FEAT_AUDIO
#define PASSPORT_FEAT_AUDIO 1
#endif

#ifndef PASSPORT_FEAT_MIC
#define PASSPORT_FEAT_MIC 1
#endif

#ifndef PASSPORT_FEAT_BATTERY
#define PASSPORT_FEAT_BATTERY 1
#endif

#ifndef PASSPORT_FEAT_POWER
#define PASSPORT_FEAT_POWER 1
#endif

#ifndef PASSPORT_LOGICAL_W
#define PASSPORT_LOGICAL_W 240
#endif

#ifndef PASSPORT_LOGICAL_H
#define PASSPORT_LOGICAL_H 320
#endif

#ifndef PASSPORT_DISPLAY_SCALE
#define PASSPORT_DISPLAY_SCALE 1
#endif

#ifndef PASSPORT_DISPLAY_STRIP_MODE
#define PASSPORT_DISPLAY_STRIP_MODE 0
#endif
