#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QString>
#include <QStringList>

int main(int argc, char *argv[]) {
  QGuiApplication app(argc, argv);
  QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);

  QFont font;
  font.setFamilies(QStringList{QStringLiteral("Noto Sans Devanagari"),
                               QStringLiteral("Google Sans")});
  font.setHintingPreference(QFont::PreferNoHinting);
  app.setFont(font);

  QQmlApplicationEngine engine;
  engine.loadFromModule("rawdogg", "Main");

  return app.exec();
}
