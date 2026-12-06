#pragma once
#include <QList>
#include <QString>

struct LayoutInfo {
  QString layout;
  QString variant;
  QString title;
  QString key() const {
    return variant.isEmpty() ? layout : layout + u'-' + variant;
  }
};

QList<LayoutInfo> availableLayouts();
