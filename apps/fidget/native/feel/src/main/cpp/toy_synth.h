// The toys' sound, made live from their physics. No recordings and no loops.
//   air      soft wind from the arms; each ear hears them pass at its own moment
//   hiss     the bearing at speed: 4-12 kHz, about 30 dB quieter near the end
//   ticks    single balls you can hear once it is slow
//   rub      a finger dragging on moving metal
//   strikes  taps, grabs and rattles ringing the body (its material's own notes)
//   pops     soft rubber snapping through, each with its own note
// Plain C++ without Android, so tools/render_sound.cpp can measure it.
#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>

namespace feel {

constexpr float kTau = 6.2831853f;
constexpr int kModes = 4;

// How one material sounds. Levels are 0..1.
struct Voice {
    std::array<float, kModes> hertz{2350, 4180, 6900, 9800};
    float ring = 0.16f;    // seconds until the lowest note has faded
    float bright = 0.7f;   // share of the high notes
    float hiss = 0.5f;
    float air = 0.5f;
    float ticks = 0.5f;
    float thud = 1.0f;     // the low bump under a strike
};

// What the toy is doing right now.
struct Motion {
    float speed = 0;  // rad/s, either way
    float load = 1;   // on the bearing, in g
    float rub = 0;    // finger against moving metal, 0..1
    float hush = 0;   // a hand over the toy, 0..1
};

enum Output { kSpeaker = 0, kEarphones = 1 };

class Noise {
public:
    explicit Noise(uint32_t seed) : state_(seed) {}
    float next() {
        state_ ^= state_ << 13;
        state_ ^= state_ >> 17;
        state_ ^= state_ << 5;
        return static_cast<float>(static_cast<int32_t>(state_)) / 2147483648.0f;
    }
    float unit() { return next() * 0.5f + 0.5f; }

private:
    uint32_t state_;
};

// A state-variable filter: steady while its frequency moves.
class Filter {
public:
    void set(float hertz, float q, float rate) {
        g_ = std::tan(3.14159265f * std::min(hertz, rate * 0.45f) / rate);
        k_ = 1.0f / q;
        a_ = 1.0f / (1.0f + g_ * (g_ + k_));
    }
    void run(float in) {
        const float high = in - s2_;
        band_ = a_ * (s1_ + g_ * high);
        low_ = s2_ + g_ * band_;
        s1_ = 2.0f * band_ - s1_;
        s2_ = 2.0f * low_ - s2_;
    }
    float band() const { return band_ * k_; }
    float low() const { return low_; }

private:
    float g_ = 0.1f, k_ = 1, a_ = 1, s1_ = 0, s2_ = 0, band_ = 0, low_ = 0;
};

// One ringing note of the body: a decaying sine that strikes add to.
class Mode {
public:
    void set(float hertz, float seconds, float rate) {
        const float radius = std::exp(-6.9f / (seconds * rate));
        const float turn = kTau * std::min(hertz, rate * 0.45f) / rate;
        cos_ = radius * std::cos(turn);
        sin_ = radius * std::sin(turn);
    }
    void strike(float level) { x_ += level; }
    float next() {
        const float x = x_ * cos_ - y_ * sin_;
        y_ = x_ * sin_ + y_ * cos_;
        x_ = std::fabs(x) + std::fabs(y_) < 1e-7f ? 0.0f : x;  // no slow denormals
        return y_;
    }

private:
    float cos_ = 0, sin_ = 0, x_ = 0, y_ = 0;
};

// A rubber dome that has just snapped: its note starts sharp and settles within
// a few milliseconds, two higher ones die sooner, and the air it moved puffs.
struct Pop {
    float level = 0;    // 0..1
    float pan = 0;      // -1 left, 1 right
    float hertz = 550;
    float ring = 0.011f;  // seconds until the note has fallen to a third
};

class PopVoice {
public:
    void start(const Pop &pop, float rate) {
        level_ = std::clamp(pop.level, 0.0f, 1.0f);
        turn_ = kTau * std::clamp(pop.hertz, 60.0f, 4000.0f) / rate;
        const float ring = std::clamp(pop.ring, 0.002f, 0.5f) * rate;
        fall_[0] = std::exp(-1.0f / ring);
        fall_[1] = std::exp(-1.0f / (ring * 0.55f));
        fall_[2] = std::exp(-1.0f / (ring * 0.30f));
        settle_ = std::exp(-1.0f / (0.004f * rate));
        air_fall_ = std::exp(-1.0f / (0.006f * rate));
        rise_step_ = 1.0f / (0.0006f * rate);
        env_ = {1.0f, 0.55f, 0.30f + 0.25f * level_};
        phase_ = {0, 0, 0};
        sharp_ = 0.45f;
        air_ = 1.0f;
        rise_ = 0;
        low_ = 0;
        const float pan01 = std::clamp(pop.pan, -1.0f, 1.0f);
        left = 1.0f - 0.45f * pan01;
        right = 1.0f + 0.45f * pan01;
    }

    bool busy() const { return level_ > 0; }

    float next(float noise) {
        static constexpr float kRatio[3] = {1.0f, 2.3f, 4.1f};
        rise_ = std::min(1.0f, rise_ + rise_step_);
        float sum = 0;
        for (int i = 0; i < 3; i++) {
            phase_[i] += turn_ * kRatio[i] * (1.0f + sharp_);
            if (phase_[i] > kTau) phase_[i] -= kTau;
            sum += std::sin(phase_[i]) * env_[i];
            env_[i] *= fall_[i];
        }
        sharp_ *= settle_;
        low_ += (noise - low_) * 0.22f;
        sum += low_ * air_ * 0.55f;
        air_ *= air_fall_;
        const float out = sum * level_ * rise_ * 0.30f;
        if (env_[0] < 0.001f) level_ = 0;
        return out;
    }

    float left = 1, right = 1;

private:
    std::array<float, 3> env_{}, fall_{}, phase_{};
    float level_ = 0, turn_ = 0, settle_ = 0, air_fall_ = 0, rise_step_ = 1;
    float sharp_ = 0, air_ = 0, rise_ = 0, low_ = 0;
};

class ToySynth {
public:
    void prepare(float rate) {
        rate_ = rate;
        fade_in_ = 0;  // a new output (earphones in or out) always starts softly
        quick_ = glide(0.012f);
        side_ = glide(0.001f);  // a click is over in 20 ms, so its side must be right at once
        slow_ = glide(0.25f);
        opening_ = glide(0.6f);
        ear_.fill(0);
        setVoice(voice_);
    }

    void setVoice(const Voice &voice) {
        voice_ = voice;
        for (int i = 0; i < kModes; i++) {
            const float ring = voice.ring / (1.0f + 0.7f * i);
            modes_[i].set(voice.hertz[i], ring, rate_);
        }
    }

    void setOutput(Output output) { output_ = output; }

    // Strength 0..1, pan -1 left to 1 right. A light touch is duller, not only quieter, as on metal.
    void strike(float strength, float pan) {
        pan_to_ = std::clamp(pan, -1.0f, 1.0f);
        const float hit = std::clamp(strength, 0.0f, 1.0f);
        for (int i = 0; i < kModes; i++) {
            const float high = i == 0 ? 1.0f : voice_.bright * std::pow(0.25f + 0.65f * hit, static_cast<float>(i));
            modes_[i].strike(0.2f * hit * high / (1.0f + 0.35f * i));
        }
        thud_ = std::max(thud_, hit);
    }

    // The oldest voice makes room when all are busy.
    void pop(const Pop &pop) {
        pops_[next_pop_].start(pop, rate_);
        next_pop_ = (next_pop_ + 1) % pops_.size();
    }

    // Stereo, interleaved.
    void render(float *out, int frames, const Motion &to) {
        const float speed_to = std::fabs(to.speed);
        const float fast = std::min(speed_ / 100.0f, 1.8f);
        air_left_.set(170.0f + 520.0f * fast, 0.75f, rate_);
        air_right_.set(178.0f + 505.0f * fast, 0.75f, rate_);
        hiss_low_.set(4600.0f + 900.0f * fast, 0.8f, rate_);
        hiss_high_.set(8800.0f + 1200.0f * fast, 0.9f, rate_);
        rub_filter_.set(1300.0f + 1500.0f * fast, 0.9f, rate_);
        thud_filter_.set(210.0f, 0.8f, rate_);
        const bool ears = output_ == kEarphones;
        // Earphones sit right at the ear, so their highs are kept gentler than the speaker's.
        const float air_gain = voice_.air * 0.60f;
        const float hiss_gain = voice_.hiss * (ears ? 0.095f : 0.24f);
        const float width = ears ? 1.0f : 0.45f;
        const float thud_fade = std::exp(-1.0f / (0.018f * rate_));

        for (int i = 0; i < frames; i++) {
            speed_ += (speed_to - speed_) * quick_;
            load_ += (to.load - load_) * quick_;
            rub_ += (to.rub - rub_) * quick_;
            hush_ += (to.hush - hush_) * slow_ * 4.0f;
            fade_in_ += (1.0f - fade_in_) * opening_;
            const float quick = speed_ * 0.01f;

            // Three arms: three passes a turn. Far apart when slow, one breath when fast.
            pass_ += 3.0f * speed_ / rate_;
            if (pass_ > kTau) pass_ -= kTau;
            const float sway = 0.75f / (1.0f + quick * quick * 6.0f) * width;
            const float wind = air_gain * std::pow(std::min(quick, 1.8f), 1.4f);
            const float shared = noise_.next();
            air_left_.run(shared * (1.0f - 0.7f * width) + noise_.next() * 0.7f * width);
            air_right_.run(shared * (1.0f - 0.7f * width) + noise_.next() * 0.7f * width);
            float left = air_left_.band() * wind * (1.0f + sway * std::sin(pass_));
            float right = air_right_.band() * wind * (1.0f + sway * std::sin(pass_ + 2.4f));

            // The bearing. Breath is a slow random drift, so it never sounds looped.
            breath_ += (noise_.next() - breath_) * slow_ * 0.4f;
            const float grain = noise_.next();
            hiss_low_.run(grain);
            hiss_high_.run(grain);
            const float level = std::pow(quick, 1.35f) / (1.0f + 0.35f * quick);
            float middle = (hiss_low_.band() + 0.55f * hiss_high_.band()) * level * hiss_gain *
                           (0.65f + 0.35f * std::min(load_, 3.0f)) * (1.0f + 6.0f * breath_);

            // Balls: about 3.5 pass a turn. Single ticks while slow, lost in the hiss when fast.
            const float ticks_a_second = 3.5f * speed_ / kTau;
            if (speed_ > 0.05f && speed_ < 30.0f && noise_.unit() * rate_ < ticks_a_second) {
                const float size = noise_.unit();
                const float near = 1.0f - speed_ / 30.0f;
                const float tick = voice_.ticks * 0.05f * (0.2f + size * size) * near * std::min(1.0f, speed_ * 0.5f + 0.2f);
                modes_[1].strike(tick);
                modes_[2].strike(tick * voice_.bright);
                modes_[3].strike(tick * voice_.bright * 0.7f);
            }

            rub_filter_.run(noise_.next());
            middle += rub_filter_.band() * rub_ * 0.20f;

            thud_filter_.run(noise_.next() * thud_);
            thud_ *= thud_fade;
            middle += thud_filter_.low() * 0.55f * voice_.thud;

            float body = 0;
            for (auto &mode : modes_) body += mode.next();
            pan_ += (pan_to_ * (ears ? 0.55f : 0.3f) - pan_) * side_;

            left += middle + body * (1.0f - pan_);
            right += middle + body * (1.0f + pan_);
            for (auto &pop : pops_) {
                if (!pop.busy()) continue;
                const float sound = pop.next(noise_.next());
                left += sound * pop.left;
                right += sound * pop.right;
            }
            if (ears) {
                // The body rings a little in front, not inside the head: a tiny
                // reflection reaches each ear from the other side.
                const size_t ago = (at_ + ear_.size() - 2 * kEcho) % ear_.size();
                const float back_left = ear_[ago + 1], back_right = ear_[ago];
                ear_[at_] = left;
                ear_[at_ + 1] = right;
                at_ = (at_ + 2) % ear_.size();
                left += 0.22f * back_left;
                right += 0.22f * back_right;
            }

            // A hand over the toy muffles it: quieter, highs first.
            const float open = 1.0f - 0.8f * hush_;
            dull_left_ += (left - dull_left_) * open;
            dull_right_ += (right - dull_right_) * open;
            const float gain = fade_in_ * (1.0f - 0.5f * hush_);
            out[2 * i] = soft(dull_left_ * gain);
            out[2 * i + 1] = soft(dull_right_ * gain);
        }
    }

private:
    float glide(float seconds) const { return 1.0f - std::exp(-1.0f / (seconds * rate_)); }

    // Never a sudden loud peak: rounds off well below full scale.
    static float soft(float x) { return 0.8f * std::tanh(x * 1.25f); }

    static constexpr size_t kEcho = 340;  // frames, about 7 ms

    float rate_ = 48000;
    Voice voice_;
    Output output_ = kSpeaker;
    Noise noise_{22222u};
    std::array<Mode, kModes> modes_;
    std::array<PopVoice, 8> pops_;
    size_t next_pop_ = 0;
    std::array<float, 1024> ear_{};
    size_t at_ = 0;
    Filter air_left_, air_right_, hiss_low_, hiss_high_, rub_filter_, thud_filter_;
    float quick_ = 0.01f, side_ = 0.02f, slow_ = 0.001f, opening_ = 0.001f;
    float speed_ = 0, load_ = 1, rub_ = 0, hush_ = 0, fade_in_ = 0;
    float pass_ = 0, breath_ = 0, thud_ = 0, dull_left_ = 0, dull_right_ = 0;
    float pan_ = 0, pan_to_ = 0;
};

}  // namespace feel
