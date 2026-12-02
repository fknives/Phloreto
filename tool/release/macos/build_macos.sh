#!/usr/bin/env bash
#
# Build, sign, and package the macOS release of Phloreto.
#
# No flags. The version comes from pubspec.yaml as X.Y.Z+N.
# Flutter is read from PATH, and MACOS_SIGN_IDENTITY is required.
#
# Environment:
#   MACOS_SIGN_IDENTITY   required codesigning identity
#
# Produces dist/<version>/Phloreto-<version>-macos-universal.zip and SHA256SUMS.

set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: macOS builds must run on macOS (Xcode is required)." >&2
  exit 1
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$repo_root"

# --- Signing preflight -------------------------------------------------------

identity="${MACOS_SIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
  echo "error: set MACOS_SIGN_IDENTITY to your codesigning identity." >&2
  echo "       List identities with: security find-identity -p codesigning" >&2
  exit 1
fi
if ! command -v codesign >/dev/null 2>&1; then
  echo "error: codesign not found." >&2
  exit 1
fi
if ! security find-identity -p codesigning 2>/dev/null | grep -Fq "$identity"; then
  echo "error: codesigning identity '$identity' not found. See create-signatures.md." >&2
  exit 1
fi

entitlements="macos/Runner/Release.entitlements"
if [[ ! -f "$entitlements" ]]; then
  echo "error: entitlements not found at $entitlements." >&2
  exit 1
fi

# --- Version ----------------------------------------------------------------

if [[ ! -f pubspec.yaml ]]; then
  echo "error: pubspec.yaml not found." >&2
  exit 1
fi

version="$(grep -m1 '^version:' pubspec.yaml | cut -d: -f2 | xargs)"
if [[ -z "$version" ]]; then
  echo "error: no version in pubspec.yaml." >&2
  exit 1
fi

if [[ "$version" != *+* ]]; then
  echo "error: version in pubspec.yaml must be X.Y.Z+N (for example 1.2.3+1)." >&2
  exit 1
fi

semver="${version%%+*}"
build_number="${version#*+}"
if [[ -z "$semver" ]]; then
  echo "error: could not parse version '$version'." >&2
  exit 1
fi
if [[ ! "$build_number" =~ ^[0-9]+$ ]]; then
  echo "error: invalid build number '$build_number'." >&2
  exit 1
fi

output_dir="dist/$semver"

echo "==> Building Phloreto $semver ($build_number)"
fvm flutter pub get
( cd packages/phloreto_storage && fvm flutter pub run build_runner build )
fvm flutter build macos \
  --release \
  --build-name "$semver" \
  --build-number "$build_number"

app_path="build/macos/Build/Products/Release/Phloreto.app"
if [[ ! -d "$app_path" ]]; then
  echo "error: app bundle not found at $app_path." >&2
  exit 1
fi
executable="$app_path/Contents/MacOS/Phloreto"
if [[ ! -x "$executable" ]]; then
  echo "error: executable not found at $executable." >&2
  exit 1
fi

# The fixture assets are scoped to the staging flavor in pubspec.yaml,
# so a release build must never bundle them.
test_assets="$app_path/Contents/Frameworks/App.framework/Versions/A/Resources/flutter_assets/assets/test"
if [[ -e "$test_assets" ]]; then
  echo "error: integration-test fixture assets leaked into the release bundle: $test_assets" >&2
  echo "       Check the assets/test flavor in pubspec.yaml." >&2
  exit 1
fi

echo "==> Signing with '$identity'"
# Flutter already signs the nested frameworks ad-hoc.
# A self-signed release only needs the outer app signature.
codesign --force --sign "$identity" --entitlements "$entitlements" "$app_path"
codesign --verify --deep --strict --verbose=2 "$app_path"

archs="$(lipo -archs "$executable")"
echo "==> Architectures: $archs"
if [[ "$archs" != *arm64* || "$archs" != *x86_64* ]]; then
  echo "error: expected universal (arm64 + x86_64), got: $archs." >&2
  echo "       Do not run 'flutter config --enable-macos-arm64-only'." >&2
  exit 1
fi

mkdir -p "$output_dir"
zip_name="Phloreto-${semver}-macos-universal.zip"
zip_path="$output_dir/$zip_name"
rm -f "$zip_path"
echo "==> Packaging $zip_name"
ditto -c -k --keepParent "$app_path" "$zip_path"

( cd "$output_dir" && shasum -a 256 "$zip_name" > SHA256SUMS )

echo
echo "Release artifacts in $output_dir:"
for artifact in "$output_dir"/*; do
  if [[ ! -e "$artifact" ]]; then
    continue
  fi
  echo "  $(basename "$artifact")"
done
echo
echo "After collecting all platform artifacts, write the combined checksums with: tool/release/checksums.sh $semver"
