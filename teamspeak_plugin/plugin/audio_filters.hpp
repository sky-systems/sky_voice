#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>

namespace sky {
struct AudioFilter {
    float input;
    float previous;
    float lowCut;
    float smoothing;
    float limiter;
    float phaseStep = 0.0f;
    float modulationMix = 0.0f;
};

inline constexpr float fullCycle = 6.28318530718f;
inline constexpr float samplesPerSecond = 48000.0f;

struct AudioFilterState {
    float previous = 0.0f;
    float low = 0.0f;
    float shaped = 0.0f;
    float phase = 0.0f;
    bool initialized = false;
};

// Keep these profile IDs aligned with server/teamspeak/profiles.lua.
inline constexpr std::array<AudioFilter, 6> audioFilters{{
    {1.0f, 0.0f, 0.0f, 1.0f, 32768.0f},       // Clean
    {1.5f, -0.6f, 0.0f, 1.0f, 12500.0f},      // Radio
    {0.7f, 0.3f, 0.0f, 1.0f, 32768.0f},       // Speaker
    {0.95f, 0.0f, 0.035f, 0.35f, 32768.0f},  // Telephone
    {1.65f, -0.15f, 0.014f, 0.55f, 17500.0f}, // Public address
    {0.85f, 0.0f, 0.0f, 0.075f, 32768.0f}     // Muffled
}};

inline void mixAudioChannel(short* samples, int count, int stride, float gain, const AudioFilter* profile,
                            AudioFilterState* history = nullptr) {
    if (count <= 0) return;
    if (!profile) {
        for (int sample = 0; sample < count; ++sample) {
            auto& current = samples[sample * stride];
            current = static_cast<short>(std::clamp(current * gain, -32768.0f, 32767.0f));
        }
        return;
    }

    const auto& filter = *profile;
    AudioFilterState local;
    auto& state = history ? *history : local;
    if (!state.initialized) {
        state.previous = samples[0];
        const float initial = state.previous * (filter.input + filter.previous) * (1.0f - filter.modulationMix);
        state.low = filter.lowCut > 0.0f ? initial : 0.0f;
        state.shaped = initial - state.low;
        state.initialized = true;
    }

    for (int sample = 0; sample < count; ++sample) {
        auto& current = samples[sample * stride];
        float value = current * filter.input + state.previous * filter.previous;
        if (filter.modulationMix > 0.0f) {
            value *= 1.0f - filter.modulationMix + filter.modulationMix * std::sin(state.phase);
            state.phase += filter.phaseStep;
            if (state.phase >= fullCycle) state.phase -= fullCycle;
        }
        state.low += filter.lowCut * (value - state.low);
        state.shaped += filter.smoothing * (value - state.low - state.shaped);
        state.previous = current;
        const float limited = std::clamp(state.shaped, -filter.limiter, filter.limiter);
        current = static_cast<short>(std::clamp(limited * gain, -32768.0f, 32767.0f));
    }
}
} // namespace sky
