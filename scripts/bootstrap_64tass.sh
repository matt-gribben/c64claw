#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "usage: $0 <version> <src-dir> <bin-dir>" >&2
  exit 1
fi

VERSION="$1"
SRC_DIR="$2"
BIN_DIR="$3"
ARCHIVE="64tass-${VERSION}-src.tar.gz"
URL="https://github.com/irmen/64tass/archive/refs/tags/v${VERSION}.tar.gz"
WORK_DIR="${SRC_DIR}/64tass-${VERSION}"
TMP_DIR="${SRC_DIR}/.tmp-64tass-${VERSION}"

mkdir -p "$SRC_DIR" "$BIN_DIR"

if [[ -x "${BIN_DIR}/64tass" ]]; then
  exit 0
fi

rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR"

ARCHIVE_PATH="${TMP_DIR}/${ARCHIVE}"
echo "Downloading 64tass ${VERSION} from ${URL}"
curl -fsSL "$URL" -o "$ARCHIVE_PATH"

rm -rf "$WORK_DIR"
tar -xzf "$ARCHIVE_PATH" -C "$SRC_DIR"
mv "${SRC_DIR}/64tass-${VERSION#v}" "$WORK_DIR" 2>/dev/null || true
mv "${SRC_DIR}/64tass-v${VERSION}" "$WORK_DIR" 2>/dev/null || true

make -C "$WORK_DIR"
install -m 0755 "${WORK_DIR}/64tass" "${BIN_DIR}/64tass"

rm -rf "$TMP_DIR"
