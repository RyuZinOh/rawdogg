#include "typing/progress.hpp"
#include <QFile>
#include <QHash>
#include <QSet>
#include <algorithm>
#include <cmath>

using namespace Qt::StringLiterals;

namespace {
constexpr int kMinAttempts = 15;
constexpr double kMinAccuracy = 0.90;
constexpr int kWords = 26;
constexpr double kRealShare = 0.75;
constexpr int kMinFocusWords = 2;
constexpr double kSharpness = 1.6;
constexpr double kPassedDamp = 0.35;
constexpr double kMinShare = 0.12;
constexpr double kMaxBalance = 3.0;
constexpr double kMinBalance = 0.5;
constexpr double kFocusBoost = 2.0;
constexpr double kFocusFloor = 0.2;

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
  return QString::fromUcs4(w.constData(), w.size());
}

qsizetype pickIndex(const QList<double> &weights, QRandomGenerator &rng) {
  double total = 0.0;
  for (const double w : weights)
    total += w;
  if (total <= 0.0)
    return -1;
  double r = rng.generateDouble() * total;
  qsizetype last = -1;
  for (qsizetype i = 0; i < weights.size(); ++i) {
    if (weights[i] <= 0.0)
      continue;
    last = i;
    r -= weights[i];
    if (r <= 0.0)
      break;
  }
  return last;
}
} // namespace

bool Progress::load(const QString &path, QString &error) {
  QList<Stage> stages;
  if (!loadPhasesFile(path, stages, error))
    return false;
  if (!m_index.empty() && !checkPhases(stages, m_index.keys(), error))
    return false;
  m_stages = std::move(stages);
  m_flat.clear();
  for (int s = 0; s < m_stages.size(); ++s)
    for (int p = 0; p < m_stages[s].phases.size(); ++p)
      m_flat.append(Entry{s, p, m_stages[s].phases[p]});
  m_passed = QList<int>(m_flat.size(), 0);
  m_cur = 0;
  m_complete = false;
  return true;
}

void Progress::clear() {
  m_stages.clear();
  m_flat.clear();
  m_words.clear();
  m_passed.clear();
  m_cur = 0;
  m_complete = false;
}

int Progress::passedCount() const {
  const int target = qRound(targetWpm());
  return static_cast<int>(
      std::count_if(m_passed.cbegin(), m_passed.cend(),
                    [target](int wpm) { return wpm >= target; }));
}

void Progress::setPassedWpm(int i, int wpm) {
  if (i >= 0 && i < m_passed.size())
    m_passed[i] = wpm;
}

void Progress::advance() {
  if (!active())
    return;
  m_passed[m_cur] = qMax(m_passed[m_cur], qRound(targetWpm()));
  retarget();
}

void Progress::retarget() {
  if (!active())
    return;
  const int target = qRound(targetWpm());
  for (int i = 0; i < m_passed.size(); ++i) {
    if (m_passed[i] < target) {
      m_cur = i;
      m_complete = false;
      return;
    }
  }
  m_cur = phaseCount() - 1;
  m_complete = true;
}

QString Progress::label() const {
  if (!active())
    return QString();
  const Entry &e = m_flat[m_cur];
  const Stage &s = m_stages[e.stage];
  const QString name = s.name.left(1).toUpper() + s.name.mid(1);
  QString out = u"%1 | phase %2/%3"_s.arg(
      name, QString::number(e.index + 1),
      QString::number(static_cast<int>(s.phases.size())));
  if (m_complete)
    out += u" | all phases done"_s;
  return out;
}

int Progress::focusEvdev(int which) const {
  if (!active())
    return -1;
  const Phase &p = m_flat[m_cur].phase;
  const auto hit = m_index.find(which == 0 ? p.first : p.second);
  return hit ? static_cast<int>(hit->key->evdev) : -1;
}

std::optional<UnitStat> Progress::unitStat(const Session &s,
                                           char32_t ch) const {
  const auto hit = m_index.find(ch);
  if (!hit)
    return std::nullopt;
  return s.stat(static_cast<int>(hit->key->evdev), hit->shift);
}

bool Progress::unitPassed(const Session &s, char32_t ch) const {
  const auto st = unitStat(s, ch);
  return st && st->recentCount >= kMinAttempts &&
         st->recentAccuracy() >= kMinAccuracy && st->samples > 0 &&
         st->meanMs <= m_targetMs;
}

QList<Progress::UnitView> Progress::units(const Session &s) const {
  QList<UnitView> out;
  QSet<quint32> seen;
  const int target = qRound(targetWpm());
  for (int i = 0; i < m_flat.size(); ++i) {
    for (const char32_t ch : {m_flat[i].phase.first, m_flat[i].phase.second}) {
      if (seen.contains(ch))
        continue;
      seen.insert(ch);
      UnitView v;
      v.ch = ch;
      v.locked = i > m_cur && m_passed[i] == 0;
      v.focus = i == m_cur;
      v.stage = m_flat[i].stage;
      v.stageName = m_stages[v.stage].name;
      if (const auto st = unitStat(s, ch)) {
        v.tries = st->recentCount;
        v.acc = st->recentAccuracy();
        v.wpm = st->samples > 0 && st->meanMs > 0 ? 12000.0 / st->meanMs : 0.0;
      }
      v.passed = m_passed[i] >= target || (i == m_cur && unitPassed(s, ch));
      out.append(v);
    }
  }
  return out;
}

QList<char32_t> Progress::focusUnits() const {
  if (!active())
    return {};
  const Phase &p = m_flat[m_cur].phase;
  if (p.first == p.second)
    return {p.first};
  return {p.first, p.second};
}

bool Progress::gatePassed(const Session &s) const {
  const QList<char32_t> chars = focusUnits();
  return !chars.isEmpty() &&
         std::all_of(chars.cbegin(), chars.cend(),
                     [&](char32_t ch) { return unitPassed(s, ch); });
}

QString Progress::gateReason(const Session &s) const {
  QStringList issues;
  for (const char32_t ch : focusUnits()) {
    const auto st = unitStat(s, ch);
    if (!st)
      continue;
    QStringList parts;
    if (st->recentCount < kMinAttempts)
      parts << u"tries %1/%2"_s.arg(st->recentCount).arg(kMinAttempts);
    if (st->recentAccuracy() < kMinAccuracy)
      parts << u"accuracy %1%, need %2%"_s
                   .arg(qRound(st->recentAccuracy() * 100.0))
                   .arg(qRound(kMinAccuracy * 100.0));
    if (st->samples == 0)
      parts << u"no speed data yet"_s;
    else if (st->meanMs > m_targetMs)
      parts << u"speed %1 wpm, need %2"_s.arg(qRound(12000.0 / st->meanMs))
                   .arg(qRound(targetWpm()));
    if (!parts.isEmpty())
      issues << QString::fromUcs4(&ch, 1) + u": "_s + parts.join(u", "_s);
  }
  return issues.join(u"      "_s);
}

QString Progress::summary(const Session &s) const {
  QStringList lines;
  for (const char32_t ch : focusUnits()) {
    const UnitStat st = unitStat(s, ch).value_or(UnitStat{});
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

QList<char32_t> Progress::pool() const {
  QList<char32_t> out;
  QSet<quint32> seen;
  for (int i = 0; i <= m_cur; ++i) {
    for (const char32_t ch : {m_flat[i].phase.first, m_flat[i].phase.second}) {
      if (seen.contains(ch))
        continue;
      seen.insert(ch);
      out.append(ch);
    }
  }
  return out;
}

bool Progress::loadWords(const QString &path, QString &error) {
  QFile f(path);
  if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
    error = u"cannot open %1"_s.arg(path);
    return false;
  }
  const QString text = QString::fromUtf8(f.readAll());
  m_words.clear();
  QString key;
  const qsizetype n = text.size();
  qsizetype i = 0;
  while (i < n) {
    const QChar c = text[i];
    if (c == u'#') {
      while (i < n && text[i] != u'\n')
        ++i;
    } else if (c == u'"') {
      ++i;
      QString s;
      while (i < n && text[i] != u'"' && text[i] != u'\n') {
        s += text[i];
        ++i;
      }
      if (i >= n || text[i] != u'"') {
        m_words.clear();
        error = u"unterminated string in %1"_s.arg(path);
        return false;
      }
      ++i;
      s = s.trimmed();
      const bool hasSpace = std::any_of(s.cbegin(), s.cend(),
                                        [](QChar ch) { return ch.isSpace(); });
      if (key == u"words"_s && !s.isEmpty() && !hasSpace) {
        Word w;
        w.text = s;
        for (const uint cp : s.toUcs4())
          w.cps.append(static_cast<char32_t>(cp));
        m_words.append(w);
      }
    } else if (c.isLetter() || c == u'_') {
      key.clear();
      while (i < n && (text[i].isLetterOrNumber() || text[i] == u'_')) {
        key += text[i];
        ++i;
      }
    } else {
      ++i;
    }
  }
  return true;
}

double Progress::weight(const Session &s, char32_t ch) const {
  const auto st = unitStat(s, ch);
  if (!st || st->recentCount == 0)
    return 1.0;
  double w = 1.0 + 10.0 * (1.0 - st->recentAccuracy());
  if (st->samples > 0 && st->meanMs > m_targetMs)
    w += qMin(3.0, st->meanMs / m_targetMs - 1.0);
  return w;
}

double Progress::need(const Session &s, char32_t ch) const {
  const auto st = unitStat(s, ch);
  if (!st)
    return 1.0;
  double n = weight(s, ch);
  if (st->recentCount < kMinAttempts)
    n *= 1.0 + static_cast<double>(kMinAttempts - st->recentCount) /
                   static_cast<double>(kMinAttempts);
  if (unitPassed(s, ch))
    n *= kPassedDamp;
  return n;
}

double Progress::focusShare(const Session &s) const {
  const Phase &f = m_flat[m_cur].phase;
  const double a = unitStat(s, f.first).value_or(UnitStat{}).attempts();
  const double b = unitStat(s, f.second).value_or(UnitStat{}).attempts();
  const double balA =
      qBound(kMinBalance, (a + b + 2.0) / (2.0 * (a + 1.0)), kMaxBalance);
  const double balB =
      qBound(kMinBalance, (a + b + 2.0) / (2.0 * (b + 1.0)), kMaxBalance);
  const double na = std::pow(need(s, f.first), kSharpness) * balA;
  const double nb = std::pow(need(s, f.second), kSharpness) * balB;
  const double total = na + nb;
  if (total <= 0.0)
    return 0.5;
  return qBound(kMinShare, na / total, 1.0 - kMinShare);
}

QStringList Progress::pickWords(const Session &s, const QList<char32_t> &units,
                                int count, bool focusOnly, int minCandidates,
                                QRandomGenerator &rng) const {
  QHash<quint32, double> unitWeight;
  for (const char32_t ch : units)
    unitWeight.insert(ch, weight(s, ch));

  const Phase &f = m_flat[m_cur].phase;
  QList<const Word *> cand;
  for (const Word &w : m_words) {
    if (!std::all_of(w.cps.cbegin(), w.cps.cend(),
                     [&](char32_t ch) { return unitWeight.contains(ch); }))
      continue;
    if (focusOnly && !w.cps.contains(f.first) && !w.cps.contains(f.second))
      continue;
    cand.append(&w);
  }
  if (cand.isEmpty() || cand.size() < minCandidates)
    return {};

  const double shareFirst = focusOnly ? focusShare(s) : 0.5;
  QList<double> weights;
  weights.reserve(cand.size());
  for (const Word *w : cand) {
    double sum = 0.0;
    int nFirst = 0;
    int nSecond = 0;
    for (const char32_t ch : w->cps) {
      sum += unitWeight.value(ch);
      if (ch == f.first)
        ++nFirst;
      else if (ch == f.second)
        ++nSecond;
    }
    double base = sum / static_cast<double>(w->cps.size());
    if (focusOnly && nFirst + nSecond > 0) {
      const double score = nFirst * shareFirst + nSecond * (1.0 - shareFirst);
      base *= qMax(0.1, score * 2.0);
    }
    weights.append(base);
  }

  QList<double> live = weights;
  QStringList out;
  while (out.size() < count) {
    const qsizetype i = pickIndex(live, rng);
    if (i < 0) {
      live = weights;
      continue;
    }
    out << cand[i]->text;
    live[i] = 0.0;
  }
  return out;
}

QString Progress::lesson(const Session &s) const {
  if (!active())
    return QString();

  QRandomGenerator &rng = *QRandomGenerator::global();
  const QList<char32_t> units = pool();
  const Phase &f = m_flat[m_cur].phase;

  QStringList words;
  if (m_complete) {
    words = pickWords(s, units, kWords, false, 1, rng);
  } else {
    const int want = qRound(kWords * kRealShare);
    words = pickWords(s, units, want, true, kMinFocusWords, rng);
    if (words.isEmpty())
      words = pickWords(s, units, want / 2, false, 4, rng);
  }

  const int missing = kWords - static_cast<int>(words.size());
  const double shareFirst = m_complete ? 0.5 : focusShare(s);
  QList<double> weights;
  weights.reserve(units.size());
  for (const char32_t ch : units) {
    double w = weight(s, ch);
    if (!m_complete && ch == f.first)
      w = kFocusBoost * qMax(kFocusFloor, shareFirst * 2.0);
    else if (!m_complete && ch == f.second)
      w = kFocusBoost * qMax(kFocusFloor, (1.0 - shareFirst) * 2.0);
    weights.append(w);
  }

  QList<char32_t> letters;
  for (const char32_t ch : units)
    if (QChar::isLetter(ch))
      letters.append(ch);

  const auto focusChar = [&] {
    return rng.generateDouble() < shareFirst ? f.first : f.second;
  };

  for (int w = 0; w < missing; ++w) {
    const int len = 2 + rng.bounded(3);
    QList<char32_t> word;
    for (int attempt = 0; attempt < 60; ++attempt) {
      word.clear();
      const int guaranteed = rng.bounded(len);
      for (int i = 0; i < len; ++i)
        word.append(i == guaranteed ? focusChar()
                                    : units[pickIndex(weights, rng)]);
      if (validWord(word))
        break;
      word.clear();
    }
    if (word.isEmpty()) {
      if (!letters.isEmpty())
        word.append(letters[rng.bounded(static_cast<int>(letters.size()))]);
      word.append(focusChar());
    }
    words << toString(word);
  }

  for (int i = static_cast<int>(words.size()) - 1; i > 0; --i)
    words.swapItemsAt(i, rng.bounded(i + 1));
  return words.join(u' ');
}
