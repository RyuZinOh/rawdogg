#include "typing/phases.hpp"
#include <QFile>

using namespace Qt::StringLiterals;

namespace {

class Reader {
public:
  explicit Reader(const QString &s) : m_s(s) {}

  bool atEnd() const { return m_i >= m_s.size(); }
  QChar peek() const { return m_s[m_i]; }

  void advance() {
    if (m_s[m_i] == u'\n')
      ++m_line;
    ++m_i;
  }

  void skip() {
    while (!atEnd()) {
      const QChar c = peek();
      if (c == u'#') {
        while (!atEnd() && peek() != u'\n')
          advance();
      } else if (c.isSpace()) {
        advance();
      } else {
        break;
      }
    }
  }

  bool take(QChar c) {
    if (!atEnd() && peek() == c) {
      advance();
      return true;
    }
    return false;
  }

  bool eat(QChar c) {
    skip();
    return take(c);
  }

  bool fail(const QString &msg) {
    m_error = u"line %1: %2"_s.arg(m_line).arg(msg);
    return false;
  }

  const QString &error() const { return m_error; }

  QString ident() {
    skip();
    QString out;
    while (!atEnd() && (peek().isLetterOrNumber() || peek() == u'_'))
      out += peek(), advance();
    return out;
  }

  bool string(QString &out) {
    out.clear();
    if (!eat(u'"'))
      return fail(u"expected a quoted string"_s);
    for (;;) {
      if (atEnd() || peek() == u'\n')
        return fail(u"unterminated string"_s);
      const QChar c = peek();
      advance();
      if (c == u'"')
        return true;
      if (c == u'\\') {
        if (atEnd() || (peek() != u'"' && peek() != u'\\'))
          return fail(u"only \\\" and \\\\ escapes are supported"_s);
        out += peek();
        advance();
      } else {
        out += c;
      }
    }
  }

private:
  const QString &m_s;
  qsizetype m_i = 0;
  int m_line = 1;
  QString m_error;
};

bool readUnit(Reader &r, const QString &s, char32_t &out) {
  const QList<uint> cps = s.toUcs4();
  if (cps.size() != 1)
    return r.fail(
        u"each unit must be exactly one character, got '%1'"_s.arg(s));
  out = static_cast<char32_t>(cps[0]);
  return true;
}

bool readPhases(Reader &r, QList<Phase> &out) {
  if (!r.eat(u'['))
    return r.fail(u"expected '[' after phases ="_s);
  for (;;) {
    r.skip();
    if (r.take(u']'))
      return true;
    if (!r.eat(u'['))
      return r.fail(u"expected '[' to start a phase"_s);
    QList<QString> items;
    for (;;) {
      r.skip();
      if (r.take(u']'))
        break;
      QString s;
      if (!r.string(s))
        return false;
      items.append(s);
      r.skip();
      if (r.take(u','))
        continue;
      if (!r.take(u']'))
        return r.fail(u"expected ',' or ']' in phase"_s);
      break;
    }
    if (items.isEmpty() || items.size() > 2)
      return r.fail(u"a phase needs 1 or 2 units, got %1"_s.arg(items.size()));
    Phase p;
    if (!readUnit(r, items[0], p.first))
      return false;
    if (items.size() == 2) {
      if (!readUnit(r, items[1], p.second))
        return false;
    } else {
      p.second = p.first;
    }
    out.append(p);
    r.skip();
    r.take(u',');
  }
}

} // namespace

bool parsePhases(const QString &text, QList<Stage> &out, QString &error) {
  out.clear();
  Reader r(text);

  for (;;) {
    r.skip();
    if (r.atEnd())
      break;

    if (r.take(u'[')) {
      if (!r.take(u'[') || r.ident() != u"stage"_s || !r.take(u']') ||
          !r.take(u']')) {
        error = r.fail(u"expected [[stage]]"_s) ? QString() : r.error();
        return false;
      }
      out.append(Stage{});
      continue;
    }

    const QString key = r.ident();
    if (key.isEmpty()) {
      r.fail(u"unexpected character"_s);
      error = r.error();
      return false;
    }
    if (!r.eat(u'=')) {
      r.fail(u"expected '=' after '%1'"_s.arg(key));
      error = r.error();
      return false;
    }
    if (out.isEmpty()) {
      r.fail(u"'%1' appears before any [[stage]]"_s.arg(key));
      error = r.error();
      return false;
    }

    bool ok = false;
    if (key == u"name"_s)
      ok = r.string(out.last().name);
    else if (key == u"phases"_s)
      ok = readPhases(r, out.last().phases);
    else
      ok = r.fail(u"unknown key '%1'"_s.arg(key));

    if (!ok) {
      error = r.error();
      return false;
    }
  }

  if (out.isEmpty()) {
    error = u"no [[stage]] found"_s;
    return false;
  }
  for (int i = 0; i < out.size(); ++i) {
    if (out[i].name.isEmpty()) {
      error = u"stage %1 has no name"_s.arg(i + 1);
      return false;
    }
    if (out[i].phases.isEmpty()) {
      error = u"stage '%1' has no phases"_s.arg(out[i].name);
      return false;
    }
  }
  return true;
}

bool loadPhasesFile(const QString &path, QList<Stage> &out, QString &error) {
  QFile f(path);
  if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
    error = u"cannot open %1"_s.arg(path);
    return false;
  }
  return parsePhases(QString::fromUtf8(f.readAll()), out, error);
}

bool checkPhases(const QList<Stage> &stages, const QList<KeyCap> &keys,
                 QString &error) {
  for (const Stage &s : stages) {
    for (int i = 0; i < s.phases.size(); ++i) {
      for (const char32_t ch : {s.phases[i].first, s.phases[i].second}) {
        if (!findChar(keys, ch)) {
          error = u"stage '%1' phase %2: '%3' is not typable on this layout"_s
                      .arg(s.name)
                      .arg(i + 1)
                      .arg(QString::fromUcs4(&ch, 1));
          return false;
        }
      }
    }
  }
  return true;
}
