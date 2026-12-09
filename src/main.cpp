#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QString>
#include <QStringList>

int main(int argc, char *argv[]) {
  QGuiApplication app(argc, argv);

  QFont font;
  font.setFamilies(QStringList{QStringLiteral("Google Sans"),
                               QStringLiteral("Noto Sans Devanagari")});
  app.setFont(font);

  QQmlApplicationEngine engine;
  engine.loadFromModule("rawdogg", "Main");
  return app.exec();
}
