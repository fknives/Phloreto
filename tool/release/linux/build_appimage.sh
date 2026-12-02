#!/usr/bin/env bash
#
# Internal container build for the Linux AppImage.
#
# This script runs inside the Ubuntu 22.04 build image. Use
# build_signed_appimage.sh from the host; it builds here and then signs the
# result on the host. A thin AppImage relies on the host's GTK 3; --bundle-gtk
# bundles GTK 3 with linuxdeploy.
#
# The version comes from pubspec.yaml and must be X.Y.Z+N.
#
# Runtime note: AppImages need FUSE. Run the finished AppImage with
# --appimage-extract-and-run when FUSE is unavailable.

set -euo pipefail

# AppImages must be readable and executable by users other than the builder.
umask 022

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$repo_root"

# linuxdeploy and appimagetool are themselves AppImages.
# Let their runtimes extract themselves, so the plugin's nested linuxdeploy call works even when FUSE is unavailable.
export APPIMAGE_EXTRACT_AND_RUN=1

bundle_gtk=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --bundle-gtk) bundle_gtk=1; shift ;;
    *) echo "error: unknown option: $1" >&2; exit 2 ;;
  esac
done

# --- Version ----------------------------------------------------------------

if [[ ! -f pubspec.yaml ]]; then
  echo "error: pubspec.yaml not found; run from the repository." >&2
  exit 1
fi

pubspec_version="$(grep -m1 '^version:' pubspec.yaml | cut -d: -f2 | xargs)"
if [[ -z "$pubspec_version" ]]; then
  echo "error: no version in pubspec.yaml" >&2
  exit 1
fi

if [[ ! "$pubspec_version" =~ ^(.+)\+([0-9]+)$ ]]; then
  echo "error: version in pubspec.yaml must be X.Y.Z+N (for example 1.2.3+1)." >&2
  exit 1
fi
semver="${BASH_REMATCH[1]}"
build_number="${BASH_REMATCH[2]}"
output_dir="dist/$semver"

# --- Architecture -----------------------------------------------------------

flutter_arch=x64
appimage_arch=x86_64

# --- Bundle -----------------------------------------------------------------

echo "==> Building Phloreto $semver ($build_number) for Linux $flutter_arch"
flutter pub get
( cd packages/phloreto_storage && flutter pub run build_runner build )
flutter build linux \
  --release \
  --build-name "$semver" \
  --build-number "$build_number"

bundle_dir="build/linux/$flutter_arch/release/bundle"

if [[ ! -x "$bundle_dir/phloreto" ]]; then
  echo "error: Flutter bundle not found at $bundle_dir (missing executable)." >&2
  exit 1
fi
bundle_dir="$(cd "$bundle_dir" && pwd)"

# The fixture assets are scoped to the staging flavor in pubspec.yaml,
# so a release build must never bundle them.
test_assets="$bundle_dir/data/flutter_assets/assets/test"
if [[ -e "$test_assets" ]]; then
  echo "error: integration-test fixture assets leaked into the release bundle: $test_assets" >&2
  echo "       Check the assets/test flavor in pubspec.yaml." >&2
  exit 1
fi

# --- AppDir -----------------------------------------------------------------

work_dir="$(mktemp -d)"
cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

appdir="$work_dir/AppDir"
bundle_dest="$appdir/usr/lib/phloreto"
mkdir -p \
  "$bundle_dest" \
  "$appdir/usr/bin" \
  "$appdir/usr/share/applications" \
  "$appdir/usr/share/icons/hicolor/1024x1024/apps"

cp -a "$bundle_dir/." "$bundle_dest/"
chmod 0755 "$bundle_dest/phloreto"
ln -s ../lib/phloreto/phloreto "$appdir/usr/bin/phloreto"

cat > "$appdir/AppRun" <<'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
export APPDIR="${APPDIR:-$HERE}"
for hook in "$HERE"/apprun-hooks/*.sh; do
  if [ -f "$hook" ]; then
    . "$hook"
  fi
done
BUNDLE="$HERE/usr/lib/phloreto"
export LD_LIBRARY_PATH="$BUNDLE/lib:$APPDIR/usr/lib:$APPDIR/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$BUNDLE/phloreto" "$@"
EOF
chmod 0755 "$appdir/AppRun"

cat > "$appdir/phloreto.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Phloreto
Comment=Face-recognition photo library
Exec=phloreto
Icon=phloreto
Terminal=false
Categories=Graphics;Photography;
StartupWMClass=bid.fomevod.phloreto
X-AppImage-Version=$semver
EOF
cp "$appdir/phloreto.desktop" "$appdir/usr/share/applications/phloreto.desktop"

icon="packages/phloreto_ui/assets/brand/app_icon.png"
if [[ -f "$icon" ]]; then
  cp "$icon" "$appdir/phloreto.png"
  ln -s phloreto.png "$appdir/.DirIcon"
  cp "$icon" "$appdir/usr/share/icons/hicolor/1024x1024/apps/phloreto.png"
fi

if [[ -f NOTICE ]]; then
  mkdir -p "$appdir/usr/share/doc/phloreto"
  cp NOTICE "$appdir/usr/share/doc/phloreto/copyright"
fi

chmod -R a+rX "$appdir"
chmod 0755 "$appdir/AppRun"

# linuxdeploy replaces $appdir/AppRun with --custom-apprun. Keep the source
# outside the AppDir so it is not copying the file onto itself.
custom_apprun="$work_dir/AppRun"
cp "$appdir/AppRun" "$custom_apprun"
chmod 0755 "$custom_apprun"

# --- Optional GTK bundling --------------------------------------------------

if [[ "$bundle_gtk" == 1 ]]; then
  echo "==> Bundling GTK with linuxdeploy"
  # The AppDir exposes the app as a symlink in usr/bin, which the GTK plugin's
  # auto-detection skips (find -type f). Tell it we use GTK 3 explicitly.
  DEPLOY_GTK_VERSION=3 linuxdeploy \
    --appdir "$appdir" \
    --executable "$bundle_dest/phloreto" \
    --desktop-file "$appdir/phloreto.desktop" \
    --custom-apprun "$custom_apprun" \
    --plugin gtk

  gtk_lib="$(find "$appdir" -name 'libgtk-3.so*' -print -quit)"
  if [[ -z "$gtk_lib" ]]; then
    echo "error: --bundle-gtk was requested but linuxdeploy did not bundle GTK." >&2
    exit 1
  fi
  echo "==> Bundled ${gtk_lib#"$appdir"/}"
fi

# linuxdeploy can add files or directories with restrictive modes.
chmod -R a+rX "$appdir"
chmod 0755 "$appdir/AppRun"

# --- AppImage ---------------------------------------------------------------

mkdir -p "$output_dir"
out_abs="$(cd "$output_dir" && pwd)"
appimage_name="Phloreto-${semver}-linux-${appimage_arch}.AppImage"
appimage_path="$out_abs/$appimage_name"
rm -f "$appimage_path"

echo "==> Building $appimage_name"
ARCH="$appimage_arch" appimagetool --no-appstream "$appdir" "$appimage_path"

if [[ ! -f "$appimage_path" ]]; then
  echo "error: appimagetool did not produce $appimage_path" >&2
  exit 1
fi

# --- Checksums --------------------------------------------------------------

(
  cd "$out_abs"
  sha256sum "$appimage_name" > SHA256SUMS
)

# --- Summary ----------------------------------------------------------------

if [[ "$bundle_gtk" == 1 ]]; then
  gtk_summary="bundled"
else
  gtk_summary="system GTK 3 (use --bundle-gtk for a self-contained AppImage)"
fi

echo
echo "Release artifacts in $output_dir:"
for artifact in "$out_abs"/*; do
  [[ -e "$artifact" ]] || continue
  echo "  $(basename "$artifact")"
done
echo
echo "  AppImage:  $appimage_path"
echo "  GTK:       $gtk_summary"
echo
echo "Run it directly, or use --appimage-extract-and-run when FUSE is unavailable:"
echo "  $appimage_path"
echo "  $appimage_path --appimage-extract-and-run"
