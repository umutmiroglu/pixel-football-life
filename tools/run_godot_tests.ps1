param(
    [string]$GodotExe = "",
    [switch]$SkipImport
)

$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

function Find-GodotExecutable {
    param([string]$ExplicitPath)

    if ($ExplicitPath -and (Test-Path $ExplicitPath)) {
        return (Resolve-Path $ExplicitPath).Path
    }
    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) {
        return (Resolve-Path $env:GODOT_BIN).Path
    }

    foreach ($cmd in @("godot_console", "godot4", "godot")) {
        $found = Get-Command $cmd -ErrorAction SilentlyContinue
        if ($found) {
            return $found.Source
        }
    }

    $searchRoots = @(
        (Join-Path $env:USERPROFILE "Desktop"),
        (Join-Path $env:USERPROFILE "Downloads"),
        (Join-Path $env:USERPROFILE "Documents"),
        (Join-Path $env:LOCALAPPDATA "Programs"),
        (Join-Path $env:USERPROFILE "scoop\apps\godot\current"),
        "C:\Program Files\Godot",
        "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine",
        "C:\Godot"
    )

    $candidates = @()
    foreach ($root in $searchRoots) {
        try {
            if ($root -and (Test-Path $root -ErrorAction SilentlyContinue)) {
                $hits = Get-ChildItem -Path $root -Filter "Godot*.exe" -Recurse -Depth 3 -ErrorAction SilentlyContinue
                if ($hits) {
                    $candidates += $hits
                }
            }
        } catch {
            continue
        }
    }

    if ($candidates.Count -gt 0) {
        # Prefer console binary for clean stdout/stderr on Windows, then highest version/newest
        $consoleHit = $candidates | Where-Object { $_.Name -match "console" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($consoleHit) { return $consoleHit.FullName }
        $best = $candidates | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        return $best.FullName
    }

    return ""
}

$godot = Find-GodotExecutable -ExplicitPath $GodotExe
if (-not $godot) {
    Write-Host "[ERROR] Godot 4.7 calistirilabilir dosyasi bulunamadi." -ForegroundColor Red
    Write-Host "Kullanim: .\tools\run_godot_tests.ps1 -GodotExe 'C:\yol\Godot_v4.7-stable_win64_console.exe'" -ForegroundColor Yellow
    Write-Host "Veya GODOT_BIN ortam degiskenini ayarlayin." -ForegroundColor Yellow
    exit 2
}

$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"

Write-Host "=== After Hours FC — Godot Headless Test Kosucusu ===" -ForegroundColor Cyan
Write-Host "Godot: $godot"
$verOut = & $godot --headless --version 2>&1
Write-Host "Surum: $($verOut | Out-String)".Trim()

if (-not $SkipImport) {
    Write-Host "`n[1/3] Proje kaynaklari import ediliyor (--import)..." -ForegroundColor Cyan
    $impOut = & $godot --headless --path $ProjectRoot --import 2>&1
    $impErrs = $impOut | ForEach-Object { "$_" } | Where-Object { $_ -match "SCRIPT ERROR|PARSE ERROR" }
    if ($impErrs.Count -gt 0) {
        $impErrs | ForEach-Object { Write-Host $_ -ForegroundColor Red }
        Write-Host "[FAIL] Import sirasinda GDScript parse/script hatasi bulundu!" -ForegroundColor Red
        exit 1
    }
}

$busScript = Join-Path $ProjectRoot ".agents\skills\godot-audio\assets\check_audio_buses.gd"
if (Test-Path $busScript) {
    Write-Host "`n[2/3] Ses bus dogrulamasi (check_audio_buses.gd)..." -ForegroundColor Cyan
    $busOut = & $godot --headless --path $ProjectRoot --script $busScript 2>&1
    $busExit = $LASTEXITCODE
    $busOut | ForEach-Object { Write-Host "$_" }
    if ($busExit -ne 0) {
        Write-Host "[FAIL] Ses bus dogrulamasi basarisiz (exit=$busExit)." -ForegroundColor Red
        exit 1
    }
}

Write-Host "`n[3/3] SceneTree test paketi (res://tests/test_runner.gd)..." -ForegroundColor Cyan
$testOut = & $godot --headless --path $ProjectRoot --script "res://tests/test_runner.gd" 2>&1
$testExit = $LASTEXITCODE
$testLines = $testOut | ForEach-Object { "$_" }
$testLines | ForEach-Object { Write-Host $_ }

$ErrorActionPreference = $prevEap

$errorLines = $testLines | Where-Object { $_ -match "SCRIPT ERROR|PARSE ERROR|^ERROR:" }
if ($testExit -ne 0 -or $errorLines.Count -gt 0) {
    Write-Host "`n[FAIL] Test kosusu basarisiz (exit=$testExit, error_lines=$($errorLines.Count))." -ForegroundColor Red
    exit 1
}

Write-Host "`n[PASS] Tum Godot 4.7 headless testleri sifir hatayla gecti!" -ForegroundColor Green
exit 0
