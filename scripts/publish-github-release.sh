#!/bin/sh
set -eu

# Publish a compiled .pkg as a GitHub Release asset.
# Usage:
#   ./scripts/publish-github-release.sh <tag> <pkg-file> [repo]
# Examples:
#   ./scripts/publish-github-release.sh v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD-amd64.pkg
#   ./scripts/publish-github-release.sh v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD-amd64.pkg owner/rustingstrata
#
# Requirements:
#   - gh CLI installed and authenticated (`gh auth login`)
#   - git remote pointing to GitHub (or pass repo explicitly)

TAG="${1:-}"
PKG_FILE="${2:-}"
REPO="${3:-}"

if [ -z "$TAG" ] || [ -z "$PKG_FILE" ]; then
    echo "usage: $0 <tag> <pkg-file> [owner/repo]" >&2
    exit 2
fi
if [ ! -f "$PKG_FILE" ]; then
    echo "pkg file not found: $PKG_FILE" >&2
    exit 1
fi
if ! command -v gh >/dev/null 2>&1; then
    echo "gh CLI not found. Install: pkg install gh (FreeBSD) or see https://cli.github.com/" >&2
    exit 1
fi

REPO_FLAG=""
if [ -n "$REPO" ]; then
    REPO_FLAG="--repo $REPO"
fi

echo "==> Checking gh auth..."
gh auth status

# Create release if it doesn't exist, otherwise upload asset.
if gh release view "$TAG" $REPO_FLAG >/dev/null 2>&1; then
    echo "==> Release $TAG exists, uploading asset (clobber)..."
    gh release upload "$TAG" "$PKG_FILE" $REPO_FLAG --clobber
else
    echo "==> Creating release $TAG and uploading asset..."
    gh release create "$TAG" "$PKG_FILE" $REPO_FLAG \
        --title "rustingstrata ${TAG} (FreeBSD pkg)" \
        --notes "Compiled FreeBSD package for RustingStrata.

Install:
\`\`\`sh
fetch <asset-url>
pkg add ./$(basename "$PKG_FILE")
rustingstrata --version
\`\`\`"
fi

echo "==> Done. Release URL:"
gh release view "$TAG" $REPO_FLAG --json url -q .url