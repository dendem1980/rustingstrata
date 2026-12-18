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
    strip "$STAGEDIR/usr/local/bin/rustingstrata" || true
fi

ABI=$(pkg config ABI 2>/dev/null || echo "FreeBSD:*:*")
MANIFEST="$WORK/manifest.ucl"
cat > "$MANIFEST" <<EOF
name: "rustingstrata"
version: "$VERSION"
origin: "misc/rustingstrata"
comment: "Pure-Rust inference engine for Qwen/DeepSeek/GLM GGUF models"
www: "https://github.com/RustingStudio/RustingStrata"
maintainer: "denis@localhost"
prefix: "/usr/local"
abi: "$ABI"
arch: "$(uname -m 2>/dev/null || echo amd64)"
desc: <<EOD
RustingStrata is a pure-Rust inference engine for GGUF models (Qwen,
DeepSeek, GLM and related families) with an OpenAI-compatible server.
EOD
categories: [ "misc" ]
licenselogic: "single"
licenses: [ "RSL10" ]
EOF

OUT="rustingstrata-${VERSION}-FreeBSD-$(uname -m 2>/dev/null || echo amd64).pkg"
pkg create -r "$STAGEDIR" -m "$WORK" -o "$REPO_ROOT/"

# pkg create names file as <name>-<version>.pkg; rename to include OS/arch
CREATED="$REPO_ROOT/rustingstrata-${VERSION}.pkg"
if [ -f "$CREATED" ] && [ "$CREATED" != "$REPO_ROOT/$OUT" ]; then
    mv -f "$CREATED" "$REPO_ROOT/$OUT"
fi

echo "==> Package created: $REPO_ROOT/$OUT"
ls -lh "$REPO_ROOT/$OUT"