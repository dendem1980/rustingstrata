#!/bin/sh
set -eu

# Update the FreeBSD port to a new RustingStrata release tag.
# Usage:
#   ./scripts/update-port.sh v1.8.6
#   ./scripts/update-port.sh 1.8.6
#
# Requirements: curl, python3, sha256sum/sha256, awk/sed.
# For full distinfo (including cargo crates) run on a machine with ports tree
# and internet access, or run `make makesum` inside the port afterwards.

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PORT_DIR="$REPO_ROOT/port"

TAG="${1:-}"
if [ -z "$TAG" ]; then
    echo "usage: $0 vX.Y.Z|X.Y.Z" >&2
    exit 2
fi

case "$TAG" in
    v*) VERSION="${TAG#v}" ;;
    *)  VERSION="$TAG"; TAG="v$TAG" ;;
esac

echo "==> Updating port to $TAG (version $VERSION)"

# 1) Update Makefile version/tag
sed -i.bak -E "s/^DISTVERSION=.*/DISTVERSION=	$VERSION/" "$PORT_DIR/Makefile"
sed -i.bak -E "s/^GH_TAGNAME=.*/GH_TAGNAME=	v\$\{DISTVERSION\}/" "$PORT_DIR/Makefile" 2>/dev/null || true
rm -f "$PORT_DIR/Makefile.bak"

# 2) Fetch Cargo.lock for crate list
TMPDIR=$(mktemp -d "${TMPDIR:-/tmp}/rsport.XXXXXX")
trap 'rm -rf "$TMPDIR"' EXIT INT TERM

LOCK_URL="https://raw.githubusercontent.com/RustingStudio/RustingStrata/${TAG}/Cargo.lock"
echo "==> Fetching Cargo.lock: $LOCK_URL"
curl -fsSL "$LOCK_URL" -o "$TMPDIR/Cargo.lock"

# 3) Generate Makefile.crates
python3 - "$TMPDIR/Cargo.lock" "$PORT_DIR/Makefile.crates" <<'PY'
import re, sys
lock = open(sys.argv[1]).read()
blocks = re.split(r'\n\[\[package\]\]\n', '\n'+lock)
crates = []
for b in blocks:
    name = re.search(r'^name = "([^"]+)"', b, re.M)
    ver = re.search(r'^version = "([^"]+)"', b, re.M)
    src = re.search(r'^source = "([^"]+)"', b, re.M)
    if not name or not ver:
        continue
    if src is None:
        # local/path package (main crate) - skip
        continue
    s = src.group(1)
    if 'registry' in s or 'git+' in s or s.startswith('sparse+'):
        crates.append(f"{name.group(1)}-{ver.group(1)}")
    else:
        crates.append(f"{name.group(1)}-{ver.group(1)}")
crates = sorted(set(crates))
with open(sys.argv[2], 'w') as f:
    f.write('CARGO_CRATES=\t' + ' \\\n\t\t'.join(crates) + '\n')
print(f'Wrote {len(crates)} crates to {sys.argv[2]}')
PY

# 4) Update distinfo tarball checksum/size
TARBALL_URL="https://github.com/RustingStudio/RustingStrata/archive/refs/tags/${TAG}.tar.gz"
TARBALL_NAME="RustingStudio-RustingStrata-${TAG}_GH0.tar.gz"
echo "==> Downloading tarball for checksum: $TARBALL_URL"
curl -fsSL "$TARBALL_URL" -o "$TMPDIR/$TARBALL_NAME"

if command -v sha256 >/dev/null 2>&1; then
    SHA=$(sha256 -q "$TMPDIR/$TARBALL_NAME")
elif command -v sha256sum >/dev/null 2>&1; then
    SHA=$(sha256sum "$TMPDIR/$TARBALL_NAME" | awk '{print $1}')
else
    echo "no sha256 tool found" >&2
    exit 1
fi
SIZE=$(wc -c < "$TMPDIR/$TARBALL_NAME" | tr -d ' ')

cat > "$PORT_DIR/distinfo" <<EOF
TIMESTAMP = $(date +%s)
SHA256 ($TARBALL_NAME) = $SHA
SIZE ($TARBALL_NAME) = $SIZE
EOF

echo "==> distinfo updated (tarball only)."
echo "    IMPORTANT: cargo crate checksums are not fully regenerated here."
echo "    On a FreeBSD machine with ports tree run:"
echo "      cp -R port /usr/ports/misc/rustingstrata && cd /usr/ports/misc/rustingstrata && make makesum"
echo "    Or run: ./scripts/fetch-crates-distinfo.sh $TAG (requires internet access to crates.io)"

echo "==> Done. Review changes: git -C $REPO_ROOT diff -- port/"