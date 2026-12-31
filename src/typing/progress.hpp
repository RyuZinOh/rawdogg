#pragma once

#include "keyboard/keymap.hpp"
#include "typing/phases.hpp"
#include "typing/session.hpp"
#include <QList>
#include <QRandomGenerator>
#include <QString>
#include <QStringList>

class Progress {
public:
  struct UnitView {
    char32_t ch = 0;
    bool locked = false;
    bool passed = false;
    bool focus = false;
    int tries = 0;
    double acc = 0.0;
    double wpm = 0.0;
    int stage = 0;
    QString stageName;
  };

  bool load(const QString &path, QString &error);
  bool loadWords(const QString &path, QString &error);
  void clear();

  void setKeys(QList<KeyCap> keys) { m_index.build(std::move(keys)); }
  void setTargetWpm(double wpm) {
    m_targetMs = 12000.0 / qBound(5.0, wpm, 150.0);
  }
  double targetWpm() const { return 12000.0 / m_targetMs; }

  bool active() const { return !m_flat.isEmpty(); }
  bool complete() const { return m_complete; }
  int index() const { return m_cur; }
  int current() const { return m_complete ? phaseCount() : m_cur; }
  int phaseCount() const { return static_cast<int>(m_flat.size()); }
  int passedCount() const;
  int passedWpm(int i) const { return m_passed.value(i, 0); }
  void setPassedWpm(int i, int wpm);
  int wordCount() const { return static_cast<int>(m_words.size()); }

  void advance();
  void retarget();

  QString label() const;
  int focusEvdev(int which) const;
  QList<UnitView> units(const Session &s) const;
  QString summary(const Session &s) const;
  bool gatePassed(const Session &s) const;
  QString gateReason(const Session &s) const;
  QString lesson(const Session &s) const;

private:
  struct Entry {
    int stage;
    int index;
    Phase phase;
  };
  struct Word {
    QString text;
    QList<char32_t> cps;
  };

  UnitStat statFor(const Session &s, char32_t ch) const;
  bool isPassed(const UnitStat &st) const;
  double weight(const UnitStat &st) const;
  double need(const UnitStat &st) const;
  double focusShare(const Session &s) const;
  QList<char32_t> focusUnits() const;
  QStringList pickWords(const Session &s, const QList<char32_t> &pool,
                        int count, bool focusOnly, int minCandidates,
                        double shareFirst, QRandomGenerator &rng) const;

  QList<Word> m_words;
  QList<Stage> m_stages;
  QList<Entry> m_flat;
  QList<char32_t> m_units;
  QList<int> m_owner;
  QList<int> m_poolEnd;
  QList<int> m_passed;
  KeyIndex m_index;
  double m_targetMs = 800.0;
  int m_cur = 0;
  bool m_complete = false;
};
