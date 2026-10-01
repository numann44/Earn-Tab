#!/bin/sh
set -e

ACTION="${1:-build}"

find_flutter_root() {
  if [ -n "${FLUTTER_ROOT:-}" ] && [ -f "${FLUTTER_ROOT}/packages/flutter_tools/bin/xcode_backend.sh" ]; then
    printf "%s" "${FLUTTER_ROOT}"
    return 0
  fi

  if command -v flutter >/dev/null 2>&1; then
    flutter_bin="$(command -v flutter)"
    flutter_root="$(cd "$(dirname "${flutter_bin}")/.." && pwd)"
    if [ -f "${flutter_root}/packages/flutter_tools/bin/xcode_backend.sh" ]; then
      printf "%s" "${flutter_root}"
      return 0
    fi
  fi

  for candidate in \
    "${HOME}/flutter" \
    "/opt/homebrew/Caskroom/flutter/latest/flutter" \
    "/opt/homebrew/share/flutter" \
    "/usr/local/Caskroom/flutter/latest/flutter"; do
    if [ -f "${candidate}/packages/flutter_tools/bin/xcode_backend.sh" ]; then
      printf "%s" "${candidate}"
      return 0
    fi
  done

  return 1
}

if ! resolved_flutter_root="$(find_flutter_root)"; then
  echo "error: Flutter SDK not found. Run 'flutter pub get' or set FLUTTER_ROOT." >&2
  exit 1
fi

export FLUTTER_ROOT="${resolved_flutter_root}"
/bin/sh "${FLUTTER_ROOT}/packages/flutter_tools/bin/xcode_backend.sh" "${ACTION}"
