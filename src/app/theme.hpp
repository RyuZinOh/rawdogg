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

  Q_PROPERTY(QColor primary MEMBER m_primary NOTIFY changed)
  Q_PROPERTY(QColor onPrimaryColor MEMBER m_onPrimary NOTIFY changed)
  Q_PROPERTY(QColor primaryContainer MEMBER m_primaryContainer NOTIFY changed)
  Q_PROPERTY(
      QColor onPrimaryContainerColor MEMBER m_onPrimaryContainer NOTIFY changed)

  Q_PROPERTY(QColor secondary MEMBER m_secondary NOTIFY changed)
  Q_PROPERTY(QColor onSecondaryColor MEMBER m_onSecondary NOTIFY changed)
  Q_PROPERTY(
      QColor secondaryContainer MEMBER m_secondaryContainer NOTIFY changed)
  Q_PROPERTY(QColor onSecondaryContainerColor MEMBER m_onSecondaryContainer
                 NOTIFY changed)

  Q_PROPERTY(QColor tertiary MEMBER m_tertiary NOTIFY changed)
  Q_PROPERTY(QColor onTertiaryColor MEMBER m_onTertiary NOTIFY changed)
  Q_PROPERTY(QColor tertiaryContainer MEMBER m_tertiaryContainer NOTIFY changed)
  Q_PROPERTY(QColor onTertiaryContainerColor MEMBER m_onTertiaryContainer NOTIFY
                 changed)

  Q_PROPERTY(QColor error MEMBER m_error NOTIFY changed)
  Q_PROPERTY(QColor onErrorColor MEMBER m_onError NOTIFY changed)
  Q_PROPERTY(QColor errorContainer MEMBER m_errorContainer NOTIFY changed)
  Q_PROPERTY(
      QColor onErrorContainerColor MEMBER m_onErrorContainer NOTIFY changed)

  Q_PROPERTY(QColor background MEMBER m_background NOTIFY changed)
  Q_PROPERTY(QColor onBackgroundColor MEMBER m_onBackground NOTIFY changed)
  Q_PROPERTY(QColor surface MEMBER m_surface NOTIFY changed)
  Q_PROPERTY(QColor onSurfaceColor MEMBER m_onSurface NOTIFY changed)
  Q_PROPERTY(QColor surfaceVariant MEMBER m_surfaceVariant NOTIFY changed)
  Q_PROPERTY(
      QColor onSurfaceVariantColor MEMBER m_onSurfaceVariant NOTIFY changed)

  Q_PROPERTY(QColor surfaceContainerLowest MEMBER m_surfaceContainerLowest
                 NOTIFY changed)
  Q_PROPERTY(
      QColor surfaceContainerLow MEMBER m_surfaceContainerLow NOTIFY changed)
  Q_PROPERTY(QColor surfaceContainer MEMBER m_surfaceContainer NOTIFY changed)
  Q_PROPERTY(
      QColor surfaceContainerHigh MEMBER m_surfaceContainerHigh NOTIFY changed)
  Q_PROPERTY(QColor surfaceContainerHighest MEMBER m_surfaceContainerHighest
                 NOTIFY changed)

  Q_PROPERTY(QColor outline MEMBER m_outline NOTIFY changed)
  Q_PROPERTY(QColor outlineVariant MEMBER m_outlineVariant NOTIFY changed)

  Q_PROPERTY(QColor inverseSurface MEMBER m_inverseSurface NOTIFY changed)
  Q_PROPERTY(QColor inverseOnSurface MEMBER m_inverseOnSurface NOTIFY changed)
  Q_PROPERTY(QColor inversePrimary MEMBER m_inversePrimary NOTIFY changed)

  Q_PROPERTY(QColor scrim MEMBER m_scrim NOTIFY changed)
  Q_PROPERTY(QColor shadow MEMBER m_shadow NOTIFY changed)
  Q_PROPERTY(QColor surfaceTint MEMBER m_surfaceTint NOTIFY changed)

  Q_PROPERTY(QString uiFamily MEMBER m_uiFamily NOTIFY changed)
  Q_PROPERTY(QString fontFamily MEMBER m_fontFamily NOTIFY changed)
  Q_PROPERTY(qreal uiScale MEMBER m_uiScale NOTIFY changed)

  Q_PROPERTY(qreal maxKeySize MEMBER m_maxKeySize NOTIFY changed)
  Q_PROPERTY(qreal keyRadius MEMBER m_keyRadius NOTIFY changed)

  Q_PROPERTY(int sp1 MEMBER m_sp1 CONSTANT)
  Q_PROPERTY(int sp2 MEMBER m_sp2 CONSTANT)
  Q_PROPERTY(int sp3 MEMBER m_sp3 CONSTANT)
  Q_PROPERTY(int sp4 MEMBER m_sp4 CONSTANT)
  Q_PROPERTY(int sp6 MEMBER m_sp6 CONSTANT)
  Q_PROPERTY(int sp8 MEMBER m_sp8 CONSTANT)
  Q_PROPERTY(int radiusSm MEMBER m_radiusSm CONSTANT)
  Q_PROPERTY(int radiusMd MEMBER m_radiusMd CONSTANT)
  Q_PROPERTY(int radiusLg MEMBER m_radiusLg CONSTANT)
  Q_PROPERTY(int textLabel MEMBER m_textLabel CONSTANT)
  Q_PROPERTY(int textBody MEMBER m_textBody CONSTANT)
  Q_PROPERTY(int textTitle MEMBER m_textTitle CONSTANT)

public:
  explicit Theme(QObject *parent = nullptr);
  Q_INVOKABLE void reload();
  Q_INVOKABLE int ui(qreal px) const { return qRound(px * m_uiScale); }

Q_SIGNALS:
  void changed();

private:
  void rewatch();

  QColor m_primary, m_onPrimary, m_primaryContainer, m_onPrimaryContainer;
  QColor m_secondary, m_onSecondary, m_secondaryContainer,
      m_onSecondaryContainer;
  QColor m_tertiary, m_onTertiary, m_tertiaryContainer, m_onTertiaryContainer;
  QColor m_error, m_onError, m_errorContainer, m_onErrorContainer;
  QColor m_background, m_onBackground, m_surface, m_onSurface;
  QColor m_surfaceVariant, m_onSurfaceVariant;
  QColor m_surfaceContainerLowest, m_surfaceContainerLow, m_surfaceContainer;
  QColor m_surfaceContainerHigh, m_surfaceContainerHighest;
  QColor m_outline, m_outlineVariant;
  QColor m_inverseSurface, m_inverseOnSurface, m_inversePrimary;
  QColor m_scrim, m_shadow, m_surfaceTint;

  QString m_fontFamily;
  QString m_uiFamily;
  qreal m_uiScale = 1.25;

  qreal m_maxKeySize = 52;
  qreal m_keyRadius = 6;

  int m_sp1 = 4, m_sp2 = 8, m_sp3 = 12, m_sp4 = 16, m_sp6 = 24, m_sp8 = 32;
  int m_radiusSm = 6, m_radiusMd = 12, m_radiusLg = 20;
  int m_textLabel = 11, m_textBody = 14, m_textTitle = 20;

  QFileSystemWatcher m_watcher;
};
