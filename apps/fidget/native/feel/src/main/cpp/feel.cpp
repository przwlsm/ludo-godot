// Low-latency sound. The audio thread owns all synthesis state; the game thread
// only leaves requests in atomics, so nothing here ever waits.
#include <jni.h>
#include <oboe/Oboe.h>

#include <atomic>
#include <memory>
#include <mutex>
#include <string>

#include "toy_synth.h"

namespace {

using Relaxed = std::atomic<float>;

class Engine : public oboe::AudioStreamDataCallback, public oboe::AudioStreamErrorCallback {
public:
    bool start() {
        std::lock_guard<std::mutex> lock(mutex_);
        return open();
    }

    void stop() {
        std::lock_guard<std::mutex> lock(mutex_);
        wanted_ = false;
        if (stream_) {
            stream_->stop();
            stream_->close();
            stream_.reset();
        }
    }

    void motion(float speed, float load, float rub, float hush) {
        speed_ = speed;
        load_ = load;
        rub_ = rub;
        hush_ = hush;
    }

    // Hits between two audio callbacks (5 ms) count as one: the hardest.
    void strike(float strength, float pan) {
        pan_ = pan;
        float before = strike_.load();
        while (before < strength && !strike_.compare_exchange_weak(before, strength)) {}
    }

    // One writer (the game) and one reader (the audio thread); a full queue drops the pop.
    void pop(const feel::Pop &pop) {
        const uint32_t at = pops_written_.load(std::memory_order_relaxed);
        if (at - pops_read_.load(std::memory_order_acquire) >= pops_.size()) return;
        pops_[at % pops_.size()] = pop;
        pops_written_.store(at + 1, std::memory_order_release);
    }

    // The same queue as pop's.
    void clank(const feel::Clank &clank) {
        const uint32_t at = clanks_written_.load(std::memory_order_relaxed);
        if (at - clanks_read_.load(std::memory_order_acquire) >= clanks_.size()) return;
        clanks_[at % clanks_.size()] = clank;
        clanks_written_.store(at + 1, std::memory_order_release);
    }

    // The same queue once more.
    void pluck(const feel::Pluck &pluck) {
        const uint32_t at = plucks_written_.load(std::memory_order_relaxed);
        if (at - plucks_read_.load(std::memory_order_acquire) >= plucks_.size()) return;
        plucks_[at % plucks_.size()] = pluck;
        plucks_written_.store(at + 1, std::memory_order_release);
    }

    void metal(int which, const float *values) {
        for (int i = 0; i < feel::kMetalSize; i++) metals_[which][i] = values[i];
        metal_changed_[which].store(true, std::memory_order_release);
    }

    // Hertz, left, right for each; the rest fall silent.
    void tones(const float *values, int count) {
        for (int i = 0; i < 3 * feel::kTones; i++) tones_[i] = i < count ? values[i] : 0.0f;
    }

    void voice(const float *values) {
        for (size_t i = 0; i < voice_.size(); i++) voice_[i] = values[i];
        voice_changed_.store(true, std::memory_order_release);
    }

    void volume(float value) { volume_ = value; }
    void output(int kind) { output_ = kind; }

    std::string info() {
        std::lock_guard<std::mutex> lock(mutex_);
        if (!stream_) return "closed";
        auto latency = stream_->calculateLatencyMillis();
        auto xruns = stream_->getXRunCount();
        return std::string(oboe::convertToText(stream_->getAudioApi())) +
               " rate=" + std::to_string(stream_->getSampleRate()) +
               " channels=" + std::to_string(stream_->getChannelCount()) +
               " burst=" + std::to_string(stream_->getFramesPerBurst()) +
               " buffer=" + std::to_string(stream_->getBufferSizeInFrames()) +
               " mode=" + oboe::convertToText(stream_->getPerformanceMode()) +
               " output=" + std::to_string(output_.load()) +
               " latency_ms=" + (latency ? std::to_string(latency.value()) : "unknown") +
               " underruns=" + std::to_string(xruns ? xruns.value() : -1);
    }

    oboe::DataCallbackResult onAudioReady(oboe::AudioStream *, void *data, int32_t frames) override {
        auto *out = static_cast<float *>(data);
        if (voice_changed_.exchange(false, std::memory_order_acquire)) {
            feel::Voice voice;
            for (int i = 0; i < feel::kModes; i++) voice.hertz[i] = voice_[i];
            voice.ring = voice_[4];
            voice.bright = voice_[5];
            voice.hiss = voice_[6];
            voice.air = voice_[7];
            voice.ticks = voice_[8];
            voice.thud = voice_[9];
            synth_.setVoice(voice);
        }
        synth_.setOutput(output_.load() == 0 ? feel::kSpeaker : feel::kEarphones);
        const float hit = strike_.exchange(0.0f);
        if (hit > 0.0f) synth_.strike(hit, pan_);
        uint32_t at = pops_read_.load(std::memory_order_relaxed);
        const uint32_t end = pops_written_.load(std::memory_order_acquire);
        for (; at != end; at++) synth_.pop(pops_[at % pops_.size()]);
        pops_read_.store(at, std::memory_order_release);
        for (int m = 0; m < feel::kMetals; m++) {
            if (!metal_changed_[m].exchange(false, std::memory_order_acquire)) continue;
            const auto &from = metals_[m];
            feel::Metal metal;
            for (int i = 0; i < feel::Metal::kNotes; i++) metal.notes[i] = {from[3 * i], from[3 * i + 1], from[3 * i + 2]};
            metal.noise = from[3 * feel::Metal::kNotes];
            metal.noise_hertz = from[3 * feel::Metal::kNotes + 1];
            metal.noise_fade = from[3 * feel::Metal::kNotes + 2];
            synth_.setMetal(m, metal);
        }
        uint32_t clank = clanks_read_.load(std::memory_order_relaxed);
        const uint32_t last_clank = clanks_written_.load(std::memory_order_acquire);
        for (; clank != last_clank; clank++) synth_.clank(clanks_[clank % clanks_.size()]);
        clanks_read_.store(clank, std::memory_order_release);
        uint32_t pluck = plucks_read_.load(std::memory_order_relaxed);
        const uint32_t last_pluck = plucks_written_.load(std::memory_order_acquire);
        for (; pluck != last_pluck; pluck++) synth_.pluck(plucks_[pluck % plucks_.size()]);
        plucks_read_.store(pluck, std::memory_order_release);
        for (int i = 0; i < feel::kTones; i++) synth_.setTone(i, {tones_[3 * i], tones_[3 * i + 1], tones_[3 * i + 2]});
        synth_.render(out, frames, {speed_, load_, rub_, hush_});
        const float goal = volume_;
        for (int32_t i = 0; i < frames; i++) {
            level_ += (goal - level_) * 0.002f;
            out[2 * i] *= level_;
            out[2 * i + 1] *= level_;
        }
        return oboe::DataCallbackResult::Continue;
    }

    // Earphones plugged in or out: the stream dies, so open one on the new output.
    void onErrorAfterClose(oboe::AudioStream *, oboe::Result) override {
        std::lock_guard<std::mutex> lock(mutex_);
        stream_.reset();
        if (wanted_) open();
    }

private:
    bool open() {
        wanted_ = true;
        if (stream_) return true;
        oboe::AudioStreamBuilder builder;
        builder.setDirection(oboe::Direction::Output)
            ->setPerformanceMode(oboe::PerformanceMode::LowLatency)
            ->setSharingMode(oboe::SharingMode::Exclusive)
            ->setUsage(oboe::Usage::Game)
            ->setFormat(oboe::AudioFormat::Float)
            ->setFormatConversionAllowed(true)
            ->setChannelCount(oboe::ChannelCount::Stereo)
            ->setChannelConversionAllowed(true)
            ->setDataCallback(this)
            ->setErrorCallback(this);
        if (builder.openStream(stream_) != oboe::Result::OK) {
            stream_.reset();
            return false;
        }
        synth_.prepare(static_cast<float>(stream_->getSampleRate()));
        stream_->setBufferSizeInFrames(stream_->getFramesPerBurst() * 2);
        return stream_->requestStart() == oboe::Result::OK;
    }

    std::mutex mutex_;
    std::shared_ptr<oboe::AudioStream> stream_;
    bool wanted_ = false;
    feel::ToySynth synth_;
    Relaxed speed_{0}, load_{1}, rub_{0}, hush_{0}, strike_{0}, pan_{0}, volume_{0.8f};
    std::array<Relaxed, 10> voice_{};
    std::array<Relaxed, 3 * feel::kTones> tones_{};
    std::array<feel::Clank, 32> clanks_{};
    std::atomic<uint32_t> clanks_written_{0}, clanks_read_{0};
    std::array<feel::Pluck, 32> plucks_{};
    std::atomic<uint32_t> plucks_written_{0}, plucks_read_{0};
    std::array<std::array<Relaxed, feel::kMetalSize>, feel::kMetals> metals_{};
    std::array<std::atomic<bool>, feel::kMetals> metal_changed_{};
    std::array<feel::Pop, 16> pops_{};
    std::atomic<uint32_t> pops_written_{0}, pops_read_{0};
    std::atomic<bool> voice_changed_{false};
    std::atomic<int> output_{0};
    float level_ = 0;
};

Engine engine;

}  // namespace

#define FEEL(type, name) extern "C" JNIEXPORT type JNICALL Java_com_gamestudio_feel_NativeSound_##name

FEEL(jboolean, start)(JNIEnv *, jobject) { return engine.start(); }
FEEL(void, stop)(JNIEnv *, jobject) { engine.stop(); }
FEEL(void, motion)(JNIEnv *, jobject, jfloat speed, jfloat load, jfloat rub, jfloat hush) { engine.motion(speed, load, rub, hush); }
FEEL(void, strike)(JNIEnv *, jobject, jfloat strength, jfloat pan) { engine.strike(strength, pan); }
FEEL(void, pop)(JNIEnv *, jobject, jfloat level, jfloat pan, jfloat hertz, jfloat ring) { engine.pop({level, pan, hertz, ring}); }
FEEL(void, volume)(JNIEnv *, jobject, jfloat value) { engine.volume(value); }
FEEL(void, output)(JNIEnv *, jobject, jint kind) { engine.output(kind); }
FEEL(jstring, info)(JNIEnv *env, jobject) { return env->NewStringUTF(engine.info().c_str()); }
FEEL(void, clank)(JNIEnv *, jobject, jint metal, jfloat level, jfloat pan, jfloat later, jfloat pitch) {
    if (metal >= 0 && metal < feel::kMetals) engine.clank({metal, level, pan, later, pitch});
}
FEEL(void, pluck)(JNIEnv *, jobject, jint tooth, jfloat hertz, jfloat fade, jfloat level, jfloat pan, jfloat later) {
    if (tooth >= 0 && tooth < feel::kTeeth) engine.pluck({tooth, hertz, fade, level, pan, later});
}
FEEL(void, metal)(JNIEnv *env, jobject, jint which, jfloatArray values) {
    if (which < 0 || which >= feel::kMetals || env->GetArrayLength(values) != feel::kMetalSize) return;
    float copy[feel::kMetalSize];
    env->GetFloatArrayRegion(values, 0, feel::kMetalSize, copy);
    engine.metal(which, copy);
}
FEEL(void, tones)(JNIEnv *env, jobject, jfloatArray values) {
    const jint count = env->GetArrayLength(values);
    if (count > 3 * feel::kTones) return;
    float copy[3 * feel::kTones];
    env->GetFloatArrayRegion(values, 0, count, copy);
    engine.tones(copy, count);
}
FEEL(void, voice)(JNIEnv *env, jobject, jfloatArray values) {
    if (env->GetArrayLength(values) != 10) return;
    float copy[10];
    env->GetFloatArrayRegion(values, 0, 10, copy);
    engine.voice(copy);
}
