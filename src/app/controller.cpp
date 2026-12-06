#include "app/controller.hpp"
#include "keyboard/keymap.hpp"
#include <QList>

namespace {
constexpr int kScanOffset = 8;
}

TypingController::TypingController(QObject *parent)
    : QObject(parent), m_keyModel(this) {}

bool TypingController::setLayout(const QString &layout,
                                 const QString &variant) {
  QList<KeyCap> keys;
  QString err;
  if (!loadLayout(layout, variant, keys, err)) {
    Q_EMIT layoutError(err);
    return false;
  }
  m_keyModel.setKeys(keys);
  m_session.setKeys(std::move(keys));
  m_keyModel.setStats(m_session.hits(), m_session.misses());
  Q_EMIT progressChanged();
  return true;
  Q_EMIT progressChanged();
  return true;
}

void TypingController::setTarget(const QString &text) {
  if (text == m_session.target())
    return;
  m_session.setTarget(text);
  Q_EMIT targetChanged();
  Q_EMIT progressChanged();
}

void TypingController::restart() {
  m_session.restart();
  m_keyModel.setStats(m_session.hits(), m_session.misses());
  Q_EMIT progressChanged();
}

void TypingController::keyPressed(int nativeScanCode, bool shift) {
  if (m_session.press(nativeScanCode - kScanOffset, shift) !=
      Session::Result::Ignored) {
    m_keyModel.setStats(m_session.hits(), m_session.misses());
    Q_EMIT progressChanged();
  }
}
