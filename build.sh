#!/usr/bin/env bash
# build.sh — يبني OxideHack.dylib (يشتغل على macOS فقط، لأن iOS SDK مطلوب)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/build"
DEPS="$ROOT/deps"
mkdir -p "$OUT" "$DEPS"

SDK="${SDK:-$(xcrun --sdk iphoneos --show-sdk-path 2>/dev/null || true)}"
if [ -z "${SDK:-}" ] || [ ! -d "$SDK" ]; then
  echo "❌ ما لقيت iOS SDK. نصّب Xcode + Command Line Tools على ماك، أو استخدم GitHub Actions (workflow جاهز)."
  exit 1
fi
echo "▶ SDK: $SDK"

# ---------- Dobby (inline hooker يعمل بدون جيلبريك) ----------
DOBBY="$DEPS/dobby"
if [ ! -f "$DOBBY/libdobby.a" ]; then
  echo "▶ تحميل Dobby ..."
  mkdir -p "$DOBBY"
  ok=0
  for url in \
    "https://github.com/jmpews/Dobby/releases/latest/download/dobby-iOS-static-lib.tar.gz" \
    "https://github.com/jmpews/Dobby/releases/latest/download/dobby-ios.tar.gz" ; do
    if curl -fsSL "$url" -o "$DEPS/dobby.tgz"; then ok=1; break; fi
  done
  if [ "$ok" = "1" ]; then
    tar -xzf "$DEPS/dobby.tgz" -C "$DOBBY" 2>/dev/null || true
  fi
  if [ ! -f "$DOBBY/libdobby.a" ]; then
    # جرّب البحث في أي مجلد مستخرج
    found="$(find "$DOBBY" -name 'libdobby.a' 2>/dev/null | head -1 || true)"
    if [ -n "${found:-}" ]; then cp "$found" "$DOBBY/libdobby.a"; fi
  fi
fi
if [ ! -f "$DOBBY/libdobby.a" ]; then
  cat <<'EOT'
❌ libdobby.a غير موجود.
   نزّله يدوياً من: https://github.com/jmpews/Dobby/releases  (ملف iOS static lib)
   وحطّه في:  deps/dobby/libdobby.a
   وحط الهيدر في: deps/dobby/include/dobby.h
EOT
  exit 1
fi

INC="-I$ROOT -I$DOBBY/include"
SRC=$(find "$ROOT" -maxdepth 1 -type f \( -name '*.mm' -o -name '*.m' \) | sort)

ARCHS="-arch arm64 -arch arm64e"

echo "▶ ترجمة ..."
clang++ -shared -o "$OUT/OxideHack.dylib" \
  $SRC \
  $ARCHS \
  -isysroot "$SDK" \
  -miphoneos-version-min=15.0 \
  -std=c++17 -fobjc-arc -O2 \
  -fno-exceptions -fno-rtti \
  $INC \
  -install_name "@executable_path/Frameworks/OxideHack.dylib" \
  -framework UIKit -framework Foundation -framework CoreGraphics \
  -framework QuartzCore -framework CoreMotion \
  "$DOBBY/libdobby.a"

# توقيع ad-hoc مبدئي (Esign/Sideloadly بيعيدوا التوقيع بشهادتك)
if command -v ldid >/dev/null 2>&1; then ldid -S "$OUT/OxideHack.dylib" || true; fi
codesign -f -s - "$OUT/OxideHack.dylib" 2>/dev/null || true

echo "✅ تم: $OUT/OxideHack.dylib"
lipo -info "$OUT/OxideHack.dylib" 2>/dev/null || true
