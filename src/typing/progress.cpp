#include "typing/progress.hpp"
#include <QRandomGenerator>
#include <QStringList>

using namespace Qt::StringLiterals;

namespace {

constexpr int kMinAttempts = 20;
constexpr double kMinAccuracy = 0.95;
constexpr int kWords = 26;

bool validWord(const QList<char32_t> &w) {
  for (qsizetype i = 0; i < w.size(); ++i) {
    if (!QChar::isMark(w[i]))
      continue;
    if (i == 0 || !QChar::isLetter(w[i - 1]))
      return false;
  }
  return true;
}

QString toString(const QList<char32_t> &w) {
  QString s;
  for (const char32_t ch : w)
    s += QString::fromUcs4(&ch, 1);
  return s;
}

char32_t pickWeighted(const QList<char32_t> &units,
                      const QList<double> &weights, QRandomGenerator &rng) {
  double total = 0.0;
  for (const double w : weights)
    total += w;
  double r = rng.generateDouble() * total;
  for (qsizetype i = 0; i < units.size(); ++i) {
    r -= weights[i];
    if (r <= 0.0)
      return units[i];
  }
  return units.last();
}

} // namespace

bool Progress::load(const QString &path, QString &error) {
  QList<Stage> stages;
  if (!loadPhasesFile(path, stages, error))
    return false;
  if (!m_keys.isEmpty() && !checkPhases(stages, m_keys, error))
    return false;

  m_stages = std::move(stages);
  m_flat.clear();
  for (int s = 0; s < m_stages.size(); ++s)
    for (int p = 0; p < m_stages[s].phases.size(); ++p)
      m_flat.append(Entry{s, p, m_stages[s].phases[p]});
  m_cur = 0;
  m_complete = false;
  return true;
}

QString Progress::label() const {
  if (!active())
    return QString();
  const Entry &e = m_flat[m_cur];
  const Stage &s = m_stages[e.stage];
  QString out = u"%1  -  phase %2/%3"_s.arg(
      s.name, QString::number(e.index + 1),
      QString::number(static_cast<int>(s.phases.size())));
  if (m_complete)
    out += u"  (all phases done)"_s;
  return out;
}

QList<Progress::UnitView> Progress::units(const Session &s) const {
  QList<UnitView> out;
  QList<char32_t> seen;
  for (int i = 0; i < m_flat.size(); ++i) {
    for (const char32_t ch : {m_flat[i].phase.first, m_flat[i].phase.second}) {
      if (seen.contains(ch))
        continue;
      seen.append(ch);
      UnitView v;
      v.ch = ch;
      v.locked = i > m_cur;
      v.focus = i == m_cur;
      if (const auto hit = findChar(m_keys, ch)) {
        const UnitStat st =
            s.stat(static_cast<int>(hit->key->evdev), hit->shift);
        v.tries = st.recentCount;
        v.acc = st.recentAccuracy();
        v.wpm = st.samples > 0 && st.meanMs > 0 ? 12000.0 / st.meanMs : 0.0;
        v.passed = unitPassed(s, ch);
      }
      out.append(v);
    }
  }
  return out;
}

int Progress::focusEvdev(int which) const {
  if (!active())
    return -1;
  const Phase &p = m_flat[m_cur].phase;
  const auto hit = findChar(m_keys, which == 0 ? p.first : p.second);
  return hit ? static_cast<int>(hit->key->evdev) : -1;
}

bool Progress::unitPassed(const Session &s, char32_t ch) const {
  const auto hit = findChar(m_keys, ch);
  if (!hit)
    return false;
  const UnitStat st = s.stat(static_cast<int>(hit->key->evdev), hit->shift);
  return st.recentCount >= kMinAttempts &&
         st.recentAccuracy() >= kMinAccuracy && st.samples > 0 &&
         st.meanMs <= m_targetMs;
}

bool Progress::gatePassed(const Session &s) const {
  if (!active())
    return false;
  const Phase &p = m_flat[m_cur].phase;
  return unitPassed(s, p.first) && unitPassed(s, p.second);
}

QString Progress::gateReason(const Session &s) const {
  if (!active())
    return QString();
  const Phase &p = m_flat[m_cur].phase;
  QStringList issues;
  for (const char32_t ch : {p.first, p.second}) {
    const auto hit = findChar(m_keys, ch);
    if (!hit)
      continue;
    const UnitStat st = s.stat(static_cast<int>(hit->key->evdev), hit->shift);
    QStringList parts;
    if (st.recentCount < kMinAttempts)
      parts << u"tries %1/%2"_s.arg(st.recentCount).arg(kMinAttempts);
    if (st.recentAccuracy() < kMinAccuracy)
      parts << u"accuracy %1%, need %2%"_s
                   .arg(qRound(st.recentAccuracy() * 100.0))
                   .arg(qRound(kMinAccuracy * 100.0));
    if (st.samples == 0)
      parts << u"no speed data yet"_s;
    else if (st.meanMs > m_targetMs)
      parts << u"speed %1 wpm, need %2"_s.arg(qRound(12000.0 / st.meanMs))
                   .arg(qRound(targetWpm()));
    if (!parts.isEmpty())
      issues << QString::fromUcs4(&ch, 1) + u": "_s + parts.join(u", "_s);
  }
  return issues.join(u"      "_s);
}

QString Progress::summary(const Session &s) const {
  if (!active())
    return QString();
  const Phase &p = m_flat[m_cur].phase;
  QStringList lines;
  for (const char32_t ch : {p.first, p.second}) {
    UnitStat st;
    if (const auto hit = findChar(m_keys, ch))
      st = s.stat(static_cast<int>(hit->key->evdev), hit->shift);
    const QString tries =
        u"%1/%2"_s.arg(QString::number(qMin(st.recentCount, kMinAttempts)),
                       QString::number(kMinAttempts));
    const QString acc =
        QString::number(qRound(st.recentAccuracy() * 100.0)) + u"%"_s;
    const QString now =
        st.samples > 0 && st.meanMs > 0
            ? QString::number(qRound(12000.0 / st.meanMs)) + u" wpm"_s
            : u"- wpm"_s;
    const QString top = st.bestWpm > 0
                            ? QString::number(qRound(st.bestWpm)) + u" wpm"_s
                            : u"-"_s;
    lines << u"%1    tries %2    acc %3    %4    top %5%6"_s.arg(
        QString::fromUcs4(&ch, 1), tries, acc, now, top,
        unitPassed(s, ch) ? u"    ok"_s : QString());
  }
  return lines.join(u'\n');
}

void Progress::advance() {
  if (m_cur + 1 < m_flat.size())
    ++m_cur;
  else
    m_complete = true;
}

QList<char32_t> Progress::pool() const {
  QList<char32_t> out;
  for (int i = 0; i <= m_cur; ++i) {
    for (const char32_t ch : {m_flat[i].phase.first, m_flat[i].phase.second}) {
      if (!out.contains(ch))
        out.append(ch);
    }
  }
  return out;
}

double Progress::weight(const Session &s, char32_t ch) const {
  const auto hit = findChar(m_keys, ch);
  if (!hit)
    return 1.0;
  const UnitStat st = s.stat(static_cast<int>(hit->key->evdev), hit->shift);
  if (st.recentCount == 0)
    return 1.0;
  double w = 1.0 + 10.0 * (1.0 - st.recentAccuracy());
  if (st.samples > 0 && st.meanMs > m_targetMs)
    w += qMin(3.0, st.meanMs / m_targetMs - 1.0);
  return w;
}

QString Progress::lesson(const Session &s) const {
  if (!active())
    return QString();
  QRandomGenerator &rng = *QRandomGenerator::global();
  const QList<char32_t> units = pool();
  const Phase &f = m_flat[m_cur].phase;

  QList<double> weights;
  for (const char32_t ch : units)
    weights.append(weight(s, ch));

  QList<char32_t> letters;
  for (const char32_t ch : units)
    if (QChar::isLetter(ch))
      letters.append(ch);

  QStringList words;
  for (int w = 0; w < kWords; ++w) {
    const int len = 2 + rng.bounded(3);
    QList<char32_t> word;
    for (int attempt = 0; attempt < 60; ++attempt) {
      word.clear();
      const int guaranteed = rng.bounded(len);
      for (int i = 0; i < len; ++i) {
        if (i == guaranteed)
          word.append(rng.bounded(2) ? f.second : f.first);
        else
          word.append(pickWeighted(units, weights, rng));
      }
      if (validWord(word))
        break;
      word.clear();
    }
    if (word.isEmpty()) {
      if (!letters.isEmpty())
        word.append(letters[rng.bounded(static_cast<int>(letters.size()))]);
      word.append(f.first);
    }
    words << toString(word);
  }
  return words.join(u' ');
}
