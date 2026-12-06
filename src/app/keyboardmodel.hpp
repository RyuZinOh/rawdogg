#pragma once

#include "keyboard/keymap.hpp"
#include "typing/stats.hpp"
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
  void setStats(const QHash<int, UnitStat> &stats);

private:
  QList<KeyCap> m_keys;
  QHash<int, UnitStat> m_stats;
};
