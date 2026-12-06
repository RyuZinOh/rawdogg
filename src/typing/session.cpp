#include "typing/session.hpp"

namespace {
constexpr int kEvdevSpace = 57;
}

void Session::setKeys(QList<KeyCap> keys) {
  m_keys = std::move(keys);
  validate();
  updateNext();
}

void Session::setTarget(const QString &text) {
  m_targetText = text;
  m_target = text.toStdU32String();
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
  m_errors = 0;
  m_hits.clear();
  m_misses.clear();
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

  const char32_t ch = charFor(evdev, shift);
  if (ch == 0)
    return Result::Ignored;

  if (ch == m_target[m_pos]) {
    m_typed += QString::fromUcs4(&ch, 1);
    ++m_pos;
    ++m_hits[evdev];
    updateNext();
    return Result::Hit;
  }

  ++m_errors;
  ++m_misses[evdev];
  return Result::Miss;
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
