<#
.SYNOPSIS
  Export Windows & Linux native builds from the same checkout and verify identical deterministic replay SHA-256.
.DESCRIPTION
  1. Exports "Windows Desktop" -> exports/windows/astlibra_remake.exe
  2. Exports "Linux"           -> exports/linux/astlibra_remake.x86_64
  3. Runs Windows native build with --replay-verify (and optional --capture-dir for 1920x1080 GPU screenshots)
  4. Runs Linux native build inside WSL Ubuntu (--headless -- --replay-verify)
  5. Compares Windows vs Linux SHA-256 digests across reference, break-punish, and break-recovery replays
#>
param(
    [string]$GodotExe = "C:\Program Files\Godot_v4.8\Godot_v4.8-stable_win64_console.exe",
    [string]$WslDistro = "Ubuntu",
    [switch]$CaptureScreenshots
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$WinDir = Join-Path $RepoRoot "exports\windows"
$LinuxDir = Join-Path $RepoRoot "exports\linux"
$ReportDir = Join-Path $RepoRoot "exports\verification"
$ExportsRoot = Join-Path $RepoRoot "exports"

New-Item -ItemType Directory -Force -Path $ExportsRoot, $WinDir, $LinuxDir, $ReportDir | Out-Null
$GdIgnore = Join-Path $ExportsRoot ".gdignore"
if (-not (Test-Path $GdIgnore)) { Set-Content -Path $GdIgnore -Value "" -NoNewline }

$WinExe = Join-Path $WinDir "astlibra_remake.exe"
$WinConsoleExe = Join-Path $WinDir "astlibra_remake.console.exe"
$LinuxBin = Join-Path $LinuxDir "astlibra_remake.x86_64"
$WinReport = Join-Path $ReportDir "windows_replay_report.json"
$LinuxReport = Join-Path $ReportDir "linux_replay_report.json"

Write-Host "=== Step 1/4: Export Windows Desktop build ==="
& $GodotExe --headless --path $RepoRoot --export-release "Windows Desktop" $WinExe
if ($LASTEXITCODE -ne 0) { throw "Windows export failed" }
if (-not (Test-Path $WinExe)) { throw "Expected Windows executable not found at $WinExe" }

Write-Host "=== Step 2/4: Export Linux x86_64 build ==="
& $GodotExe --headless --path $RepoRoot --export-release "Linux" $LinuxBin
if ($LASTEXITCODE -ne 0) { throw "Linux export failed" }
if (-not (Test-Path $LinuxBin)) { throw "Expected Linux executable not found at $LinuxBin" }

Write-Host "=== Step 3/4: Run Windows native build replay verification ==="
$WinRunner = if (Test-Path $WinConsoleExe) { $WinConsoleExe } else { $WinExe }
$WinArgs = @("--", "--replay-verify=$WinReport")
if ($CaptureScreenshots) {
    $CaptureDir = Join-Path $ReportDir "captures"
    New-Item -ItemType Directory -Force -Path $CaptureDir | Out-Null
    $WinArgs += "--capture-dir=$CaptureDir"
}
& $WinRunner @WinArgs
if ($LASTEXITCODE -ne 0) { throw "Windows native build verification failed" }

Write-Host "=== Step 4/4: Run Linux x86_64 build replay verification in WSL ($WslDistro) ==="
$WslLinuxBin = (wsl -d $WslDistro -- wslpath -a ($LinuxBin -replace '\\', '/')).Trim()
$WslLinuxReport = (wsl -d $WslDistro -- wslpath -a ($LinuxReport -replace '\\', '/')).Trim()
wsl -d $WslDistro -- bash -lc "chmod +x '$WslLinuxBin' && '$WslLinuxBin' --headless -- --replay-verify='$WslLinuxReport'"
if ($LASTEXITCODE -ne 0) { throw "Linux WSL build verification failed" }

$winJson = Get-Content -Raw $WinReport | ConvertFrom-Json
$linuxJson = Get-Content -Raw $LinuxReport | ConvertFrom-Json

Write-Host ""
Write-Host "=== Cross-Platform Parity Summary ==="
Write-Host ("Windows : OS={0} GPU={1} ref={2}" -f $winJson.os_name, $winJson.video_adapter, $winJson.reference_replay.sha256)
Write-Host ("Linux   : OS={0} GPU={1} ref={2}" -f $linuxJson.os_name, $linuxJson.video_adapter, $linuxJson.reference_replay.sha256)

$checks = @(
    @{ Name = "reference_replay"; Win = $winJson.reference_replay.sha256; Linux = $linuxJson.reference_replay.sha256 },
    @{ Name = "break_punish_replay"; Win = $winJson.break_punish_replay.sha256; Linux = $linuxJson.break_punish_replay.sha256 },
    @{ Name = "break_recovery_replay"; Win = $winJson.break_recovery_replay.sha256; Linux = $linuxJson.break_recovery_replay.sha256 }
)

foreach ($c in $checks) {
    if ($c.Win -ne $c.Linux) {
        throw "CROSS-PLATFORM MISMATCH in $($c.Name): Windows=$($c.Win) vs Linux=$($c.Linux)"
    }
    Write-Host ("[MATCH] {0}: sha256={1}" -f $c.Name, $c.Win)
}

Write-Host "=== WINDOWS + LINUX EXPORT & PARITY VERIFIED ==="
