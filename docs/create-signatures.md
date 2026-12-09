# Signing Phloreto releases

One-time setup for the three release signatures. No Apple or Microsoft account is
needed; all three use self-signed identities. Gatekeeper and SmartScreen still
warn until users explicitly trust them.

## What is signed

- **macOS:** the `Phloreto.app` bundle, with `codesign` and a self-signed
  `Phloreto Release` code-signing certificate. The app is then zipped; the zip
  itself is not signed.
- **Windows:** `phloreto.exe`, with Authenticode/`signtool` and a self-signed
  `Phloreto Release` certificate. Bundled DLLs are not signed, and the zip itself
  is not signed.
- **Linux:** the AppImage, with a GPG key. `appimagetool` embeds the signature
  and public key in the AppImage.

`SHA256SUMS` is an integrity check, not a signature.

Keep these private:

- `phloreto-codesign.p12` + password
- `phloreto-windows.pfx` + password
- `phloreto-appimage-private.asc` + passphrase

Publish these with the release:

- `phloreto-certificates.cer` + SHA-256 fingerprint
- `phloreto-windows.cer` + SHA-256 fingerprint
- `phloreto-appimage.asc` + GPG fingerprint

Never commit the private files.

## macOS

1. Open **Keychain Access**.
2. **Keychain Access → Certificate Assistant → Create a Certificate…**
3. Use:
   - Name: `Phloreto Release`
   - Identity Type: `Self Signed Root`
   - Certificate Type: `Code Signing`
   - Enable **Let me override defaults**
   - Valid for: `3650` days
4. Create it, then verify:

```bash
security find-identity -p codesigning
```

Export the private key:

1. Keychain Access → **login** → **My Certificates**
2. Right-click `Phloreto Release` → **Export “Phloreto Release…”**
3. Choose **Personal Information Exchange (.p12)**
4. Save as `phloreto-codesign.p12` with a strong password

Export the public certificate:

```bash
security find-certificate -c "Phloreto Release" -p \
  | openssl x509 -outform DER -out phloreto_certificates.cer
```

Print the fingerprint to publish with the release:

```bash
security find-certificate -c "Phloreto Release" -p \
  | openssl x509 -noout -fingerprint -sha256
```

Build:

```bash
export MACOS_SIGN_IDENTITY="Phloreto Release"
tool/release/macos/build_macos.sh
```

The script signs `Phloreto.app` with
`macos/Runner/Release.entitlements`.

## Windows

Run this in Windows PowerShell 5.1 or Windows PowerShell on PowerShell 7:

```powershell
Import-Module PKI -UseWindowsPowerShell

$cert = New-SelfSignedCertificate `
  -Type Custom `
  -Subject "CN=Phloreto Release" `
  -KeyAlgorithm RSA `
  -KeyLength 2048 `
  -HashAlgorithm SHA256 `
  -KeyUsage DigitalSignature `
  -KeyExportPolicy Exportable `
  -CertStoreLocation Cert:\CurrentUser\My `
  -TextExtension @(
    "2.5.29.37={text}1.3.6.1.5.5.7.3.3",
    "2.5.29.19={text}"
  ) `
  -NotAfter (Get-Date).AddYears(10)
```

Export the private key:

```powershell
$pwd = Read-Host -AsSecureString "PFX password"
Export-PfxCertificate -Cert $cert -FilePath phloreto-windows.pfx -Password $pwd
```

Export the public certificate:

```powershell
Export-Certificate -Cert $cert -FilePath phloreto_windows.cer
Get-FileHash -Algorithm SHA256 .\phloreto_windows.cer
```

Trust the certificate on the build machine so `signtool verify /pa` succeeds:

```powershell
Import-Certificate -FilePath .\phloreto_windows.cer `
  -CertStoreLocation Cert:\CurrentUser\Root
Import-Certificate -FilePath .\phloreto_windows.cer `
  -CertStoreLocation Cert:\CurrentUser\TrustedPublisher
```

Build:

```powershell
$env:WINDOWS_SIGN_IDENTITY = "<thumbprint or CN=Phloreto Release>"
$env:WINDOWS_TIMESTAMP_URL = "http://timestamp.digicert.com" # optional
# If signtool.exe is not on PATH:
# $env:SIGNTOOL = "C:\Program Files (x86)\Windows Kits\10\bin\<version>\x64\signtool.exe"
.\tool\release\windows\build_windows.ps1
```

The script signs `phloreto.exe`, verifies the Authenticode signature, and bundles
the Visual C++ runtime DLLs.

## Linux AppImage

Create a signing key:

```bash
gpg --full-generate-key
```

Choose **RSA and RSA**, **4096** bits, **0** expiry, and set a passphrase.

Find the fingerprint:

```bash
gpg --fingerprint --list-secret-keys
```

Export the public key to publish with the release:

```bash
gpg --armor --export <fingerprint> > phloreto_appimage.asc
```

Back up the private key offline:

```bash
gpg --armor --export-secret-keys <fingerprint> > phloreto-appimage-private.asc
```

Build:

```bash
export APPIMAGE_SIGN_KEY="<fingerprint>"
tool/release/linux/build_signed_appimage.sh
# Optional self-contained GTK build:
tool/release/linux/build_signed_appimage.sh --bundle-gtk
```

The AppImage is built unsigned inside Docker, then signed on the Linux/WSL host.
The private key never enters the container. For CI, also set:

```bash
export APPIMAGETOOL_SIGN_PASSPHRASE="<passphrase>"
```

## Release assets

Publish the public signatures/certificates separately from the three archives:

```text
phloreto_certificates.cer
phloreto_windows.cer
phloreto_appimage.asc
```

Also put the three fingerprints in the release notes.
