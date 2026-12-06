#include "app/theme.hpp"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QStandardPaths>
#include <QStringList>
#include <QTimer>

using namespace Qt::StringLiterals;

namespace {

constexpr const char *kDefaults = R"toml([colors]
primary = "#a0ec4c"
on_primary = "#1d3700"
primary_container = "#2c5000"
on_primary_container = "#bbf76a"

secondary = "#bfcbad"
on_secondary = "#2a331e"
secondary_container = "#404a33"
on_secondary_container = "#dbe7c8"

tertiary = "#a0cfd0"
on_tertiary = "#003739"
tertiary_container = "#1e4e4f"
on_tertiary_container = "#bcebec"

error = "#ffb4ab"
on_error = "#690005"
error_container = "#93000a"
on_error_container = "#ffdad6"

background = "#10150b"
on_background = "#e0e4d3"
surface = "#10150b"
on_surface = "#e0e4d3"
surface_variant = "#414937"
on_surface_variant = "#c1cab2"

surface_container_lowest = "#0b0f06"
surface_container_low = "#181d13"
surface_container = "#1c2116"
surface_container_high = "#262b20"
surface_container_highest = "#31362a"

outline = "#8b947e"
outline_variant = "#414937"

inverse_surface = "#e0e4d3"
inverse_on_surface = "#2d3228"
inverse_primary = "#356a00"

scrim = "#000000"
shadow = "#000000"
surface_tint = "#a0ec4c"

[font]
family = "Noto Sans Devanagari"
ui = "Google Sans"
scale = 1.25

[keyboard]
max_key_size = 52
radius = 6
)toml";

using Table = QHash<QString, QString>;

QString themePath() {
  return QStandardPaths::writableLocation(
             QStandardPaths::GenericConfigLocation) +
         u"/rawdogg/theme.toml"_s;
}

Table parse(const QString &text) {
  Table out;
  QString section;
  const QStringList lines = text.split(u'\n');
  for (const QString &raw : lines) {
    const QString line = raw.trimmed();
    if (line.isEmpty() || line.startsWith(u'#'))
      continue;
    if (line.startsWith(u'[') && line.endsWith(u']')) {
      section = line.mid(1, line.size() - 2).trimmed();
      continue;
    }
    const qsizetype eq = line.indexOf(u'=');
    if (eq < 0)
      continue;
    const QString key = line.left(eq).trimmed();
    QString value = line.mid(eq + 1).trimmed();
    if (value.startsWith(u'"')) {
      const qsizetype end = value.indexOf(u'"', 1);
      value = end < 0 ? value.mid(1) : value.mid(1, end - 1);
    } else {
      const qsizetype hash = value.indexOf(u'#');
      if (hash >= 0)
        value = value.left(hash).trimmed();
    }
    out.insert(section + u"."_s + key, value);
  }
  return out;
}

void readColor(const Table &t, const QString &key, QColor &dst) {
  const auto it = t.constFind(key);
  if (it == t.constEnd())
    return;
  const QColor c = QColor::fromString(*it);
  if (c.isValid())
    dst = c;
}

void readNumber(const Table &t, const QString &key, qreal &dst) {
  const auto it = t.constFind(key);
  if (it == t.constEnd())
    return;
  bool ok = false;
  const qreal v = it->toDouble(&ok);
  if (ok)
    dst = v;
}

void readString(const Table &t, const QString &key, QString &dst) {
  const auto it = t.constFind(key);
  if (it != t.constEnd() && !it->isEmpty())
    dst = *it;
}

} // namespace

Theme::Theme(QObject *parent) : QObject(parent) {
  const QString path = themePath();
  if (!QFile::exists(path)) {
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile f(path);
    if (f.open(QIODevice::WriteOnly | QIODevice::Text))
      f.write(kDefaults);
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
  Table t = parse(QString::fromUtf8(kDefaults));
  QFile f(themePath());
  if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
    const Table user = parse(QString::fromUtf8(f.readAll()));
    for (auto it = user.constBegin(); it != user.constEnd(); ++it)
      t.insert(it.key(), it.value());
  }

  struct ColorEntry {
    const char *key;
    QColor Theme::*dst;
  };
  const ColorEntry colors[] = {
      {"colors.primary", &Theme::m_primary},
      {"colors.on_primary", &Theme::m_onPrimary},
      {"colors.primary_container", &Theme::m_primaryContainer},
      {"colors.on_primary_container", &Theme::m_onPrimaryContainer},
      {"colors.secondary", &Theme::m_secondary},
      {"colors.on_secondary", &Theme::m_onSecondary},
      {"colors.secondary_container", &Theme::m_secondaryContainer},
      {"colors.on_secondary_container", &Theme::m_onSecondaryContainer},
      {"colors.tertiary", &Theme::m_tertiary},
      {"colors.on_tertiary", &Theme::m_onTertiary},
      {"colors.tertiary_container", &Theme::m_tertiaryContainer},
      {"colors.on_tertiary_container", &Theme::m_onTertiaryContainer},
      {"colors.error", &Theme::m_error},
      {"colors.on_error", &Theme::m_onError},
      {"colors.error_container", &Theme::m_errorContainer},
      {"colors.on_error_container", &Theme::m_onErrorContainer},
      {"colors.background", &Theme::m_background},
      {"colors.on_background", &Theme::m_onBackground},
      {"colors.surface", &Theme::m_surface},
      {"colors.on_surface", &Theme::m_onSurface},
      {"colors.surface_variant", &Theme::m_surfaceVariant},
      {"colors.on_surface_variant", &Theme::m_onSurfaceVariant},
      {"colors.surface_container_lowest", &Theme::m_surfaceContainerLowest},
      {"colors.surface_container_low", &Theme::m_surfaceContainerLow},
      {"colors.surface_container", &Theme::m_surfaceContainer},
      {"colors.surface_container_high", &Theme::m_surfaceContainerHigh},
      {"colors.surface_container_highest", &Theme::m_surfaceContainerHighest},
      {"colors.outline", &Theme::m_outline},
      {"colors.outline_variant", &Theme::m_outlineVariant},
      {"colors.inverse_surface", &Theme::m_inverseSurface},
      {"colors.inverse_on_surface", &Theme::m_inverseOnSurface},
      {"colors.inverse_primary", &Theme::m_inversePrimary},
      {"colors.scrim", &Theme::m_scrim},
      {"colors.shadow", &Theme::m_shadow},
      {"colors.surface_tint", &Theme::m_surfaceTint},
  };
  for (const ColorEntry &e : colors)
    readColor(t, QString::fromLatin1(e.key), this->*e.dst);

  readString(t, u"font.family"_s, m_fontFamily);
  readString(t, u"font.ui"_s, m_uiFamily);
  readNumber(t, u"font.scale"_s, m_uiScale);
  readNumber(t, u"keyboard.max_key_size"_s, m_maxKeySize);
  readNumber(t, u"keyboard.radius"_s, m_keyRadius);

  Q_EMIT changed();
}
