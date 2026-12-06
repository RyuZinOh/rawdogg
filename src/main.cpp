#include <QGuiApplication>
#include <QList>
#include <QQmlApplicationEngine>
#include <QString>
#include <QStringConverter>
#include <QTextStream>

#include "keyboard/keymap.hpp"
#include "typing/phases.hpp"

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

static int checkPhasesCmd(int argc, char *argv[]) {
  QTextStream out(stdout);
  QTextStream errOut(stderr);
  out.setEncoding(QStringConverter::Utf8);
  errOut.setEncoding(QStringConverter::Utf8);

  const QString layout = QString::fromUtf8(argv[2]);
  const QString path = QString::fromUtf8(argv[3]);
  const QString variant = argc > 4 ? QString::fromUtf8(argv[4]) : QString();

  QList<KeyCap> keys;
  QString err;
  if (!loadLayout(layout, variant, keys, err)) {
    errOut << "layout: " << err << "\n";
    return 1;
  }

  QList<Stage> stages;
  if (!loadPhasesFile(path, stages, err)) {
    errOut << "parse: " << err << "\n";
    return 1;
  }

  int total = 0;
  for (const Stage &s : stages) {
    out << s.name << ": " << s.phases.size() << " phases\n";
    total += static_cast<int>(s.phases.size());
  }

  if (!checkPhases(stages, keys, err)) {
    errOut << "check: " << err << "\n";
    return 1;
  }

  out << "ok: " << stages.size() << " stages, " << total << " phases\n";
  return 0;
}

int main(int argc, char *argv[]) {
  if (argc >= 3 && qstrcmp(argv[1], "--dump-layout") == 0)
    return dumpLayout(argc, argv);
  if (argc >= 4 && qstrcmp(argv[1], "--check-phases") == 0)
    return checkPhasesCmd(argc, argv);

  QGuiApplication app(argc, argv);
  QQmlApplicationEngine engine;
  engine.loadFromModule("rawdogg", "Main");
  return app.exec();
}
