#!/bin/sh
set -eu

# Build rustingstrata package via FreeBSD ports framework.
# Usage:
#   sudo ./scripts/build-local.sh [PORTSTREE_PATH]
# Default PORTSTREE_PATH=/usr/ports/misc/rustingstrata

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PORT_DST="${1:-/usr/ports/misc/rustingstrata}"

if [ ! -d "/usr/ports/Mk" ]; then
    echo "Ports tree not found at /usr/ports. Install it first (git clone https://git.freebsd.org/ports.git /usr/ports)." >&2
    exit 1
fi

echo "==> Syncing port to $PORT_DST"
mkdir -p "$PORT_DST"
# copy port files
rm -rf "$PORT_DST/files"
cp -R "$REPO_ROOT/port/"* "$PORT_DST/"

cd "$PORT_DST"
echo "==> Running make makesum (may download distfiles/crates)"
make makesum
echo "==> Building package"
make clean package
echo "==> Done. Package:"
ls -lh work/pkg/*.pkg 2>/dev/null || find work -name '*.pkg' -ls
