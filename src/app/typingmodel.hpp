#pragma once

#include "typing/session.hpp"
#include <QAbstractListModel>
#include <QList>
#include <QString>
#include <QStringList>

struct ClusterCell {
  QString glyph;
  QString partial;
  int start = 0;
  int count = 0;
  int mark = 0;
  QString shownAs;
  bool current = false;
};

class WordModel : public QAbstractListModel {
  Q_OBJECT

public:
  enum Role {
    GlyphRole = Qt::UserRole + 1,
    MarkRole,
    ShownAsRole,
    CurrentRole,
    InWordRole,
    PartialRole,
  };

  explicit WordModel(QObject *parent = nullptr);

  int rowCount(const QModelIndex &parent = QModelIndex()) const override;
  QVariant data(const QModelIndex &index, int role) const override;
  QHash<int, QByteArray> roleNames() const override;

  void append(const ClusterCell &cell) { m_cells.append(cell); }
  int size() const { return static_cast<int>(m_cells.size()); }
  const ClusterCell &cell(int row) const { return m_cells.at(row); }
  void update(int row, int mark, const QString &shownAs, const QString &partial,
              bool current);
  void setActive(bool on);

private:
  QList<ClusterCell> m_cells;
  bool m_active = false;
};

class TypingModel : public QAbstractListModel {
  Q_OBJECT

public:
  enum Role { ItemsRole = Qt::UserRole + 1 };

  explicit TypingModel(QObject *parent = nullptr);

  int rowCount(const QModelIndex &parent = QModelIndex()) const override;
  QVariant data(const QModelIndex &index, int role) const override;
  QHash<int, QByteArray> roleNames() const override;

  void setClusters(const QStringList &texts, const QList<int> &cps);
  void sync(const Session &s);
  int count() const { return m_count; }

private:
  struct Loc {
    int word;
    int local;
  };

  int cursorFor(size_t pos) const;
  int wordOf(int cluster) const;
  void refresh(int i, const Session &s);

  QList<WordModel *> m_words;
  QList<Loc> m_loc;
  QList<int> m_starts;
  int m_cursor = 0;
  int m_count = 0;
  int m_total = 0;
};
