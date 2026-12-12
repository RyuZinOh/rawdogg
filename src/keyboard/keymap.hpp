#pragma once

#include <QHash>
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

class KeyIndex {
public:
  void build(QList<KeyCap> keys);
  bool empty() const { return m_keys.isEmpty(); }
  const QList<KeyCap> &keys() const { return m_keys; }
  std::optional<KeyHit> find(char32_t ch) const;
  const KeyCap *byEvdev(int evdev) const;

private:
  struct Slot {
    int index;
    bool shift;
  };
  QList<KeyCap> m_keys;
  QHash<quint32, Slot> m_chars;
  QHash<int, int> m_evdev;
};
