param(
    [string]$GodotPath = "",
    [int]$TimeoutSec = 120,
    [string]$LogRoot = ""
)

$ErrorActionPreference = "Stop"
$project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$tools = (Resolve-Path $PSScriptRoot).Path

if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $GodotPath = (Get-ChildItem "D:\Godot" -Filter "Godot_v4.7.2-stable_win64_console.exe" -File -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName)
}
if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $GodotPath = (Get-ChildItem "C:\" -Filter "Godot_v4.7.2-stable_win64_console.exe" -File -Recurse -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName)
}
if ([string]::IsNullOrWhiteSpace($GodotPath) -or -not (Test-Path -LiteralPath $GodotPath)) {
    Write-Error "找不到 Godot_v4.7.2-stable_win64_console.exe（先找 D:\Godot，再找 C:\）"
    exit 2
}

$version = (& $GodotPath --version 2>&1 | Out-String).Trim()
Write-Output "Godot: $GodotPath"
Write-Output "版本: $version"
if ($version -notmatch "4\.7\.2") {
    Write-Error "Godot 版本不是 4.7.2"
    exit 2
}

if ([string]::IsNullOrWhiteSpace($LogRoot)) {
    $LogRoot = Join-Path ([IO.Path]::GetTempPath()) ("kittycatty-check-all-" + [guid]::NewGuid().ToString("N"))
}
New-Item -ItemType Directory -Path $LogRoot -Force | Out-Null

function Start-Check([hashtable]$Spec, [string]$Root) {
    $name = $Spec.Name
    $checkDir = Join-Path $Root $name
    New-Item -ItemType Directory -Path $checkDir -Force | Out-Null
    $stdout = Join-Path $checkDir "stdout.txt"
    $stderr = Join-Path $checkDir "stderr.txt"
    $profile = Join-Path $checkDir "profile"
    New-Item -ItemType Directory -Path (Join-Path $profile "APPDATA") -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $profile "LOCALAPPDATA") -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $profile "TEMP") -Force | Out-Null

    $fixed = if ($Spec.ContainsKey("FixedFps")) { " --fixed-fps $($Spec.FixedFps)" } else { "" }
    $arguments = "--headless --path `"$project`"$fixed --script `"res://tools/$name`""
    $startInfo = [Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $GodotPath
    $startInfo.Arguments = $arguments
    $startInfo.WorkingDirectory = $project
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.EnvironmentVariables["APPDATA"] = (Join-Path $profile "APPDATA")
    $startInfo.EnvironmentVariables["LOCALAPPDATA"] = (Join-Path $profile "LOCALAPPDATA")
    $startInfo.EnvironmentVariables["TEMP"] = (Join-Path $profile "TEMP")
    $startInfo.EnvironmentVariables["TMP"] = (Join-Path $profile "TEMP")
    $startInfo.EnvironmentVariables["YARD_SAVE"] = "kittycatty_check_$([guid]::NewGuid().ToString('N'))"
    $startInfo.EnvironmentVariables["YARD_SEED"] = "1"
    if ($Spec.ContainsKey("Env")) {
        foreach ($key in $Spec.Env.Keys) { $startInfo.EnvironmentVariables[$key] = [string]$Spec.Env[$key] }
    }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $startInfo
    [void]$process.Start()
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    $started = [datetime]::UtcNow
    return [pscustomobject]@{
        Name = $name; Process = $process; Started = $started
        Timeout = if ($Spec.ContainsKey("Timeout")) { [int]$Spec.Timeout } else { $TimeoutSec }
        Stdout = $stdout; Stderr = $stderr; StdoutTask = $stdoutTask; StderrTask = $stderrTask; CheckDir = $checkDir
    }
}

function Finish-Check($item, [bool]$ForceSkip = $false) {
    $elapsed = [math]::Round(([datetime]::UtcNow - $item.Started).TotalSeconds, 1)
    $wasRunning = -not $item.Process.HasExited
    $exitCode = $null
    if ($wasRunning) {
        $item.Process.Kill()
        $item.Process.WaitForExit()
    } else {
        $item.Process.WaitForExit()
        $item.Process.Refresh()
        $exitCode = $item.Process.ExitCode
    }
    if ($item.StdoutTask) { [IO.File]::WriteAllText($item.Stdout, $item.StdoutTask.Result) }
    if ($item.StderrTask) { [IO.File]::WriteAllText($item.Stderr, $item.StderrTask.Result) }
    $out = if (Test-Path $item.Stdout) { Get-Content $item.Stdout -Raw } else { "" }
    $err = if (Test-Path $item.Stderr) { Get-Content $item.Stderr -Raw } else { "" }
    $bad = ($out + "`n" + $err) -match "(?im)^\s*不合格|SCRIPT ERROR"
    $status = if ($ForceSkip) { "跳过" }
        elseif ($wasRunning) { "超时" }
        elseif ($exitCode -eq 0 -and -not $bad) { "合格" }
        else { "不合格" }
    if ($status -ne "合格") {
        Write-Host ""
        Write-Host "[$($item.Name)] $status（最后 20 行，记录保留：$($item.CheckDir)）"
        ($out + "`n" + $err).Split([Environment]::NewLine) | Select-Object -Last 20 | ForEach-Object { Write-Host $_ }
    }
    return [pscustomobject]@{
        Name = $item.Name; Status = $status
        ExitCode = $exitCode
        Seconds = $elapsed; Log = $item.CheckDir
    }
}

$specs = @{}
foreach ($check in (Get-ChildItem $tools -Filter "check_*.gd" -File)) {
    $specs[$check.Name] = @{ Name = $check.Name }
}
function Set-Spec([string]$Name, [int]$Fps, [int]$Seconds, [hashtable]$Env = @{}) {
    if ($specs.ContainsKey($Name)) {
        $specs[$Name].FixedFps = $Fps
        $specs[$Name].Timeout = $Seconds
        $specs[$Name].Env = $Env
    }
}
Set-Spec "check_yard.gd" 30 120 @{ YARD_LAND = "all"; YARD_FULL = "1" }
Set-Spec "check_hide.gd" 30 120 @{ YARD_LAND = "all" }
Set-Spec "check_land.gd" 30 120 @{}
Set-Spec "check_weeds.gd" 60 200 @{}
Set-Spec "check_yard_nails.gd" 60 300 @{}
Set-Spec "check_xp.gd" 60 200 @{}
Set-Spec "check_yard_statue.gd" 60 300 @{}
Set-Spec "check_stroke.gd" 60 300 @{}
Set-Spec "check_errand.gd" 60 400 @{}
Set-Spec "check_move.gd" 30 120 @{ YARD_LAND = "all" }
Set-Spec "check_scoop.gd" 30 120 @{}
Set-Spec "check_hand.gd" 30 120 @{}
Set-Spec "check_status.gd" 60 200 @{}
Set-Spec "check_teach.gd" 30 120 @{}
Set-Spec "check_moment.gd" 60 400 @{}
Set-Spec "check_traces.gd" 30 200 @{ TZ = "UTC" }
Set-Spec "check_shop.gd" 60 120 @{}
Set-Spec "check_mail.gd" 60 120 @{}
Set-Spec "check_nails.gd" 60 300 @{}
Set-Spec "check_statue.gd" 60 300 @{}

$normal = @($specs.Values | Where-Object { $_.Name -ne "check_glow.gd" } | Sort-Object Name)
$results = [System.Collections.Generic.List[object]]::new()
$running = @()
$next = 0
while ($next -lt $normal.Count -or $running.Count -gt 0) {
    while ($running.Count -lt 4 -and $next -lt $normal.Count) {
        $running += Start-Check $normal[$next] $LogRoot
        $next++
    }
    Start-Sleep -Milliseconds 250
    foreach ($item in @($running)) {
        $elapsed = ([datetime]::UtcNow - $item.Started).TotalSeconds
        if ($item.Process.HasExited) {
            [void]$results.Add((Finish-Check $item))
            $running = @($running | Where-Object { $_ -ne $item })
        } elseif ($elapsed -ge $item.Timeout) {
            [void]$results.Add((Finish-Check $item))
            $running = @($running | Where-Object { $_ -ne $item })
        }
    }
}

# check_glow 需要真的开画面，独立执行；失败或没有可用画面时跳过，不算不合格。
if ($specs.ContainsKey("check_glow.gd")) {
    $glowDir = Join-Path $LogRoot "check_glow.gd"
    New-Item -ItemType Directory -Path $glowDir -Force | Out-Null
    $glowOut = Join-Path $glowDir "stdout.txt"
    $glowErr = Join-Path $glowDir "stderr.txt"
    $glowApp = Join-Path $glowDir "APPDATA"
    $glowLocal = Join-Path $glowDir "LOCALAPPDATA"
    New-Item -ItemType Directory -Path $glowApp, $glowLocal -Force | Out-Null
    $oldApp = [Environment]::GetEnvironmentVariable("APPDATA", "Process")
    $oldLocal = [Environment]::GetEnvironmentVariable("LOCALAPPDATA", "Process")
    $oldLand = [Environment]::GetEnvironmentVariable("YARD_LAND", "Process")
    [Environment]::SetEnvironmentVariable("APPDATA", $glowApp, "Process")
    [Environment]::SetEnvironmentVariable("LOCALAPPDATA", $glowLocal, "Process")
    [Environment]::SetEnvironmentVariable("YARD_LAND", "all", "Process")
    $p = Start-Process -FilePath $GodotPath -ArgumentList "--path `"$project`" --rendering-driver opengl3 --resolution 860x1864 --audio-driver Dummy --fixed-fps 30 --script `"res://tools/check_glow.gd`"" `
        -WorkingDirectory $project -RedirectStandardOutput $glowOut -RedirectStandardError $glowErr -PassThru -WindowStyle Hidden
    [Environment]::SetEnvironmentVariable("APPDATA", $oldApp, "Process")
    [Environment]::SetEnvironmentVariable("LOCALAPPDATA", $oldLocal, "Process")
    [Environment]::SetEnvironmentVariable("YARD_LAND", $oldLand, "Process")
    $st = [datetime]::UtcNow
    while (-not $p.HasExited -and ([datetime]::UtcNow - $st).TotalSeconds -lt 120) { Start-Sleep -Milliseconds 250 }
    $item = [pscustomobject]@{
        Name = "check_glow.gd"; Process = $p; Started = $st; Timeout = 120
        Stdout = $glowOut; Stderr = $glowErr; CheckDir = $glowDir
    }
    [void]$results.Add((Finish-Check $item ((-not $p.HasExited) -or $p.ExitCode -ne 0)))
}

Write-Output ""
Write-Output "检查结果（日志保留在 $LogRoot）："
$results | Sort-Object Name | Format-Table -AutoSize
$bad = @($results | Where-Object { $_.Status -eq "不合格" })
$skip = @($results | Where-Object { $_.Status -eq "跳过" })
Write-Output ("合格 {0} / 不合格 {1} / 跳过 {2} / 总数 {3}" -f ($results.Count - $bad.Count - $skip.Count), $bad.Count, $skip.Count, $results.Count)
exit ([int]($bad.Count -gt 0))
