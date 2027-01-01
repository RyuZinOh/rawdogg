#include "app/controller.hpp"
#include "keyboard/keymap.hpp"
#include <QDate>
#include <QFileInfo>
#include <QMap>
#include <QTextBoundaryFinder>
#include <QtMath>
#include <algorithm>
#include <iterator>

using namespace Qt::StringLiterals;

namespace {
constexpr int kScanOffset = 8;
constexpr int kActivityWeeks = 27;

QList<qsizetype> clusterStarts(const QString &text) {
  QList<qsizetype> starts;
  if (text.isEmpty())
    return starts;
  QTextBoundaryFinder finder(QTextBoundaryFinder::Grapheme, text);
  starts.append(0);
  for (qsizetype p = finder.toNextBoundary(); p != -1 && p < text.size();
       p = finder.toNextBoundary())
    starts.append(p);
  return starts;
}

double mean(const QList<double> &v) {
  if (v.isEmpty())
    return 0.0;
  double s = 0.0;
  for (const double x : v)
    s += x;
  return s / static_cast<double>(v.size());
}

QVariantMap unitMap(const Progress::UnitView &v) {
  QVariantMap m;
  m.insert(u"label"_s, unitLabel(v.ch));
  m.insert(u"tries"_s, v.tries);
  m.insert(u"acc"_s, v.acc);
  m.insert(u"wpm"_s, v.wpm);
  return m;
}
} // namespace

TypingController::TypingController(QObject *parent)
    : QObject(parent), m_keyModel(this), m_strip(this), m_typing(this) {
  m_store.open();
  m_showKeyboard = m_store.loadInt(u"showKeyboard"_s, 1) != 0;
  m_progress.setTargetWpm(m_store.loadInt(u"targetWpm"_s, 15));
  m_dailyGoal = m_store.loadInt(u"dailyGoal"_s, 10);
}

TypingController::~TypingController() {
  if (!m_session.stats().isEmpty())
    m_store.saveStats(m_layout, m_session.stats());
}

void TypingController::setShowKeyboard(bool on) {
  if (m_showKeyboard == on)
    return;
  m_showKeyboard = on;
  m_store.saveInt(u"showKeyboard"_s, on ? 1 : 0);
  Q_EMIT showKeyboardChanged();
}
void TypingController::start() {
  QList<KeyCap> keys;
  QString err;
  if (!loadLayout(m_layout, QString(), keys, err)) {
    Q_EMIT layoutError(err);
    return;
  }
  m_keyModel.setKeys(keys);
  m_progress.setKeys(keys);
  m_session.setKeys(std::move(keys));
  m_session.setStats(m_store.loadStats(m_layout));
  m_keyModel.setStats(m_session.stats());
  refreshHistory();
  loadCurriculum();
}

void TypingController::loadCurriculum() {
  m_progress.clear();
  m_phasesFile.clear();
  m_lastResult.clear();
  m_lastPassed = false;
  const QString dir = u":/qt/qml/rawdogg/data/"_s;
  loadPhases(dir + u"np.toml"_s, dir + u"words_np.toml"_s);
}

bool TypingController::loadPhases(const QString &path,
                                  const QString &wordsPath) {
  QString err;
  if (!m_progress.load(path, err)) {
    Q_EMIT phasesError(err);
    return false;
  }
  if (!wordsPath.isEmpty() && !m_progress.loadWords(wordsPath, err))
    Q_EMIT phasesError(err);
  m_phasesFile = QFileInfo(path).fileName();
  loadPassed();
  nextLesson();
  refreshStrip();
  Q_EMIT curriculumChanged();
  return true;
}

QString TypingController::phaseKey() const {
  return u"phase:%1:%2"_s.arg(m_layout, m_phasesFile);
}

QString TypingController::passedKey(int phase) const {
  return phaseKey() + u":passed:%1"_s.arg(phase);
}

void TypingController::loadPassed() {
  const int target = qRound(m_progress.targetWpm());
  const int old = qMax(m_store.loadInt(phaseKey(), 0),
                       m_store.loadInt(phaseKey() + u":reached"_s, 0));
  for (int i = 0; i < m_progress.phaseCount(); ++i) {
    const int saved = m_store.loadInt(passedKey(i), -1);
    m_progress.setPassedWpm(i, saved >= 0 ? saved : (i < old ? target : 0));
    if (saved < 0)
      savePassed(i);
  }
  m_progress.retarget();
  m_store.saveInt(phaseKey(), m_progress.current());
}

void TypingController::savePassed(int phase) {
  m_store.saveInt(passedKey(phase), m_progress.passedWpm(phase));
}

void TypingController::refreshStrip() {
  m_strip.setUnits(m_progress.units(m_session));
}

void TypingController::nextLesson() {
  m_missed = false;
  m_session.setTarget(m_progress.lesson(m_session));
  rebuildClusters();
  Q_EMIT targetChanged();
  Q_EMIT typingChanged();
}

void TypingController::setTarget(const QString &text) {
  if (text == m_session.target())
    return;
  m_missed = false;
  m_session.setTarget(text);
  rebuildClusters();
  Q_EMIT targetChanged();
  Q_EMIT typingChanged();
}

void TypingController::restart() {
  if (m_progress.active()) {
    nextLesson();
    return;
  }
  m_session.restart();
  m_missed = false;
  m_typing.sync(m_session);
  Q_EMIT typingChanged();
}

void TypingController::eraseWord() {
  if (m_session.eraseWord() == Session::Result::Ignored)
    return;
  m_missed = false;
  m_typing.sync(m_session);
  Q_EMIT typingChanged();
}

void TypingController::resetProgress() {
  m_store.clear(m_layout);
  m_session.resetStats();
  for (int i = 0; i < m_progress.phaseCount(); ++i) {
    m_progress.setPassedWpm(i, 0);
    savePassed(i);
  }
  m_progress.retarget();
  m_store.saveInt(phaseKey(), m_progress.current());
  m_keyModel.setStats(m_session.stats());
  nextLesson();
  refreshHistory();
  m_lastResult.clear();
  m_lastPassed = false;
  refreshStrip();
  Q_EMIT curriculumChanged();
}

void TypingController::keyPressed(int nativeScanCode, bool shift) {
  const Session::Result r =
      m_session.press(nativeScanCode - kScanOffset, shift);
  if (r == Session::Result::Ignored)
    return;
  m_missed = r == Session::Result::Miss;
  m_typing.sync(m_session);
  if (m_progress.active() && m_session.finished()) {
    finishLesson();
    return;
  }
  if (m_session.finished()) {
    m_session.restart();
    m_typing.sync(m_session);
  }
  m_keyModel.setStats(m_session.stats());
  refreshStrip();
  Q_EMIT typingChanged();
}

void TypingController::finishLesson() {
  m_lastWpm = m_session.wpm();
  const int phase = m_progress.current();
  const int index = m_progress.index();
  const bool passed = m_progress.gatePassed(m_session);
  m_lastPassed = passed;
  m_lastResult = passed ? u"passed, next phase unlocked"_s
                        : m_progress.gateReason(m_session);
  const double acc = m_session.accuracy();
  const double secs = m_session.seconds();
  m_result = buildResult(passed);
  if (passed) {
    m_progress.advance();
    savePassed(index);
  }
  m_store.saveStats(m_layout, m_session.stats());
  m_store.saveInt(phaseKey(), m_progress.current());
  m_store.logLesson(m_layout, phase, m_lastWpm, acc, secs, passed);
  refreshHistory();
  m_keyModel.setStats(m_session.stats());
  refreshStrip();
  nextLesson();
  Q_EMIT curriculumChanged();
  Q_EMIT lessonFinished();
}

QVariantMap TypingController::buildResult(bool passed) const {
  const auto &tr = m_session.trace();
  const double secs = m_session.seconds();
  const double best = m_store.bestWpm(m_layout);
  QVariantList wpmSeries, errSeries;
  if (!tr.empty()) {
    constexpr int kWin = 3;
    const qint64 lastMs = tr.back().ms;
    const int n = qMax(1, qCeil(static_cast<double>(lastMs) / 1000.0));
    const auto at = [&](qint64 ms) {
      const auto it = std::upper_bound(
          tr.cbegin(), tr.cend(), ms,
          [](qint64 v, const Session::Sample &s) { return v < s.ms; });
      return it == tr.cbegin() ? Session::Sample{0, 0, 0} : *std::prev(it);
    };
    for (int t = 1; t <= n; ++t) {
      const qint64 endMs = t == n ? lastMs : t * 1000;
      const qint64 startMs = qMax<qint64>(0, endMs - kWin * 1000);
      const double minutes = static_cast<double>(endMs - startMs) / 60000.0;
      const int dc = at(endMs).chars - at(startMs).chars;
      wpmSeries << (minutes > 0 ? qMax(0.0, dc / 5.0 / minutes) : 0.0);
      errSeries << (at(endMs).errors - at((t - 1) * 1000).errors);
    }
  }
  QVariantList keys;
  for (const Progress::UnitView &v : m_progress.units(m_session))
    if (v.focus)
      keys << unitMap(v);
  QVariantMap r;
  r.insert(u"wpm"_s, m_session.wpm());
  r.insert(u"acc"_s, m_session.accuracy() * 100.0);
  r.insert(u"secs"_s, secs);
  r.insert(u"errors"_s, m_session.errors());
  r.insert(u"chars"_s, m_typing.count());
  r.insert(u"passed"_s, passed);
  r.insert(u"phase"_s, m_progress.label());
  r.insert(u"best"_s, best);
  r.insert(u"newBest"_s, best > 0.0 && m_session.wpm() > best);
  r.insert(u"wpmSeries"_s, wpmSeries);
  r.insert(u"errSeries"_s, errSeries);
  r.insert(u"keys"_s, keys);
  return r;
}

void TypingController::rebuildClusters() {
  const QString &t = m_session.target();
  const QList<qsizetype> starts = clusterStarts(t);
  QStringList texts;
  QList<int> cps;
  texts.reserve(starts.size());
  cps.reserve(starts.size());
  for (qsizetype i = 0; i < starts.size(); ++i) {
    const qsizetype end = i + 1 < starts.size() ? starts[i + 1] : t.size();
    const QString c = t.mid(starts[i], end - starts[i]);
    texts << c;
    cps << static_cast<int>(c.toUcs4().size());
  }
  m_typing.setClusters(texts, cps);
}

void TypingController::refreshActivity() {
  const QMap<QDate, int> counts = m_store.dailyCounts();
  const QDate today = QDate::currentDate();
  m_practicedToday = counts.contains(today);
  m_streak = 0;
  for (QDate d = m_practicedToday ? today : today.addDays(-1);
       counts.contains(d); d = d.addDays(-1))
    ++m_streak;
  m_bestStreak = 0;
  int run = 0;
  QDate prev;
  for (auto it = counts.constBegin(); it != counts.constEnd(); ++it) {
    run = prev.isValid() && it.key() == prev.addDays(1) ? run + 1 : 1;
    m_bestStreak = qMax(m_bestStreak, run);
    prev = it.key();
  }
  const int total = kActivityWeeks * 7;
  const QDate start =
      today.addDays(-(today.dayOfWeek() % 7) - (kActivityWeeks - 1) * 7);
  int maxCount = 0;
  m_activityTotal = 0;
  m_activeDays = 0;
  for (QDate d = start; d <= today; d = d.addDays(1)) {
    const int c = counts.value(d, 0);
    maxCount = qMax(maxCount, c);
    m_activityTotal += c;
    if (c > 0)
      ++m_activeDays;
  }
  m_activity.clear();
  m_activity.reserve(total);
  for (int i = 0; i < total; ++i) {
    const QDate day = start.addDays(i);
    const int c = day > today ? 0 : counts.value(day, 0);
    const int level =
        c > 0 && maxCount > 0
            ? qBound(1, qCeil(double(c) / double(maxCount) * 4.0), 4)
            : 0;
    QVariantMap cell;
    cell.insert(u"date"_s, day.toString(Qt::ISODate));
    cell.insert(u"count"_s, c);
    cell.insert(u"level"_s, level);
    cell.insert(u"future"_s, day > today);
    m_activity.append(cell);
  }
}

void TypingController::refreshHistory() {
  m_wpmHistory = m_store.recentWpm(m_layout, 20, 0);
  std::reverse(m_wpmHistory.begin(), m_wpmHistory.end());
  m_avgWpm = mean(m_store.recentWpm(m_layout, 10, 0));
  const QList<double> prevWpm = m_store.recentWpm(m_layout, 10, 10);
  m_wpmDelta = prevWpm.isEmpty() ? 0.0 : m_avgWpm - mean(prevWpm);
  m_avgAcc = mean(m_store.recentAcc(m_layout, 10, 0)) * 100.0;
  const QList<double> prevAcc = m_store.recentAcc(m_layout, 10, 10);
  m_accDelta = prevAcc.isEmpty() ? 0.0 : m_avgAcc - mean(prevAcc) * 100.0;
  m_dailyMinutes = m_store.todaySeconds() / 60.0;
  refreshActivity();
  Q_EMIT historyChanged();
}

void TypingController::setTargetWpm(double wpm) {
  const int oldTarget = qRound(m_progress.targetWpm());
  const int oldPhase = m_progress.current();
  m_progress.setTargetWpm(wpm);
  const int newTarget = qRound(m_progress.targetWpm());
  if (oldTarget == newTarget)
    return;
  m_store.saveInt(u"targetWpm"_s, newTarget);
  m_progress.retarget();
  if (m_progress.current() != oldPhase) {
    m_store.saveInt(phaseKey(), m_progress.current());
    nextLesson();
  }
  refreshStrip();
  Q_EMIT curriculumChanged();
  Q_EMIT targetWpmChanged();
  Q_EMIT typingChanged();
}

void TypingController::setDailyGoal(double minutes) {
  m_dailyGoal = qBound(1.0, minutes, 240.0);
  m_store.saveInt(u"dailyGoal"_s, qRound(m_dailyGoal));
  Q_EMIT historyChanged();
}

QString TypingController::charFor(int nativeScanCode, bool shift) const {
  const char32_t ch = m_session.charFor(nativeScanCode - kScanOffset, shift);
  return ch == 0 ? QString() : QString::fromUcs4(&ch, 1);
}
