#pragma once

#include "keyboard/keymap.hpp"
#include <QAbstractListModel>
#include <QHash>
#include <QList>

class KeyboardModel : public QAbstractListModel {
  Q_OBJECT

public:
  enum Role {
    NameRole = Qt::UserRole + 1,
    RowRole,
    ColRole,
    EvdevRole,
    BaseRole,
    ShiftedRole,
    HitsRole,
    MissesRole,
  };

  explicit KeyboardModel(QObject *parent = nullptr);

  int rowCount(const QModelIndex &parent = QModelIndex()) const override;
  QVariant data(const QModelIndex &index, int role) const override;
  QHash<int, QByteArray> roleNames() const override;

  void setKeys(const QList<KeyCap> &keys);
  void setStats(const QHash<int, int> &hits, const QHash<int, int> &misses);

private:
  QList<KeyCap> m_keys;
  QHash<int, int> m_hits;
  QHash<int, int> m_misses;
};
