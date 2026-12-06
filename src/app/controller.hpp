#pragma once

#include "app/keyboardmodel.hpp"
#include "typing/session.hpp"
#include <QObject>
#include <QString>
#include <QtQmlIntegration>

class TypingController : public QObject {
  Q_OBJECT
  QML_ELEMENT

  Q_PROPERTY(QString target READ target WRITE setTarget NOTIFY targetChanged)
  Q_PROPERTY(QString typed READ typed NOTIFY progressChanged)
  Q_PROPERTY(QString unreachable READ unreachable NOTIFY progressChanged)
  Q_PROPERTY(bool typable READ typable NOTIFY progressChanged)
  Q_PROPERTY(int nextKey READ nextKey NOTIFY progressChanged)
  Q_PROPERTY(bool nextShift READ nextShift NOTIFY progressChanged)
  Q_PROPERTY(int errors READ errors NOTIFY progressChanged)
  Q_PROPERTY(bool finished READ finished NOTIFY progressChanged)
  Q_PROPERTY(QAbstractItemModel *keys READ keys CONSTANT)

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

  void setTarget(const QString &text);

  Q_INVOKABLE bool setLayout(const QString &layout,
                             const QString &variant = QString());
  Q_INVOKABLE void keyPressed(int nativeScanCode, bool shift);
  Q_INVOKABLE void restart();

Q_SIGNALS:
  void targetChanged();
  void progressChanged();
  void layoutError(const QString &message);

private:
  Session m_session;
  KeyboardModel m_keyModel;
};
