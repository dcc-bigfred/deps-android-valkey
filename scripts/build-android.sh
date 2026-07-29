#!/usr/bin/env bash
# Cross-build valkey-server for Android arm64-v8a.
# Usage: ./scripts/build-android.sh <output-path>
set -euo pipefail

OUT="${1:?usage: $0 <output-libvalkey-server.so>}"
# Resolve absolute path before any cd into TMPDIR.
mkdir -p "$(dirname "${OUT}")"
OUT="$(cd "$(dirname "${OUT}")" && pwd)/$(basename "${OUT}")"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
VALKEY_VERSION="${VALKEY_VERSION:-$(tr -d '[:space:]' < "${REPO_ROOT}/VERSION")}"
VALKEY_TARBALL_URL="https://github.com/valkey-io/valkey/archive/refs/tags/${VALKEY_VERSION}.tar.gz"

ANDROID_API="${ANDROID_API:-29}"
ANDROID_ABI="${ANDROID_ABI:-arm64-v8a}"
TARGET_TRIPLE="aarch64-linux-android"

resolve_ndk() {
  if [[ -n "${ANDROID_NDK_HOME:-}" && -d "${ANDROID_NDK_HOME}" ]]; then
    echo "${ANDROID_NDK_HOME}"
    return
  fi
  if [[ -n "${ANDROID_NDK_ROOT:-}" && -d "${ANDROID_NDK_ROOT}" ]]; then
    echo "${ANDROID_NDK_ROOT}"
    return
  fi
  local sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [[ -n "${sdk}" && -d "${sdk}/ndk" ]]; then
    local latest
    latest="$(ls -1 "${sdk}/ndk" 2>/dev/null | sort -V | tail -1 || true)"
    if [[ -n "${latest}" && -d "${sdk}/ndk/${latest}" ]]; then
      echo "${sdk}/ndk/${latest}"
      return
    fi
  fi
  echo "error: Android NDK not found. Set ANDROID_NDK_HOME." >&2
  exit 1
}

tmpdir="$(mktemp -d)"
cleanup() { rm -rf "${tmpdir}"; }
trap cleanup EXIT

NDK="$(resolve_ndk)"
HOST_TAG="linux-x86_64"
TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt/${HOST_TAG}"
if [[ ! -d "${TOOLCHAIN}" ]]; then
  echo "error: NDK toolchain not found at ${TOOLCHAIN}" >&2
  exit 1
fi

CC="${TOOLCHAIN}/bin/${TARGET_TRIPLE}${ANDROID_API}-clang"
AR="${TOOLCHAIN}/bin/llvm-ar"
RANLIB="${TOOLCHAIN}/bin/llvm-ranlib"
STUB_H="${SCRIPT_DIR}/android-pthread-stubs.h"

echo "Fetching Valkey ${VALKEY_VERSION}"
curl -fsSL "${VALKEY_TARBALL_URL}" -o "${tmpdir}/valkey.tar.gz"
tar -xzf "${tmpdir}/valkey.tar.gz" -C "${tmpdir}"
src="$(echo "${tmpdir}"/valkey-* | awk '{print $1}')"

# setproctitle.c assumes glibc program_invocation_* under __linux__; skip on Android.
python3 - "${src}/src/setproctitle.c" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
text = path.read_text()
old = "#if __linux__"
new = "#if defined(__linux__) && !defined(__ANDROID__)"
if old not in text:
    raise SystemExit(f"error: expected '{old}' in {path}")
path.write_text(text.replace(old, new, 1))
print(f"Patched {path}: skip glibc program_invocation_* on Android")
PY

echo "Cross-compiling valkey-server (${ANDROID_ABI}, API ${ANDROID_API}, MALLOC=libc)"
# OPT without -flto keeps link time reasonable in CI.
# Bionic folds librt into libc — do not link -lrt.
make -C "${src}" -j"$(nproc)" \
  CC="${CC}" \
  AR="${AR}" \
  RANLIB="${RANLIB}" \
  MALLOC=libc \
  BUILD_TLS=no \
  USE_SYSTEMD=no \
  OPT="-O2" \
  FINAL_LIBS="-lm -ldl -pthread" \
  SERVER_CFLAGS="-O2 -DDONT_USE_BACKTRACE -include ${STUB_H}" \
  valkey-server

bin="${src}/src/valkey-server"
if [[ ! -x "${bin}" ]]; then
  echo "error: expected binary missing: ${bin}" >&2
  exit 1
fi

cp -f "${bin}" "${OUT}"
chmod 755 "${OUT}"
echo "Wrote ${OUT} ($(wc -c < "${OUT}") bytes)"
"${TOOLCHAIN}/bin/llvm-strip" "${OUT}" 2>/dev/null || true
ls -lh "${OUT}"
