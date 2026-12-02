#!/usr/bin/env bash
#
# Regenerate the combined SHA256SUMS for a complete Phloreto release.
#
# This is an integrity/corruption check, not a defense against a compromised
# server. It does not certify who produced the artifacts.
#
# Usage:
#   tool/release/checksums.sh            # version from pubspec.yaml
#   tool/release/checksums.sh 1.2.3
#
# Requires the complete release set:
#   Phloreto-<version>-macos-universal.zip
#   Phloreto-<version>-linux-x86_64.AppImage
#   Phloreto-<version>-windows-x64.zip

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

usage() {
  cat <<'EOF'
Usage: tool/release/checksums.sh [version]

Writes one combined SHA256SUMS for the three platform artifacts in
dist/<version>/. All three must be present; this refuses partial releases.

This checks integrity/corruption. It does not protect against a compromised
server.
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi
if [[ $# -gt 1 ]]; then
  usage >&2
  exit 2
fi

raw_version="${1:-}"
if [[ -z "$raw_version" ]]; then
  raw_version="$(grep -m1 '^version:' pubspec.yaml | cut -d: -f2 | xargs)"
fi
if [[ -z "$raw_version" ]]; then
  echo "error: no version given and none found in pubspec.yaml" >&2
  exit 1
fi
version="${raw_version%%+*}"
version="${version#v}"
release_dir="dist/$version"

if [[ ! -d "$release_dir" ]]; then
  echo "error: $release_dir does not exist. Build at least one platform first." >&2
  exit 1
fi

artifacts=(
  "$release_dir/Phloreto-${version}-macos-universal.zip"
  "$release_dir/Phloreto-${version}-linux-x86_64.AppImage"
  "$release_dir/Phloreto-${version}-windows-x64.zip"
)

missing=()
for artifact in "${artifacts[@]}"; do
  if [[ ! -f "$artifact" ]]; then
    missing+=("$(basename "$artifact")")
  fi
done
if [[ ${#missing[@]} -gt 0 ]]; then
  echo "error: incomplete release in $release_dir; missing:" >&2
  printf '  %s\n' "${missing[@]}" >&2
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  ( cd "$release_dir" && sha256sum "${artifacts[@]##*/}" > SHA256SUMS.tmp )
elif command -v shasum >/dev/null 2>&1; then
  ( cd "$release_dir" && shasum -a 256 "${artifacts[@]##*/}" > SHA256SUMS.tmp )
else
  echo "error: neither sha256sum nor shasum is installed" >&2
  exit 1
fi
mv "$release_dir/SHA256SUMS.tmp" "$release_dir/SHA256SUMS"

echo
echo "Combined manifest for $version in $release_dir:"
echo "  SHA256SUMS"
for artifact in "${artifacts[@]}"; do
  echo "  $(basename "$artifact")"
done
