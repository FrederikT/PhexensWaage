#requires -Version 5.1
<#
.SYNOPSIS
Legt einmalig den Android-Signaturschlüssel für Release-Builds an.

.DESCRIPTION
Fragt das Passwort interaktiv ab, erzeugt einen PKCS12-Keystore außerhalb des
Repositorys und schreibt android/key.properties (von Git ignoriert). Keystore
und Passwort sicher aufbewahren: Updates einer verteilten App müssen immer
mit demselben Schlüssel signiert werden.
#>
[CmdletBinding()]
param(
    [string]$Java = 'G:\CodingProjects\.toolchains\temurin-21\jdk-21.0.13+9',
    [string]$KeystoreDir = (Join-Path $env:USERPROFILE '.phexenswaage'),
    [string]$Alias = 'upload'
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$properties = Join-Path $project 'android\key.properties'
$keystore = Join-Path $KeystoreDir 'phexens-waage-upload.p12'
$keytool = Join-Path $Java 'bin\keytool.exe'

if (Test-Path -LiteralPath $properties) {
    throw 'android\key.properties existiert bereits. Vorhandenen Schlüssel weiterverwenden.'
}
if (Test-Path -LiteralPath $keystore) {
    throw "$keystore existiert bereits. Für diesen Keystore android\key.properties von Hand anlegen."
}
if (!(Test-Path -LiteralPath $keytool)) {
    throw "keytool nicht gefunden: $keytool. Mit -Java den JDK-Ordner angeben."
}

function Read-Secret([string]$Prompt) {
    $secure = Read-Host -Prompt $Prompt -AsSecureString
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
}

$password = Read-Secret 'Neues Keystore-Passwort (mindestens 8 Zeichen)'
if ($password.Length -lt 8) { throw 'Das Passwort braucht mindestens 8 Zeichen.' }
if ($password -ne (Read-Secret 'Passwort wiederholen')) { throw 'Die Passwörter stimmen nicht überein.' }

$null = New-Item -ItemType Directory -Force -Path $KeystoreDir
& $keytool -genkeypair -noprompt -storetype PKCS12 -keystore $keystore `
    -alias $Alias -keyalg RSA -keysize 4096 -validity 10000 `
    -dname 'CN=Phexens Waage, O=Phexens Waage' `
    -storepass $password -keypass $password
if ($LASTEXITCODE -ne 0) { throw "keytool ist mit Exitcode $LASTEXITCODE fehlgeschlagen." }

$escaped = $password.Replace('\', '\\')
@(
    "storeFile=$($keystore.Replace('\', '/'))",
    "storePassword=$escaped",
    "keyAlias=$Alias",
    "keyPassword=$escaped"
) | Set-Content -LiteralPath $properties -Encoding ascii
$password = $null
$escaped = $null

Write-Host ''
Write-Host "Keystore: $keystore"
Write-Host "Konfiguration: $properties (von Git ignoriert)"
Write-Host 'Keystore-Datei und Passwort sicher aufbewahren, z. B. im Passwortmanager.'
Write-Host 'Danach: .\tool\release-bauen.ps1'
