#pragma once

#include "keyboard/keymap.hpp"
#include "typing/phases.hpp"
#include "typing/session.hpp"
#include <QList>
#include <QString>

class Progress {
public:
  bool load(const QString &path, QString &error);
  void setKeys(QList<KeyCap> keys) { m_keys = std::move(keys); }

  void setTargetWpm(double wpm) {
    m_targetMs = 12000.0 / qBound(5.0, wpm, 150.0);
  }
  double targetWpm() const { return 12000.0 / m_targetMs; }

  bool active() const { return !m_flat.isEmpty(); }
  bool complete() const { return m_complete; }

  QString label() const;
  int focusEvdev(int which) const;
  QString summary(const Session &s) const;
  bool gatePassed(const Session &s) const;
  QString gateReason(const Session &s) const;
  void advance();
  QString lesson(const Session &s) const;

  int current() const { return m_cur; }
  void setCurrent(int i) { m_cur = qBound(0, i, int(m_flat.size()) - 1); }

  struct UnitView {
    char32_t ch = 0;
    bool locked = false;
    bool passed = false;
    bool focus = false;
    int tries = 0;
    double acc = 0.0;
    double wpm = 0.0;
  };
  QList<UnitView> units(const Session &s) const;

private:
  double weight(const Session &s, char32_t ch) const;
  struct Entry {
    int stage;
    int index;
    Phase phase;
  };

  bool unitPassed(const Session &s, char32_t ch) const;
  QList<char32_t> pool() const;
  double m_targetMs = 800.0;

  QList<Stage> m_stages;
  QList<Entry> m_flat;
  QList<KeyCap> m_keys;
  int m_cur = 0;
  bool m_complete = false;
};
