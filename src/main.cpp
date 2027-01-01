#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QString>
#include <QStringList>
#include <QSurfaceFormat>

int main(int argc, char *argv[]) {
  QSurfaceFormat format = QSurfaceFormat::defaultFormat();
  format.setSamples(4);
  QSurfaceFormat::setDefaultFormat(format);

  QGuiApplication app(argc, argv);
  QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);

  QFont font;
  font.setFamilies(QStringList{QStringLiteral("Noto Sans Devanagari"),
                               QStringLiteral("Google Sans")});
  font.setHintingPreference(QFont::PreferNoHinting);
  app.setFont(font);

  QQmlApplicationEngine engine;
  engine.loadFromModule("rawdogg", "Main");
  return app.exec();
}
