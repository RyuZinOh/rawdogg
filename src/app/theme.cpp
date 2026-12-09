#include "app/theme.hpp"
#include <QByteArray>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QStandardPaths>
#include <QTimer>

using namespace Qt::StringLiterals;

namespace {

QString themePath() {
  return QStandardPaths::writableLocation(
             QStandardPaths::GenericConfigLocation) +
         u"/rawdogg/theme.conf"_s;
}

} // namespace

std::span<const Theme::ColorEntry> Theme::colorEntries() {
  static const ColorEntry table[] = {
      {"primary", &Theme::m_primary, "#a0ec4c"},
      {"on_primary", &Theme::m_onPrimary, "#1d3700"},
      {"primary_container", &Theme::m_primaryContainer, "#2c5000"},
      {"on_primary_container", &Theme::m_onPrimaryContainer, "#bbf76a"},
      {"secondary", &Theme::m_secondary, "#bfcbad"},
      {"on_secondary", &Theme::m_onSecondary, "#2a331e"},
      {"secondary_container", &Theme::m_secondaryContainer, "#404a33"},
      {"on_secondary_container", &Theme::m_onSecondaryContainer, "#dbe7c8"},
      {"tertiary", &Theme::m_tertiary, "#a0cfd0"},
      {"on_tertiary", &Theme::m_onTertiary, "#003739"},
      {"tertiary_container", &Theme::m_tertiaryContainer, "#1e4e4f"},
      {"on_tertiary_container", &Theme::m_onTertiaryContainer, "#bcebec"},
      {"error", &Theme::m_error, "#ffb4ab"},
      {"on_error", &Theme::m_onError, "#690005"},
      {"error_container", &Theme::m_errorContainer, "#93000a"},
      {"on_error_container", &Theme::m_onErrorContainer, "#ffdad6"},
      {"background", &Theme::m_background, "#10150b"},
      {"on_background", &Theme::m_onBackground, "#e0e4d3"},
      {"surface", &Theme::m_surface, "#10150b"},
      {"on_surface", &Theme::m_onSurface, "#e0e4d3"},
      {"surface_variant", &Theme::m_surfaceVariant, "#414937"},
      {"on_surface_variant", &Theme::m_onSurfaceVariant, "#c1cab2"},
      {"surface_container_lowest", &Theme::m_surfaceContainerLowest, "#0b0f06"},
      {"surface_container_low", &Theme::m_surfaceContainerLow, "#181d13"},
      {"surface_container", &Theme::m_surfaceContainer, "#1c2116"},
      {"surface_container_high", &Theme::m_surfaceContainerHigh, "#262b20"},
      {"surface_container_highest", &Theme::m_surfaceContainerHighest,
       "#31362a"},
      {"outline", &Theme::m_outline, "#8b947e"},
      {"outline_variant", &Theme::m_outlineVariant, "#414937"},
      {"inverse_surface", &Theme::m_inverseSurface, "#e0e4d3"},
      {"inverse_on_surface", &Theme::m_inverseOnSurface, "#2d3228"},
      {"inverse_primary", &Theme::m_inversePrimary, "#356a00"},
      {"scrim", &Theme::m_scrim, "#000000"},
      {"shadow", &Theme::m_shadow, "#000000"},
      {"surface_tint", &Theme::m_surfaceTint, "#a0ec4c"},
  };
  return table;
}

Theme::Theme(QObject *parent) : QObject(parent) {
  const QString path = themePath();

  if (!QFile::exists(path)) {
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile f(path);
    if (f.open(QIODevice::WriteOnly | QIODevice::Text)) {
      for (const ColorEntry &e : colorEntries())
        f.write(QByteArray(e.key) + " = " + e.fallback + "\n");
    }
  }

  reload();
  rewatch();

  connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this] {
    QTimer::singleShot(50, this, [this] {
      reload();
      rewatch();
    });
  });
}

void Theme::rewatch() {
  const QString path = themePath();
  if (QFile::exists(path) && !m_watcher.files().contains(path))
    m_watcher.addPath(path);
}

void Theme::reload() {
  for (const ColorEntry &e : colorEntries())
    this->*e.dst = QColor::fromString(QLatin1StringView(e.fallback));

  const QString path = themePath();
  if (QFile::exists(path)) {
    const QSettings s(path, QSettings::IniFormat);
    for (const ColorEntry &e : colorEntries()) {
      const QString v =
          s.value(QString::fromLatin1(e.key)).toString().trimmed();
      if (v.isEmpty())
        continue;
      const QColor c = QColor::fromString(v);
      if (c.isValid())
        this->*e.dst = c;
    }
  }

  Q_EMIT changed();
}
