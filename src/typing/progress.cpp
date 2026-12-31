#include "typing/progress.hpp"
#include <QFile>
#include <QHash>
#include <algorithm>
#include <cmath>

using namespace Qt::StringLiterals;

namespace {

constexpr int kMinAttempts = 15;
constexpr double kMinAccuracy = 0.90;
constexpr int kWords = 26;
constexpr double kRealShare = 0.75;
constexpr int kMinFocusWords = 2;
constexpr int kMaxTries = 60;
constexpr double kSharpness = 1.6;
constexpr double kPassedDamp = 0.35;
constexpr double kMinShare = 0.12;
constexpr double kMaxBalance = 3.0;
constexpr double kMinBalance = 0.5;
constexpr double kFocusBoost = 2.0;
constexpr double kFocusFloor = 0.2;
constexpr char32_t kNukta = 0x093C;
constexpr char32_t kVirama = 0x094D;

constexpr bool isConsonant(char32_t c) {
  return (c >= 0x0915 && c <= 0x0939) || (c >= 0x0958 && c <= 0x095F);
}

constexpr bool isVowel(char32_t c) {
  return (c >= 0x0904 && c <= 0x0914) || c == 0x0960 || c == 0x0961;
}

constexpr bool isMatra(char32_t c) {
  return (c >= 0x093E && c <= 0x094C) || c == 0x0962 || c == 0x0963;
}

constexpr bool isModifier(char32_t c) { return c >= 0x0901 && c <= 0x0903; }

bool validWord(const QList<char32_t> &w) {
  char32_t prev = 0;
  for (const char32_t c : w) {
    const bool onConsonant = isConsonant(prev) || prev == kNukta;
    if (isModifier(c)) {
      if (!onConsonant && !isVowel(prev) && !isMatra(prev))
        return false;
    } else if (QChar::isMark(c)) {
      if (!onConsonant)
        return false;
    } else if (prev == kVirama && isVowel(c)) {
      return false;
    }
    prev = c;
  }
  return true;
}

double wpmFromMs(double ms) { return ms > 0.0 ? 12000.0 / ms : 0.0; }

qsizetype pickIndex(const QList<double> &weights, double total,
                    QRandomGenerator &rng) {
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

double sumOf(const QList<double> &v) {
  double total = 0.0;
  for (const double x : v)
    total += x;
  return total;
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
  m_units.clear();
  m_owner.clear();
  m_poolEnd.clear();

  for (int s = 0; s < m_stages.size(); ++s) {
    for (int p = 0; p < m_stages[s].phases.size(); ++p) {
      const Phase &phase = m_stages[s].phases[p];
      const int flat = static_cast<int>(m_flat.size());
      m_flat.append(Entry{s, p, phase});
      for (const char32_t ch : {phase.first, phase.second}) {
        if (m_units.contains(ch))
          continue;
        m_units.append(ch);
        m_owner.append(flat);
      }
      m_poolEnd.append(static_cast<int>(m_units.size()));
    }
  }

  m_passed = QList<int>(m_flat.size(), 0);
  m_cur = 0;
  m_complete = false;
  return true;
}

void Progress::clear() {
  m_stages.clear();
  m_flat.clear();
  m_units.clear();
  m_owner.clear();
  m_poolEnd.clear();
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
  const auto it = std::find_if(m_passed.cbegin(), m_passed.cend(),
                               [target](int wpm) { return wpm < target; });

  m_complete = it == m_passed.cend();
  m_cur =
      m_complete ? phaseCount() - 1 : static_cast<int>(it - m_passed.cbegin());
}

QString Progress::label() const {
  if (!active())
    return QString();

  const Entry &e = m_flat[m_cur];
  const Stage &s = m_stages[e.stage];
  const QString name = s.name.left(1).toUpper() + s.name.mid(1);
  QString out = u"%1 | phase %2/%3"_s.arg(name, QString::number(e.index + 1),
                                          QString::number(s.phases.size()));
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

UnitStat Progress::statFor(const Session &s, char32_t ch) const {
  const auto hit = m_index.find(ch);
  if (!hit)
    return UnitStat{};
  return s.stat(static_cast<int>(hit->key->evdev), hit->shift);
}

bool Progress::isPassed(const UnitStat &st) const {
  return st.recentCount >= kMinAttempts &&
         st.recentAccuracy() >= kMinAccuracy && st.samples > 0 &&
         st.meanMs <= m_targetMs;
}

QList<Progress::UnitView> Progress::units(const Session &s) const {
  QList<UnitView> out;
  out.reserve(m_units.size());
  const int target = qRound(targetWpm());

  for (qsizetype i = 0; i < m_units.size(); ++i) {
    const int owner = m_owner[i];
    const UnitStat st = statFor(s, m_units[i]);

    UnitView v;
    v.ch = m_units[i];
    v.locked = owner > m_cur && m_passed[owner] == 0;
    v.focus = owner == m_cur;
    v.stage = m_flat[owner].stage;
    v.stageName = m_stages[v.stage].name;
    v.tries = st.recentCount;
    v.acc = st.recentAccuracy();
    v.wpm = st.samples > 0 ? wpmFromMs(st.meanMs) : 0.0;
    v.passed = m_passed[owner] >= target || (v.focus && isPassed(st));
    out.append(v);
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
                     [&](char32_t ch) { return isPassed(statFor(s, ch)); });
}

QString Progress::gateReason(const Session &s) const {
  QStringList issues;
  for (const char32_t ch : focusUnits()) {
    const UnitStat st = statFor(s, ch);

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
      parts << u"speed %1 wpm, need %2"_s.arg(qRound(wpmFromMs(st.meanMs)))
                   .arg(qRound(targetWpm()));

    if (!parts.isEmpty())
      issues << QString::fromUcs4(&ch, 1) + u": "_s + parts.join(u", "_s);
  }
  return issues.join(u"      "_s);
}

QString Progress::summary(const Session &s) const {
  QStringList lines;
  for (const char32_t ch : focusUnits()) {
    const UnitStat st = statFor(s, ch);
    const QString tries =
        u"%1/%2"_s.arg(QString::number(qMin(st.recentCount, kMinAttempts)),
                       QString::number(kMinAttempts));
    const QString acc =
        QString::number(qRound(st.recentAccuracy() * 100.0)) + u"%"_s;
    const QString now =
        st.samples > 0 && st.meanMs > 0
            ? QString::number(qRound(wpmFromMs(st.meanMs))) + u" wpm"_s
            : u"- wpm"_s;
    const QString top = st.bestWpm > 0
                            ? QString::number(qRound(st.bestWpm)) + u" wpm"_s
                            : u"-"_s;
    lines << u"%1    tries %2    acc %3    %4    top %5%6"_s.arg(
        QString::fromUcs4(&ch, 1), tries, acc, now, top,
        isPassed(st) ? u"    ok"_s : QString());
  }
  return lines.join(u'\n');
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
      const qsizetype begin = ++i;
      while (i < n && text[i] != u'"' && text[i] != u'\n')
        ++i;
      if (i >= n || text[i] != u'"') {
        m_words.clear();
        error = u"unterminated string in %1"_s.arg(path);
        return false;
      }
      const QString s = text.mid(begin, i - begin).trimmed();
      ++i;
      const bool hasSpace = std::any_of(s.cbegin(), s.cend(),
                                        [](QChar ch) { return ch.isSpace(); });
      if (key != u"words"_s || s.isEmpty() || hasSpace)
        continue;
      Word w;
      w.text = s;
      for (const uint cp : s.toUcs4())
        w.cps.append(static_cast<char32_t>(cp));
      m_words.append(std::move(w));
    } else if (c.isLetter() || c == u'_') {
      const qsizetype begin = i;
      while (i < n && (text[i].isLetterOrNumber() || text[i] == u'_'))
        ++i;
      key = text.mid(begin, i - begin);
    } else {
      ++i;
    }
  }
  return true;
}

double Progress::weight(const UnitStat &st) const {
  if (st.recentCount == 0)
    return 1.0;
  double w = 1.0 + 10.0 * (1.0 - st.recentAccuracy());
  if (st.samples > 0 && st.meanMs > m_targetMs)
    w += qMin(3.0, st.meanMs / m_targetMs - 1.0);
  return w;
}

double Progress::need(const UnitStat &st) const {
  double n = weight(st);
  if (st.recentCount < kMinAttempts)
    n *= 1.0 + static_cast<double>(kMinAttempts - st.recentCount) /
                   static_cast<double>(kMinAttempts);
  if (isPassed(st))
    n *= kPassedDamp;
  return n;
}

double Progress::focusShare(const Session &s) const {
  const Phase &f = m_flat[m_cur].phase;
  const UnitStat first = statFor(s, f.first);
  const UnitStat second = statFor(s, f.second);
  const double a = first.attempts();
  const double b = second.attempts();

  const auto balance = [a, b](double own) {
    return qBound(kMinBalance, (a + b + 2.0) / (2.0 * (own + 1.0)),
                  kMaxBalance);
  };

  const double na = std::pow(need(first), kSharpness) * balance(a);
  const double nb = std::pow(need(second), kSharpness) * balance(b);
  const double total = na + nb;
  if (total <= 0.0)
    return 0.5;
  return qBound(kMinShare, na / total, 1.0 - kMinShare);
}

QStringList Progress::pickWords(const Session &s, const QList<char32_t> &pool,
                                int count, bool focusOnly, int minCandidates,
                                double shareFirst,
                                QRandomGenerator &rng) const {
  QHash<char32_t, double> unitWeight;
  unitWeight.reserve(pool.size());
  for (const char32_t ch : pool)
    unitWeight.insert(ch, weight(statFor(s, ch)));

  const Phase &f = m_flat[m_cur].phase;
  QList<const Word *> cand;
  QList<double> weights;

  for (const Word &w : m_words) {
    double sum = 0.0;
    int nFirst = 0;
    int nSecond = 0;
    bool allowed = true;

    for (const char32_t ch : w.cps) {
      const auto it = unitWeight.constFind(ch);
      if (it == unitWeight.cend()) {
        allowed = false;
        break;
      }
      sum += it.value();
      if (ch == f.first)
        ++nFirst;
      else if (ch == f.second)
        ++nSecond;
    }

    if (!allowed || (focusOnly && nFirst + nSecond == 0))
      continue;

    double base = sum / static_cast<double>(w.cps.size());
    if (focusOnly) {
      const double score = nFirst * shareFirst + nSecond * (1.0 - shareFirst);
      base *= qMax(0.1, score * 2.0);
    }
    cand.append(&w);
    weights.append(base);
  }

  if (cand.isEmpty() || cand.size() < minCandidates)
    return {};

  const double fullTotal = sumOf(weights);
  QList<double> live = weights;
  double total = fullTotal;
  qsizetype remaining = cand.size();

  QStringList out;
  out.reserve(count);
  while (out.size() < count) {
    if (remaining == 0) {
      live = weights;
      total = fullTotal;
      remaining = cand.size();
    }
    const qsizetype i = pickIndex(live, total, rng);
    if (i < 0) {
      remaining = 0;
      continue;
    }
    out << cand[i]->text;
    total -= live[i];
    live[i] = 0.0;
    --remaining;
  }
  return out;
}

QString Progress::lesson(const Session &s) const {
  if (!active())
    return QString();

  QRandomGenerator &rng = *QRandomGenerator::global();
  const QList<char32_t> pool = m_units.first(m_poolEnd[m_cur]);
  const Phase &f = m_flat[m_cur].phase;
  const double shareFirst = m_complete ? 0.5 : focusShare(s);

  QStringList words;
  if (m_complete) {
    words = pickWords(s, pool, kWords, false, 1, shareFirst, rng);
  } else {
    const int want = qRound(kWords * kRealShare);
    words = pickWords(s, pool, want, true, kMinFocusWords, shareFirst, rng);
    if (words.isEmpty())
      words = pickWords(s, pool, want / 2, false, 4, 0.5, rng);
  }

  const int missing = kWords - static_cast<int>(words.size());

  QList<double> weights;
  weights.reserve(pool.size());
  QList<char32_t> consonants;
  for (const char32_t ch : pool) {
    double w = 0.0;
    if (!m_complete && ch == f.first)
      w = kFocusBoost * qMax(kFocusFloor, shareFirst * 2.0);
    else if (!m_complete && ch == f.second)
      w = kFocusBoost * qMax(kFocusFloor, (1.0 - shareFirst) * 2.0);
    else
      w = weight(statFor(s, ch));
    weights.append(w);
    if (isConsonant(ch))
      consonants.append(ch);
  }
  const double total = sumOf(weights);

  const auto focusChar = [&] {
    return rng.generateDouble() < shareFirst ? f.first : f.second;
  };

  QList<char32_t> word;
  for (int w = 0; w < missing; ++w) {
    const int len = 2 + rng.bounded(3);
    bool ok = false;

    for (int attempt = 0; attempt < kMaxTries && !ok; ++attempt) {
      word.clear();
      const int guaranteed = rng.bounded(len);
      for (int i = 0; i < len; ++i)
        word.append(i == guaranteed ? focusChar()
                                    : pool[pickIndex(weights, total, rng)]);
      ok = validWord(word);
    }

    if (!ok) {
      word.clear();
      const char32_t focus = focusChar();
      if (QChar::isMark(focus) && !consonants.isEmpty())
        word.append(
            consonants[rng.bounded(static_cast<int>(consonants.size()))]);
      word.append(focus);
    }
    words << QString::fromUcs4(word.constData(), word.size());
  }

  for (int i = static_cast<int>(words.size()) - 1; i > 0; --i)
    words.swapItemsAt(i, rng.bounded(i + 1));

  return words.join(u' ');
}
