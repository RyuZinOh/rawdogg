#pragma once
#include "typing/stats.hpp"
#include <QHash>
#include <QSqlDatabase>
#include <QString>

class Store {
public:
  bool open();
  QHash<int, UnitStat> loadStats(const QString &layout);
  QList<double> recentWpm(const QString &layout, int limit, int offset) const;
  void saveStats(const QString &layout, const QHash<int, UnitStat> &stats);
  int loadInt(const QString &key, int fallback);
  void saveInt(const QString &key, int value);
  void logLesson(const QString &layout, int phase, double wpm, bool passed);
  void clear(const QString &layout);
  void logLesson(const QString &layout, int phase, double wpm, double acc,
                 double secs, bool passed);
  QList<double> recentAcc(const QString &layout, int limit, int offset) const;
  double todaySeconds() const;

private:
  QSqlDatabase m_db;
};
