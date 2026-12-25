#include "battery_bridge.h"

#include <stdatomic.h>
#include <stdbool.h>

#include "bsp_battery.h"
#include "esp_err.h"
#include "esp_log.h"

static const char *TAG = "battery_bridge";
static atomic_int_fast32_t s_soc = -1;
static bool s_initialized = false;
static bool s_reading_valid = false;

void ai_passport_battery_bridge_init(void) {
    if (s_initialized) {
        return;
    }
    s_initialized = true;
    const esp_err_t err = bsp_battery_init();
    if (err != ESP_OK) {
        ESP_LOGE(TAG, "Battery gauge unavailable (%s); HUD will show --%%",
                 esp_err_to_name(err));
    }
}

void ai_passport_battery_bridge_poll(void) {
    if (!s_initialized) {
        return;
    }
    const int soc = bsp_battery_soc();
    if (soc >= 0 && soc <= 100) {
        if (!s_reading_valid) {
            ESP_LOGI(TAG, "Battery gauge ready, SOC=%d mV=%d",
                     soc, bsp_battery_mv());
        }
        s_reading_valid = true;
        atomic_store(&s_soc, soc);
    } else {
        if (s_reading_valid) {
            ESP_LOGW(TAG, "CW2017 SOC read failed (%d); HUD shows --%%", soc);
        }
        s_reading_valid = false;
        atomic_store(&s_soc, -1);
    }
}

int32_t ai_passport_battery_soc(void) {
    return (int32_t)atomic_load(&s_soc);
}
