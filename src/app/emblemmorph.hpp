#pragma once
#include <QList>
#include <QObject>
#include <QPointF>
#include <QtQmlIntegration>
class EmblemMorph : public QObject {
  Q_OBJECT
  QML_ELEMENT
  Q_PROPERTY(bool lunar MEMBER m_lunar NOTIFY changed)
  Q_PROPERTY(qreal blob MEMBER m_blob NOTIFY changed)
  Q_PROPERTY(qreal side MEMBER m_side NOTIFY changed)
  Q_PROPERTY(QList<QPointF> outline READ outline NOTIFY changed)
public:
  using QObject::QObject;
  QList<QPointF> outline() const;
Q_SIGNALS:
  void changed();

private:
  bool m_lunar = false;
  qreal m_blob = 0.0;
  qreal m_side = 0.0;
};
