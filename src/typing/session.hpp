#pragma once

#include "keyboard/keymap.hpp"
#include "typing/stats.hpp"
#include <QElapsedTimer>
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
  size_t pos() const { return m_pos; }
  bool typable() const { return m_unreachable.isEmpty(); }
  const QString &unreachable() const { return m_unreachable; }

  const QHash<int, UnitStat> &stats() const { return m_stats; }
  UnitStat stat(int evdev, bool shift) const {
    return m_stats.value(unitKey(evdev, shift));
  }
  void setStats(QHash<int, UnitStat> stats) { m_stats = std::move(stats); }
  void resetStats() { m_stats.clear(); }

private:
  char32_t charFor(int evdev, bool shift) const;
  void updateNext();
  void validate();

  QList<KeyCap> m_keys;
  std::u32string m_target;
  QString m_targetText;
  QString m_typed;
  QString m_unreachable;
  size_t m_pos = 0;
  int m_nextKey = -1;
  bool m_nextShift = false;
  int m_errors = 0;
  QHash<int, UnitStat> m_stats;
  QElapsedTimer m_clock;
  qint64 m_lastHitMs = -1;
};
