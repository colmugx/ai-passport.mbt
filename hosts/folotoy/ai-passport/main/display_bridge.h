#pragma once

#include <stdint.h>
#include "esp_err.h"

esp_err_t ai_passport_display_init(void);
void ai_passport_display_present_rgb565(const uint16_t *pixels, int32_t width, int32_t height);
int64_t ai_passport_display_last_present_us(void);
int32_t ai_passport_display_backlight_level(void);
void ai_passport_display_set_backlight(int32_t level);
