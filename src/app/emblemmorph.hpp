#pragma once
#include <QList>
#include <QObject>
#include <QPointF>
#include <QtQmlIntegration>

class EmblemMorph : public QObject {
  Q_OBJECT
  QML_ELEMENT
  Q_PROPERTY(qreal mix MEMBER m_mix NOTIFY changed)
  Q_PROPERTY(qreal side MEMBER m_side NOTIFY changed)
  Q_PROPERTY(QList<QPointF> outline READ outline NOTIFY changed)

public:
  using QObject::QObject;
  QList<QPointF> outline() const;

Q_SIGNALS:
  void changed();

private:
  qreal m_mix = 0.0;
  qreal m_side = 0.0;
};
