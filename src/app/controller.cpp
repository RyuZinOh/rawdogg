#include "app/controller.hpp"
#include "keyboard/keymap.hpp"
#include <QList>
#include <QTextBoundaryFinder>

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

} // namespace

TypingController::TypingController(QObject *parent)
    : QObject(parent), m_keyModel(this) {}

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
    out << (wrong ? 2 : pos >= cp + n ? 1 : 0);
    cp += n;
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

bool TypingController::setLayout(const QString &layout,
                                 const QString &variant) {
  QList<KeyCap> keys;
  QString err;
  if (!loadLayout(layout, variant, keys, err)) {
    Q_EMIT layoutError(err);
    return false;
  }
  m_keyModel.setKeys(keys);
  m_progress.setKeys(keys);
  m_session.setKeys(std::move(keys));
  m_keyModel.setStats(m_session.stats());
  Q_EMIT progressChanged();
  return true;
}

bool TypingController::loadPhases(const QString &path) {
  QString err;
  if (!m_progress.load(path, err)) {
    Q_EMIT phasesError(err);
    return false;
  }
  nextLesson();
  Q_EMIT progressChanged();
  return true;
}

void TypingController::nextLesson() {
  m_missed = false;
  m_session.setTarget(m_progress.lesson());
  Q_EMIT targetChanged();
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

void TypingController::keyPressed(int nativeScanCode, bool shift) {
  const Session::Result r =
      m_session.press(nativeScanCode - kScanOffset, shift);
  if (r == Session::Result::Ignored)
    return;

  m_missed = r == Session::Result::Miss;

  if (m_progress.active() && m_session.finished()) {
    m_lastWpm = m_session.wpm();
    if (m_progress.gatePassed(m_session))
      m_progress.advance();
    nextLesson();
  }

  m_keyModel.setStats(m_session.stats());
  Q_EMIT progressChanged();
}
