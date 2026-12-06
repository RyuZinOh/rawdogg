#pragma once

#include <QColor>
#include <QFileSystemWatcher>
#include <QObject>
#include <QString>
#include <QtQmlIntegration>

class Theme : public QObject {
  Q_OBJECT
  QML_ELEMENT
  QML_SINGLETON

  Q_PROPERTY(QColor background MEMBER m_background NOTIFY changed)
  Q_PROPERTY(QColor targetText MEMBER m_targetText NOTIFY changed)
  Q_PROPERTY(QColor typedText MEMBER m_typedText NOTIFY changed)
  Q_PROPERTY(QColor statusText MEMBER m_statusText NOTIFY changed)
  Q_PROPERTY(QColor errorText MEMBER m_errorText NOTIFY changed)
  Q_PROPERTY(QColor currentText MEMBER m_currentText NOTIFY changed)

  Q_PROPERTY(QColor cap MEMBER m_cap NOTIFY changed)
  Q_PROPERTY(QColor capBorder MEMBER m_capBorder NOTIFY changed)
  Q_PROPERTY(QColor capText MEMBER m_capText NOTIFY changed)
  Q_PROPERTY(QColor capShiftText MEMBER m_capShiftText NOTIFY changed)
  Q_PROPERTY(QColor nextCap MEMBER m_nextCap NOTIFY changed)
  Q_PROPERTY(QColor nextCapBorder MEMBER m_nextCapBorder NOTIFY changed)
  Q_PROPERTY(QColor nextCapText MEMBER m_nextCapText NOTIFY changed)
  Q_PROPERTY(QColor missCap MEMBER m_missCap NOTIFY changed)
  Q_PROPERTY(QColor missCapBorder MEMBER m_missCapBorder NOTIFY changed)
  Q_PROPERTY(QColor modCap MEMBER m_modCap NOTIFY changed)
  Q_PROPERTY(QColor modCapBorder MEMBER m_modCapBorder NOTIFY changed)
  Q_PROPERTY(QColor modCapText MEMBER m_modCapText NOTIFY changed)

  Q_PROPERTY(QString uiFamily MEMBER m_uiFamily NOTIFY changed)
  Q_PROPERTY(qreal uiScale MEMBER m_uiScale NOTIFY changed)
  Q_PROPERTY(QString fontFamily MEMBER m_fontFamily NOTIFY changed)
  Q_PROPERTY(qreal maxKeySize MEMBER m_maxKeySize NOTIFY changed)
  Q_PROPERTY(qreal keyRadius MEMBER m_keyRadius NOTIFY changed)

public:
  explicit Theme(QObject *parent = nullptr);
  Q_INVOKABLE void reload();

Q_SIGNALS:
  void changed();

private:
  void rewatch();

  QColor m_background, m_targetText, m_typedText, m_currentText, m_statusText,
      m_errorText;
  QColor m_cap, m_capBorder, m_capText, m_capShiftText;
  QColor m_nextCap, m_nextCapBorder, m_nextCapText;
  QColor m_missCap, m_missCapBorder;
  QColor m_modCap, m_modCapBorder, m_modCapText;
  QString m_fontFamily;
  QString m_uiFamily;
  qreal m_uiScale = 1.25;
  qreal m_maxKeySize = 52;
  qreal m_keyRadius = 6;
  QFileSystemWatcher m_watcher;
};
