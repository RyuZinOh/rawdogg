#include "app/typingmodel.hpp"
#include <QChar>
#include <algorithm>

using namespace Qt::StringLiterals;

WordModel::WordModel(QObject *parent) : QAbstractListModel(parent) {}

int WordModel::rowCount(const QModelIndex &parent) const {
  return parent.isValid() ? 0 : static_cast<int>(m_cells.size());
}

QVariant WordModel::data(const QModelIndex &index, int role) const {
  if (!index.isValid() || index.row() < 0 || index.row() >= m_cells.size())
    return QVariant();
  const ClusterCell &c = m_cells.at(index.row());
  switch (role) {
  case GlyphRole:
    return c.glyph;
  case MarkRole:
    return c.mark;
  case ShownAsRole:
    return c.shownAs;
  case CurrentRole:
    return c.current;
  case InWordRole:
    return m_active;
  case PartialRole:
    return c.partial;
  default:
    return QVariant();
  }
}

QHash<int, QByteArray> WordModel::roleNames() const {
  return {
      {GlyphRole, "glyph"},     {MarkRole, "mark"},
      {ShownAsRole, "shownAs"}, {CurrentRole, "isCurrent"},
      {InWordRole, "inWord"},   {PartialRole, "partial"},
  };
}

void WordModel::update(int row, int mark, const QString &shownAs,
                       const QString &partial, bool current) {
  ClusterCell &c = m_cells[row];
  QList<int> roles;
  if (c.mark != mark) {
    c.mark = mark;
    roles << MarkRole;
  }
  if (c.shownAs != shownAs) {
    c.shownAs = shownAs;
    roles << ShownAsRole;
  }
  if (c.current != current) {
    c.current = current;
    roles << CurrentRole;
  }
  if (c.partial != partial) {
    c.partial = partial;
    roles << PartialRole;
  }
  if (!roles.isEmpty())
    Q_EMIT dataChanged(index(row), index(row), roles);
}

void WordModel::setActive(bool on) {
  if (m_active == on)
    return;
  m_active = on;
  if (!m_cells.isEmpty())
    Q_EMIT dataChanged(index(0), index(rowCount() - 1), {InWordRole});
}

TypingModel::TypingModel(QObject *parent) : QAbstractListModel(parent) {}

int TypingModel::rowCount(const QModelIndex &parent) const {
  return parent.isValid() ? 0 : static_cast<int>(m_words.size());
}

QVariant TypingModel::data(const QModelIndex &index, int role) const {
  if (!index.isValid() || role != ItemsRole || index.row() < 0 ||
      index.row() >= m_words.size())
    return QVariant();
  return QVariant::fromValue(static_cast<QObject *>(m_words.at(index.row())));
}

QHash<int, QByteArray> TypingModel::roleNames() const {
  return {{ItemsRole, "items"}};
}

void TypingModel::setClusters(const QStringList &texts, const QList<int> &cps) {
  beginResetModel();
  const QList<WordModel *> old = m_words;
  m_words.clear();
  m_loc.clear();
  m_starts.clear();
  m_cursor = 0;
  m_total = 0;

  WordModel *word = nullptr;
  for (qsizetype i = 0; i < texts.size(); ++i) {
    if (!word) {
      word = new WordModel(this);
      m_words.append(word);
    }
    ClusterCell c;
    c.glyph = texts[i];
    c.start = m_total;
    c.count = cps[i];
    c.current = i == 0;
    m_loc.append({static_cast<int>(m_words.size()) - 1, word->size()});
    m_starts.append(m_total);
    word->append(c);
    m_total += c.count;
    if (texts[i] == u" "_s || i == texts.size() - 1)
      word = nullptr;
  }
  m_count = static_cast<int>(texts.size());
  if (!m_words.isEmpty())
    m_words.first()->setActive(true);
  endResetModel();

  for (WordModel *w : old)
    w->deleteLater();
}

int TypingModel::cursorFor(size_t pos) const {
  if (pos >= static_cast<size_t>(m_total))
    return m_count;
  const auto it = std::upper_bound(m_starts.cbegin(), m_starts.cend(),
                                   static_cast<int>(pos));
  return static_cast<int>(it - m_starts.cbegin()) - 1;
}

int TypingModel::wordOf(int cluster) const {
  return cluster >= 0 && cluster < m_count ? m_loc.at(cluster).word : -1;
}

void TypingModel::refresh(int i, const Session &s) {
  const Loc loc = m_loc.at(i);
  WordModel *word = m_words.at(loc.word);
  const ClusterCell &c = word->cell(loc.local);
  const size_t pos = s.pos();
  const size_t b = static_cast<size_t>(c.start);
  const size_t e = b + static_cast<size_t>(c.count);

  bool wrong = false;
  for (size_t j = b; j < e && j < pos; ++j) {
    if (s.wrongAt(j)) {
      wrong = true;
      break;
    }
  }

  QString shown;
  if (wrong) {
    for (size_t j = b; j < e && j < pos; ++j) {
      const char32_t ch = s.typedAt(j);
      if (ch == U' ') {
        shown += QChar(char16_t(0x2423));
      } else {
        if (shown.isEmpty() && QChar::isMark(ch))
          shown += QChar(char16_t(0x25CC));
        shown += QString::fromUcs4(&ch, 1);
      }
    }
  }

  QString partial;
  if (!wrong && pos > b && pos < e)
    partial =
        QString::fromStdU32String(c.glyph.toStdU32String().substr(0, pos - b));

  word->update(loc.local, wrong ? 2 : (pos >= e ? 1 : 0), shown, partial,
               i == m_cursor);
}

void TypingModel::sync(const Session &s) {
  if (m_count == 0)
    return;
  const int old = m_cursor;
  const int cur = cursorFor(s.pos());
  const int oldWord = wordOf(old);
  m_cursor = cur;

  const int lo = qMin(old, cur);
  const int hi = qMin(qMax(old, cur), m_count - 1);
  for (int i = lo; i <= hi; ++i)
    refresh(i, s);

  const int newWord = wordOf(cur);
  if (oldWord != newWord) {
    if (oldWord >= 0)
      m_words.at(oldWord)->setActive(false);
    if (newWord >= 0)
      m_words.at(newWord)->setActive(true);
  }
}
