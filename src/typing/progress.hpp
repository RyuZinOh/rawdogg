#pragma once
#include "QRandomGenerator"
#include "keyboard/keymap.hpp"
#include "typing/phases.hpp"
#include "typing/session.hpp"
#include <QList>
#include <QString>

class Progress {
public:
  bool load(const QString &path, QString &error);
  void setKeys(QList<KeyCap> keys) { m_index.build(std::move(keys)); }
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
  bool loadWords(const QString &path, QString &error);
  int wordCount() const { return static_cast<int>(m_words.size()); }
  int current() const {
    return m_complete ? static_cast<int>(m_flat.size()) : m_cur;
  }
  void setCurrent(int i) {
    if (m_flat.isEmpty())
      return;
    m_complete = i >= m_flat.size();
    m_cur = qBound(0, i, static_cast<int>(m_flat.size()) - 1);
  }
  void clear() {
    m_stages.clear();
    m_flat.clear();
    m_words.clear();
    m_cur = 0;
    m_complete = false;
  }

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
  QList<UnitView> units(const Session &s) const;

private:
  double weight(const Session &s, char32_t ch) const;
  double need(const Session &s, char32_t ch) const;
  double focusShare(const Session &s) const;
  struct Entry {
    int stage;
    int index;
    Phase phase;
  };
  struct Word {
    QString text;
    QList<char32_t> cps;
  };
  QStringList pickWords(const Session &s, const QList<char32_t> &units,
                        int count, bool focusOnly, int minCandidates,
                        QRandomGenerator &rng) const;
  QList<Word> m_words;
  bool unitPassed(const Session &s, char32_t ch) const;
  QList<char32_t> pool() const;
  double m_targetMs = 800.0;
  QList<Stage> m_stages;
  QList<Entry> m_flat;
  KeyIndex m_index;
  int m_cur = 0;
  bool m_complete = false;
};
