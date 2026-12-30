param([ValidateSet(1,2,4)][int]$Count = 2,[string]$Godot = "godot",[switch]$Render,[int]$MobileGpu = -1,[switch]$Regroup)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
$logs = Join-Path $PWD 'build'
New-Item -ItemType Directory -Path $logs -Force | Out-Null
$processes = @()
for ($i=0; $i -lt $Count; $i++) {
    $mode = @('--headless','--max-fps','60')
    if ($Render -and $i -eq 0) {
        $mode = @('--audio-driver','Dummy','--no-focus','--disable-vsync','--max-fps','60','--resolution','1280x720')
        if ($MobileGpu -ge 0) { $mode += @('--rendering-method','mobile','--gpu-index',"$MobileGpu") }
    }
    $options = $mode+@('--path','.','--quit-after','10800','--','--qa')
    if ($i -ne 0) { $options += '--client' }
    if ($Count -eq 4) { $options += '--four' }
    if ($Regroup -and $Count -gt 1) { $options += '--regroup' }
    if ($Count -eq 1) { $options += '--solo' }
    if ($Render -and $i -eq 0) { $options += '--shots' }
    if ($MobileGpu -ge 0) { $options += '--performance' }
    $opts = @{FilePath=$Godot; ArgumentList=$options; PassThru=$true; RedirectStandardOutput="$logs/run$i.log"; RedirectStandardError="$logs/run$i.err"}
    $opts.WindowStyle = 'Hidden'
    $started = Start-Process @opts
    # Keep the process handle open so ExitCode is readable after the timed wait.
    $null = $started.Handle
    $processes += $started
    if ($i -eq 0) { Start-Sleep -Milliseconds $(if($Render){4000}else{1050}) }
}
$passed = $true
for ($i=0; $i -lt $Count; $i++) {
    if (!$processes[$i].WaitForExit(150000)) { throw "Timeout on peer $i" }
    $out = Get-Content "$logs/run$i.log" -Raw
    $err = Get-Content "$logs/run$i.err" -Raw
    Write-Output $out
    Write-Output $err
    if ($processes[$i].ExitCode -ne 0 -or $err -match 'ERROR' -or $out -notmatch 'CHECKS COMPLETED failures=0') { $passed = $false }
}
if (!$passed) { throw 'Shift End integration failed' }
