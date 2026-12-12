#include "app/stripmodel.hpp"
#include <QChar>
#include <algorithm>

QString unitLabel(char32_t ch) {
  QString s = QString::fromUcs4(&ch, 1);
  if (QChar::isMark(ch))
    s.prepend(QChar(char16_t(0x25CC)));
  return s;
}

namespace {

QList<int> changedRoles(const Progress::UnitView &a,
                        const Progress::UnitView &b) {
  QList<int> r;
  if (a.locked != b.locked)
    r << UnitModel::LockedRole;
  if (a.passed != b.passed)
    r << UnitModel::PassedRole;
  if (a.focus != b.focus)
    r << UnitModel::FocusedRole;
  if (a.tries != b.tries)
    r << UnitModel::TriesRole;
  if (a.acc != b.acc)
    r << UnitModel::AccRole;
  if (a.wpm != b.wpm)
    r << UnitModel::WpmRole;
  return r;
}

QList<QList<Progress::UnitView>>
splitByStage(const QList<Progress::UnitView> &units) {
  QList<QList<Progress::UnitView>> out;
  for (const Progress::UnitView &u : units) {
    if (out.isEmpty() || out.last().first().stage != u.stage)
      out.append(QList<Progress::UnitView>());
    out.last().append(u);
  }
  return out;
}

} // namespace

UnitModel::UnitModel(QList<Progress::UnitView> units, QObject *parent)
    : QAbstractListModel(parent), m_units(std::move(units)) {}

int UnitModel::rowCount(const QModelIndex &parent) const {
  return parent.isValid() ? 0 : static_cast<int>(m_units.size());
}

QVariant UnitModel::data(const QModelIndex &index, int role) const {
  if (!index.isValid() || index.row() < 0 || index.row() >= m_units.size())
    return QVariant();
  const Progress::UnitView &u = m_units.at(index.row());
  switch (role) {
  case LabelRole:
    return unitLabel(u.ch);
  case LockedRole:
    return u.locked;
  case PassedRole:
    return u.passed;
  case FocusedRole:
    return u.focus;
  case TriesRole:
    return u.tries;
  case AccRole:
    return u.acc;
  case WpmRole:
    return u.wpm;
  default:
    return QVariant();
  }
}

QHash<int, QByteArray> UnitModel::roleNames() const {
  return {
      {LabelRole, "label"},     {LockedRole, "locked"}, {PassedRole, "passed"},
      {FocusedRole, "focused"}, {TriesRole, "tries"},   {AccRole, "acc"},
      {WpmRole, "wpm"},
  };
}

bool UnitModel::sameShape(const QList<Progress::UnitView> &units) const {
  if (units.size() != m_units.size())
    return false;
  for (qsizetype i = 0; i < units.size(); ++i)
    if (units[i].ch != m_units[i].ch || units[i].stage != m_units[i].stage)
      return false;
  return true;
}

void UnitModel::assign(const QList<Progress::UnitView> &units) {
  for (int i = 0; i < m_units.size(); ++i) {
    const QList<int> roles = changedRoles(m_units[i], units[i]);
    m_units[i] = units[i];
    if (!roles.isEmpty())
      Q_EMIT dataChanged(index(i), index(i), roles);
  }
}

bool UnitModel::shown() const {
  return std::any_of(m_units.cbegin(), m_units.cend(),
                     [](const Progress::UnitView &u) { return !u.locked; });
}

bool UnitModel::hasFocus() const {
  return std::any_of(m_units.cbegin(), m_units.cend(),
                     [](const Progress::UnitView &u) { return u.focus; });
}

QString UnitModel::stageName() const {
  return m_units.isEmpty() ? QString() : m_units.first().stageName;
}

StripModel::StripModel(QObject *parent) : QAbstractListModel(parent) {}

int StripModel::rowCount(const QModelIndex &parent) const {
  return parent.isValid() ? 0 : static_cast<int>(m_groups.size());
}

QVariant StripModel::data(const QModelIndex &index, int role) const {
  if (!index.isValid() || index.row() < 0 || index.row() >= m_groups.size())
    return QVariant();
  UnitModel *g = m_groups.at(index.row());
  switch (role) {
  case StageNameRole:
    return g->stageName();
  case UnitsRole:
    return QVariant::fromValue(static_cast<QObject *>(g));
  case ShownRole:
    return g->shown();
  case HasFocusRole:
    return g->hasFocus();
  default:
    return QVariant();
  }
}

QHash<int, QByteArray> StripModel::roleNames() const {
  return {
      {StageNameRole, "stageName"},
      {UnitsRole, "units"},
      {ShownRole, "shown"},
      {HasFocusRole, "hasFocus"},
  };
}

void StripModel::setUnits(const QList<Progress::UnitView> &units) {
  const QList<QList<Progress::UnitView>> split = splitByStage(units);

  bool same = split.size() == m_groups.size();
  for (qsizetype i = 0; same && i < split.size(); ++i)
    same = m_groups[i]->sameShape(split[i]);

  if (!same) {
    beginResetModel();
    const QList<UnitModel *> old = m_groups;
    m_groups.clear();
    for (const QList<Progress::UnitView> &g : split)
      m_groups.append(new UnitModel(g, this));
    endResetModel();
    for (UnitModel *m : old)
      m->deleteLater();
    return;
  }

  for (int i = 0; i < m_groups.size(); ++i) {
    UnitModel *m = m_groups[i];
    const bool wasShown = m->shown();
    const bool hadFocus = m->hasFocus();
    m->assign(split[i]);
    QList<int> roles;
    if (m->shown() != wasShown)
      roles << ShownRole;
    if (m->hasFocus() != hadFocus)
      roles << HasFocusRole;
    if (!roles.isEmpty())
      Q_EMIT dataChanged(index(i), index(i), roles);
  }
}
