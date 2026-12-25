// Zero-RAM AOT linker stubs for disabled [features] flags in passport.toml.
//
// The portable MoonBit runtime (src/hostabi/native_ffi.mbt) declares all raw
// device FFI symbols unconditionally, while host_sources.cmake omits the real
// C bridges and BSP drivers for features disabled in passport.toml. Providing
// tiny constant-return stubs here keeps every combination of [features] flags
// linkable with 0 bytes of .bss, heap, driver code, or FreeRTOS task stack.

#include "passport_config.h"

#include <stdint.h>

#if !PASSPORT_FEAT_BATTERY
int32_t ai_passport_battery_soc(void) {
    return -1;
}
#endif

#if !PASSPORT_FEAT_AUDIO
void ai_passport_sound_set_output(int32_t volume, int32_t muted) {
    (void)volume;
    (void)muted;
}

int32_t ai_passport_sound_play(int32_t sound_id, int32_t looping) {
    (void)sound_id;
    (void)looping;
    return -1;
}

void ai_passport_sound_pause(int32_t handle) {
    (void)handle;
}

void ai_passport_sound_resume(int32_t handle) {
    (void)handle;
}

void ai_passport_sound_stop(int32_t handle) {
    (void)handle;
}

int64_t ai_passport_sound_position_us(int32_t handle) {
    (void)handle;
    return -1LL;
}
#endif

#if !PASSPORT_FEAT_MIC
int32_t ai_passport_mic_start(void) {
    return 0;
}

int32_t ai_passport_mic_status(void) {
    return 0;
}

void ai_passport_mic_stop(void) {}

int32_t ai_passport_mic_read(int32_t *out, int32_t capacity) {
    (void)out;
    (void)capacity;
    return -1;
}

int32_t ai_passport_mic_dropped_samples(void) {
    return 0;
}
#endif

#if !PASSPORT_FEAT_POWER
int32_t ai_passport_power_request(int32_t wake_after_ms) {
    (void)wake_after_ms;
    return 0;
}

int32_t ai_passport_power_wake_reason(void) {
    return 0;
}
#endif

typedef int ai_passport_feature_stubs_nonempty_tu;
