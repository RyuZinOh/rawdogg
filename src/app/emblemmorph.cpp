#include "app/emblemmorph.hpp"
#include <QPainterPath>
#include <QtMath>
namespace {
constexpr int kPoints = 360;
constexpr double kHalf = 110.0;
constexpr double kBlobRadius = 0.6;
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
  static constexpr double xy[][2] = {
      {133.6, 65.0},  {134.2, 65.2},  {135.5, 69.3},  {138.4, 82.4},
      {140.1, 84.7},  {142.2, 84.2},  {153.3, 77.2},  {157.0, 75.0},
      {157.7, 75.2},  {157.6, 79.6},  {155.3, 92.7},  {155.7, 95.3},
      {160.5, 95.3},  {174.0, 93.0},  {176.2, 93.3},  {166.5, 109.7},
      {166.2, 111.1}, {169.0, 112.5}, {185.9, 116.8}, {184.3, 118.7},
      {170.2, 129.1}, {170.2, 130.7}, {171.7, 132.0}, {175.3, 134.6},
      {177.7, 135.4}, {181.4, 134.5}, {190.2, 128.3}, {204.6, 114.7},
      {214.3, 101.9}, {221.5, 89.1},  {223.2, 84.5},  {224.0, 84.5},
      {224.0, 93.6},  {222.8, 101.9}, {221.5, 107.7}, {217.9, 119.1},
      {210.5, 134.5}, {204.2, 143.9}, {198.2, 151.2}, {191.9, 157.6},
      {184.3, 163.9}, {172.7, 171.4}, {165.6, 175.1}, {154.7, 179.8},
      {146.7, 182.5}, {135.6, 184.9}, {125.5, 186.0}, {116.1, 186.0},
      {105.9, 184.9}, {95.0, 182.5},  {84.3, 178.8},  {75.8, 174.9},
      {64.9, 168.8},  {56.3, 162.8},  {49.1, 156.6},  {42.6, 150.0},
      {35.1, 140.3},  {29.1, 130.0},  {25.4, 121.9},  {20.3, 105.0},
      {19.1, 98.2},   {18.0, 85.1},   {19.7, 87.1},   {26.3, 99.8},
      {36.3, 113.4},  {44.9, 122.3},  {53.7, 129.7},  {62.4, 135.7},
      {64.6, 136.0},  {70.0, 132.3},  {71.3, 130.7},  {71.3, 129.7},
      {66.4, 125.0},  {57.4, 118.5},  {56.6, 116.8},  {74.3, 112.5},
      {75.8, 111.1},  {75.3, 109.0},  {65.8, 93.3},   {68.3, 93.1},
      {85.8, 95.9},   {86.6, 95.3},   {86.7, 93.3},   {84.1, 76.5},
      {84.4, 74.8},   {102.2, 85.0},  {103.6, 82.2},  {107.8, 65.2},
      {109.6, 66.2},  {119.8, 80.2},  {121.2, 81.0},  {122.1, 80.5}};
  QPainterPath path(QPointF(xy[0][0], xy[0][1]));
  for (const auto &p : xy)
    path.lineTo(p[0], p[1]);
  path.closeSubpath();
  return sample(path, QPointF(121, 125.5));
}
QList<QPointF> circle() {
  QList<QPointF> out;
  out.reserve(kPoints);
  for (int i = 0; i < kPoints; ++i) {
    const double a = 2.0 * M_PI * i / kPoints;
    out.append(QPointF(qSin(a), -qCos(a)) * kBlobRadius);
  }
  return out;
}
} // namespace
QList<QPointF> EmblemMorph::outline() const {
  static const QList<QPointF> a = sun();
  static const QList<QPointF> b = moon();
  static const QList<QPointF> disc = circle();
  const QList<QPointF> &shape = m_lunar ? b : a;
  QList<QPointF> out;
  out.reserve(kPoints + 1);
  const double half = m_side / 2.0;
  for (int i = 0; i < kPoints; ++i) {
    const QPointF p = shape[i] + (disc[i] - shape[i]) * m_blob;
    out.append(QPointF(half, half) + p * half);
  }
  out.append(out.first());
  return out;
}
