# Seed the Windows-only native dependencies that the Flutter build would
# otherwise fetch from GitHub (unreachable in mainland China). Run once per
# machine / fresh clone, BEFORE the first `flutter build windows` / `flutter run`:
#
#   powershell -ExecutionPolicy Bypass -File tool\windows_deps.ps1
#
# Re-running is safe: anything already seeded is left alone.
#
# Note: keep this file ASCII-only. Windows PowerShell 5.1 on a Chinese system
# reads BOM-less UTF-8 as ANSI, and non-ASCII bytes break parsing.
#
# What gets seeded:
#   1. printing plugin: pdfium chromium/<ver>  -> build/windows/x64/pdfium-src
#      The plugin's DownloadProject always re-downloads (it deletes any
#      pre-placed archive when URL_HASH is absent), so the only way to skip the
#      network is to pre-seed its ExternalProject step stamps. They are dated
#      in the future because every CMake re-generate rewrites the download
#      scripts with fresh mtimes; future stamps keep the steps "up to date".
#   2. pdfium_dart hook: chromium/<ver> pdfium.dll ->
#      .dart_tool/hooks_runner/shared/pdfium_dart/build/... (the hook skips its
#      own download when the output file already exists).
#   3. sentry_flutter: sentry-native zip -> build/windows/x64/_deps/sn-src plus
#      its .sentry-native-stamp (repo/version/sha256 are read from the
#      plugin's CMakeCache.txt so this stays in sync with pub upgrades).
#   4. Checks: nuget.exe on PATH (flutter_inappwebview_windows) and Windows
#      Developer Mode (pdfrx native-asset symlinks).
#
# Mirrors are tried in order; the empty entry means direct GitHub.

param(
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$script:Mirrors = @('https://gh-proxy.com/', '')
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root 'build\windows\x64'
$stampFuture = (Get-Date).AddYears(10)

function Write-Step([string]$Message) {
  Write-Host ''
  Write-Host ('== ' + $Message) -ForegroundColor Cyan
}

function Get-MirroredFile([string]$Url, [string]$Dest) {
  $dir = Split-Path -Parent $Dest
  if (-not (Test-Path $dir)) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
  }
  foreach ($mirror in $script:Mirrors) {
    try {
      Write-Host ('   GET ' + $mirror + $Url)
      Invoke-WebRequest -UseBasicParsing -Uri ($mirror + $Url) -OutFile $Dest -TimeoutSec 900
      if ((Get-Item $Dest).Length -gt 0) {
        return
      }
    } catch {
      Write-Warning ('   failed: ' + $_.Exception.Message)
    }
  }
  throw ('Download failed on all mirrors: ' + $Url)
}

function Ensure-PubGet() {
  $packageConfig = Join-Path $root '.dart_tool\package_config.json'
  $pluginDir = Join-Path $root 'windows\flutter\ephemeral\.plugin_symlinks'
  if ($Force -or -not (Test-Path $packageConfig) -or -not (Test-Path $pluginDir)) {
    Write-Host '   flutter pub get (populates .dart_tool and plugin symlinks)'
    Push-Location $root
    try {
      & flutter pub get
      if ($LASTEXITCODE -ne 0) {
        throw 'flutter pub get failed'
      }
    } finally {
      Pop-Location
    }
  }
}

function Seed-PrintingPdfium() {
  Write-Step 'printing plugin: pdfium'
  $printingDir = Join-Path $root 'windows\flutter\ephemeral\.plugin_symlinks\printing'
  if (-not (Test-Path $printingDir)) {
    throw 'printing plugin symlink not found; run `flutter pub get` first'
  }

  $cmakeLists = Get-Content (Join-Path $printingDir 'windows\CMakeLists.txt') -Raw
  $match = [regex]::Match($cmakeLists, 'PDFIUM_VERSION\s+"([^"]+)"')
  if (-not $match.Success) {
    throw 'Could not parse PDFIUM_VERSION from printing/windows/CMakeLists.txt'
  }
  $version = $match.Groups[1].Value
  Write-Host ('   pdfium version: ' + $version)

  $sourceDir = Join-Path $build 'pdfium-src'
  $configFile = Join-Path $sourceDir 'PDFiumConfig.cmake'

  if ($Force -or -not (Test-Path $configFile)) {
    $url = 'https://github.com/bblanchon/pdfium-binaries/releases/download/chromium/' +
      $version + '/pdfium-win-x64.tgz'
    $tgz = Join-Path $env:TEMP ('pdfium-win-x64-' + $version + '.tgz')
    Get-MirroredFile $url $tgz

    $tempDir = Join-Path $env:TEMP ('pdfium-extract-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
    tar -xzf $tgz -C $tempDir
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path (Join-Path $tempDir 'PDFiumConfig.cmake'))) {
      throw 'pdfium archive looks invalid (no PDFiumConfig.cmake at its root)'
    }
    if (Test-Path $sourceDir) {
      Remove-Item $sourceDir -Recurse -Force
    }
    Move-Item $tempDir $sourceDir
    Write-Host ('   extracted -> ' + $sourceDir)
  } else {
    Write-Host '   already seeded, skipping'
  }

  # Pre-seed ExternalProject steps so DownloadProject does not touch the network.
  $stampRoot = Join-Path $build 'pdfium-download\pdfium-download-prefix\src\pdfium-download-stamp'
  $steps = @('mkdir', 'download', 'update', 'patch', 'configure', 'build', 'install', 'test')
  foreach ($config in @('Debug', 'Release', 'MinSizeRel', 'RelWithDebInfo')) {
    $configDir = Join-Path $stampRoot $config
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
    foreach ($step in $steps) {
      $stamp = Join-Path $configDir ('pdfium-download-' + $step)
      if (-not (Test-Path $stamp)) {
        New-Item -ItemType File -Path $stamp | Out-Null
      }
      (Get-Item $stamp).LastWriteTime = $stampFuture
    }
    $completeDir = Join-Path $build ('pdfium-download\CMakeFiles\' + $config)
    New-Item -ItemType Directory -Path $completeDir -Force | Out-Null
    $complete = Join-Path $completeDir 'pdfium-download-complete'
    if (-not (Test-Path $complete)) {
      New-Item -ItemType File -Path $complete | Out-Null
    }
    (Get-Item $complete).LastWriteTime = $stampFuture
  }
  Write-Host '   ExternalProject stamps seeded'
}

function Seed-PdfiumDart() {
  Write-Step 'pdfium_dart hook: pdfium'
  $packageConfig = Join-Path $root '.dart_tool\package_config.json'
  if (-not (Test-Path $packageConfig)) {
    throw 'package_config.json not found; run `flutter pub get` first'
  }
  $config = Get-Content $packageConfig -Raw | ConvertFrom-Json
  $entry = $config.packages | Where-Object { $_.name -eq 'pdfium_dart' } | Select-Object -First 1
  if (-not $entry) {
    Write-Host '   pdfium_dart not in the dependency graph, skipping'
    return
  }

  $packageDir = ([uri]$entry.rootUri).LocalPath
  $hook = Get-Content (Join-Path $packageDir 'hook\build.dart') -Raw
  $match = [regex]::Match($hook, 'chromium%2F(\d+)')
  if (-not $match.Success) {
    throw 'Could not parse the pdfium release from pdfium_dart/hook/build.dart'
  }
  $release = $match.Groups[1].Value
  Write-Host ('   pdfium release: chromium/' + $release)

  $output = Join-Path $root ('.dart_tool\hooks_runner\shared\pdfium_dart\build\chromium_' +
    $release + '\win-x64\pdfium.dll')
  if (-not $Force -and (Test-Path $output)) {
    Write-Host '   already seeded, skipping'
    return
  }

  $url = 'https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F' +
    $release + '/pdfium-win-x64.tgz'
  $tgz = Join-Path $env:TEMP ('pdfium-dart-' + $release + '.tgz')
  Get-MirroredFile $url $tgz

  $tempDir = Join-Path $env:TEMP ('pdfium-dart-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
  tar -xzf $tgz -C $tempDir
  $dll = Join-Path $tempDir 'bin\pdfium.dll'
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path $dll)) {
    throw 'pdfium archive does not contain bin/pdfium.dll'
  }
  $parent = Split-Path -Parent $output
  New-Item -ItemType Directory -Path $parent -Force | Out-Null
  Copy-Item $dll $output -Force
  Write-Host ('   copied -> ' + $output)
}

function Seed-SentryNative() {
  Write-Step 'sentry_flutter: sentry-native'
  $cacheFile = Join-Path $root 'windows\flutter\ephemeral\.plugin_symlinks\sentry_flutter\sentry-native\CMakeCache.txt'
  if (-not (Test-Path $cacheFile)) {
    Write-Host '   sentry_flutter not found, skipping'
    return
  }

  # The file is named CMakeCache.txt (load_cache() needs that name) but holds
  # plain key=value lines: repo=, version=, sha256=.
  $values = @{}
  foreach ($line in Get-Content $cacheFile) {
    $m = [regex]::Match($line, '^(repo|version|sha256)=(.*)$')
    if ($m.Success) {
      $values[$m.Groups[1].Value] = $m.Groups[2].Value.Trim()
    }
  }
  $repo = $values['repo']
  $version = $values['version']
  $sha256 = $values['sha256']
  if (-not $repo -or -not $version -or -not $sha256) {
    Write-Host '   no pinned sentry-native release in the plugin cache, skipping'
    return
  }
  Write-Host ('   sentry-native ' + $version)

  $sourceDir = Join-Path $build '_deps\sn-src'
  $stampFile = Join-Path $sourceDir '.sentry-native-stamp'
  $stamp = 'zip;' + $repo + ';' + $version + ';' + $sha256
  if (-not $Force -and (Test-Path $stampFile)) {
    $existing = (Get-Content $stampFile -Raw)
    if ($existing -ne $null -and $existing.Trim() -eq $stamp) {
      Write-Host '   already seeded, skipping'
      return
    }
  }

  $url = $repo + '/releases/download/' + $version + '/sentry-native.zip'
  $zip = Join-Path $env:TEMP ('sentry-native-' + $version + '.zip')
  Get-MirroredFile $url $zip

  $actual = (Get-FileHash -Algorithm SHA256 -Path $zip).Hash.ToLowerInvariant()
  if ($actual -ne $sha256.ToLowerInvariant()) {
    throw ('sentry-native zip hash mismatch: expected ' + $sha256 + ', got ' + $actual)
  }

  $tempDir = Join-Path $env:TEMP ('sentry-native-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
  Expand-Archive -Path $zip -DestinationPath $tempDir -Force

  $sourceRoot = $tempDir
  $children = Get-ChildItem $tempDir
  if ($children.Count -eq 1 -and $children[0].PSIsContainer) {
    $sourceRoot = $children[0].FullName
  }

  if (Test-Path $sourceDir) {
    Remove-Item $sourceDir -Recurse -Force
  }
  New-Item -ItemType Directory -Path $sourceDir -Force | Out-Null
  Copy-Item (Join-Path $sourceRoot '*') $sourceDir -Recurse -Force
  # The plugin compares this file byte-for-byte (no trailing newline).
  [System.IO.File]::WriteAllText($stampFile, $stamp)
  Write-Host ('   extracted -> ' + $sourceDir)
}

function Test-Prerequisites() {
  Write-Step 'prerequisites'
  $nuget = Get-Command nuget.exe -ErrorAction SilentlyContinue
  if ($nuget) {
    Write-Host ('   nuget: ' + $nuget.Source)
  } else {
    Write-Warning '   nuget.exe not found. flutter_inappwebview_windows needs it on PATH:'
    Write-Warning '   download https://dist.nuget.org/win-x86-commandline/latest/nuget.exe'
    Write-Warning '   and put it in a directory that is on PATH.'
  }

  $unlock = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -ErrorAction SilentlyContinue
  if ($unlock -and $unlock.AllowDevelopmentWithoutDevLicense -eq 1) {
    Write-Host '   developer mode: on'
  } else {
    Write-Warning '   Windows Developer Mode is off. pdfrx (PDF reader) needs symlink'
    Write-Warning '   support on the build machine: Settings > System > For developers.'
  }
}

Ensure-PubGet
Seed-PrintingPdfium
Seed-PdfiumDart
Seed-SentryNative
Test-Prerequisites

Write-Host ''
Write-Host 'Done. You can now run: flutter run -d windows --dart-define-from-file=config/dev.json'
Write-Host 'Note: `flutter clean` deletes build/ and .dart_tool/; rerun this script afterwards.'
