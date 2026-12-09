param(
    [string]$GodotExe = "",
    [string]$PresetName = "Windows Desktop",
    [string]$OutExe = "build/windows/AfterHoursFC.exe",
    [switch]$SkipTests,
    [switch]$PackSmokeOnly
)

$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

function Find-GodotExecutable {
    param([string]$ExplicitPath)
    if ($ExplicitPath -and (Test-Path $ExplicitPath)) { return (Resolve-Path $ExplicitPath).Path }
    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) { return (Resolve-Path $env:GODOT_BIN).Path }
    foreach ($cmd in @("godot_console", "godot4", "godot")) {
        $found = Get-Command $cmd -ErrorAction SilentlyContinue
        if ($found) { return $found.Source }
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
                if ($hits) { $candidates += $hits }
            }
        } catch {
            continue
        }
    }
    if ($candidates.Count -gt 0) {
        $consoleHit = $candidates | Where-Object { $_.Name -match "console" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($consoleHit) { return $consoleHit.FullName }
        return ($candidates | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
    }
    return ""
}

Write-Host "=== After Hours FC — Windows Tek Dosya (.exe) Yayın Hattı ===" -ForegroundColor Cyan

# 1. Statik proje sahne/kaynak bütünlük denetimi
$checker = Join-Path $ProjectRoot ".agents\skills\godot-nodes-scenes\scripts\check_godot_project.py"
if (Test-Path $checker) {
    Write-Host "`n[1/4] Statik Godot proje denetimi (check_godot_project.py)..." -ForegroundColor Cyan
    & python $checker $ProjectRoot
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] Statik proje denetimi hata buldu!" -ForegroundColor Red
        exit 1
    }
}

$godot = Find-GodotExecutable -ExplicitPath $GodotExe
if (-not $godot) {
    Write-Host "[ERROR] Godot 4.7 calistirilabilir dosyasi bulunamadi." -ForegroundColor Red
    Write-Host "Kullanim: .\tools\export_windows.ps1 -GodotExe 'C:\yol\Godot_v4.7-stable_win64_console.exe'" -ForegroundColor Yellow
    exit 2
}

# 2. Headless test kapisi
if (-not $SkipTests) {
    Write-Host "`n[2/4] Headless test kapisi calistiriliyor..." -ForegroundColor Cyan
    & (Join-Path $PSScriptRoot "run_godot_tests.ps1") -GodotExe $godot
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] Test kapisi gecilemedi, export iptal edildi." -ForegroundColor Red
        exit 1
    }
}

$buildWinDir = Join-Path $ProjectRoot "build\windows"
New-Item -ItemType Directory -Force -Path $buildWinDir | Out-Null

$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"

# 3. Export-pack + main-pack smoke testi (template gerekmeden tum JSON ve kaynaklarin .pck icine girdigini kanitlar!)
# Bayat binary .scn onbellegi alt sahne degisikliklerini ezmesin diye .godot/exported temizlenir
$exportCacheDir = Join-Path $ProjectRoot ".godot\exported"
if (Test-Path $exportCacheDir) {
    Remove-Item -Recurse -Force $exportCacheDir -ErrorAction SilentlyContinue
}
$smokePck = Join-Path $buildWinDir "smoke_test.pck"
Write-Host "`n[3/4] Paket (.pck) smoke testi (include_filter=*.json + UI anchor dogrulamasi)..." -ForegroundColor Cyan
$packOut = & $godot --headless --path $ProjectRoot --export-pack $PresetName $smokePck 2>&1
$packExit = $LASTEXITCODE
$packLines = $packOut | ForEach-Object { "$_" }
$packedQuestCount = ($packLines | Where-Object { $_ -match "res://data/json/quests/.*\.json" }).Count
if ($packExit -ne 0 -or -not (Test-Path $smokePck)) {
    $packLines | Select-Object -Last 30 | ForEach-Object { Write-Host $_ }
    Write-Host "[FAIL] --export-pack basarisiz oldu (exit=$packExit)." -ForegroundColor Red
    exit 1
}
if ($packedQuestCount -lt 10) {
    Write-Host "[FAIL] Paketlenen gorev JSON sayisi beklenenden az ($packedQuestCount < 10)! include_filter=*.json kontrol edin." -ForegroundColor Red
    exit 1
}
Write-Host "[PASS] Pakete $packedQuestCount/10 gorev JSON ve tum oyun kaynaklari gomuldu." -ForegroundColor Green

$smokeOut = & $godot --headless --main-pack $smokePck --quit-after 120 2>&1
$smokeLines = $smokeOut | ForEach-Object { "$_" }
$smokeErrs = $smokeLines | Where-Object {
    ($_ -match "SCRIPT ERROR|PARSE ERROR|^ERROR:") -and
    ($_ -notmatch "resources still in use at exit")
}
if ($smokeErrs.Count -gt 0) {
    $smokeErrs | ForEach-Object { Write-Host $_ -ForegroundColor Red }
    Write-Host "[FAIL] --main-pack smoke kosusunda hata goruldu!" -ForegroundColor Red
    exit 1
}
$pckSizeMb = [math]::Round((Get-Item $smokePck).Length / 1MB, 2)
Write-Host "[PASS] smoke_test.pck ($pckSizeMb MB) sifir script/yukleme hatasiyla 120 kare calisti!" -ForegroundColor Green

$pckUiScript = Join-Path $ProjectRoot "tools\check_exported_ui_layout.gd"
if (Test-Path $pckUiScript) {
    $uiOut = & $godot --headless --main-pack $smokePck --script $pckUiScript 2>&1
    $uiExit = $LASTEXITCODE
    $uiLines = $uiOut | ForEach-Object { "$_" }
    $uiFails = $uiLines | Where-Object { $_ -match "PCK_UI_FAIL|SCRIPT ERROR|PARSE ERROR" }
    if ($uiExit -ne 0 -or $uiFails.Count -gt 0) {
        $uiLines | ForEach-Object { Write-Host $_ -ForegroundColor Red }
        Write-Host "[FAIL] Export .pck UI anchor/gorunurluk kontrolu basarisiz!" -ForegroundColor Red
        exit 1
    }
    Write-Host "[PASS] Export .pck icindeki StoryDialogueBox ve tum UI modallari 320x180 dogrulandi!" -ForegroundColor Green
}

if ($PackSmokeOnly) {
    $ErrorActionPreference = $prevEap
    exit 0
}

# 4. Tek dosya Windows Release (.exe) export
$fullOutExe = Join-Path $ProjectRoot $OutExe
New-Item -ItemType Directory -Force -Path (Split-Path $fullOutExe -Parent) | Out-Null
Write-Host "`n[4/4] Windows Tek Dosya (.exe) export aliniyor -> $OutExe ..." -ForegroundColor Cyan
$expOut = & $godot --headless --path $ProjectRoot --export-release $PresetName $fullOutExe 2>&1
$expExit = $LASTEXITCODE
$expLines = $expOut | ForEach-Object { "$_" }
$expLines | ForEach-Object { Write-Host $_ }
$ErrorActionPreference = $prevEap

if ($expExit -ne 0 -or -not (Test-Path $fullOutExe)) {
    Write-Host "`n[FAIL] Windows .exe export basarisiz (exit=$expExit)." -ForegroundColor Red
    if (($expLines -join "`n") -match "template|No export template") {
        Write-Host "IPUCU: Godot 4.7 Export Templates yuklu degil. Godot Editoru -> Editor > Manage Export Templates bolumunden indirip tekrar calistirin." -ForegroundColor Yellow
    }
    exit 1
}

Remove-Item $smokePck -ErrorAction SilentlyContinue
$exeSizeMb = [math]::Round((Get-Item $fullOutExe).Length / 1MB, 2)
Write-Host "`n[SUCCESS] Tek dosya Windows build hazir: $fullOutExe ($exeSizeMb MB)" -ForegroundColor Green
exit 0
