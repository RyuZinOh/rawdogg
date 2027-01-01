#pragma once
#include "keyboard/keymap.hpp"
#include "typing/stats.hpp"
#include <QChar>
#include <QElapsedTimer>
#include <QHash>
#include <QList>
#include <QString>
#include <string>
#include <vector>

class Session {
public:
  enum class Result { Ignored, Hit, Miss, Back };

  void setKeys(QList<KeyCap> keys);
  void setTarget(const QString &text);
  void restart();
  Result press(int evdev, bool shift);
  Result eraseWord();

  struct Sample {
    qint64 ms;
    int chars;
    int errors;
  };
  const std::vector<Sample> &trace() const { return m_trace; }
  const QString &target() const { return m_targetText; }
  QString typed() const { return QString::fromStdU32String(m_typed); }
  int nextKey() const { return m_nextKey; }
  bool nextShift() const { return m_nextShift; }
  int errors() const { return m_errors; }
  bool finished() const { return m_pos >= m_target.size(); }
  size_t pos() const { return m_pos; }
  bool wrongAt(size_t i) const { return i < m_wrong.size() && m_wrong[i]; }
  char32_t typedAt(size_t i) const {
    return i < m_typed.size() ? m_typed[i] : 0;
  }
  bool typable() const { return m_unreachable.isEmpty(); }
  const QString &unreachable() const { return m_unreachable; }
  const QHash<int, UnitStat> &stats() const { return m_stats; }
  UnitStat stat(int evdev, bool shift) const {
    return m_stats.value(unitKey(evdev, shift));
  }
  void setStats(QHash<int, UnitStat> stats) { m_stats = std::move(stats); }
  void resetStats() { m_stats.clear(); }
  double wpm() const {
    if (m_startMs < 0 || m_endMs <= m_startMs || m_pos >= m_chars.size())
      return 0.0;
    const int n = m_chars[m_pos];
    if (n < 2)
      return 0.0;
    return (n - 1.0) / 5.0 /
           (static_cast<double>(m_endMs - m_startMs) / 60000.0);
  }
  double seconds() const {
    if (m_startMs < 0 || m_endMs <= m_startMs)
      return 0.0;
    return static_cast<double>(m_endMs - m_startMs) / 1000.0;
  }

  double accuracy() const {
    if (m_target.empty())
      return 0.0;
    return std::max(0.0, 1.0 - static_cast<double>(m_errors) /
                                   static_cast<double>(m_target.size()));
  }
  char32_t charFor(int evdev, bool shift) const;

private:
  std::vector<Sample> m_trace;
  std::vector<int> m_chars;
  void updateNext();
  void validate();

  KeyIndex m_index;
  std::u32string m_target;
  QString m_targetText;
  std::u32string m_typed;
  std::vector<bool> m_wrong;
  QString m_unreachable;
  size_t m_pos = 0;
  int m_nextKey = -1;
  bool m_nextShift = false;
  int m_errors = 0;
  QHash<int, UnitStat> m_stats;
  QElapsedTimer m_clock;
  qint64 m_startMs = -1;
  qint64 m_endMs = -1;
  qint64 m_lastHitMs = -1;
};
