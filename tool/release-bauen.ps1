#requires -Version 5.1
<#
.SYNOPSIS
Prüft das Projekt und baut die Release-Artefakte für Windows und Android.

.DESCRIPTION
Führt pub get mit Lockfile, analyze und alle Tests aus, baut den Windows-
Release als ZIP und eine signierte Android-APK und prüft deren Signatur.
Die Artefakte landen in build\release. Ohne android\key.properties bricht das
Skript vor dem Android-Build ab; den Schlüssel legt
tool\android-release-schluessel.ps1 an.
#>
[CmdletBinding()]
param(
    [string]$Flutter,
    [string]$Java,
    [string]$AndroidSdk,
    [switch]$NurWindows
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
Set-Location $project
. (Join-Path $PSScriptRoot 'werkzeuge.ps1')
$Flutter = Find-Flutter $Flutter

function Invoke-Step([string]$Name, [string[]]$Arguments) {
    Write-Host "== $Name"
    & $Flutter @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Name ist mit Exitcode $LASTEXITCODE fehlgeschlagen." }
}

if (!$NurWindows -and !(Test-Path -LiteralPath 'android\key.properties')) {
    throw 'android\key.properties fehlt. Zuerst .\tool\android-release-schluessel.ps1 ausführen oder -NurWindows angeben.'
}
$version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([0-9.]+)').Matches[0].Groups[1].Value
$output = Join-Path $project 'build\release'
$null = New-Item -ItemType Directory -Force -Path $output

Invoke-Step 'Abhängigkeiten' @('pub', 'get', '--enforce-lockfile')
Invoke-Step 'Statische Analyse' @('analyze', '--no-pub')
Invoke-Step 'Tests' @('test', '--no-pub')

Invoke-Step 'Windows-Release' @('build', 'windows', '--release')
$windowsZip = Join-Path $output "PhexensWaage-$version-windows.zip"
Compress-Archive -Path 'build\windows\x64\runner\Release\*' -DestinationPath $windowsZip -Force
Write-Host "Windows: $windowsZip"
if ($NurWindows) { return }

$Java = Find-Java $Java
$AndroidSdk = Find-AndroidSdk $AndroidSdk
$env:JAVA_HOME = $Java
$env:ANDROID_HOME = $AndroidSdk
Invoke-Step 'Android-Release' @('build', 'apk', '--release')

$apksigner = Get-ChildItem -Path (Join-Path $AndroidSdk 'build-tools') -Filter 'apksigner.bat' -Recurse |
    Sort-Object FullName -Descending | Select-Object -First 1
if ($null -eq $apksigner) { throw 'apksigner nicht gefunden; Signatur kann nicht geprüft werden.' }
$apk = 'build\app\outputs\flutter-apk\app-release.apk'
& $apksigner.FullName verify --print-certs $apk
if ($LASTEXITCODE -ne 0) { throw 'Die Release-APK ist nicht gültig signiert.' }
$releaseApk = Join-Path $output "PhexensWaage-$version-android.apk"
Copy-Item -LiteralPath $apk -Destination $releaseApk -Force
Write-Host "Android: $releaseApk"
