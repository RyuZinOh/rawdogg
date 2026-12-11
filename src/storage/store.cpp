#include "storage/store.hpp"
#include <QDebug>
#include <QDir>
#include <QSqlError>
#include <QSqlQuery>
#include <QSqlRecord>
#include <QStandardPaths>

using namespace Qt::StringLiterals;

namespace {

bool run(QSqlQuery &q, const QString &sql) {
  if (q.exec(sql))
    return true;
  qWarning() << "sql failed:" << q.lastError().text() << "|" << sql;
  return false;
}

bool run(QSqlQuery &q) {
  if (q.exec())
    return true;
  qWarning() << "sql failed:" << q.lastError().text() << "|" << q.lastQuery();
  return false;
}

} // namespace

bool Store::open() {
  const QString dir =
      QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) +
      u"/rawdogg"_s;
  QDir().mkpath(dir);
  m_db = QSqlDatabase::addDatabase(u"QSQLITE"_s, u"rawdogg"_s);
  m_db.setDatabaseName(dir + u"/progress.db"_s);
  if (!m_db.open()) {
    qWarning() << "cannot open db:" << m_db.lastError().text();
    return false;
  }
  QSqlQuery q(m_db);
  bool ok = true;
  ok &= run(q, u"PRAGMA journal_mode=WAL"_s);
  ok &= run(q, u"CREATE TABLE IF NOT EXISTS meta("
               "key TEXT PRIMARY KEY, value INTEGER)"_s);
  ok &= run(q, u"CREATE TABLE IF NOT EXISTS unit_stats("
               "layout TEXT, unit INTEGER, hits INTEGER, misses INTEGER,"
               "samples INTEGER, mean_ms REAL, recent INTEGER,"
               "recent_count INTEGER, PRIMARY KEY(layout, unit))"_s);
  ok &= run(q, u"CREATE TABLE IF NOT EXISTS lessons("
               "id INTEGER PRIMARY KEY, ts INTEGER, layout TEXT,"
               "phase INTEGER, wpm REAL, passed INTEGER)"_s);
  if (m_db.record(u"lessons"_s).indexOf(u"acc"_s) < 0)
    ok &= run(q, u"ALTER TABLE lessons ADD COLUMN acc REAL DEFAULT 0"_s);
  if (m_db.record(u"lessons"_s).indexOf(u"secs"_s) < 0)
    ok &= run(q, u"ALTER TABLE lessons ADD COLUMN secs REAL DEFAULT 0"_s);
  if (m_db.record(u"unit_stats"_s).indexOf(u"best_wpm"_s) < 0)
    ok &=
        run(q, u"ALTER TABLE unit_stats ADD COLUMN best_wpm REAL DEFAULT 0"_s);
  return ok;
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
  if (run(q))
    while (q.next())
      out.append(q.value(0).toDouble());
  return out;
}

int Store::loadInt(const QString &key, int fallback) {
  QSqlQuery q(m_db);
  q.prepare(u"SELECT value FROM meta WHERE key = ?"_s);
  q.addBindValue(key);
  if (run(q) && q.next())
    return q.value(0).toInt();
  return fallback;
}

void Store::saveInt(const QString &key, int value) {
  QSqlQuery q(m_db);
  q.prepare(u"INSERT OR REPLACE INTO meta VALUES(?,?)"_s);
  q.addBindValue(key);
  q.addBindValue(value);
  run(q);
}

QString Store::loadText(const QString &key, const QString &fallback) {
  QSqlQuery q(m_db);
  q.prepare(u"SELECT value FROM meta WHERE key = ?"_s);
  q.addBindValue(key);
  if (run(q) && q.next())
    return q.value(0).toString();
  return fallback;
}

void Store::saveText(const QString &key, const QString &value) {
  QSqlQuery q(m_db);
  q.prepare(u"INSERT OR REPLACE INTO meta VALUES(?,?)"_s);
  q.addBindValue(key);
  q.addBindValue(value);
  run(q);
}

QHash<int, UnitStat> Store::loadStats(const QString &layout) {
  QHash<int, UnitStat> out;
  QSqlQuery q(m_db);
  q.prepare(u"SELECT unit, hits, misses, samples, mean_ms, recent, "
            "recent_count, best_wpm FROM unit_stats WHERE layout = ?"_s);
  q.addBindValue(layout);
  if (!run(q))
    return out;
  while (q.next()) {
    UnitStat s;
    s.hits = q.value(1).toInt();
    s.misses = q.value(2).toInt();
    s.samples = q.value(3).toInt();
    s.meanMs = q.value(4).toDouble();
    s.recent = static_cast<quint32>(q.value(5).toLongLong());
    s.recentCount = q.value(6).toInt();
    s.bestWpm = q.value(7).toDouble();
    out.insert(q.value(0).toInt(), s);
  }
  return out;
}

void Store::saveStats(const QString &layout,
                      const QHash<int, UnitStat> &stats) {
  if (!m_db.transaction()) {
    qWarning() << "transaction failed:" << m_db.lastError().text();
    return;
  }
  QSqlQuery q(m_db);
  q.prepare(u"INSERT OR REPLACE INTO unit_stats(layout, unit, hits, misses, "
            "samples, mean_ms, recent, recent_count, best_wpm) "
            "VALUES(?,?,?,?,?,?,?,?,?)"_s);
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
    q.addBindValue(s.bestWpm);
    if (!run(q)) {
      m_db.rollback();
      return;
    }
  }
  if (!m_db.commit())
    qWarning() << "commit failed:" << m_db.lastError().text();
}

void Store::logLesson(const QString &layout, int phase, double wpm, double acc,
                      double secs, bool passed) {
  QSqlQuery q(m_db);
  q.prepare(u"INSERT INTO lessons(ts, layout, phase, wpm, acc, secs, passed) "
            "VALUES(strftime('%s','now'),?,?,?,?,?,?)"_s);
  q.addBindValue(layout);
  q.addBindValue(phase);
  q.addBindValue(wpm);
  q.addBindValue(acc);
  q.addBindValue(secs);
  q.addBindValue(passed ? 1 : 0);
  run(q);
}

void Store::clear(const QString &layout) {
  QSqlQuery q(m_db);
  q.prepare(u"DELETE FROM unit_stats WHERE layout = ?"_s);
  q.addBindValue(layout);
  run(q);
}

QList<double> Store::recentAcc(const QString &layout, int limit,
                               int offset) const {
  QList<double> out;
  QSqlQuery q(m_db);
  q.prepare(u"SELECT acc FROM lessons WHERE layout = ? AND acc > 0 "
            "ORDER BY id DESC LIMIT ? OFFSET ?"_s);
  q.addBindValue(layout);
  q.addBindValue(limit);
  q.addBindValue(offset);
  if (run(q))
    while (q.next())
      out.append(q.value(0).toDouble());
  return out;
}

double Store::todaySeconds() const {
  QSqlQuery q(m_db);
  if (run(q, u"SELECT COALESCE(SUM(secs), 0) FROM lessons WHERE ts >= "
             "strftime('%s','now','localtime','start of day','utc')"_s) &&
      q.next())
    return q.value(0).toDouble();
  return 0.0;
}

double Store::bestWpm(const QString &layout) const {
  QSqlQuery q(m_db);
  q.prepare(u"SELECT COALESCE(MAX(wpm), 0) FROM lessons WHERE layout = ?"_s);
  q.addBindValue(layout);
  if (run(q) && q.next())
    return q.value(0).toDouble();
  return 0.0;
}

QMap<QDate, int> Store::dailyCounts() const {
  QMap<QDate, int> out;
  QSqlQuery q(m_db);
  if (!run(q, u"SELECT date(ts,'unixepoch','localtime') AS d, COUNT(*) "
              "FROM lessons GROUP BY d"_s))
    return out;
  while (q.next()) {
    const QDate d = QDate::fromString(q.value(0).toString(), Qt::ISODate);
    if (d.isValid())
      out.insert(d, q.value(1).toInt());
  }
  return out;
}
