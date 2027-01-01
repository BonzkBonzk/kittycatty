param(
    [string]$GodotPath = "",
    [int]$TimeoutSec = 120,
    [int]$Groups = 4,
    [switch]$SkipImport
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

if (-not $SkipImport) {
    Write-Output "先导入工程..."
    & $GodotPath --headless --path $project --import
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Godot --import 失败（exit=$LASTEXITCODE）"
        exit $LASTEXITCODE
    }
}

$checks = @(Get-ChildItem $tools -Filter "check_*.gd" -File | Sort-Object Name)
if ($checks.Count -eq 0) {
    Write-Error "找不到 godot/tools/check_*.gd"
    exit 2
}

$root = Join-Path ([IO.Path]::GetTempPath()) ("kittycatty-check-all-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $root | Out-Null
$results = @()

try {
    $groupSize = [Math]::Max(1, [Math]::Ceiling($checks.Count / [double][Math]::Max(1, $Groups)))
    for ($start = 0; $start -lt $checks.Count; $start += $groupSize) {
        $batch = @($checks | Select-Object -Skip $start -First $groupSize)
        $running = @()
        foreach ($check in $batch) {
            $stdout = Join-Path $root ($check.BaseName + ".out.txt")
            $stderr = Join-Path $root ($check.BaseName + ".err.txt")
            $args = "--headless --path `"$project`" --script `"res://tools/$($check.Name)`""
            $process = Start-Process -FilePath $GodotPath -ArgumentList $args -WorkingDirectory $project `
                -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru -WindowStyle Hidden
            $running += [pscustomobject]@{
                Name = $check.Name
                Process = $process
                Started = [datetime]::UtcNow
                Stdout = $stdout
                Stderr = $stderr
            }
        }

        while ($running.Count -gt 0) {
            Start-Sleep -Milliseconds 250
            foreach ($item in @($running)) {
                $elapsed = ([datetime]::UtcNow - $item.Started).TotalSeconds
                if (-not $item.Process.HasExited -and $elapsed -ge $TimeoutSec) {
                    $item.Process.Kill()
                    $item.Process.WaitForExit()
                    $results += [pscustomobject]@{
                        Name = $item.Name; Status = "超时"; ExitCode = $null
                        Seconds = [math]::Round($elapsed, 1)
                    }
                    $running = @($running | Where-Object { $_ -ne $item })
                    continue
                }
                if ($item.Process.HasExited) {
                    $out = if (Test-Path $item.Stdout) { Get-Content $item.Stdout -Raw } else { "" }
                    $err = if (Test-Path $item.Stderr) { Get-Content $item.Stderr -Raw } else { "" }
                    $badText = ($out + "`n" + $err) -match "不合格|ERROR|SCRIPT ERROR"
                    $status = if ($item.Process.ExitCode -eq 0 -and -not $badText) { "合格" } else { "不合格" }
                    $results += [pscustomobject]@{
                        Name = $item.Name; Status = $status; ExitCode = $item.Process.ExitCode
                        Seconds = [math]::Round($elapsed, 1)
                    }
                    $running = @($running | Where-Object { $_ -ne $item })
                }
            }
        }
    }
}
finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output ""
Write-Output "检查结果："
$results | Sort-Object Name | Format-Table -AutoSize
$bad = @($results | Where-Object { $_.Status -ne "合格" })
Write-Output ("合格 {0} / 不合格 {1} / 总数 {2}" -f ($results.Count - $bad.Count), $bad.Count, $results.Count)
exit ([int]($bad.Count -gt 0))

