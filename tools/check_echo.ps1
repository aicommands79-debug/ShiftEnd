param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
$logs = Join-Path $PWD "evidence/retest"
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$markers = @{
    ui = "Echo21 tasks:"
    campaign = "Echo21 campaign:"
    mechanics = "ECHO21_MECHANICS:"
    world = "ECHO21_WORLD_TEST:"
    cinema = "ECHO21_CINEMA "
}
$failed = @()
foreach ($suite in $markers.Keys) {
    $out = Join-Path $logs "$suite.log"
    $err = Join-Path $logs "$suite.err"
    $options = @("--headless","--fixed-fps","30","--quit-after","5000","--script","tests/echo21_${suite}_test.gd")
    $proc = Start-Process -FilePath $Godot -WindowStyle Hidden -ArgumentList $options -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $proc.Handle
    if (!$proc.WaitForExit(180000)) {
        $proc.Kill()
        throw "Timeout in $suite"
    }
    $log = (Get-Content $out -Raw) + [Environment]::NewLine + (Get-Content $err -Raw)
    Write-Output $log
    if ($proc.ExitCode -ne 0 -or $log -match 'ERROR:|instances were leaked' -or $log -notmatch ($markers[$suite]+'.*0 failures')) {
        $failed += $suite
    }
}
if ($failed.Count) { throw "Failed checks $failed" }
