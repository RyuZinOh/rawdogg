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
background = "#111111"
target_text = "#666666"
typed_text = "#66cc66"
current_text = "#ffffff"
status_text = "#999999"
error_text = "#cc6666"

cap = "#1c1c1c"
cap_border = "#333333"
cap_text = "#cccccc"
cap_shift_text = "#999999"

next_cap = "#2a7a4a"
next_cap_border = "#66cc66"
next_cap_text = "#ffffff"

miss_cap = "#2a1717"
miss_cap_border = "#aa4444"

mod_cap = "#161616"
mod_cap_border = "#2a2a2a"
mod_cap_text = "#777777"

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

  readColor(t, u"colors.background"_s, m_background);
  readColor(t, u"colors.target_text"_s, m_targetText);
  readColor(t, u"colors.typed_text"_s, m_typedText);
  readColor(t, u"colors.current_text"_s, m_currentText);
  readColor(t, u"colors.status_text"_s, m_statusText);
  readColor(t, u"colors.error_text"_s, m_errorText);

  readColor(t, u"colors.cap"_s, m_cap);
  readColor(t, u"colors.cap_border"_s, m_capBorder);
  readColor(t, u"colors.cap_text"_s, m_capText);
  readColor(t, u"colors.cap_shift_text"_s, m_capShiftText);

  readColor(t, u"colors.next_cap"_s, m_nextCap);
  readColor(t, u"colors.next_cap_border"_s, m_nextCapBorder);
  readColor(t, u"colors.next_cap_text"_s, m_nextCapText);

  readColor(t, u"colors.miss_cap"_s, m_missCap);
  readColor(t, u"colors.miss_cap_border"_s, m_missCapBorder);

  readColor(t, u"colors.mod_cap"_s, m_modCap);
  readColor(t, u"colors.mod_cap_border"_s, m_modCapBorder);
  readColor(t, u"colors.mod_cap_text"_s, m_modCapText);

  readString(t, u"font.family"_s, m_fontFamily);
  readString(t, u"font.ui"_s, m_uiFamily);
  readNumber(t, u"font.scale"_s, m_uiScale);
  readNumber(t, u"keyboard.max_key_size"_s, m_maxKeySize);
  readNumber(t, u"keyboard.radius"_s, m_keyRadius);

  Q_EMIT changed();
}
