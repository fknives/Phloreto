#Requires -Version 5.1
<#
.SYNOPSIS
    Build and package a portable Windows release of Phloreto.

.DESCRIPTION
    Run this on a Windows x64 machine (or VM) with Flutter and Visual Studio's
    "Desktop development with C++" workload installed.

    It produces, under dist\<version>\:
      Phloreto-<version>-windows-x64.zip
      SHA256SUMS

    The Visual C++ runtime DLLs are copied next to phloreto.exe so the zip is self-contained.
    phloreto.exe is Authenticode signed with the self-signed certificate named by WINDOWS_SIGN_IDENTITY.

    Environment:
      WINDOWS_SIGN_IDENTITY   required: certificate thumbprint or subject
      WINDOWS_TIMESTAMP_URL   optional: RFC 3161 timestamp URL
                              default: http://timestamp.digicert.com
      SIGNTOOL                path to signtool.exe (required if not on PATH)

    No flags. The version comes from pubspec.yaml as X.Y.Z+N.

.EXAMPLE
    .\tool\release\windows\build_windows.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($args.Count -gt 0) {
    Write-Host 'error: this script takes no arguments; see the header for environment variables.'
    exit 2
}

if ($env:OS -ne 'Windows_NT') {
    throw 'Windows builds must run on Windows. Use a Windows x64 machine or VM.'
}

$repoRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))

function Find-VCRuntimeDir {
    if ($env:VCToolsRedistDir) {
        $x64 = Join-Path $env:VCToolsRedistDir 'x64'
        if (Test-Path -LiteralPath $x64) {
            $crt = Get-ChildItem -Path $x64 -Directory -Filter 'Microsoft.VC14*.CRT' -ErrorAction SilentlyContinue |
                Sort-Object Name -Descending |
                Select-Object -First 1
            if ($crt) {
                return $crt.FullName
            }
        }
    }

    $programFilesX86 = ${env:ProgramFiles(x86)}
    if (-not $programFilesX86) {
        return $null
    }

    $vswhere = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) {
        return $null
    }

    $vsPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath |
        Select-Object -First 1
    if (-not $vsPath) {
        return $null
    }

    $redistRoot = Join-Path $vsPath 'VC\Redist\MSVC'
    if (-not (Test-Path -LiteralPath $redistRoot)) {
        return $null
    }

    $redistVersions = Get-ChildItem -Path $redistRoot -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending
    foreach ($redistVersion in $redistVersions) {
        $x64 = Join-Path $redistVersion.FullName 'x64'
        if (-not (Test-Path -LiteralPath $x64)) {
            continue
        }
        $crt = Get-ChildItem -Path $x64 -Directory -Filter 'Microsoft.VC14*.CRT' -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($crt) {
            return $crt.FullName
        }
    }

    return $null
}

function Find-SignTool {
    if ($env:SIGNTOOL) {
        if (-not (Test-Path -LiteralPath $env:SIGNTOOL -PathType Leaf)) {
            throw "SIGNTOOL does not point to a file: $($env:SIGNTOOL)"
        }
        return (Resolve-Path -LiteralPath $env:SIGNTOOL).Path
    }

    $command = Get-Command signtool.exe -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    return $null
}

$signIdentity = $env:WINDOWS_SIGN_IDENTITY
if ([string]::IsNullOrWhiteSpace($signIdentity)) {
    throw 'Set WINDOWS_SIGN_IDENTITY to the code-signing certificate thumbprint or subject. See create-signatures.md.'
}
$signIdentity = $signIdentity.Trim()

$codeSigningCerts = @(
    Get-ChildItem -Path Cert:\CurrentUser\My -CodeSigningCert -ErrorAction SilentlyContinue |
        Where-Object { $_.HasPrivateKey }
)
$signingCert = $codeSigningCerts |
    Where-Object { $_.Thumbprint -eq $signIdentity } |
    Select-Object -First 1

if (-not $signingCert) {
    $subjectMatches = @(
        $codeSigningCerts |
            Where-Object { $_.Subject -eq $signIdentity -or $_.Subject -like "*$signIdentity*" }
    )
    if ($subjectMatches.Count -gt 1) {
        throw "WINDOWS_SIGN_IDENTITY '$signIdentity' matches more than one certificate; use the thumbprint."
    }
    if ($subjectMatches.Count -eq 1) {
        $signingCert = $subjectMatches[0]
    }
}

if (-not $signingCert) {
    throw "No code-signing certificate with a private key matches WINDOWS_SIGN_IDENTITY '$signIdentity'. See create-signatures.md."
}

if ($signingCert.NotAfter -lt (Get-Date)) {
    throw "The code-signing certificate expired on $($signingCert.NotAfter). Create a new one and update WINDOWS_SIGN_IDENTITY."
}

$signTool = Find-SignTool
if (-not $signTool) {
    throw 'signtool.exe not found. Install the Windows SDK, put signtool on PATH, or set SIGNTOOL to its full path.'
}

$timestampUrl = $env:WINDOWS_TIMESTAMP_URL
if ([string]::IsNullOrWhiteSpace($timestampUrl)) {
    $timestampUrl = 'http://timestamp.digicert.com'
}
$timestampUrl = $timestampUrl.Trim()
try {
    $timestampUri = [Uri]$timestampUrl
}
catch {
    throw "WINDOWS_TIMESTAMP_URL is not a valid URL: $timestampUrl"
}
if (-not $timestampUri.IsAbsoluteUri -or $timestampUri.Scheme -notin @('http', 'https')) {
    throw "WINDOWS_TIMESTAMP_URL must be an absolute http or https URL: $timestampUrl"
}

$pubspecPath = Join-Path $repoRoot 'pubspec.yaml'
if (-not (Test-Path -LiteralPath $pubspecPath)) {
    throw 'pubspec.yaml not found; run this from the repository.'
}

$pubspec = Get-Content -Raw -Path $pubspecPath
if ($pubspec -notmatch '(?m)^version:\s*(\S+)') {
    throw 'No version in pubspec.yaml.'
}
$version = $Matches[1]
if ($version -notmatch '^(.+)\+(\d+)$') {
    throw 'version in pubspec.yaml must be X.Y.Z+N (for example 1.2.3+1).'
}
$semver = $Matches[1]
$build = $Matches[2]

$runtimeDir = Find-VCRuntimeDir
if (-not $runtimeDir) {
    throw 'Could not locate the Visual C++ runtime DLLs. Install the VC++ redistributable or run from a Developer PowerShell.'
}

Write-Host "==> Building Phloreto $semver ($build) for Windows"

Push-Location -Path $repoRoot
try {
    flutter pub get
    if ($LASTEXITCODE -ne 0) {
        throw 'flutter pub get failed.'
    }

    $storageDir = Join-Path $repoRoot 'packages\phloreto_storage'
    Push-Location -Path $storageDir
    try {
        flutter pub run build_runner build
        if ($LASTEXITCODE -ne 0) {
            throw 'build_runner failed.'
        }
    }
    finally {
        Pop-Location
    }

    flutter build windows --release --build-name $semver --build-number $build
    if ($LASTEXITCODE -ne 0) {
        throw 'flutter build windows failed.'
    }
}
finally {
    Pop-Location
}

$releaseDir = [IO.Path]::Combine($repoRoot, 'build', 'windows', 'x64', 'runner', 'Release')
if (-not (Test-Path -LiteralPath (Join-Path $releaseDir 'phloreto.exe'))) {
    throw 'Could not find build\windows\x64\runner\Release\phloreto.exe.'
}
Write-Host "==> Release folder: $releaseDir"

# The fixture assets are scoped to the staging flavor in pubspec.yaml,
# so a release build must never bundle them.
$testAssets = Join-Path $releaseDir 'data\flutter_assets\assets\test'
if (Test-Path -LiteralPath $testAssets) {
    throw "Integration-test fixture assets leaked into the release bundle: $testAssets. Check the assets/test flavor in pubspec.yaml."
}

Get-ChildItem -Path $runtimeDir -Filter '*.dll' | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $releaseDir -Force
}
foreach ($dll in @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) {
    if (-not (Test-Path -LiteralPath (Join-Path $releaseDir $dll))) {
        throw "Missing $dll after bundling the Visual C++ runtime."
    }
}
Write-Host "==> Bundled Visual C++ runtime from $runtimeDir"

$notice = Join-Path $repoRoot 'NOTICE'
if (Test-Path -LiteralPath $notice) {
    Copy-Item -LiteralPath $notice -Destination $releaseDir -Force
}

$exePath = Join-Path $releaseDir 'phloreto.exe'
Write-Host "==> Authenticode signing with '$($signingCert.Subject)'"
& $signTool sign /fd SHA256 /sha1 $signingCert.Thumbprint /tr $timestampUrl /td SHA256 $exePath
if ($LASTEXITCODE -ne 0) {
    throw 'signtool sign failed.'
}

Write-Host '==> Verifying Authenticode signature'
& $signTool verify /pa /v $exePath
if ($LASTEXITCODE -ne 0) {
    throw 'signtool verify failed. Import phloreto_windows.cer into Trusted Root and Trusted Publishers on this machine, or check WINDOWS_TIMESTAMP_URL.'
}

$outputDir = [IO.Path]::Combine($repoRoot, 'dist', $semver)
New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
$outAbs = (Resolve-Path -LiteralPath $outputDir).Path

$zipName = "Phloreto-$semver-windows-x64.zip"
$zipPath = Join-Path $outAbs $zipName
if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
}

Write-Host "==> Packaging $zipName"
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory(
    $releaseDir,
    $zipPath,
    [System.IO.Compression.CompressionLevel]::Optimal,
    $false
)

$hash = (Get-FileHash -Algorithm SHA256 -Path $zipPath).Hash.ToLowerInvariant()
$manifestPath = Join-Path $outAbs 'SHA256SUMS'
[System.IO.File]::WriteAllText($manifestPath, "$hash  $zipName`n", [System.Text.Encoding]::ASCII)

Write-Host ''
Write-Host "Release artifacts in ${outputDir}:"
Get-ChildItem -Path $outAbs | ForEach-Object { Write-Host "  $($_.Name)" }
Write-Host ''
Write-Host "  zip:    $zipPath"
Write-Host "  sha256: $hash"
Write-Host "  signed: $($signingCert.Subject)"
Write-Host ''
Write-Host 'SmartScreen: the exe has a self-signed Authenticode signature. Windows does not'
Write-Host 'trust that certificate by default, so SmartScreen still warns. Import'
Write-Host 'phloreto_windows.cer (from tool/release/) to trust the publisher, or right-click'
Write-Host 'the downloaded zip, choose Properties, Unblock, and use "More info -> Run anyway".'
Write-Host ''
Write-Host 'After collecting all platform artifacts, write the combined checksums with tool/release/checksums.sh.'
