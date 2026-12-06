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

  bool active() const { return !m_flat.isEmpty(); }
  bool complete() const { return m_complete; }

  QString label() const;
  int focusEvdev(int which) const;
  QString summary(const Session &s) const;
  bool gatePassed(const Session &s) const;
  void advance();
  QString lesson() const;

private:
  struct Entry {
    int stage;
    int index;
    Phase phase;
  };

  bool unitPassed(const Session &s, char32_t ch) const;
  QList<char32_t> pool() const;

  QList<Stage> m_stages;
  QList<Entry> m_flat;
  QList<KeyCap> m_keys;
  int m_cur = 0;
  bool m_complete = false;
};
