#pragma once

#include "app/keyboardmodel.hpp"
#include "typing/progress.hpp"
#include "typing/session.hpp"
#include <QObject>
#include <QString>
#include <QStringList>
#include <QtQmlIntegration>

class TypingController : public QObject {
  Q_OBJECT
  QML_ELEMENT

  Q_PROPERTY(QString target READ target WRITE setTarget NOTIFY targetChanged)
  Q_PROPERTY(QString typed READ typed NOTIFY progressChanged)
  Q_PROPERTY(int nextKey READ nextKey NOTIFY progressChanged)
  Q_PROPERTY(bool nextShift READ nextShift NOTIFY progressChanged)
  Q_PROPERTY(int errors READ errors NOTIFY progressChanged)
  Q_PROPERTY(bool finished READ finished NOTIFY progressChanged)
  Q_PROPERTY(bool typable READ typable NOTIFY progressChanged)
  Q_PROPERTY(QString unreachable READ unreachable NOTIFY progressChanged)
  Q_PROPERTY(QAbstractItemModel *keys READ keys CONSTANT)

  Q_PROPERTY(QStringList clusters READ clusters NOTIFY progressChanged)
  Q_PROPERTY(int clusterIndex READ clusterIndex NOTIFY progressChanged)
  Q_PROPERTY(bool missed READ missed NOTIFY progressChanged)

  Q_PROPERTY(bool training READ training NOTIFY progressChanged)
  Q_PROPERTY(QString phaseLabel READ phaseLabel NOTIFY progressChanged)
  Q_PROPERTY(QString gateSummary READ gateSummary NOTIFY progressChanged)
  Q_PROPERTY(int focusKey1 READ focusKey1 NOTIFY progressChanged)
  Q_PROPERTY(int focusKey2 READ focusKey2 NOTIFY progressChanged)
  Q_PROPERTY(QList<int> clusterStates READ clusterStates NOTIFY progressChanged)
  Q_PROPERTY(
      double targetWpm READ targetWpm WRITE setTargetWpm NOTIFY progressChanged)
  Q_PROPERTY(double wpm READ wpm NOTIFY progressChanged)

public:
  explicit TypingController(QObject *parent = nullptr);

  QString target() const { return m_session.target(); }
  QString typed() const { return m_session.typed(); }
  int nextKey() const { return m_session.nextKey(); }
  bool nextShift() const { return m_session.nextShift(); }
  int errors() const { return m_session.errors(); }
  bool finished() const { return m_session.finished(); }
  bool typable() const { return m_session.typable(); }
  QString unreachable() const { return m_session.unreachable(); }
  QAbstractItemModel *keys() { return &m_keyModel; }

  QStringList clusters() const;
  QList<int> clusterStates() const;
  int clusterIndex() const;
  bool missed() const { return m_missed; }

  bool training() const { return m_progress.active(); }
  QString phaseLabel() const { return m_progress.label(); }
  QString gateSummary() const { return m_progress.summary(m_session); }
  int focusKey1() const { return m_progress.focusEvdev(0); }
  int focusKey2() const { return m_progress.focusEvdev(1); }

  double targetWpm() const { return m_progress.targetWpm(); }
  void setTargetWpm(double wpm) {
    m_progress.setTargetWpm(wpm);
    QSettings().setValue("targetWpm", m_progress.targetWpm());
    Q_EMIT progressChanged();
  }
  double wpm() const {
    const double w = m_session.wpm();
    return w > 0.0 ? w : m_lastWpm;
  }

  void setTarget(const QString &text);
  Q_INVOKABLE bool setLayout(const QString &layout,
                             const QString &variant = QString());
  Q_INVOKABLE bool loadPhases(const QString &path);
  Q_INVOKABLE void keyPressed(int nativeScanCode, bool shift);
  Q_INVOKABLE void restart();

Q_SIGNALS:
  void targetChanged();
  void progressChanged();
  void layoutError(const QString &message);
  void phasesError(const QString &message);

private:
  void nextLesson();

  Session m_session;
  Progress m_progress;
  double m_lastWpm = 0.0;
  KeyboardModel m_keyModel;
  bool m_missed = false;
};
