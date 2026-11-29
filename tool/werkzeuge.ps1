#requires -Version 5.1
# Gemeinsame Werkzeugsuche für die Release-Skripte.
# Reihenfolge: ausdrücklicher Parameter, tool\werkzeuge.lokal.ps1 (von Git
# ignoriert), Umgebungsvariablen, PATH, übliche Installationsorte.

$lokal = Join-Path $PSScriptRoot 'werkzeuge.lokal.ps1'
if (Test-Path -LiteralPath $lokal) { . $lokal }

function Find-Flutter([string]$Explicit) {
    if ($Explicit) { return $Explicit }
    if ($env:FLUTTER_ROOT) {
        $candidate = Join-Path $env:FLUTTER_ROOT 'bin\flutter.bat'
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    $command = Get-Command flutter.bat, flutter -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    throw 'Flutter nicht gefunden. FLUTTER_ROOT setzen, Flutter in den PATH aufnehmen oder -Flutter angeben.'
}

function Find-Java([string]$Explicit) {
    foreach ($candidate in @(
        $Explicit,
        $env:JAVA_HOME,
        (Join-Path $env:ProgramFiles 'Android\Android Studio\jbr')
    )) {
        if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'bin\keytool.exe'))) {
            return $candidate
        }
    }
    throw 'Kein JDK gefunden. JAVA_HOME setzen oder -Java angeben (JDK 17 oder neuer).'
}

function Find-AndroidSdk([string]$Explicit) {
    foreach ($candidate in @(
        $Explicit,
        $env:ANDROID_HOME,
        $env:ANDROID_SDK_ROOT,
        (Join-Path $env:LOCALAPPDATA 'Android\Sdk')
    )) {
        if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'platforms'))) {
            return $candidate
        }
    }
    throw 'Kein Android-SDK gefunden. ANDROID_HOME setzen oder -AndroidSdk angeben.'
}
