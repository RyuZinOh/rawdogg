#include "storage/store.hpp"
#include <QDir>
#include <QSqlQuery>
#include <QStandardPaths>

using namespace Qt::StringLiterals;

bool Store::open() {
  const QString dir =
      QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) +
      u"/rawdogg"_s;
  QDir().mkpath(dir);
  m_db = QSqlDatabase::addDatabase(u"QSQLITE"_s, u"rawdogg"_s);
  m_db.setDatabaseName(dir + u"/progress.db"_s);
  if (!m_db.open())
    return false;

  QSqlQuery q(m_db);
  q.exec(u"PRAGMA journal_mode=WAL"_s);
  q.exec(u"CREATE TABLE IF NOT EXISTS meta("
         "key TEXT PRIMARY KEY, value INTEGER)"_s);
  q.exec(u"CREATE TABLE IF NOT EXISTS unit_stats("
         "layout TEXT, unit INTEGER, hits INTEGER, misses INTEGER,"
         "samples INTEGER, mean_ms REAL, recent INTEGER,"
         "recent_count INTEGER, PRIMARY KEY(layout, unit))"_s);
  q.exec(u"CREATE TABLE IF NOT EXISTS lessons("
         "id INTEGER PRIMARY KEY, ts INTEGER, layout TEXT,"
         "phase INTEGER, wpm REAL, passed INTEGER)"_s);
  return true;
}

QHash<int, UnitStat> Store::loadStats(const QString &layout) {
  QHash<int, UnitStat> out;
  QSqlQuery q(m_db);
  q.prepare(u"SELECT unit, hits, misses, samples, mean_ms, recent, "
            "recent_count FROM unit_stats WHERE layout = ?"_s);
  q.addBindValue(layout);
  if (!q.exec())
    return out;
  while (q.next()) {
    UnitStat s;
    s.hits = q.value(1).toInt();
    s.misses = q.value(2).toInt();
    s.samples = q.value(3).toInt();
    s.meanMs = q.value(4).toDouble();
    s.recent = static_cast<quint32>(q.value(5).toLongLong());
    s.recentCount = q.value(6).toInt();
    out.insert(q.value(0).toInt(), s);
  }
  return out;
}

QList<double> Store::recentWpm(const QString &layout, int limit,
                               int offset) const {
  QList<double> out;
  QSqlQuery q(m_db);
  q.prepare(u"SELECT wpm FROM lessons WHERE layout = ? "
            "ORDER BY id DESC LIMIT ? OFFSET ?"_s);
  q.addBindValue(layout);
  q.addBindValue(limit);
  q.addBindValue(offset);
  if (q.exec())
    while (q.next())
      out.append(q.value(0).toDouble());
  return out;
}

void Store::saveStats(const QString &layout,
                      const QHash<int, UnitStat> &stats) {
  m_db.transaction();
  QSqlQuery q(m_db);
  q.prepare(u"INSERT OR REPLACE INTO unit_stats VALUES(?,?,?,?,?,?,?,?)"_s);
  for (auto it = stats.constBegin(); it != stats.constEnd(); ++it) {
    const UnitStat &s = it.value();
    q.addBindValue(layout);
    q.addBindValue(it.key());
    q.addBindValue(s.hits);
    q.addBindValue(s.misses);
    q.addBindValue(s.samples);
    q.addBindValue(s.meanMs);
    q.addBindValue(static_cast<qlonglong>(s.recent));
    q.addBindValue(s.recentCount);
    q.exec();
  }
  m_db.commit();
}

int Store::loadInt(const QString &key, int fallback) {
  QSqlQuery q(m_db);
  q.prepare(u"SELECT value FROM meta WHERE key = ?"_s);
  q.addBindValue(key);
  if (q.exec() && q.next())
    return q.value(0).toInt();
  return fallback;
}

void Store::saveInt(const QString &key, int value) {
  QSqlQuery q(m_db);
  q.prepare(u"INSERT OR REPLACE INTO meta VALUES(?,?)"_s);
  q.addBindValue(key);
  q.addBindValue(value);
  q.exec();
}

void Store::logLesson(const QString &layout, int phase, double wpm,
                      bool passed) {
  QSqlQuery q(m_db);
  q.prepare(u"INSERT INTO lessons(ts, layout, phase, wpm, passed) "
            "VALUES(strftime('%s','now'),?,?,?,?)"_s);
  q.addBindValue(layout);
  q.addBindValue(phase);
  q.addBindValue(wpm);
  q.addBindValue(passed ? 1 : 0);
  q.exec();
}

void Store::clear(const QString &layout) {
  QSqlQuery q(m_db);
  q.prepare(u"DELETE FROM unit_stats WHERE layout = ?"_s);
  q.addBindValue(layout);
  q.exec();
}
