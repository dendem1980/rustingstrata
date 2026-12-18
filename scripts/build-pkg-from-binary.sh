#!/bin/sh
set -eu

# Package an already-built rustingstrata binary into a FreeBSD .pkg.
# Usage:
#   ./scripts/build-pkg-from-binary.sh /path/to/rustingstrata 1.8.6
# Output:
#   ./rustingstrata-<version>-FreeBSD-amd64.pkg

BIN="${1:-}"
VERSION="${2:-}"
if [ -z "$BIN" ] || [ -z "$VERSION" ]; then
    echo "usage: $0 /path/to/rustingstrata VERSION" >&2
    exit 2
fi
if [ ! -f "$BIN" ]; then
    echo "binary not found: $BIN" >&2
    exit 1
fi

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/rspkg.XXXXXX")
trap 'rm -rf "$WORK"' EXIT INT TERM

STAGEDIR="$WORK/stage"
mkdir -p "$STAGEDIR/usr/local/bin"
cp "$BIN" "$STAGEDIR/usr/local/bin/rustingstrata"
chmod 0755 "$STAGEDIR/usr/local/bin/rustingstrata"
# strip if available
if command -v strip >/dev/null 2>&1; then
    strip "$STAGEDIR/usr/local/bin/rustingstrata" 2>/dev/null || true
fi

ABI=$(pkg config ABI 2>/dev/null || echo "FreeBSD:15:amd64")
ARCH=$(uname -m 2>/dev/null || echo amd64)
MANIFEST_DIR="$WORK/manifest"
mkdir -p "$MANIFEST_DIR"
cat > "$MANIFEST_DIR/+MANIFEST" <<EOF
name: rustingstrata
version: $VERSION
origin: misc/rustingstrata
comment: Pure-Rust inference engine for Qwen/DeepSeek/GLM GGUF models
www: https://github.com/RustingStudio/RustingStrata
maintainer: denis@localhost
prefix: /usr/local
abi: $ABI
arch: $ARCH
desc: <<EOD
RustingStrata is a pure-Rust inference engine for GGUF models (Qwen,
DeepSeek, GLM and related families) with an OpenAI-compatible server.
EOD
categories: [ misc ]
licenselogic: single
licenses: [ RSL10 ]
EOF

# plist (paths relative to prefix /usr/local)
cat > "$MANIFEST_DIR/pkg-plist" <<PLIST
bin/rustingstrata
PLIST

OUT="rustingstrata-${VERSION}-FreeBSD-${ARCH}.pkg"
mkdir -p "$WORK/out"
pkg create -r "$STAGEDIR" -m "$MANIFEST_DIR" -p "$MANIFEST_DIR/pkg-plist" -o "$WORK/out"

CREATED=$(find "$WORK/out" -name '*.pkg' -type f | head -1)
if [ -z "$CREATED" ]; then
    echo "pkg create did not produce a package" >&2
    exit 1
fi
cp "$CREATED" "$REPO_ROOT/$OUT"
echo "==> Package created: $REPO_ROOT/$OUT"
ls -lh "$REPO_ROOT/$OUT"