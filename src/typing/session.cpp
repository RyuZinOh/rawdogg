#include "typing/session.hpp"

namespace {
constexpr int kEvdevSpace = 57;
constexpr qint64 kMaxLatencyMs = 3000;
constexpr int kEvdevBackspace = 14;
} // namespace

void Session::setKeys(QList<KeyCap> keys) {
  m_keys = std::move(keys);
  validate();
  updateNext();
}

void Session::setTarget(const QString &text) {
  m_targetText = text;
  m_target = text.toStdU32String();
  m_chars.assign(m_target.size() + 1, 0);
  for (size_t i = 0; i < m_target.size(); ++i)
    m_chars[i + 1] = m_chars[i] + (QChar::isMark(m_target[i]) ? 0 : 1);
  validate();
  restart();
}

void Session::validate() {
  m_unreachable.clear();
  if (m_keys.isEmpty())
    return;
  for (const char32_t ch : m_target) {
    if (ch == U' ' || findChar(m_keys, ch))
      continue;
    const QString s = QString::fromUcs4(&ch, 1);
    if (!m_unreachable.contains(s))
      m_unreachable += s;
  }
}

void Session::restart() {
  m_pos = 0;
  m_typed.clear();
  m_trace.clear();
  m_wrong.assign(m_target.size(), false);
  m_errors = 0;
  m_lastHitMs = -1;
  m_startMs = -1;
  m_endMs = -1;
  updateNext();
}

char32_t Session::charFor(int evdev, bool shift) const {
  if (evdev == kEvdevSpace)
    return U' ';
  for (const KeyCap &k : m_keys)
    if (static_cast<int>(k.evdev) == evdev)
      return shift ? k.shifted : k.base;
  return 0;
}

Session::Result Session::press(int evdev, bool shift) {
  if (finished() || !typable())
    return Result::Ignored;

  if (evdev == kEvdevBackspace) {
    if (m_pos == 0)
      return Result::Ignored;
    --m_pos;
    m_typed.pop_back();
    m_wrong[m_pos] = false;
    m_lastHitMs = -1;
    updateNext();
    return Result::Back;
  }

  const char32_t ch = charFor(evdev, shift);
  if (ch == 0)
    return Result::Ignored;

  const int unit = m_nextKey >= 0 ? unitKey(m_nextKey, m_nextShift) : -1;

  if (!m_clock.isValid())
    m_clock.start();
  const qint64 now = m_clock.elapsed();
  if (m_startMs < 0)
    m_startMs = now;
  m_endMs = now;

  const bool hit = ch == m_target[m_pos];
  if (hit) {
    double latency = -1.0;
    if (m_lastHitMs >= 0 && now - m_lastHitMs <= kMaxLatencyMs)
      latency = static_cast<double>(now - m_lastHitMs);
    if (unit >= 0)
      m_stats[unit].addHit(latency);
  } else {
    ++m_errors;
    if (unit >= 0)
      m_stats[unit].addMiss();
  }

  m_typed.push_back(ch);
  m_wrong[m_pos] = !hit;
  ++m_pos;
  m_trace.push_back(
      {now - m_startMs, static_cast<int>(m_chars[m_pos]), m_errors});
  m_lastHitMs = now;
  updateNext();
  return hit ? Result::Hit : Result::Miss;
}

Session::Result Session::eraseWord() {
  if (finished() || !typable() || m_pos == 0)
    return Result::Ignored;
  if (m_target[m_pos - 1] == U' ') {
    --m_pos;
    m_typed.pop_back();
    m_wrong[m_pos] = false;
  }
  while (m_pos > 0 && m_target[m_pos - 1] != U' ') {
    --m_pos;
    m_typed.pop_back();
    m_wrong[m_pos] = false;
  }
  m_lastHitMs = -1;
  updateNext();
  return Result::Back;
}
void Session::updateNext() {
  m_nextKey = -1;
  m_nextShift = false;
  if (finished())
    return;
  const char32_t want = m_target[m_pos];
  if (want == U' ') {
    m_nextKey = kEvdevSpace;
    return;
  }
  if (const auto hit = findChar(m_keys, want)) {
    m_nextKey = static_cast<int>(hit->key->evdev);
    m_nextShift = hit->shift;
  }
}
