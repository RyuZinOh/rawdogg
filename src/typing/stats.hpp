#pragma once

#include <QtGlobal>
#include <algorithm>
#include <bit>

constexpr int unitKey(int evdev, bool shift) {
  return evdev * 2 + (shift ? 1 : 0);
}

struct UnitStat {
  static constexpr int kWindow = 32;
  static constexpr double kAlpha = 0.2;
  static constexpr int kBestMinSamples = 10;
  double bestWpm = 0.0;

  int hits = 0;
  int misses = 0;
  int samples = 0;
  double meanMs = 0.0;
  quint32 recent = 0;
  int recentCount = 0;

  int attempts() const { return hits + misses; }

  double recentAccuracy() const {
    if (recentCount == 0)
      return 0.0;
    return 1.0 - static_cast<double>(std::popcount(recent)) /
                     static_cast<double>(recentCount);
  }

  void addHit(double latencyMs) {
    ++hits;
    push(false);
    if (latencyMs < 0)
      return;
    meanMs = samples == 0 ? latencyMs : meanMs + kAlpha * (latencyMs - meanMs);
    ++samples;
    if (samples >= kBestMinSamples && meanMs > 0.0)
      bestWpm = std::max(bestWpm, 12000.0 / meanMs);
  }

  void addMiss() {
    ++misses;
    push(true);
  }

private:
  void push(bool miss) {
    recent = (recent << 1) | (miss ? 1u : 0u);
    recentCount = std::min(recentCount + 1, kWindow);
  }
};
