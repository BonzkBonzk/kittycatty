param(
  [string]$Start = "walk",          # state to start in (CAT_START): walk, idle, sit_doze, stretch, stretch2, sleep, ...
  [int]$Frames = 120,               # frames at 20 fps (20 = 1 s)
  [string]$Name = "",               # output folder name (default: the start state)
  [ValidateSet("phone", "big")][string]$Size = "phone",   # phone = 390x844 (what the player sees); big = 1100x1300 (detail)
  [string]$Godot = "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe",
  [string]$Project = (Join-Path $PSScriptRoot "..\..\..\..\godot"),
  [string]$OutRoot = (Join-Path $env:TEMP "kitty_renders"),
  [string]$Scene = "main",          # main = the real game; rig_view = the cut-out cat test stage (cat2)
  [string]$Anim = ""                # CAT_ANIM: animation to play (rig_view, or the walk cat in main)
)
# Records the real game (main.tscn) frame by frame, taps locked, then checks the recording:
#  - engine errors (SCRIPT ERROR, failed triangulation) are listed
#  - a long run of identical frames is reported (a frozen recording: re-run it before judging)
# Frames land in <OutRoot>\<Name>\f00000000.png ... (frame n = time (n-1)/20 s)
$Project = (Resolve-Path $Project).Path
if (-not $Name) { $Name = "$Start-$Size" }
$out = Join-Path $OutRoot $Name
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force $out | Out-Null

$pg = Join-Path $Project "project.godot"
$orig = [IO.File]::ReadAllBytes($pg)
try {
  if ($Size -eq "big") {
    # temporary bigger window for detail; the original file is put back in finally.
    # No BOM: with one, the project manager cannot read the version line and asks to convert the project
    $t = [Text.Encoding]::UTF8.GetString($orig)
    $t = $t -replace 'window/size/viewport_width=\d+', 'window/size/viewport_width=1100' -replace 'window/size/viewport_height=\d+', 'window/size/viewport_height=1300'
    [IO.File]::WriteAllText($pg, $t.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
  }
  $env:CAT_START = $Start; $env:CAT_LOCK = "1"; if ($Anim) { $env:CAT_ANIM = $Anim }
  $ErrorActionPreference = "Continue"   # Godot prints warnings on stderr; they are read below, not fatal
  $log = & $Godot --path $Project --write-movie (Join-Path $out "f.png") --fixed-fps 20 --quit-after $Frames "res://$Scene.tscn" 2>&1 | % { "$_" }
} finally {
  [IO.File]::WriteAllBytes($pg, $orig)
  Remove-Item Env:CAT_START, Env:CAT_LOCK, Env:CAT_ANIM -ErrorAction SilentlyContinue
}

$errs = $log | Select-String 'SCRIPT ERROR|Parse Error|triangulation failed|Invalid' | % { $_.Line }
$pngs = Get-ChildItem $out -Filter "f*.png" | Sort-Object Name
"$($pngs.Count) frames -> $out"
if ($errs) { "ERRORS ($($errs.Count)):"; $errs | Group-Object | % { "  $($_.Count)x $($_.Name)" } } else { "no engine errors" }

# frozen-recording check
$prev = ""; $run = 0; $worst = 0; $at = 0
foreach ($p in $pngs) {
  $h = (Get-FileHash $p.FullName -Algorithm MD5).Hash
  if ($h -eq $prev) { $run++; if ($run -gt $worst) { $worst = $run; $at = $p.Name } } else { $run = 0 }
  $prev = $h
}
if ($worst -ge 40) { "WARNING: $worst identical frames in a row (up to $at) - the recording may have frozen; re-run before judging" }
