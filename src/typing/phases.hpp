#pragma once

#include "keyboard/keymap.hpp"
#include <QList>
#include <QString>

struct Phase {
  char32_t first = 0;
  char32_t second = 0;
};

struct Stage {
  QString name;
  QList<Phase> phases;
};

bool parsePhases(const QString &text, QList<Stage> &out, QString &error);
bool loadPhasesFile(const QString &path, QList<Stage> &out, QString &error);
bool checkPhases(const QList<Stage> &stages, const QList<KeyCap> &keys,
                 QString &error);
