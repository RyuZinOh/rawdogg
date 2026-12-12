#pragma once

#include "typing/progress.hpp"
#include <QAbstractListModel>
#include <QList>
#include <QString>

QString unitLabel(char32_t ch);

class UnitModel : public QAbstractListModel {
  Q_OBJECT

public:
  enum Role {
    LabelRole = Qt::UserRole + 1,
    LockedRole,
    PassedRole,
    FocusedRole,
    TriesRole,
    AccRole,
    WpmRole,
  };

  explicit UnitModel(QList<Progress::UnitView> units,
                     QObject *parent = nullptr);

  int rowCount(const QModelIndex &parent = QModelIndex()) const override;
  QVariant data(const QModelIndex &index, int role) const override;
  QHash<int, QByteArray> roleNames() const override;

  bool sameShape(const QList<Progress::UnitView> &units) const;
  void assign(const QList<Progress::UnitView> &units);
  bool shown() const;
  bool hasFocus() const;
  QString stageName() const;

private:
  QList<Progress::UnitView> m_units;
};

class StripModel : public QAbstractListModel {
  Q_OBJECT

public:
  enum Role {
    StageNameRole = Qt::UserRole + 1,
    UnitsRole,
    ShownRole,
    HasFocusRole,
  };

  explicit StripModel(QObject *parent = nullptr);

  int rowCount(const QModelIndex &parent = QModelIndex()) const override;
  QVariant data(const QModelIndex &index, int role) const override;
  QHash<int, QByteArray> roleNames() const override;

  void setUnits(const QList<Progress::UnitView> &units);

private:
  QList<UnitModel *> m_groups;
};
