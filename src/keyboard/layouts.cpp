#include "keyboard/layouts.hpp"
#include <QFile>
#include <QStringList>
#include <QTextStream>
#include <algorithm>

using namespace Qt::StringLiterals;

namespace {

QFile *openRules() {
  static const QStringList paths = {
      u"/usr/share/X11/xkb/rules/evdev.lst"_s,
      u"/usr/share/xkeyboard-config-2/rules/evdev.lst"_s,
  };
  for (const QString &p : paths) {
    auto *f = new QFile(p);
    if (f->open(QIODevice::ReadOnly | QIODevice::Text))
      return f;
    delete f;
  }
  return nullptr;
}

bool byTitle(const LayoutInfo &a, const LayoutInfo &b) {
  return a.title.compare(b.title, Qt::CaseInsensitive) < 0;
}

} // namespace

QList<LayoutInfo> availableLayouts() {
  QFile *f = openRules();
  if (!f)
    return {};
  QTextStream in(f);
  QList<LayoutInfo> layouts, variants;
  enum { None, Layout, Variant } section = None;
  while (!in.atEnd()) {
    const QString line = in.readLine();
    if (line.startsWith(u'!')) {
      const QString name = line.mid(1).trimmed();
      section = name == u"layout"_s    ? Layout
                : name == u"variant"_s ? Variant
                                       : None;
      continue;
    }
    const QString t = line.trimmed();
    if (t.isEmpty() || section == None)
      continue;
    qsizetype sp = 0;
    while (sp < t.size() && !t[sp].isSpace())
      ++sp;
    const QString name = t.left(sp);
    const QString rest = t.mid(sp).trimmed();
    if (section == Layout) {
      layouts.append({name, QString(), rest});
    } else {
      const qsizetype colon = rest.indexOf(u':');
      if (colon < 0)
        continue;
      variants.append(
          {rest.left(colon).trimmed(), name, rest.mid(colon + 1).trimmed()});
    }
  }
  delete f;

  std::sort(layouts.begin(), layouts.end(), byTitle);
  QList<LayoutInfo> out;
  for (const LayoutInfo &l : layouts) {
    out.append(l);
    QList<LayoutInfo> vs;
    for (const LayoutInfo &v : variants)
      if (v.layout == l.layout)
        vs.append(v);
    std::sort(vs.begin(), vs.end(), byTitle);
    out.append(vs);
  }
  return out;
}
