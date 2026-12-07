#include "app/controller.hpp"
#include "keyboard/keymap.hpp"
#include <QFile>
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
  m_available = availableLayouts();
  for (const LayoutInfo &l : m_available) {
    QVariantMap m;
    m.insert(u"layout"_s, l.layout);
    m.insert(u"variant"_s, l.variant);
    m.insert(u"title"_s, l.title);
    m.insert(u"key"_s, l.key());
    m_layoutList.append(m);
  }
}
void TypingController::eraseWord() {
  if (m_session.eraseWord() == Session::Result::Ignored)
    return;
  m_missed = false;
  Q_EMIT progressChanged();
}

void TypingController::rebuildClusters() {
  m_clusters.clear();
  m_clusterCps.clear();
  const QString &t = m_session.target();
  const QList<qsizetype> starts = clusterStarts(t);
  for (qsizetype i = 0; i < starts.size(); ++i) {
    const qsizetype end = i + 1 < starts.size() ? starts[i + 1] : t.size();
    const QString c = t.mid(starts[i], end - starts[i]);
    m_clusters << c;
    m_clusterCps << static_cast<int>(c.toUcs4().size());
  }
}

int TypingController::clusterIndex() const {
  const size_t pos = m_session.pos();
  size_t cp = 0;
  for (int i = 0; i < m_clusterCps.size(); ++i) {
    cp += static_cast<size_t>(m_clusterCps[i]);
    if (pos < cp)
      return i;
  }
  return static_cast<int>(m_clusters.size());
}

QList<int> TypingController::clusterStates() const {
  const size_t pos = m_session.pos();
  QList<int> out;
  size_t cp = 0;
  for (const int n : m_clusterCps) {
    bool wrong = false;
    for (size_t i = cp; i < cp + static_cast<size_t>(n) && i < pos; ++i)
      if (m_session.wrongAt(i))
        wrong = true;
    out << (wrong ? 2 : (pos >= cp + static_cast<size_t>(n) ? 1 : 0));
    cp += static_cast<size_t>(n);
  }
  return out;
}
QStringList TypingController::clusterTyped() const {
  const size_t pos = m_session.pos();
  const QList<uint> typed = m_session.typed().toUcs4();
  QStringList out;
  size_t cp = 0;
  for (const int n : m_clusterCps) {
    const size_t end = cp + static_cast<size_t>(n);
    bool wrong = false;
    for (size_t i = cp; i < end && i < pos; ++i)
      if (m_session.wrongAt(i))
        wrong = true;
    QString s;
    if (wrong) {
      for (size_t i = cp;
           i < end && i < pos && i < static_cast<size_t>(typed.size()); ++i) {
        const char32_t ch =
            static_cast<char32_t>(typed[static_cast<qsizetype>(i)]);
        if (ch == U' ')
          s += QChar(char16_t(0x2423));
        else {
          if (s.isEmpty() && QChar::isMark(ch))
            s += QChar(char16_t(0x25CC));
          s += QString::fromUcs4(&ch, 1);
        }
      }
    }
    out << s;
    cp = end;
  }
  return out;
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
  m_layoutCode = layout;
  m_layout = variant.isEmpty() ? layout : layout + u"-"_s + variant;
  m_layoutTitle = m_layout;
  for (const LayoutInfo &l : m_available)
    if (l.key() == m_layout)
      m_layoutTitle = l.title;
  m_keys = keys;
  m_keyModel.setKeys(keys);
  m_progress.setKeys(keys);
  m_session.setKeys(std::move(keys));
  m_session.setStats(m_store.loadStats(m_layout));
  m_keyModel.setStats(m_session.stats());
  refreshHistory();
  Q_EMIT layoutChanged();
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
  rebuildClusters();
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
    m.insert(u"stage"_s, v.stage);
    m.insert(u"stageName"_s, v.stageName);
    out.append(m);
  }
  return out;
}

void TypingController::setTarget(const QString &text) {
  if (text == m_session.target())
    return;
  m_missed = false;
  m_session.setTarget(text);
  rebuildClusters();
  Q_EMIT targetChanged();
  Q_EMIT progressChanged();
}

void TypingController::restart() {
  if (m_progress.active())
    nextLesson();
  else
    m_session.restart();
  m_missed = false;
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
    const int phase = m_progress.current();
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
    m_store.logLesson(m_layout, phase, m_lastWpm, acc, secs, passed);
    refreshHistory();
    nextLesson();
    Q_EMIT lessonFinished();
  } else if (m_session.finished()) {
    m_session.restart();
  }
  m_keyModel.setStats(m_session.stats());
  Q_EMIT progressChanged();
}

bool TypingController::selectLayout(const QString &layout,
                                    const QString &variant) {
  if (!setLayout(layout, variant))
    return false;
  m_store.saveText(u"layout"_s, layout);
  m_store.saveText(u"variant"_s, variant);
  loadCurriculum();
  return true;
}

void TypingController::restoreLayout() {
  const QString layout = m_store.loadText(u"layout"_s, u"np"_s);
  const QString variant = m_store.loadText(u"variant"_s, QString());
  if (!selectLayout(layout, variant))
    selectLayout(u"np"_s);
}

void TypingController::loadCurriculum() {
  m_progress.clear();
  m_phasesFile.clear();
  m_lastResult.clear();
  m_lastPassed = false;
  const QString dir = u":/qt/qml/rawdogg/data/"_s;
  const QString phases = dir + m_layoutCode + u".toml"_s;
  const QString words = dir + u"words_"_s + m_layoutCode + u".toml"_s;
  if (QFile::exists(phases))
    loadPhases(phases, QFile::exists(words) ? words : QString());
  if (!m_progress.active())
    setTarget(freeTarget());
  Q_EMIT progressChanged();
}

QString TypingController::freeTarget() const {
  QStringList letters;
  for (const KeyCap &k : m_keys)
    if (k.row == 2 && k.base != 0 && !QChar::isMark(k.base) &&
        QChar::isPrint(k.base))
      letters << QString::fromUcs4(&k.base, 1);
  QStringList words;
  for (qsizetype i = 0; i + 3 <= letters.size(); ++i)
    words << letters.mid(i, 3).join(QString());
  return words.join(u' ');
}
