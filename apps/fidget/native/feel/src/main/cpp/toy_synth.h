// The toys' sound, made live from their physics. No recordings and no loops.
//   air      soft wind from the arms; each ear hears them pass at its own moment
//   hiss     the bearing at speed: 4-12 kHz, about 30 dB quieter near the end
//   ticks    single balls you can hear once it is slow
//   rub      a finger dragging on moving metal
//   strikes  taps, grabs and rattles ringing the body (its material's own notes)
//   pops     soft rubber snapping through, each with its own note
//   clanks   struck metal, each piece with its own ten notes and burst of noise
//   plucks   the teeth of a music box, each its own steel tongue
//   tones    pure notes held as long as the toy wants, its physics sets how loud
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

// One pure note. The levels may be below 0: the ears then hear it upside down.
struct Tone {
    float hertz = 0;
    float left = 0;
    float right = 0;
};

constexpr int kTones = 16;

// A steady sine that glides to its new level, so nothing ever clicks.
class ToneVoice {
public:
    void next(const Tone &to, float rate, float quick, float slow) {
        // A note that is no longer wanted fades out slowly and keeps its pitch.
        const bool wanted = to.hertz > 0;
        if (wanted) {
            if (std::fabs(left_) + std::fabs(right_) < 1e-5f) hertz_ = to.hertz;
            hertz_ += (to.hertz - hertz_) * quick;
        }
        const float pace = wanted ? quick : slow;
        left_ += ((wanted ? to.left : 0.0f) - left_) * pace;
        right_ += ((wanted ? to.right : 0.0f) - right_) * pace;
        phase_ += hertz_ / rate;
        if (phase_ >= 1.0f) phase_ -= 1.0f;
    }
    bool busy(const Tone &to) const { return to.hertz > 0 || std::fabs(left_) + std::fabs(right_) > 1e-5f; }
    void add(float &left, float &right) const {
        const float wave = std::sin(kTau * phase_);
        left += wave * left_;
        right += wave * right_;
    }

private:
    float hertz_ = 0, left_ = 0, right_ = 0, phase_ = 0;
};

// How one piece of metal sounds when hit: its notes, and the burst of the hit itself.
struct Metal {
    static constexpr int kNotes = 10;
    struct Note {
        float hertz = 0, level = 0, fade = 400;  // level 0..1, fade in dB a second
    };
    std::array<Note, kNotes> notes{};
    float noise = 0, noise_hertz = 8000, noise_fade = 1500;
};
constexpr int kMetals = 24;
constexpr int kMetalSize = 3 * Metal::kNotes + 3;

struct Clank {
    int metal = 0;
    float level = 0, pan = 0;
    float later = 0;  // seconds until it sounds
    float pitch = 1;  // times every note
};

class ClankVoice {
public:
    void start(const Metal &metal, const Clank &clank, float rate) {
        const float hit = std::clamp(clank.level, 0.0f, 1.0f);
        const float pan = std::clamp(clank.pan, -1.0f, 1.0f);
        left = 1.0f - 0.4f * pan;
        right = 1.0f + 0.4f * pan;
        wait_ = static_cast<int>(std::clamp(clank.later, 0.0f, 0.2f) * rate);
        const float pitch = std::clamp(clank.pitch, 0.5f, 2.0f);
        longest_ = 0;
        for (int i = 0; i < Metal::kNotes; i++) {
            const auto &note = metal.notes[i];
            modes_[i] = Mode();
            if (note.hertz <= 0 || note.level <= 0) continue;
            const float seconds = 60.0f / std::max(note.fade, 20.0f);
            modes_[i].set(note.hertz * pitch, seconds, rate);
            // A softer hit is duller, not only quieter.
            modes_[i].strike(0.4f * hit * note.level * std::pow(0.45f + 0.55f * hit, note.hertz / 5000.0f));
            longest_ = std::max(longest_, static_cast<int>(seconds * 1.3f * rate));
        }
        filter_ = Filter();
        filter_.set(metal.noise_hertz, 0.7f, rate);
        burst_ = hit * metal.noise;
        burst_fall_ = std::exp(-metal.noise_fade * 0.1151f / rate);
        longest_ = std::max(longest_, static_cast<int>(60.0f / std::max(metal.noise_fade, 20.0f) * rate));
    }
    bool busy() const { return longest_ > 0; }
    float next(float noise) {
        if (wait_ > 0) {
            wait_--;
            return 0;
        }
        longest_--;
        filter_.run(noise * burst_);
        burst_ *= burst_fall_;
        float sum = filter_.band();
        for (auto &mode : modes_) sum += mode.next();
        return sum;
    }

    float left = 1, right = 1;

private:
    std::array<Mode, Metal::kNotes> modes_{};
    Filter filter_;
    float burst_ = 0, burst_fall_ = 0;
    int longest_ = 0, wait_ = 0;
};

// A tooth of a music box's comb is let go: a very short bright tick, then
// almost a pure note that rings for seconds.
struct Pluck {
    int tooth = 0;
    float hertz = 880, fade = 20;  // fade in dB a second
    float level = 0, pan = 0;
    float later = 0;  // seconds until it sounds
};
constexpr int kTeeth = 24;

class PluckVoice {
public:
    void start(const Pluck &pluck, float rate) {
        // Partials, measured on single teeth: times the lowest, level, how much sooner they fade.
        static constexpr float kPart[4][3] = {{1.0f, 1.0f, 1.0f}, {2.0f, 0.035f, 2.5f}, {3.0f, 0.024f, 3.5f}, {9.4f, 0.030f, 0.0f}};
        const float hit = std::clamp(pluck.level, 0.0f, 1.0f);
        const float fade = std::clamp(pluck.fade, 5.0f, 400.0f);
        const float hertz = std::clamp(pluck.hertz, 60.0f, 5000.0f);
        // The pin has stilled the tooth, so what still rang ends here, but not with a click.
        rest_ = last_;
        rest_fall_ = std::exp(-1.0f / (0.0012f * rate));
        for (int i = 0; i < 4; i++) {
            modes_[i] = Mode();
            const float high = hertz * kPart[i][0];
            if (high > 15000.0f) continue;
            modes_[i].set(high, 60.0f / (i == 3 ? 330.0f : fade * kPart[i][2]), rate);
            modes_[i].strike(0.24f * hit * kPart[i][1]);
        }
        tick_.set(10500.0f, 0.8f, rate);
        burst_ = 0.9f * hit;
        burst_fall_ = std::exp(-1.0f / (0.0011f * rate));
        over_ = 0.6f;  // the first moment is louder than the note that stays
        over_fall_ = std::exp(-1.0f / (0.004f * rate));
        rise_ = 0;
        rise_step_ = 1.0f / (0.0012f * rate);
        wait_ = static_cast<int>(std::clamp(pluck.later, 0.0f, 0.2f) * rate);
        left_for_ = wait_ + static_cast<int>(70.0f / fade * rate);
        const float pan = std::clamp(pluck.pan, -1.0f, 1.0f);
        left = 1.0f - 0.4f * pan;
        right = 1.0f + 0.4f * pan;
    }
    bool busy() const { return left_for_ > 0; }
    float next(float noise) {
        left_for_--;
        float sum = 0;
        if (wait_ > 0) {
            wait_--;
        } else {
            rise_ = std::min(1.0f, rise_ + rise_step_);
            for (auto &mode : modes_) sum += mode.next();
            sum *= rise_ * (1.0f + over_);
            over_ *= over_fall_;
            tick_.run(noise * burst_);
            burst_ *= burst_fall_;
            sum += tick_.band();
        }
        sum += rest_;
        rest_ *= rest_fall_;
        last_ = left_for_ > 0 ? sum : 0.0f;
        return sum;
    }

    float left = 1, right = 1;

private:
    std::array<Mode, 4> modes_{};
    Filter tick_;
    float burst_ = 0, burst_fall_ = 0, over_ = 0, over_fall_ = 0, rise_ = 0, rise_step_ = 1;
    float last_ = 0, rest_ = 0, rest_fall_ = 0;
    int wait_ = 0, left_for_ = 0;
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
        tone_quick_ = glide(0.004f);
        tone_slow_ = glide(0.18f);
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

    void setMetal(int at, const Metal &metal) { metals_[at] = metal; }
    void clank(const Clank &clank) {
        clanks_[next_clank_].start(metals_[clank.metal], clank, rate_);
        next_clank_ = (next_clank_ + 1) % clanks_.size();
    }

    void pluck(const Pluck &pluck) { teeth_[pluck.tooth].start(pluck, rate_); }

    void setTone(int at, const Tone &tone) { tones_[at] = tone; }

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
            for (auto &clank : clanks_) {
                if (!clank.busy()) continue;
                const float sound = clank.next(noise_.next());
                left += sound * clank.left;
                right += sound * clank.right;
            }
            for (auto &tooth : teeth_) {
                if (!tooth.busy()) continue;
                const float sound = tooth.next(noise_.next());
                left += sound * tooth.left;
                right += sound * tooth.right;
            }
            for (int k = 0; k < kTones; k++) {
                if (!tone_voices_[k].busy(tones_[k])) continue;
                tone_voices_[k].next(tones_[k], rate_, tone_quick_, tone_slow_);
                tone_voices_[k].add(left, right);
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
    std::array<Tone, kTones> tones_{};
    std::array<ToneVoice, kTones> tone_voices_{};
    float tone_quick_ = 0.005f, tone_slow_ = 0.0001f;
    size_t next_pop_ = 0;
    std::array<Metal, kMetals> metals_{};
    std::array<ClankVoice, 24> clanks_{};
    size_t next_clank_ = 0;
    std::array<PluckVoice, kTeeth> teeth_{};
    std::array<float, 1024> ear_{};
    size_t at_ = 0;
    Filter air_left_, air_right_, hiss_low_, hiss_high_, rub_filter_, thud_filter_;
    float quick_ = 0.01f, side_ = 0.02f, slow_ = 0.001f, opening_ = 0.001f;
    float speed_ = 0, load_ = 1, rub_ = 0, hush_ = 0, fade_in_ = 0;
    float pass_ = 0, breath_ = 0, thud_ = 0, dull_left_ = 0, dull_right_ = 0;
    float pan_ = 0, pan_to_ = 0;
};

}  // namespace feel
