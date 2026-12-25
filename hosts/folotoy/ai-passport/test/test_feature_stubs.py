"""Host-side verification of zero-RAM AOT feature stubs for ESP32 firmware.

Compiles main/feature_stubs.c across all 16 combinations of
(PASSPORT_FEAT_AUDIO, PASSPORT_FEAT_MIC, PASSPORT_FEAT_BATTERY,
PASSPORT_FEAT_POWER) under strict warnings (-Wall -Wextra -Werror -Wpedantic)
and verifies that when all four optional features are disabled, every FFI
symbol referenced by MoonBit resolves and returns its documented unavailable
wire code.
"""

import itertools
import subprocess
import tempfile
import unittest
from pathlib import Path

HOST_ROOT = Path(__file__).resolve().parent.parent
MAIN_DIR = HOST_ROOT / "main"
STUBS_C = MAIN_DIR / "feature_stubs.c"

HARNESS_C = r"""
#include <assert.h>
#include <stdint.h>

extern int32_t ai_passport_battery_soc(void);
extern void ai_passport_sound_set_output(int32_t volume, int32_t muted);
extern int32_t ai_passport_sound_play(int32_t sound_id, int32_t looping);
extern void ai_passport_sound_pause(int32_t handle);
extern void ai_passport_sound_resume(int32_t handle);
extern void ai_passport_sound_stop(int32_t handle);
extern int64_t ai_passport_sound_position_us(int32_t handle);
extern int32_t ai_passport_mic_start(void);
extern int32_t ai_passport_mic_status(void);
extern void ai_passport_mic_stop(void);
extern int32_t ai_passport_mic_read(int32_t *out, int32_t capacity);
extern int32_t ai_passport_mic_dropped_samples(void);
extern int32_t ai_passport_power_request(int32_t wake_after_ms);
extern int32_t ai_passport_power_wake_reason(void);

int main(void) {
    assert(ai_passport_battery_soc() == -1);

    ai_passport_sound_set_output(50, 0);
    assert(ai_passport_sound_play(0, 0) == -1);
    ai_passport_sound_pause(1);
    ai_passport_sound_resume(1);
    ai_passport_sound_stop(1);
    assert(ai_passport_sound_position_us(1) == -1LL);

    assert(ai_passport_mic_start() == 0);
    assert(ai_passport_mic_status() == 0);
    ai_passport_mic_stop();
    int32_t sample = 0;
    assert(ai_passport_mic_read(&sample, 1) == -1);
    assert(ai_passport_mic_dropped_samples() == 0);

    assert(ai_passport_power_request(-1) == 0);
    assert(ai_passport_power_wake_reason() == 0);
    return 0;
}
"""


class FeatureStubsTests(unittest.TestCase):
    def test_all_feature_flag_combinations_compile_cleanly(self):
        with tempfile.TemporaryDirectory() as tmp:
            obj = Path(tmp) / "feature_stubs.o"
            for audio, mic, battery, power in itertools.product((0, 1), repeat=4):
                cmd = [
                    "cc",
                    "-std=c11",
                    "-Wall",
                    "-Wextra",
                    "-Werror",
                    "-Wpedantic",
                    f"-I{MAIN_DIR}",
                    f"-DPASSPORT_FEAT_AUDIO={audio}",
                    f"-DPASSPORT_FEAT_MIC={mic}",
                    f"-DPASSPORT_FEAT_BATTERY={battery}",
                    f"-DPASSPORT_FEAT_POWER={power}",
                    "-c",
                    str(STUBS_C),
                    "-o",
                    str(obj),
                ]
                proc = subprocess.run(cmd, capture_output=True, text=True)
                self.assertEqual(
                    proc.returncode,
                    0,
                    f"compile failed for (audio={audio}, mic={mic}, "
                    f"battery={battery}, power={power}):\n{proc.stderr}",
                )

    def test_all_disabled_stubs_link_and_return_unavailable_codes(self):
        with tempfile.TemporaryDirectory() as tmp:
            harness = Path(tmp) / "harness.c"
            binary = Path(tmp) / "test_stubs"
            harness.write_text(HARNESS_C)
            cmd = [
                "cc",
                "-std=c11",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-Wpedantic",
                f"-I{MAIN_DIR}",
                "-DPASSPORT_FEAT_AUDIO=0",
                "-DPASSPORT_FEAT_MIC=0",
                "-DPASSPORT_FEAT_BATTERY=0",
                "-DPASSPORT_FEAT_POWER=0",
                str(STUBS_C),
                str(harness),
                "-o",
                str(binary),
            ]
            proc = subprocess.run(cmd, capture_output=True, text=True)
            self.assertEqual(proc.returncode, 0, proc.stderr)
            run = subprocess.run([str(binary)], capture_output=True, text=True)
            self.assertEqual(run.returncode, 0, run.stderr)


if __name__ == "__main__":
    unittest.main()
