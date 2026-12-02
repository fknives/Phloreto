#!/usr/bin/env bash
#
# Build the Linux AppImage inside the Ubuntu 22.04 container, then sign the
# resulting AppImage on this host.
#
# The container never sees the private key. It builds an unsigned AppImage;
# this script extracts its AppDir, repackages it with the host's appimagetool,
# and embeds the host GPG signature.
#
# Usage:
#   tool/release/linux/build_signed_appimage.sh [--bundle-gtk] [--keep-unsigned]
#
# Environment:
#   APPIMAGE_SIGN_KEY        GPG key ID or fingerprint. Default: first secret key.
#   APPIMAGETOOL_SIGN_PASSPHRASE
#                            Passphrase for a non-interactive/CI signing key.
#
# Host signing requires Linux or WSL and x86_64: appimagetool is a Linux ELF
# binary. Native Windows and macOS cannot run the host signing step.

set -euo pipefail

# AppImages must be readable and executable by users other than the builder.
umask 022

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$repo_root"

usage() {
  cat <<'EOF'
Usage: tool/release/linux/build_signed_appimage.sh [options]

Options:
  --bundle-gtk             Bundle GTK 3 into the AppImage.
  --keep-unsigned          Keep the container-built unsigned AppImage as
                           <name>.AppImage.unsigned.
  -h, --help               Show this help.

Environment:
  APPIMAGE_SIGN_KEY        GPG key ID or fingerprint. Default: first secret key.
  APPIMAGETOOL_SIGN_PASSPHRASE
                           Passphrase for a non-interactive/CI signing key.

Host requirements: Linux or WSL, x86_64, Docker, appimagetool, gpg with a
secret key, mksquashfs, file, desktop-file-validate and sha256sum/shasum. If a
`validate` binary is on PATH (or at ./validate), it is used to check the
signature.
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

note() {
  printf '==> %s\n' "$*"
}

require_command() {
  local name="$1"
  local hint="${2:-}"
  if ! command -v "$name" >/dev/null 2>&1; then
    printf 'error: %s is required on the signing host.\n' "$name" >&2
    if [[ -n "$hint" ]]; then
      printf '       %s\n' "$hint" >&2
    fi
    exit 1
  fi
}

bundle_gtk=0
keep_unsigned=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --bundle-gtk) bundle_gtk=1; shift ;;
    --keep-unsigned) keep_unsigned=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'error: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

# --- Signing host ------------------------------------------------------------

host_os="$(uname -s)"
if [[ "$host_os" != "Linux" ]]; then
  die "host signing requires Linux or WSL (found $host_os); appimagetool is a Linux binary."
fi

machine="$(uname -m)"
case "$machine" in
  x86_64|amd64) appimage_arch=x86_64 ;;
  *) die "host signing requires x86_64 (found $machine); the container image is linux/amd64." ;;
esac

require_command appimagetool \
  'Install appimagetool and put it on PATH; see tool/release/linux/README.md.'
require_command docker 'Install Docker and make sure the daemon is running.'
require_command mksquashfs 'Install squashfs-tools.'
require_command file 'Install the file package.'
require_command desktop-file-validate 'Install desktop-file-utils.'

checksum_cmd=""
if command -v sha256sum >/dev/null 2>&1; then
  checksum_cmd=sha256sum
elif command -v shasum >/dev/null 2>&1; then
  checksum_cmd=shasum
else
  die "sha256sum or shasum is required for appimagetool signing."
fi

appimagetool_bin="$(command -v appimagetool)"

if ! appimagetool_version="$(APPIMAGE_EXTRACT_AND_RUN=1 "$appimagetool_bin" --version 2>&1)"; then
  printf '%s\n' "$appimagetool_version" >&2
  die 'appimagetool is present but cannot run.'
fi
note "Host appimagetool: $(printf '%s\n' "$appimagetool_version" | head -n1)"

gpg_bin="$(command -v gpg || command -v gpg2 || true)"
if [[ -z "$gpg_bin" ]]; then
  die 'gpg or gpg2 is required on the signing host; install gnupg.'
fi

if [[ -t 0 && -z "${GPG_TTY:-}" ]]; then
  GPG_TTY="$(tty)"
  export GPG_TTY
fi

sign_key="${APPIMAGE_SIGN_KEY:-}"
if [[ -n "$sign_key" ]]; then
  if ! "$gpg_bin" --batch --list-secret-keys --with-colons "$sign_key" 2>/dev/null | grep -q '^sec:'; then
    die "no secret GPG key matches APPIMAGE_SIGN_KEY=$sign_key."
  fi
else
  sign_key="$(
    "$gpg_bin" --batch --list-secret-keys --with-colons 2>/dev/null \
      | awk -F: '$1 == "fpr" { print $10; exit }'
  )"
  if [[ -z "$sign_key" ]]; then
    sign_key="$(
      "$gpg_bin" --batch --list-secret-keys --with-colons 2>/dev/null \
        | awk -F: '$1 == "sec" { print $5; exit }'
    )"
  fi
  if [[ -z "$sign_key" ]]; then
    die 'no GPG secret key found; create one or set APPIMAGE_SIGN_KEY.'
  fi
  note "Using GPG key $sign_key (set APPIMAGE_SIGN_KEY to choose another)."
fi

if [[ -z "${APPIMAGETOOL_SIGN_PASSPHRASE:-}" && ! -t 0 ]]; then
  printf 'warning: no APPIMAGETOOL_SIGN_PASSPHRASE and stdin is not a terminal;\n' >&2
  printf '         signing may fail if the key requires a passphrase.\n' >&2
fi

validate_bin="$(command -v validate 2>/dev/null || true)"
if [[ -z "$validate_bin" && -f "$repo_root/validate" && -x "$repo_root/validate" ]]; then
  validate_bin="$repo_root/validate"
fi
if [[ -z "$validate_bin" ]]; then
  note 'validate not found; the embedded signature will be checked, but not cryptographically validated.'
fi

# --- Version and artifact path ----------------------------------------------

[[ -f pubspec.yaml ]] || die 'pubspec.yaml not found; run this script from the repository.'

pubspec_version="$(grep -m1 '^version:' pubspec.yaml | cut -d: -f2 | xargs)"
if [[ ! "$pubspec_version" =~ ^(.+)\+([0-9]+)$ ]]; then
  die 'version in pubspec.yaml must be X.Y.Z+N (for example 1.2.3+1).'
fi
semver="${BASH_REMATCH[1]}"
outdir="$repo_root/dist/$semver"
unsigned="$outdir/Phloreto-$semver-linux-$appimage_arch.AppImage"

# --- Container build --------------------------------------------------------

image="phloreto-linux-build:22.04"

flutter_version=""
if [[ -f .fvmrc ]]; then
  flutter_version="$(grep -m1 '"flutter"' .fvmrc | cut -d'"' -f4 || true)"
fi

build_args=()
if [[ -n "$flutter_version" ]]; then
  build_args+=(--build-arg "FLUTTER_VERSION=$flutter_version")
  note "Flutter $flutter_version from .fvmrc"
else
  printf 'warning: could not read the Flutter version from .fvmrc; using the Dockerfile default.\n' >&2
fi

note "Building $image"
docker build \
  --platform linux/amd64 \
  "${build_args[@]}" \
  -t "$image" \
  -f "$repo_root/tool/release/linux/Dockerfile" \
  "$repo_root/tool/release/linux"

container_args=()
if [[ "$bundle_gtk" == 1 ]]; then
  container_args+=(--bundle-gtk)
fi

cache_root="${XDG_CACHE_HOME:-${HOME:-/tmp}/.cache}"
pub_cache="$cache_root/phloreto-linux-pub"
mkdir -p "$pub_cache"

note 'Building unsigned AppImage in the container'
docker run --rm \
  --platform linux/amd64 \
  --user "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$repo_root:/work" \
  -v "$pub_cache:/tmp/pub-cache" \
  -w /work \
  "$image" \
  "${container_args[@]}"

[[ -f "$unsigned" ]] || die "container build did not produce $unsigned"
if [[ ! -x "$unsigned" ]]; then
  chmod 0755 "$unsigned" || die "could not make $unsigned executable"
fi

# --- Host signing -----------------------------------------------------------

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/phloreto-sign.XXXXXX")"
cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

note "Extracting $(basename "$unsigned")"
(
  cd "$work_dir"
  env -u APPIMAGE_EXTRACT_AND_RUN "$unsigned" --appimage-extract >/dev/null
)
appdir="$work_dir/squashfs-root"
[[ -d "$appdir" ]] || die 'the AppImage did not produce a squashfs-root AppDir.'

# The extraction can inherit a restrictive umask. appimagetool requires the
# AppDir to be readable and executable by everyone.
chmod -R a+rX "$appdir"
chmod a+rx "$appdir"
chmod 0755 "$appdir/AppRun"

signed="$work_dir/$(basename "$unsigned")"
rm -f "$signed"

appimagetool_args=(--no-appstream --sign --sign-key "$sign_key")
note "Signing on host with GPG key $sign_key"
ARCH="$appimage_arch" APPIMAGE_EXTRACT_AND_RUN=1 \
  "$appimagetool_bin" "${appimagetool_args[@]}" "$appdir" "$signed"

[[ -f "$signed" ]] || die 'appimagetool did not produce a signed AppImage.'
grep -aq -- 'BEGIN PGP SIGNATURE' "$signed" || die 'the signed AppImage has no embedded PGP signature.'
chmod 0755 "$signed"

if [[ -n "$validate_bin" ]]; then
  note 'Validating the embedded signature'
  APPIMAGE_EXTRACT_AND_RUN=1 "$validate_bin" "$signed"
fi

# --- Replace the unsigned artifact -----------------------------------------

backup="$unsigned.unsigned"
rm -f "$backup"
mv "$unsigned" "$backup"
if ! mv "$signed" "$unsigned"; then
  mv "$backup" "$unsigned"
  die 'could not replace the unsigned AppImage with the signed one.'
fi
chmod 0755 "$unsigned"

if [[ "$keep_unsigned" == 1 ]]; then
  note "Unsigned AppImage kept at $backup"
else
  rm -f "$backup"
fi

note 'Writing SHA256SUMS'
(
  cd "$outdir"
  if [[ "$checksum_cmd" == "sha256sum" ]]; then
    sha256sum "$(basename "$unsigned")" > SHA256SUMS
  else
    shasum -a 256 "$(basename "$unsigned")" > SHA256SUMS
  fi
)

printf '\nSigned AppImage:\n  %s\nGPG key:\n  %s\n' "$unsigned" "$sign_key"
