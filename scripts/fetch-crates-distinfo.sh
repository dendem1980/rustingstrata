#!/bin/sh
set -eu

# Generate distinfo entries for crates listed in port/Makefile.crates.
# Usage: ./scripts/fetch-crates-distinfo.sh v1.8.6
# Needs: curl, python3, network access to github.com and crates.io.

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PORT_DIR="$REPO_ROOT/port"
TAG="${1:-}"
if [ -z "$TAG" ]; then
    echo "usage: $0 vX.Y.Z|X.Y.Z" >&2
    exit 2
fi
case "$TAG" in v*) ;; *) TAG="v$TAG" ;; esac

TMPDIR=$(mktemp -d "${TMPDIR:-/tmp}/rsdist.XXXXXX")
trap 'rm -rf "$TMPDIR"' EXIT INT TERM

TARBALL_URL="https://github.com/RustingStudio/RustingStrata/archive/refs/tags/${TAG}.tar.gz"
TARBALL_NAME="RustingStudio-RustingStrata-${TAG}_GH0.tar.gz"
curl -fsSL "$TARBALL_URL" -o "$TMPDIR/$TARBALL_NAME"

python3 - "$PORT_DIR/Makefile.crates" "$TMPDIR/$TARBALL_NAME" "$TARBALL_NAME" "$PORT_DIR/distinfo" "$TMPDIR" <<'PY'
import hashlib, os, re, sys, urllib.request

crates_file, tarball_path, tarball_name, out_path, tmp = sys.argv[1:6]
text = open(crates_file).read()
# extract crate tokens
m = re.search(r'CARGO_CRATES=\s*(.*)', text, re.S)
if not m:
    raise SystemExit('no CARGO_CRATES in ' + crates_file)
items = re.findall(r'([A-Za-z0-9_]+(?:-[A-Za-z0-9_]+)*)-(\d[0-9A-Za-z.+-]*)', m.group(1))
# The regex above is imperfect for names containing dashes+digits; parse better:
# split by whitespace and backslashes
raw = re.sub(r'\\', ' ', m.group(1))
crates = [t.strip() for t in raw.split() if t.strip() and not t.startswith('#')]

def sha256_size(path):
    data = open(path,'rb').read()
    return hashlib.sha256(data).hexdigest(), len(data)

lines = [f'TIMESTAMP = {int(__import__("time").time())}']
sha, size = sha256_size(tarball_path)
lines.append(f'SHA256 ({tarball_name}) = {sha}')
lines.append(f'SIZE ({tarball_name}) = {size}')

os.makedirs(os.path.join(tmp, 'crates'), exist_ok=True)
for c in crates:
    # split name-version: version starts at last '-' followed by digit
    name = ver = None
    for i in range(len(c)-1, 0, -1):
        if c[i] == '-' and c[i+1].isdigit():
            name, ver = c[:i], c[i+1:]
            break
    if not name:
        print('SKIP', c)
        continue
    url = f'https://crates.io/api/v1/crates/{name}/{ver}/download'
    path = os.path.join(tmp, 'crates', f'{c}.crate')
    if not os.path.exists(path):
        print('DL', c)
        req = urllib.request.Request(url, headers={'User-Agent':'rustingstrata-port-gen/1.0'})
        data = urllib.request.urlopen(req, timeout=60).read()
        open(path,'wb').write(data)
    sha, size = sha256_size(path)
    lines.append(f'SHA256 (rust/crates/{c}.crate) = {sha}')
    lines.append(f'SIZE (rust/crates/{c}.crate) = {size}')

open(out_path,'w').write('\n'.join(lines) + '\n')
print('Wrote', out_path, 'with', len(crates), 'crates')
PY

echo "==> distinfo written to $PORT_DIR/distinfo"