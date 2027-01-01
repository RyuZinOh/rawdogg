#include "app/emblemmorph.hpp"
#include <QPainterPath>

namespace {
constexpr int kPoints = 360;
constexpr double kHalf = 110.0;

QList<QPointF> sample(const QPainterPath &path, QPointF center) {
  QList<QPointF> out;
  out.reserve(kPoints);
  for (int i = 0; i < kPoints; ++i) {
    const double at = static_cast<double>(i) / kPoints;
    out.append((path.pointAtPercent(at) - center) / kHalf);
  }
  return out;
}

QList<QPointF> sun() {
  static constexpr double xy[][2] = {
      {121, 276},   {139.1, 318.4}, {176, 290.7}, {170.5, 336.5},
      {216.3, 331}, {188.6, 367.9}, {231, 386},   {188.6, 404.1},
      {216.3, 441}, {170.5, 435.5}, {176, 481.3}, {139.1, 453.6},
      {121, 496},   {102.9, 453.6}, {66, 481.3},  {71.5, 435.5},
      {25.7, 441},  {53.4, 404.1},  {11, 386},    {53.4, 367.9},
      {25.7, 331},  {71.5, 336.5},  {66, 290.7},  {102.9, 318.4}};
  QPainterPath path(QPointF(xy[0][0], xy[0][1]));
  for (const auto &p : xy)
    path.lineTo(p[0], p[1]);
  path.closeSubpath();
  return sample(path, QPointF(121, 386));
}

QList<QPointF> moon() {
  QPainterPath path(QPointF(121, 66));
  path.lineTo(128.8, 80.8);
  path.lineTo(141.7, 70.1);
  path.lineTo(143.2, 86.7);
  path.lineTo(159.2, 81.8);
  path.lineTo(154.3, 97.8);
  path.lineTo(171, 99.3);
  path.lineTo(160.2, 112.2);
  path.lineTo(180, 134);
  path.quadTo(210, 118, 224, 84);
  path.cubicTo(226, 140, 180, 185, 121, 185);
  path.cubicTo(62, 185, 16, 140, 19, 84);
  path.quadTo(33, 118, 62, 134);
  path.lineTo(81.8, 112.2);
  path.lineTo(71, 99.3);
  path.lineTo(87.7, 97.8);
  path.lineTo(82.8, 81.8);
  path.lineTo(98.8, 86.7);
  path.lineTo(100.3, 70.1);
  path.lineTo(113.2, 80.8);
  path.closeSubpath();
  return sample(path, QPointF(121, 125.5));
}
} // namespace

QList<QPointF> EmblemMorph::outline() const {
  static const QList<QPointF> a = sun();
  static const QList<QPointF> b = moon();
  QList<QPointF> out;
  out.reserve(kPoints + 1);
  const double half = m_side / 2.0;
  for (int i = 0; i < kPoints; ++i) {
    const QPointF p = a[i] + (b[i] - a[i]) * m_mix;
    out.append(QPointF(half, half) + p * half);
  }
  out.append(out.first());
  return out;
}
