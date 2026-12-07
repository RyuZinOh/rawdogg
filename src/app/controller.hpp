#pragma once

#include "app/keyboardmodel.hpp"
#include "keyboard/layouts.hpp"
#include "storage/store.hpp"
#include "typing/progress.hpp"
#include "typing/session.hpp"
#include <QList>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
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
  Q_PROPERTY(QList<int> clusterStates READ clusterStates NOTIFY progressChanged)
  Q_PROPERTY(QStringList clusterTyped READ clusterTyped NOTIFY progressChanged)
  Q_PROPERTY(bool missed READ missed NOTIFY progressChanged)

  Q_PROPERTY(bool training READ training NOTIFY progressChanged)
  Q_PROPERTY(QString phaseLabel READ phaseLabel NOTIFY progressChanged)
  Q_PROPERTY(QString gateSummary READ gateSummary NOTIFY progressChanged)
  Q_PROPERTY(int focusKey1 READ focusKey1 NOTIFY progressChanged)
  Q_PROPERTY(int focusKey2 READ focusKey2 NOTIFY progressChanged)
  Q_PROPERTY(
      double targetWpm READ targetWpm WRITE setTargetWpm NOTIFY progressChanged)
  Q_PROPERTY(QVariantList strip READ strip NOTIFY progressChanged)
  Q_PROPERTY(double wpm READ wpm NOTIFY progressChanged)
  Q_PROPERTY(double avgWpm READ avgWpm NOTIFY historyChanged)
  Q_PROPERTY(double wpmDelta READ wpmDelta NOTIFY historyChanged)
  Q_PROPERTY(double avgAcc READ avgAcc NOTIFY historyChanged)
  Q_PROPERTY(double accDelta READ accDelta NOTIFY historyChanged)
  Q_PROPERTY(double dailyMinutes READ dailyMinutes NOTIFY historyChanged)
  Q_PROPERTY(
      double dailyGoal READ dailyGoal WRITE setDailyGoal NOTIFY historyChanged)
  Q_PROPERTY(QString lastResult READ lastResult NOTIFY progressChanged)
  Q_PROPERTY(bool lastPassed READ lastPassed NOTIFY progressChanged)
  Q_PROPERTY(QVariantList layouts READ layouts CONSTANT)
  Q_PROPERTY(QString layoutId READ layoutId NOTIFY layoutChanged)
  Q_PROPERTY(QString layoutLabel READ layoutLabel NOTIFY layoutChanged)
  Q_PROPERTY(QList<double> wpmHistory READ wpmHistory NOTIFY historyChanged)

public:
  explicit TypingController(QObject *parent = nullptr);

  QList<double> wpmHistory() const { return m_wpmHistory; }
  QString target() const { return m_session.target(); }
  QString typed() const { return m_session.typed(); }
  int nextKey() const { return m_session.nextKey(); }
  bool nextShift() const { return m_session.nextShift(); }
  int errors() const { return m_session.errors(); }
  bool finished() const { return m_session.finished(); }
  bool typable() const { return m_session.typable(); }
  QString unreachable() const { return m_session.unreachable(); }
  QAbstractItemModel *keys() { return &m_keyModel; }

  QStringList clusters() const { return m_clusters; }
  QVariantList strip() const;
  int clusterIndex() const;
  QStringList clusterTyped() const;
  QList<int> clusterStates() const;
  bool missed() const { return m_missed; }

  bool training() const { return m_progress.active(); }
  QString phaseLabel() const { return m_progress.label(); }
  QString gateSummary() const { return m_progress.summary(m_session); }
  int focusKey1() const { return m_progress.focusEvdev(0); }
  int focusKey2() const { return m_progress.focusEvdev(1); }

  double targetWpm() const { return m_progress.targetWpm(); }
  void setTargetWpm(double wpm);
  double wpm() const {
    const double w = m_session.wpm();
    return w > 0.0 ? w : m_lastWpm;
  }
  double avgWpm() const { return m_avgWpm; }
  double wpmDelta() const { return m_wpmDelta; }
  double avgAcc() const { return m_avgAcc; }
  double accDelta() const { return m_accDelta; }
  double dailyMinutes() const { return m_dailyMinutes; }
  double dailyGoal() const { return m_dailyGoal; }
  QString lastResult() const { return m_lastResult; }
  bool lastPassed() const { return m_lastPassed; }

  void setDailyGoal(double minutes);
  void setTarget(const QString &text);
  QVariantList layouts() const { return m_layoutList; }
  QString layoutId() const { return m_layout; }
  QString layoutLabel() const { return m_layoutTitle; }
  Q_INVOKABLE bool selectLayout(const QString &layout,
                                const QString &variant = QString());
  Q_INVOKABLE void restoreLayout();
  Q_INVOKABLE bool setLayout(const QString &layout,
                             const QString &variant = QString());
  Q_INVOKABLE bool loadPhases(const QString &path,
                              const QString &wordsPath = QString());
  Q_INVOKABLE void keyPressed(int nativeScanCode, bool shift);
  Q_INVOKABLE void restart();
  Q_INVOKABLE void resetProgress();
  Q_INVOKABLE void eraseWord();

Q_SIGNALS:
  void lessonFinished();
  void targetChanged();
  void progressChanged();
  void layoutError(const QString &message);
  void phasesError(const QString &message);
  void historyChanged();
  void layoutChanged();

private:
  void rebuildClusters();
  QStringList m_clusters;
  QList<int> m_clusterCps;
  void nextLesson();
  QString phaseKey() const;
  void refreshHistory();
  double m_avgWpm = 0.0;
  double m_wpmDelta = 0.0;
  double m_avgAcc = 0.0;
  double m_accDelta = 0.0;
  double m_dailyMinutes = 0.0;
  double m_dailyGoal = 10.0;

  Session m_session;
  Progress m_progress;
  KeyboardModel m_keyModel;
  Store m_store;
  QString m_layout;
  QString m_phasesFile;
  double m_lastWpm = 0.0;
  bool m_missed = false;
  QString m_lastResult;
  bool m_lastPassed = false;

  void loadCurriculum();
  QString freeTarget() const;
  QVariantList m_layoutList;
  QList<LayoutInfo> m_available;
  QList<KeyCap> m_keys;
  QString m_layoutCode;
  QString m_layoutTitle;
  QList<double> m_wpmHistory;
};
