// Not part of the app: writes the synth's sound to a raw file (32-bit float,
// stereo, 48 kHz) so it can be measured without a phone's speaker.
//   render_sound OUT EARPHONES(0/1)
// 0-20 s a spin slowing from 120 rad/s to a stop at 18 s, 20-22 s four taps,
// 22-24 s a finger rubbing at 60 rad/s, then the hand over it.
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <vector>

#include "toy_synth.h"

int main(int argc, char **argv) {
    if (argc < 3) return 1;
    constexpr int kRate = 48000, kBlock = 256;
    feel::ToySynth synth;
    synth.prepare(kRate);
    synth.setOutput(std::atoi(argv[2]) ? feel::kEarphones : feel::kSpeaker);
    std::vector<float> all;
    std::vector<float> block(2 * kBlock);
    int tapped = 0;
    const auto began = std::chrono::steady_clock::now();
    for (int at = 0; at < 26 * kRate; at += kBlock) {
        const float t = static_cast<float>(at) / kRate;
        feel::Motion motion;
        if (t < 20) motion.speed = std::max(0.0f, 120.0f * (1.0f - t / 18.0f));
        if (t > 22) motion.speed = 60;
        if (t > 22 && t < 24) motion.rub = 0.8f;
        if (t > 24.5f) motion.hush = 1;
        if (t > 20 + tapped * 0.5f && tapped < 4) synth.strike(0.25f * static_cast<float>(++tapped), 0);
        synth.render(block.data(), kBlock, motion);
        all.insert(all.end(), block.begin(), block.end());
    }
    const double took = std::chrono::duration<double>(std::chrono::steady_clock::now() - began).count();
    std::printf("one core busy %.1f%%\n", took / 26.0 * 100.0);
    FILE *file = std::fopen(argv[1], "wb");
    if (!file) return 1;
    std::fwrite(all.data(), sizeof(float), all.size(), file);
    return std::fclose(file);
}
