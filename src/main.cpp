#include <QGuiApplication>
#include <QList>
#include <QQmlApplicationEngine>
#include <QString>
#include <QStringConverter>
#include <QTextStream>

#include "keyboard/keymap.hpp"

using namespace Qt::StringLiterals;

static QString cp(char32_t c) { return c ? QString::fromUcs4(&c, 1) : u"-"_s; }

static int dumpLayout(int argc, char *argv[]) {
  QList<KeyCap> keys;
  QString err;
  const QString variant = argc > 3 ? QString::fromUtf8(argv[3]) : QString();
  if (!loadLayout(QString::fromUtf8(argv[2]), variant, keys, err)) {
    QTextStream(stderr) << err << "\n";
    return 1;
  }

  QTextStream out(stdout);
  out.setEncoding(QStringConverter::Utf8);
  int row = -1;
  for (const KeyCap &k : keys) {
    if (k.row != row) {
      row = k.row;
      out << "\n";
    }
    out << k.name << "  evdev " << k.evdev << "  " << cp(k.base) << "  "
        << cp(k.shifted) << "\n";
  }
  return 0;
}

int main(int argc, char *argv[]) {
  if (argc >= 3 && qstrcmp(argv[1], "--dump-layout") == 0)
    return dumpLayout(argc, argv);

  QGuiApplication app(argc, argv);
  QQmlApplicationEngine engine;
  engine.loadFromModule("rawdogg", "Main");
  return app.exec();
}
