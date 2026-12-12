#include "keyboard/keymap.hpp"
#include <QByteArray>
#include <QList>
#include <QString>
#include <xkbcommon/xkbcommon.h>

using namespace Qt::StringLiterals;

namespace {

char32_t charAt(xkb_keymap *map, xkb_keycode_t key, xkb_level_index_t level) {
  if (level >= xkb_keymap_num_levels_for_key(map, key, 0))
    return 0;
  const xkb_keysym_t *syms = nullptr;
  if (xkb_keymap_key_get_syms_by_level(map, key, 0, level, &syms) != 1)
    return 0;
  return static_cast<char32_t>(xkb_keysym_to_utf32(syms[0]));
}

QList<QList<QByteArray>> physicalRows() {
  struct Spec {
    const char *prefix;
    int count;
  };
  const Spec specs[] = {{"AE", 12}, {"AD", 12}, {"AC", 11}, {"AB", 10}};

  QList<QList<QByteArray>> rows;
  for (const Spec &s : specs) {
    QList<QByteArray> row;
    for (int i = 1; i <= s.count; ++i)
      row.append(QByteArray(s.prefix) + (i < 10 ? "0" : "") +
                 QByteArray::number(i));
    rows.append(row);
  }
  rows[0].prepend(QByteArray("TLDE"));
  rows[1].append(QByteArray("BKSL"));
  return rows;
}

} // namespace

bool loadLayout(const QString &layout, const QString &variant,
                QList<KeyCap> &out, QString &error) {
  out.clear();

  xkb_context *ctx = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
  if (!ctx) {
    error = u"xkb_context_new failed"_s;
    return false;
  }

  const QByteArray layoutBytes = layout.toUtf8();
  const QByteArray variantBytes = variant.toUtf8();

  xkb_rule_names names = {};
  names.rules = "evdev";
  names.model = "pc105";
  names.layout = layoutBytes.constData();
  names.variant = variantBytes.isEmpty() ? nullptr : variantBytes.constData();

  xkb_keymap *map =
      xkb_keymap_new_from_names(ctx, &names, XKB_KEYMAP_COMPILE_NO_FLAGS);
  if (!map) {
    error = u"could not compile keymap for layout '%1'"_s.arg(layout);
    xkb_context_unref(ctx);
    return false;
  }

  const auto rows = physicalRows();
  for (int r = 0; r < rows.size(); ++r) {
    for (int c = 0; c < rows[r].size(); ++c) {
      const xkb_keycode_t code =
          xkb_keymap_key_by_name(map, rows[r][c].constData());
      if (code == XKB_KEYCODE_INVALID)
        continue;
      out.append({QString::fromLatin1(rows[r][c]), r, c, code - 8,
                  charAt(map, code, 0), charAt(map, code, 1)});
    }
  }

  xkb_keymap_unref(map);
  xkb_context_unref(ctx);

  if (out.isEmpty()) {
    error = u"layout '%1' has no typing keys"_s.arg(layout);
    return false;
  }
  return true;
}

std::optional<KeyHit> findChar(const QList<KeyCap> &keys, char32_t ch) {
  for (const KeyCap &k : keys)
    if (k.base == ch)
      return KeyHit{&k, false};
  for (const KeyCap &k : keys)
    if (k.shifted == ch)
      return KeyHit{&k, true};
  return std::nullopt;
}

void KeyIndex::build(QList<KeyCap> keys) {
  m_keys = std::move(keys);
  m_chars.clear();
  m_evdev.clear();
  m_chars.reserve(m_keys.size() * 2);
  for (int i = 0; i < m_keys.size(); ++i) {
    const KeyCap &k = m_keys[i];
    if (k.base != 0 && !m_chars.contains(k.base))
      m_chars.insert(k.base, Slot{i, false});
    if (!m_evdev.contains(static_cast<int>(k.evdev)))
      m_evdev.insert(static_cast<int>(k.evdev), i);
  }
  for (int i = 0; i < m_keys.size(); ++i) {
    const KeyCap &k = m_keys[i];
    if (k.shifted != 0 && !m_chars.contains(k.shifted))
      m_chars.insert(k.shifted, Slot{i, true});
  }
}

std::optional<KeyHit> KeyIndex::find(char32_t ch) const {
  const auto it = m_chars.constFind(ch);
  if (it == m_chars.cend())
    return std::nullopt;
  return KeyHit{&m_keys[it.value().index], it.value().shift};
}

const KeyCap *KeyIndex::byEvdev(int evdev) const {
  const auto it = m_evdev.constFind(evdev);
  return it == m_evdev.cend() ? nullptr : &m_keys[it.value()];
}
