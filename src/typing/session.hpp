#pragma once

#include "keyboard/keymap.hpp"
#include <QHash>
#include <QList>
#include <QString>
#include <string>

class Session {
public:
  enum class Result { Ignored, Hit, Miss };

  void setKeys(QList<KeyCap> keys);
  void setTarget(const QString &text);
  void restart();
  Result press(int evdev, bool shift);

  const QString &target() const { return m_targetText; }
  const QString &typed() const { return m_typed; }
  int nextKey() const { return m_nextKey; }
  bool nextShift() const { return m_nextShift; }
  int errors() const { return m_errors; }
  bool finished() const { return m_pos >= m_target.size(); }
  const QHash<int, int> &hits() const { return m_hits; }
  const QHash<int, int> &misses() const { return m_misses; }
  bool typable() const { return m_unreachable.isEmpty(); }
  const QString &unreachable() const { return m_unreachable; }

private:
  char32_t charFor(int evdev, bool shift) const;
  void updateNext();
  void validate();

  QString m_unreachable;
  QList<KeyCap> m_keys;
  std::u32string m_target;
  QString m_targetText;
  QString m_typed;
  size_t m_pos = 0;
  int m_nextKey = -1;
  bool m_nextShift = false;
  int m_errors = 0;
  QHash<int, int> m_hits;
  QHash<int, int> m_misses;
};
