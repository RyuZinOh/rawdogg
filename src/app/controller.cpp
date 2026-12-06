#include "app/controller.hpp"
#include "keyboard/keymap.hpp"
#include <QFileInfo>
#include <QList>
#include <QTextBoundaryFinder>
#include <QVariantMap>

using namespace Qt::StringLiterals;

namespace {

constexpr int kScanOffset = 8;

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

qsizetype utf16Index(const QString &text, size_t codePoints) {
  qsizetype idx = 0;
  for (size_t i = 0; i < codePoints && idx < text.size(); ++i)
    idx += text[idx].isHighSurrogate() ? 2 : 1;
  return idx;
}
static double mean(const QList<double> &v) {
  if (v.isEmpty())
    return 0.0;
  double s = 0.0;
  for (const double x : v)
    s += x;
  return s / static_cast<double>(v.size());
}

} // namespace

TypingController::TypingController(QObject *parent)
    : QObject(parent), m_keyModel(this) {
  m_store.open();
  m_progress.setTargetWpm(m_store.loadInt(u"targetWpm"_s, 15));
  m_dailyGoal = m_store.loadInt(u"dailyGoal"_s, 10);
}

QStringList TypingController::clusters() const {
  const QString &t = m_session.target();
  const QList<qsizetype> starts = clusterStarts(t);
  QStringList out;
  for (qsizetype i = 0; i < starts.size(); ++i) {
    const qsizetype end = i + 1 < starts.size() ? starts[i + 1] : t.size();
    out << t.mid(starts[i], end - starts[i]);
  }
  return out;
}

int TypingController::clusterIndex() const {
  const QString &t = m_session.target();
  const QList<qsizetype> starts = clusterStarts(t);
  const qsizetype idx = utf16Index(t, m_session.pos());
  if (idx >= t.size())
    return static_cast<int>(starts.size());
  int cur = 0;
  for (qsizetype i = 0; i < starts.size(); ++i)
    if (starts[i] <= idx)
      cur = static_cast<int>(i);
  return cur;
}

QList<int> TypingController::clusterStates() const {
  const QStringList cl = clusters();
  const size_t pos = m_session.pos();
  QList<int> out;
  size_t cp = 0;
  for (const QString &c : cl) {
    size_t n = 0;
    for (qsizetype k = 0; k < c.size(); ++k) {
      if (c[k].isHighSurrogate() && k + 1 < c.size())
        ++k;
      ++n;
    }
    bool wrong = false;
    for (size_t i = cp; i < cp + n && i < pos; ++i)
      if (m_session.wrongAt(i))
        wrong = true;
    out << (wrong ? 2 : (pos >= cp + n ? 1 : 0));
    cp += n;
  }
  return out;
}

void TypingController::refreshHistory() {
  m_avgWpm = mean(m_store.recentWpm(m_layout, 10, 0));
  const QList<double> prevWpm = m_store.recentWpm(m_layout, 10, 10);
  m_wpmDelta = prevWpm.isEmpty() ? 0.0 : m_avgWpm - mean(prevWpm);

  m_avgAcc = mean(m_store.recentAcc(m_layout, 10, 0)) * 100.0;
  const QList<double> prevAcc = m_store.recentAcc(m_layout, 10, 10);
  m_accDelta = prevAcc.isEmpty() ? 0.0 : m_avgAcc - mean(prevAcc) * 100.0;

  m_dailyMinutes = m_store.todaySeconds() / 60.0;
  Q_EMIT historyChanged();
}

void TypingController::setTargetWpm(double wpm) {
  m_progress.setTargetWpm(wpm);
  m_store.saveInt(u"targetWpm"_s, qRound(m_progress.targetWpm()));
  Q_EMIT progressChanged();
}
void TypingController::setDailyGoal(double minutes) {
  m_dailyGoal = qBound(1.0, minutes, 240.0);
  m_store.saveInt(u"dailyGoal"_s, qRound(m_dailyGoal));
  Q_EMIT historyChanged();
}

QString TypingController::phaseKey() const {
  return u"phase:%1:%2"_s.arg(m_layout, m_phasesFile);
}

bool TypingController::setLayout(const QString &layout,
                                 const QString &variant) {
  QList<KeyCap> keys;
  QString err;
  if (!loadLayout(layout, variant, keys, err)) {
    Q_EMIT layoutError(err);
    return false;
  }
  m_layout = variant.isEmpty() ? layout : layout + u"-"_s + variant;
  m_keyModel.setKeys(keys);
  m_progress.setKeys(keys);
  m_session.setKeys(std::move(keys));
  m_session.setStats(m_store.loadStats(m_layout));
  m_keyModel.setStats(m_session.stats());
  refreshHistory();
  Q_EMIT progressChanged();
  return true;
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
  m_progress.setCurrent(m_store.loadInt(phaseKey(), 0));
  nextLesson();
  Q_EMIT progressChanged();
  return true;
}

void TypingController::nextLesson() {
  m_missed = false;
  m_session.setTarget(m_progress.lesson(m_session));
  Q_EMIT targetChanged();
}

QVariantList TypingController::strip() const {
  QVariantList out;
  for (const Progress::UnitView &v : m_progress.units(m_session)) {
    QString label = QString::fromUcs4(&v.ch, 1);
    if (QChar::isMark(v.ch))
      label = QString(QChar(char16_t(0x25CC))) + label;
    QVariantMap m;
    m.insert(u"label"_s, label);
    m.insert(u"locked"_s, v.locked);
    m.insert(u"passed"_s, v.passed);
    m.insert(u"focus"_s, v.focus);
    m.insert(u"tries"_s, v.tries);
    m.insert(u"acc"_s, v.acc);
    m.insert(u"wpm"_s, v.wpm);
    out.append(m);
  }
  return out;
}

void TypingController::setTarget(const QString &text) {
  if (text == m_session.target())
    return;
  m_missed = false;
  m_session.setTarget(text);
  Q_EMIT targetChanged();
  Q_EMIT progressChanged();
}

void TypingController::restart() {
  m_missed = false;
  m_session.restart();
  Q_EMIT progressChanged();
}

void TypingController::resetProgress() {
  m_store.clear(m_layout);
  m_session.resetStats();
  m_progress.setCurrent(0);
  m_store.saveInt(phaseKey(), 0);
  m_keyModel.setStats(m_session.stats());
  nextLesson();
  refreshHistory();
  m_lastResult.clear();
  m_lastPassed = false;
  Q_EMIT progressChanged();
}

void TypingController::keyPressed(int nativeScanCode, bool shift) {
  const Session::Result r =
      m_session.press(nativeScanCode - kScanOffset, shift);
  if (r == Session::Result::Ignored)
    return;
  m_missed = r == Session::Result::Miss;

  if (m_progress.active() && m_session.finished()) {
    m_lastWpm = m_session.wpm();
    const bool passed = m_progress.gatePassed(m_session);
    m_lastPassed = passed;
    m_lastResult = passed ? u"passed, next phase unlocked"_s
                          : m_progress.gateReason(m_session);
    const double acc = m_session.accuracy();
    const double secs = m_session.seconds();
    if (passed)
      m_progress.advance();
    m_store.saveStats(m_layout, m_session.stats());
    m_store.saveInt(phaseKey(), m_progress.current());
    m_store.logLesson(m_layout, m_progress.current(), m_lastWpm, acc, secs,
                      passed);
    refreshHistory();
    nextLesson();
  }
  m_keyModel.setStats(m_session.stats());
  Q_EMIT progressChanged();
}
