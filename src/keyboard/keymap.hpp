#pragma once

#include <QList>
#include <QString>
#include <optional>

struct KeyCap {
  QString name;
  int row = 0;
  int col = 0;
  quint32 evdev = 0;
  char32_t base = 0;
  char32_t shifted = 0;
};

struct KeyHit {
  const KeyCap *key = nullptr;
  bool shift = false;
};

bool loadLayout(const QString &layout, const QString &variant,
                QList<KeyCap> &out, QString &error);
std::optional<KeyHit> findChar(const QList<KeyCap> &keys, char32_t ch);
