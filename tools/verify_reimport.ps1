<#
.SYNOPSIS
  Automated Blender 5.3 -> Godot 4.8 .glb reimport round-trip verification (docs/ENGINEERING.md#导入与重导入).
.DESCRIPTION
  1. Modifies debug_hero.glb via Blender (--reimport-probe adds Hero_ReimportProbe mesh).
  2. Re-imports into Godot 4.8 headless and verifies Hero_ReimportProbe appears while
     HeroAssembly3D retains skeleton, 5 animation clips, NPR ShaderMaterial overrides, and sockets.
  3. Restores canonical debug_hero.glb (without probe), re-imports, and confirms clean state.
#>
param(
    [string]$BlenderExe = "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe",
    [string]$GodotExe = "C:\Program Files\Godot_v4.8\Godot_v4.8-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

Write-Host "=== Step 1/4: Export modified debug_hero.glb with --reimport-probe ==="
& $BlenderExe --background --python (Join-Path $RepoRoot "tools\blender\build_debug_hero_glb.py") -- --reimport-probe | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Blender probe export failed" }

try {
    Write-Host "=== Step 2/4: Reimport in Godot 4.8 and verify probe + preserved HeroAssembly3D config ==="
    & $GodotExe --headless --path $RepoRoot --import | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Godot reimport (probe) failed" }

    & $GodotExe --headless --path $RepoRoot --script res://tests/check_reimport_probe.gd -- --expect-probe=1
    if ($LASTEXITCODE -ne 0) { throw "Reimport probe check failed" }
}
finally {
    Write-Host "=== Step 3/4: Restore canonical debug_hero.glb (no probe) and reimport ==="
    & $BlenderExe --background --python (Join-Path $RepoRoot "tools\blender\build_debug_hero_glb.py") | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Blender restore export failed" }

    & $GodotExe --headless --path $RepoRoot --import | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Godot reimport (restore) failed" }
}

Write-Host "=== Step 4/4: Verify canonical clean state ==="
& $GodotExe --headless --path $RepoRoot --script res://tests/check_reimport_probe.gd -- --expect-probe=0
if ($LASTEXITCODE -ne 0) { throw "Reimport restore verification failed" }

Write-Host "=== REIMPORT ROUND-TRIP VERIFIED (0 manual recovery steps needed) ==="
