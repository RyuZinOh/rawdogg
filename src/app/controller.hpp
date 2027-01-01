#pragma once
#include "app/keyboardmodel.hpp"
#include "app/stripmodel.hpp"
#include "app/typingmodel.hpp"
#include "storage/store.hpp"
#include "typing/progress.hpp"
#include "typing/session.hpp"
#include <QList>
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QtQmlIntegration>

class TypingController : public QObject {
  Q_OBJECT
  QML_ELEMENT
  Q_PROPERTY(QString target READ target WRITE setTarget NOTIFY targetChanged)
  Q_PROPERTY(QString typed READ typed NOTIFY typingChanged)
  Q_PROPERTY(int nextKey READ nextKey NOTIFY typingChanged)
  Q_PROPERTY(bool nextShift READ nextShift NOTIFY typingChanged)
  Q_PROPERTY(int errors READ errors NOTIFY typingChanged)
  Q_PROPERTY(bool finished READ finished NOTIFY typingChanged)
  Q_PROPERTY(bool typable READ typable NOTIFY targetChanged)
  Q_PROPERTY(QString unreachable READ unreachable NOTIFY targetChanged)
  Q_PROPERTY(QAbstractItemModel *keys READ keys CONSTANT)
  Q_PROPERTY(QAbstractItemModel *words READ words CONSTANT)
  Q_PROPERTY(QAbstractItemModel *strip READ strip CONSTANT)
  Q_PROPERTY(bool missed READ missed NOTIFY typingChanged)
  Q_PROPERTY(bool training READ training NOTIFY curriculumChanged)
  Q_PROPERTY(QString phaseLabel READ phaseLabel NOTIFY curriculumChanged)
  Q_PROPERTY(int phaseCount READ phaseCount NOTIFY curriculumChanged)
  Q_PROPERTY(int passedCount READ passedCount NOTIFY curriculumChanged)
  Q_PROPERTY(QString gateSummary READ gateSummary NOTIFY typingChanged)
  Q_PROPERTY(int focusKey1 READ focusKey1 NOTIFY curriculumChanged)
  Q_PROPERTY(int focusKey2 READ focusKey2 NOTIFY curriculumChanged)
  Q_PROPERTY(double targetWpm READ targetWpm WRITE setTargetWpm NOTIFY
                 targetWpmChanged)
  Q_PROPERTY(double wpm READ wpm NOTIFY typingChanged)
  Q_PROPERTY(double avgWpm READ avgWpm NOTIFY historyChanged)
  Q_PROPERTY(double wpmDelta READ wpmDelta NOTIFY historyChanged)
  Q_PROPERTY(double avgAcc READ avgAcc NOTIFY historyChanged)
  Q_PROPERTY(double accDelta READ accDelta NOTIFY historyChanged)
  Q_PROPERTY(double dailyMinutes READ dailyMinutes NOTIFY historyChanged)
  Q_PROPERTY(
      double dailyGoal READ dailyGoal WRITE setDailyGoal NOTIFY historyChanged)
  Q_PROPERTY(QString lastResult READ lastResult NOTIFY curriculumChanged)
  Q_PROPERTY(bool lastPassed READ lastPassed NOTIFY curriculumChanged)
  Q_PROPERTY(QList<double> wpmHistory READ wpmHistory NOTIFY historyChanged)
  Q_PROPERTY(QVariantMap result READ result NOTIFY lessonFinished)
  Q_PROPERTY(int streak READ streak NOTIFY historyChanged)
  Q_PROPERTY(int bestStreak READ bestStreak NOTIFY historyChanged)
  Q_PROPERTY(bool practicedToday READ practicedToday NOTIFY historyChanged)
  Q_PROPERTY(QVariantList activity READ activity NOTIFY historyChanged)
  Q_PROPERTY(int activityTotal READ activityTotal NOTIFY historyChanged)
  Q_PROPERTY(int activeDays READ activeDays NOTIFY historyChanged)
  Q_PROPERTY(bool showKeyboard READ showKeyboard WRITE setShowKeyboard NOTIFY
                 showKeyboardChanged)

public:
  explicit TypingController(QObject *parent = nullptr);
  ~TypingController() override;

  bool showKeyboard() const { return m_showKeyboard; }
  void setShowKeyboard(bool on);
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
  QAbstractItemModel *words() { return &m_typing; }
  QAbstractItemModel *strip() { return &m_strip; }
  QVariantMap result() const { return m_result; }
  bool missed() const { return m_missed; }
  bool training() const { return m_progress.active(); }
  QString phaseLabel() const { return m_progress.label(); }
  int phaseCount() const { return m_progress.phaseCount(); }
  int passedCount() const { return m_progress.passedCount(); }
  QString gateSummary() const { return m_progress.summary(m_session); }
  int focusKey1() const { return m_progress.focusEvdev(0); }
  int focusKey2() const { return m_progress.focusEvdev(1); }
  double targetWpm() const { return m_progress.targetWpm(); }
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
  int streak() const { return m_streak; }
  int bestStreak() const { return m_bestStreak; }
  bool practicedToday() const { return m_practicedToday; }
  QVariantList activity() const { return m_activity; }
  int activityTotal() const { return m_activityTotal; }
  int activeDays() const { return m_activeDays; }

  void setTargetWpm(double wpm);
  void setDailyGoal(double minutes);
  void setTarget(const QString &text);

  Q_INVOKABLE void start();
  Q_INVOKABLE bool loadPhases(const QString &path,
                              const QString &wordsPath = QString());
  Q_INVOKABLE void keyPressed(int nativeScanCode, bool shift);
  Q_INVOKABLE void restart();
  Q_INVOKABLE void resetProgress();
  Q_INVOKABLE void eraseWord();
  Q_INVOKABLE QString charFor(int nativeScanCode, bool shift) const;

Q_SIGNALS:
  void showKeyboardChanged();
  void lessonFinished();
  void targetChanged();
  void typingChanged();
  void curriculumChanged();
  void targetWpmChanged();
  void layoutError(const QString &message);
  void phasesError(const QString &message);
  void historyChanged();

private:
  void rebuildClusters();
  void refreshStrip();
  void nextLesson();
  void loadCurriculum();
  void refreshHistory();
  void refreshActivity();
  void finishLesson();
  void loadPassed();
  void savePassed(int phase);
  QString phaseKey() const;
  QString passedKey(int phase) const;
  QVariantMap buildResult(bool passed) const;

  const QString m_layout = QStringLiteral("np");
  bool m_showKeyboard = true;
  QString m_phasesFile;
  Session m_session;
  Progress m_progress;
  KeyboardModel m_keyModel;
  StripModel m_strip;
  TypingModel m_typing;
  Store m_store;
  QList<double> m_wpmHistory;
  double m_avgWpm = 0.0;
  double m_wpmDelta = 0.0;
  double m_avgAcc = 0.0;
  double m_accDelta = 0.0;
  double m_dailyMinutes = 0.0;
  double m_dailyGoal = 10.0;
  double m_lastWpm = 0.0;
  bool m_missed = false;
  QString m_lastResult;
  bool m_lastPassed = false;
  int m_streak = 0;
  int m_bestStreak = 0;
  bool m_practicedToday = false;
  QVariantList m_activity;
  int m_activityTotal = 0;
  int m_activeDays = 0;
  QVariantMap m_result;
};
