#include "app/keyboardmodel.hpp"
using namespace Qt::StringLiterals;
namespace {

QString label(char32_t c) {
  if (c == 0)
    return QString();
  if (c == 0x200D)
    return u"ZWJ"_s;
  if (c == 0x200C)
    return u"ZWNJ"_s;
  if (c == 0x200B)
    return u"ZWSP"_s;
  const QString s = QString::fromUcs4(&c, 1);
  switch (QChar::category(c)) {
  case QChar::Mark_NonSpacing:
  case QChar::Mark_SpacingCombining:
  case QChar::Mark_Enclosing:
    return QString(QChar(char16_t(0x25CC))) + s;
  default:
    return s;
  }
}

} // namespace

KeyboardModel::KeyboardModel(QObject *parent) : QAbstractListModel(parent) {}

int KeyboardModel::rowCount(const QModelIndex &parent) const {
  return parent.isValid() ? 0 : static_cast<int>(m_keys.size());
}

QVariant KeyboardModel::data(const QModelIndex &index, int role) const {
  if (!index.isValid() || index.row() < 0 || index.row() >= m_keys.size())
    return QVariant();
  const KeyCap &k = m_keys.at(index.row());
  const int evdev = static_cast<int>(k.evdev);
  switch (role) {
  case NameRole:
    return k.name;
  case RowRole:
    return k.row;
  case ColRole:
    return k.col;
  case EvdevRole:
    return evdev;
  case BaseRole:
    return label(k.base);
  case ShiftedRole:
    return label(k.shifted);
  case HitsRole:
    return m_stats.value(unitKey(evdev, false)).hits +
           m_stats.value(unitKey(evdev, true)).hits;
  case MissesRole:
    return m_stats.value(unitKey(evdev, false)).misses +
           m_stats.value(unitKey(evdev, true)).misses;
  default:
    return QVariant();
  }
}

QHash<int, QByteArray> KeyboardModel::roleNames() const {
  return {
      {NameRole, "name"},   {RowRole, "row"},       {ColRole, "col"},
      {EvdevRole, "evdev"}, {BaseRole, "base"},     {ShiftedRole, "shifted"},
      {HitsRole, "hits"},   {MissesRole, "misses"},
  };
}

void KeyboardModel::setKeys(const QList<KeyCap> &keys) {
  beginResetModel();
  m_keys = keys;
  endResetModel();
}

void KeyboardModel::setStats(const QHash<int, UnitStat> &stats) {
  const QHash<int, UnitStat> old = std::exchange(m_stats, stats);
  for (int i = 0; i < m_keys.size(); ++i) {
    const int e = static_cast<int>(m_keys[i].evdev);
    const int a = unitKey(e, false);
    const int b = unitKey(e, true);
    if (old.value(a).hits != stats.value(a).hits ||
        old.value(a).misses != stats.value(a).misses ||
        old.value(b).hits != stats.value(b).hits ||
        old.value(b).misses != stats.value(b).misses)
      Q_EMIT dataChanged(index(i), index(i), {HitsRole, MissesRole});
  }
}
